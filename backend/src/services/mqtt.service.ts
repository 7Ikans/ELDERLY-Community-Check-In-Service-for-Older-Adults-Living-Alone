import mqtt, { IClientOptions, MqttClient } from 'mqtt';
import {
  DeviceEventPayload,
  DeviceStatusPayload,
  TelemetryPayload,
  TelemetryProcessor,
} from './telemetry.service';

interface RawJsonRecord {
  [key: string]: unknown;
}

let mqttClient: MqttClient | null = null;
let mqttConnected = false;
let lastMessageAt: Date | null = null;
let lastError: string | null = null;

function asString(value: unknown): string | undefined {
  return typeof value === 'string' && value.trim().length > 0
    ? value.trim()
    : undefined;
}

function asNumber(value: unknown, fallback = 0): number {
  const num = Number(value);
  return Number.isFinite(num) ? num : fallback;
}

function asOptionalNumber(value: unknown): number | undefined {
  if (value === undefined || value === null || value === '') return undefined;
  const num = Number(value);
  return Number.isFinite(num) ? num : undefined;
}

function asBoolean(value: unknown, fallback = false): boolean {
  if (typeof value === 'boolean') return value;
  if (typeof value === 'number') return value !== 0;
  if (typeof value === 'string') {
    const normalized = value.trim().toLowerCase();
    if (normalized === 'true' || normalized === '1') return true;
    if (normalized === 'false' || normalized === '0') return false;
  }
  return fallback;
}

function parseTopic(topic: string): { deviceId?: string; channel?: string } {
  const parts = topic.split('/').filter(Boolean);
  // Format: lansia/{device_id}/{telemetry|event|status}
  if (parts.length >= 3 && parts[0] === 'lansia') {
    return {
      deviceId: parts[1],
      channel: parts[2],
    };
  }
  return {};
}

function normalizeTelemetryPayload(
  raw: RawJsonRecord,
  topicDeviceId?: string,
): TelemetryPayload | null {
  const deviceId =
    asString(raw.device_id) ?? asString(raw.deviceId) ?? topicDeviceId;
  if (!deviceId) return null;

  return {
    deviceId: deviceId.toUpperCase(),
    elderId: asString(raw.elder_id) ?? asString(raw.elderId),
    seq: asOptionalNumber(raw.seq),
    ts: asString(raw.ts),
    bpm: asNumber(raw.bpm, 0),
    spo2: asNumber(raw.spo2, 0),
    temp: asNumber(raw.temp, 0),
    signalQuality: asNumber(raw.signal_quality ?? raw.signalQuality, 0),
    battery: asNumber(raw.battery, 100),
    charging: asBoolean(raw.charging, false),
    worn: asBoolean(raw.worn, true),
  };
}

function normalizeEventPayload(
  raw: RawJsonRecord,
  topicDeviceId?: string,
): DeviceEventPayload | null {
  const deviceId =
    asString(raw.device_id) ?? asString(raw.deviceId) ?? topicDeviceId;
  const event = asString(raw.event);
  if (!deviceId || !event) return null;

  return {
    deviceId: deviceId.toUpperCase(),
    seq: asOptionalNumber(raw.seq),
    ts: asString(raw.ts),
    event,
    peakG: asOptionalNumber(raw.peak_g ?? raw.peakG),
    stillDurationS: asOptionalNumber(
      raw.still_duration_s ?? raw.stillDurationS,
    ),
    preBpm: asOptionalNumber(raw.pre_bpm ?? raw.preBpm),
    postBpm: asOptionalNumber(raw.post_bpm ?? raw.postBpm),
    unwornDurationS: asOptionalNumber(
      raw.unworn_duration_s ?? raw.unwornDurationS,
    ),
    charging:
      raw.charging !== undefined ? asBoolean(raw.charging, false) : undefined,
  };
}

function normalizeStatusPayload(
  raw: RawJsonRecord,
  topicDeviceId?: string,
): DeviceStatusPayload | null {
  const deviceId =
    asString(raw.device_id) ?? asString(raw.deviceId) ?? topicDeviceId;
  const status = asString(raw.status)?.toLowerCase();
  if (!deviceId || !status) return null;

  return {
    deviceId: deviceId.toUpperCase(),
    status: status === 'online' ? 'online' : 'offline',
    ts: asString(raw.ts),
  };
}

export function getMqttStatus() {
  return {
    configured: Boolean(process.env.MQTT_URL ?? process.env.MQTT_BROKER_URL),
    connected: mqttConnected,
    lastMessageAt: lastMessageAt?.toISOString() ?? null,
    lastError,
  };
}

