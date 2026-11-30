import { prisma } from '../lib/prisma';
import { DeviceStatus } from '@prisma/client';

export const TelemetryProcessor = {
  async process(data: {
    deviceId: string;
    bpm: number;
    spo2: number;
    temp: number;
    signalQuality: number;
    battery: number;
    charging: boolean;
    worn: boolean;
  }) {
    // 1. Charging Gate: Jangan proses notifikasi jika sedang charging
    if (data.charging) {
      console.log(`[Telemetry] Data ${data.deviceId} diabaikan (charging).`);
      return;
    }

    // 2. Signal Quality Gate: Abaikan kalkulasi jika sinyal buruk (< 2)
    if (data.signalQuality < 2) {
      console.log(`[Telemetry] Data ${data.deviceId} kurang andal (Signal: ${data.signalQuality}).`);
      // Simpan log, tapi jangan picu alert
      return await this.saveVitals(data, false);
    }

    // 3. Proses Vital & Cek Threshold (Logika Alert akan dipanggil di sini)
    await this.saveVitals(data, true);
    await this.checkThresholds(data);
  },

  async saveVitals(data: any, reliable: boolean) {
    await prisma.vitalLog.create({
      data: {
        elderId: data.elderId,
        deviceId: data.deviceId,
        bpm: data.bpm,
        spo2: data.spo2,
        temp: data.temp,
        signalQuality: data.signalQuality,
        battery: data.battery,
        charging: data.charging,
        worn: data.worn,
        statusColor: reliable ? 'HIJAU' : 'KUNING' // Simplified logic
      }
    });
  },

  async checkThresholds(data: any) {
    // Cek apakah BPM/SpO2/Temp melanggar threshold personal lansia
    // Jika melanggar, panggil AlertManager.createAlert(...)
  }
};
