import { DeviceStatus } from '@prisma/client';
import { prisma } from '../lib/prisma';

export interface TelemetryPayload {
  deviceId: string;
  elderId?: string;
  seq?: number;
  bpm: number;
  spo2: number;
  temp: number;
  signalQuality: number;
  battery: number;
  charging: boolean;
  worn: boolean;
}

export const TelemetryProcessor = {
  async process(data: TelemetryPayload) {
    // 1. Charging Gate: Jangan proses notifikasi jika sedang charging
    if (data.charging) {
      console.log(`[Telemetry] Data ${data.deviceId} diabaikan (charging).`);
      return;
    }

    // 2. Signal Quality Gate (FR-DSH-05): Abaikan kalkulasi & jangan ubah warna status jika sinyal < 2
    if (data.signalQuality < 2) {
      console.log(
        `[Telemetry] Data ${data.deviceId} kurang andal (Signal: ${data.signalQuality}).`,
      );
      await this.saveVitals(data, false);
      return;
    }

    // 3. Proses Vital & Cek Threshold
    await this.saveVitals(data, true);
    await this.checkThresholds(data);
  },

  async saveVitals(data: TelemetryPayload, reliable: boolean) {
    const device = await prisma.device.findUnique({
      where: { deviceId: data.deviceId },
      include: {
        elder: {
          select: { id: true, currentStatusColor: true },
        },
      },
    });

    const elderId = data.elderId ?? device?.elderId;
    if (!elderId) {
      console.warn(
        `[Telemetry] Perangkat ${data.deviceId} belum terpasang pada profil lansia.`,
      );
      return;
    }

    const now = new Date();
    const preservedStatusColor = device?.elder?.currentStatusColor ?? 'HIJAU';

    await prisma.device.updateMany({
      where: { deviceId: data.deviceId },
      data: {
        isOnline: true,
        status: DeviceStatus.ONLINE,
        lastSeenAt: now,
        battery: Math.round(data.battery),
        charging: Boolean(data.charging),
        worn: Boolean(data.worn),
      },
    });

    await prisma.vitalLog.create({
      data: {
        elderId,
        deviceId: data.deviceId,
        seq: data.seq ?? null,
        bpm: Math.round(data.bpm),
        spo2: Math.round(data.spo2),
        temp: Number(data.temp),
        signalQuality: Math.round(data.signalQuality),
        battery: Math.round(data.battery),
        charging: Boolean(data.charging),
        worn: Boolean(data.worn),
        // FR-DSH-05: Jika sinyal < 2 (reliable == false), jangan ubah status warna
        statusColor: reliable ? preservedStatusColor : preservedStatusColor,
        recordedAt: now,
      },
    });
  },

  async checkThresholds(_data: TelemetryPayload) {
    // Cek apakah BPM/SpO2/Temp melanggar threshold personal lansia
    // Jika melanggar, panggil AlertManager.createAlert(...)
  },
};
