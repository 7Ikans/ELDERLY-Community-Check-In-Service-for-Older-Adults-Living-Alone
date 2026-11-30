import {
  AlertState,
  AlertType,
  DeviceStatus,
  VitalStatusColor,
} from '@prisma/client';
import { prisma } from '../lib/prisma';
import { broadcastEvent } from '../lib/ws';
import { AlertManager } from './alertManager.service';

export interface TelemetryPayload {
  deviceId: string;
  elderId?: string;
  seq?: number;
  ts?: string;
  bpm: number;
  spo2: number;
  temp: number;
  signalQuality: number;
  battery: number;
  charging: boolean;
  worn: boolean;
}

export interface DeviceEventPayload {
  deviceId: string;
  seq?: number;
  ts?: string;
  event: string;
  peakG?: number;
  stillDurationS?: number;
  preBpm?: number;
  postBpm?: number;
  unwornDurationS?: number;
  charging?: boolean;
}

export interface DeviceStatusPayload {
  deviceId: string;
  status: 'online' | 'offline';
  ts?: string;
}

function resolveTimestamp(ts?: string): Date {
  if (ts) {
    const parsed = new Date(ts);
    if (!Number.isNaN(parsed.getTime()) && parsed.getUTCFullYear() >= 2025) {
      return parsed;
    }
  }
  return new Date();
}