export function startMqttClient() {
  if (mqttClient) return mqttClient;

  const brokerUrl = process.env.MQTT_URL ?? process.env.MQTT_BROKER_URL;
  if (!brokerUrl) {
    console.warn('[MQTT] MQTT_URL / MQTT_BROKER_URL belum dikonfigurasi.');
    return null;
  }

  const username = process.env.MQTT_USER ?? process.env.MQTT_USERNAME;
  const password = process.env.MQTT_PASS ?? process.env.MQTT_PASSWORD;
  const isTls = brokerUrl.startsWith('mqtts://') || brokerUrl.startsWith('wss://');
  const rejectUnauthorized = process.env.MQTT_REJECT_UNAUTHORIZED !== 'false';

  const options: IClientOptions = {
    clientId: `elderly-backend-${Math.random().toString(16).slice(2, 10)}`,
    clean: true,
    reconnectPeriod: 5000,
    connectTimeout: 15000,
    keepalive: 30,
    ...(username ? { username } : {}),
    ...(password ? { password } : {}),
    ...(isTls ? { rejectUnauthorized } : {}),
  };

  console.log(`[MQTT] Menghubungkan ke broker ${brokerUrl}...`);
  const client = mqtt.connect(brokerUrl, options);
  mqttClient = client;

  client.on('connect', () => {
    mqttConnected = true;
    lastError = null;
    console.log('[MQTT] Terhubung ke Broker MQTT.');

    const topics = [
      'lansia/+/telemetry',
      'lansia/+/event',
      'lansia/+/status',
    ];
    client.subscribe(topics, { qos: 1 }, (err) => {
      if (err) {
        console.error('[MQTT] Gagal subscribe topik:', err.message);
      } else {
        console.log(`[MQTT] Subscribed ke topik: ${topics.join(', ')}`);
      }
    });
  });

  client.on('reconnect', () => {
    console.log('[MQTT] Mencoba menghubungkan ulang ke broker...');
  });

  client.on('close', () => {
    mqttConnected = false;
  });

  client.on('offline', () => {
    mqttConnected = false;
  });

  client.on('error', (error) => {
    mqttConnected = false;
    lastError = error.message;
    console.error('[MQTT] Error koneksi:', error.message);
  });

  client.on('message', (topic, message) => {
    lastMessageAt = new Date();
    const rawStr = message.toString();
    const { deviceId: topicDeviceId, channel } = parseTopic(topic);

    try {
      const parsed = JSON.parse(rawStr) as RawJsonRecord;

      if (channel === 'telemetry') {
        const payload = normalizeTelemetryPayload(parsed, topicDeviceId);
        if (!payload) {
          console.warn('[MQTT] Telemetry tanpa device_id diabaikan:', rawStr);
          return;
        }
        console.log(
          `[MQTT RX telemetry] ${payload.deviceId} seq=${payload.seq ?? '-'} BPM=${payload.bpm} SpO2=${payload.spo2}% Temp=${payload.temp}C SQ=${payload.signalQuality} worn=${payload.worn} chg=${payload.charging}`,
        );
        void TelemetryProcessor.process(payload).catch((err) => {
          console.error('[Telemetry] Gagal memproses telemetri:', err);
        });
        return;
      }

      if (channel === 'event') {
        const payload = normalizeEventPayload(parsed, topicDeviceId);
        if (!payload) {
          console.warn('[MQTT] Event tidak valid diabaikan:', rawStr);
          return;
        }
        console.log(
          `[MQTT RX event] ${payload.deviceId} event=${payload.event} payload=${rawStr}`,
        );
        void TelemetryProcessor.processEvent(payload).catch((err) => {
          console.error('[Telemetry] Gagal memproses event:', err);
        });
        return;
      }

      if (channel === 'status') {
        const payload = normalizeStatusPayload(parsed, topicDeviceId);
        if (!payload) {
          console.warn('[MQTT] Status tidak valid diabaikan:', rawStr);
          return;
        }
        console.log(
          `[MQTT RX status] ${payload.deviceId} status=${payload.status}`,
        );
        void TelemetryProcessor.processStatus(payload).catch((err) => {
          console.error('[Telemetry] Gagal memproses status perangkat:', err);
        });
      }
    } catch (error) {
      console.error(`[MQTT] Payload JSON tidak valid pada ${topic}:`, error);
    }
  });

  return client;
}
