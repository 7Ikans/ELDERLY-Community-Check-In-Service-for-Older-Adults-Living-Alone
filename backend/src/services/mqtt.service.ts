import mqtt from 'mqtt';
import { TelemetryPayload, TelemetryProcessor } from './telemetry.service';

export function startMqttClient() {
  const brokerUrl = process.env.MQTT_URL ?? process.env.MQTT_BROKER_URL;
  if (!brokerUrl) {
    console.warn('[MQTT] MQTT_URL / MQTT_BROKER_URL belum dikonfigurasi.');
    return null;
  }

  const client = mqtt.connect(brokerUrl, {
    protocol: brokerUrl.startsWith('mqtts://') ? 'mqtts' : undefined,
    port: brokerUrl.startsWith('mqtts://') ? 8883 : undefined,
  });

  client.on('connect', () => {
    console.log('[MQTT] Terhubung ke Broker');
    client.subscribe('lansia/+/telemetry');
  });

  client.on('message', (_topic, message) => {
    try {
      const data = JSON.parse(message.toString()) as TelemetryPayload;
      void TelemetryProcessor.process(data);
    } catch (error) {
      console.error('[MQTT] Payload tidak valid:', error);
    }
  });

  return client;
}