export const TelemetryProcessor = {
  async process(data: TelemetryPayload) {
    const device = await prisma.device.findUnique({
      where: { deviceId: data.deviceId },
      include: {
        elder: {
          include: {
            threshold: true,
            alerts: {
              where: { state: { not: AlertState.RESOLVED } },
              select: { id: true, type: true },
            },
          },
        },
      },
    });

    const recordedAt = resolveTimestamp(data.ts);
    const now = new Date();
    const battery = Math.max(0, Math.min(100, Math.round(data.battery)));
    const charging = Boolean(data.charging);
    const worn = Boolean(data.worn);
    const signalQuality = Math.max(0, Math.min(3, Math.round(data.signalQuality)));
    const bpm = Math.round(data.bpm);
    const spo2 = Math.round(data.spo2);
    const temp = Number(Number(data.temp).toFixed(1));

    if (!device) {
      console.warn(
        `[Telemetry] Perangkat ${data.deviceId} belum terdaftar di database.`,
      );
      return;
    }

    const elder = device.elder;
    const elderId = data.elderId ?? device.elderId;

    await prisma.device.update({
      where: { id: device.id },
      data: {
        isOnline: true,
        status: DeviceStatus.ONLINE,
        lastSeenAt: now,
        battery,
        charging,
        worn,
        removedSince: worn || charging ? null : (device.removedSince ?? now),
      },
    });

    if (!elderId || !elder) {
      console.warn(
        `[Telemetry] Perangkat ${data.deviceId} belum terpasang pada profil lansia.`,
      );
      return;
    }

    const preservedStatusColor = elder.currentStatusColor;
    const hasCriticalActiveAlert = elder.alerts.some(
      (a) => a.type === AlertType.SMART_FALL_ALERT,
    );

    // 1. Charging Gate: Tetap update status perangkat & broadcast ke UI, tapi jangan picu alert vital
    if (charging) {
      console.log(`[Telemetry] Data ${data.deviceId} dalam mode charging (alert ditekan).`);
      broadcastEvent(
        {
          type: 'telemetry.updated',
          deviceId: data.deviceId,
          elderId,
          seq: data.seq ?? null,
          bpm,
          spo2,
          temp,
          signalQuality,
          battery,
          charging,
          worn,
          isOnline: true,
          statusColor: preservedStatusColor,
          recordedAt: recordedAt.toISOString(),
        },
        [`rt:${elder.rtId}`, `elder:${elderId}`],
      );
      return;
    }

    // 2. Signal Quality Gate (FR-DSH-05): Abaikan kalkulasi & jangan ubah warna status jika sinyal < 2 atau dilepas
    if (signalQuality < 2 || !worn) {
      console.log(
        `[Telemetry] Data ${data.deviceId} kurang andal / dilepas (SQ: ${signalQuality}, worn: ${worn}).`,
      );
      await prisma.vitalLog.create({
        data: {
          elderId,
          deviceId: data.deviceId,
          seq: data.seq ?? null,
          bpm,
          spo2,
          temp,
          signalQuality,
          battery,
          charging,
          worn,
          statusColor: preservedStatusColor,
          recordedAt,
        },
      });

      broadcastEvent(
        {
          type: 'telemetry.updated',
          deviceId: data.deviceId,
          elderId,
          seq: data.seq ?? null,
          bpm,
          spo2,
          temp,
          signalQuality,
          battery,
          charging,
          worn,
          isOnline: true,
          statusColor: preservedStatusColor,
          recordedAt: recordedAt.toISOString(),
        },
        [`rt:${elder.rtId}`, `elder:${elderId}`],
      );
      return;
    }

    // 3. Evaluasi Threshold Personal & Hard Safety Guardrails
    const threshold = elder.threshold;
    const bpmMin = threshold?.bpmMin ?? 60;
    const bpmMax = threshold?.bpmMax ?? 100;
    const spo2Min = threshold?.spo2Min ?? 95;
    const tempMin = threshold?.skinTempMin ?? 32.0;
    const tempMax = threshold?.skinTempMax ?? 35.0;

    const reasons: string[] = [];
    let severe = false;

    if (bpm > 0 && bpm < bpmMin) {
      reasons.push(`BPM rendah (${bpm} < ${bpmMin})`);
      if (bpm < 45) severe = true;
    } else if (bpm > bpmMax) {
      reasons.push(`BPM tinggi (${bpm} > ${bpmMax})`);
      if (bpm > 125) severe = true;
    }

    if (spo2 > 0 && spo2 < spo2Min) {
      reasons.push(`SpO2 rendah (${spo2}% < ${spo2Min}%)`);
      if (spo2 < 90) severe = true;
    }

    if (temp > 0 && temp < tempMin) {
      reasons.push(`Suhu kulit rendah (${temp}°C < ${tempMin}°C)`);
      if (temp < 30.0) severe = true;
    } else if (temp > tempMax) {
      reasons.push(`Suhu kulit tinggi (${temp}°C > ${tempMax}°C)`);
      if (temp > 37.5) severe = true;
    }

    let nextStatusColor: VitalStatusColor = VitalStatusColor.HIJAU;
    if (hasCriticalActiveAlert || severe || reasons.length >= 2) {
      nextStatusColor = VitalStatusColor.MERAH;
    } else if (reasons.length === 1) {
      nextStatusColor = VitalStatusColor.KUNING;
    }

    await prisma.$transaction([
      prisma.vitalLog.create({
        data: {
          elderId,
          deviceId: data.deviceId,
          seq: data.seq ?? null,
          bpm,
          spo2,
          temp,
          signalQuality,
          battery,
          charging,
          worn,
          statusColor: nextStatusColor,
          recordedAt,
        },
      }),
      prisma.elder.update({
        where: { id: elderId },
        data: { currentStatusColor: nextStatusColor },
      }),
    ]);

    broadcastEvent(
      {
        type: 'telemetry.updated',
        deviceId: data.deviceId,
        elderId,
        seq: data.seq ?? null,
        bpm,
        spo2,
        temp,
        signalQuality,
        battery,
        charging,
        worn,
        isOnline: true,
        statusColor: nextStatusColor,
        recordedAt: recordedAt.toISOString(),
      },
      [`rt:${elder.rtId}`, `elder:${elderId}`],
    );

    if (reasons.length > 0 && !elder.isPausedAway) {
      await AlertManager.createAlert(elderId, AlertType.MEDICAL_EARLY_WARNING, {
        title: `Indikasi anomali tanda vital: ${reasons.join(', ')}`,
        description:
          'Peringatan dini non-diagnostik dari gelang pintar: disarankan pengecekan fisik oleh relawan piket.',
        vitalSnapshot: {
          bpm,
          spo2,
          temp,
          signalQuality,
          battery,
        },
        deduplicateActive: true,
      });
    }
  },

  async processEvent(data: DeviceEventPayload) {
    const device = await prisma.device.findUnique({
      where: { deviceId: data.deviceId },
      include: {
        elder: {
          include: {
            vitalLogs: {
              orderBy: { recordedAt: 'desc' },
              take: 1,
            },
          },
        },
      },
    });

    if (!device || !device.elder) {
      console.warn(
        `[Event] Perangkat ${data.deviceId} belum terdaftar/terpasang pada profil lansia.`,
      );
      return;
    }

    const elder = device.elder;
    const now = new Date();
    const latestVital = elder.vitalLogs[0];

    await prisma.device.update({
      where: { id: device.id },
      data: {
        isOnline: true,
        status: DeviceStatus.ONLINE,
        lastSeenAt: now,
        ...(data.event === 'band_removed'
          ? { worn: false, removedSince: device.removedSince ?? now }
          : {}),
      },
    });

    if (data.event === 'fall_candidate') {
      await prisma.elder.update({
        where: { id: elder.id },
        data: { currentStatusColor: VitalStatusColor.MERAH },
      });

      const snapshot = {
        bpm: data.postBpm ?? latestVital?.bpm ?? null,
        preBpm: data.preBpm ?? null,
        spo2: latestVital?.spo2 ?? null,
        temp: latestVital?.temp ?? null,
        peakG: data.peakG ?? null,
        stillDurationS: data.stillDurationS ?? null,
      };

      const peakLabel =
        data.peakG !== undefined ? ` (${data.peakG.toFixed(1)}g)` : '';

      if (!elder.isPausedAway) {
        await AlertManager.createAlert(elder.id, AlertType.SMART_FALL_ALERT, {
          title: `Kemungkinan jatuh terdeteksi oleh gelang pintar${peakLabel}`,
          description: `Guncangan puncak ${data.peakG ?? '-'}g diikuti diam ${data.stillDurationS ?? '-'} detik. Peringatan dini non-diagnostik: segera lakukan pengecekan fisik.`,
          vitalSnapshot: snapshot,
          deduplicateActive: true,
        });
      }

      broadcastEvent(
        {
          type: 'device.status',
          deviceId: data.deviceId,
          elderId: elder.id,
          isOnline: true,
          status: DeviceStatus.ONLINE,
          statusColor: VitalStatusColor.MERAH,
          ts: now.toISOString(),
        },
        [`rt:${elder.rtId}`, `elder:${elder.id}`],
      );
      return;
    }

    if (data.event === 'band_removed') {
      if (!data.charging && !elder.isPausedAway) {
        const unwornSec = data.unwornDurationS ?? 0;
        const durationText =
          unwornSec >= 60
            ? `${Math.round(unwornSec / 60)} menit`
            : `${unwornSec} detik`;
        await AlertManager.createAlert(elder.id, AlertType.BAND_REMOVED, {
          title: `Gelang dilepas (${durationText}) & buzzer Find My Band aktif`,
          description: `Gelang ${data.deviceId} tidak mendeteksi kontak kulit selama ${durationText} saat tidak diisi daya.`,
          vitalSnapshot: {
            unwornDurationS: unwornSec,
            battery: device.battery,
          },
          deduplicateActive: true,
        });
      }

      broadcastEvent(
        {
          type: 'device.status',
          deviceId: data.deviceId,
          elderId: elder.id,
          isOnline: true,
          status: DeviceStatus.ONLINE,
          worn: false,
          ts: now.toISOString(),
        },
        [`rt:${elder.rtId}`, `elder:${elder.id}`],
      );
    }
  },

  async processStatus(data: DeviceStatusPayload) {
    const device = await prisma.device.findUnique({
      where: { deviceId: data.deviceId },
      include: { elder: true },
    });

    if (!device) {
      console.warn(`[Status] Perangkat ${data.deviceId} belum terdaftar.`);
      return;
    }

    const isOnline = data.status === 'online';
    const nextStatus = isOnline ? DeviceStatus.ONLINE : DeviceStatus.OFFLINE;
    const now = new Date();

    await prisma.device.update({
      where: { id: device.id },
      data: {
        isOnline,
        status: nextStatus,
        ...(isOnline ? { lastSeenAt: now } : {}),
      },
    });

    if (device.elder) {
      broadcastEvent(
        {
          type: 'device.status',
          deviceId: data.deviceId,
          elderId: device.elder.id,
          isOnline,
          status: nextStatus,
          ts: now.toISOString(),
        },
        [`rt:${device.elder.rtId}`, `elder:${device.elder.id}`],
      );

      if (!isOnline && !device.elder.isPausedAway) {
        await AlertManager.createAlert(device.elder.id, AlertType.BAND_OFFLINE, {
          title: `Gelang ${data.deviceId} terputus (Offline)`,
          description:
            'Koneksi MQTT gelang terputus (Last Will). Periksa baterai atau jaringan WiFi rumah lansia.',
          deduplicateActive: true,
        });
      }
    }
  },
};
