import { AlertType, DeviceStatus } from '@prisma/client';
import cron from 'node-cron';
import { prisma } from '../lib/prisma';
import { broadcastEvent } from '../lib/ws';
import { AlertManager } from './alertManager.service';

// Jalankan setiap 1 menit untuk cek status offline (FR-ALR-01 & FR-DSH-06)
export function startCronJobs() {
  return cron.schedule('* * * * *', async () => {
    try {
      const tenMinutesAgo = new Date(Date.now() - 10 * 60 * 1000);

      const offlineDevices = await prisma.device.findMany({
        where: {
          isOnline: true,
          lastSeenAt: { lt: tenMinutesAgo },
        },
        include: { elder: true },
      });

      for (const device of offlineDevices) {
        await prisma.device.update({
          where: { id: device.id },
          data: { isOnline: false, status: DeviceStatus.OFFLINE },
        });

        if (!device.elderId || !device.elder) continue;

        broadcastEvent(
          {
            type: 'device.status',
            deviceId: device.deviceId,
            elderId: device.elderId,
            isOnline: false,
            status: DeviceStatus.OFFLINE,
            ts: new Date().toISOString(),
          },
          [`rt:${device.elder.rtId}`, `elder:${device.elderId}`],
        );

        await AlertManager.createAlert(device.elderId, AlertType.BAND_OFFLINE, {
          title: 'Gelang Lansia Offline',
          description: `Gelang ${device.deviceId} tidak mengirim data > 10 menit.`,
          deduplicateActive: true,
        });

        console.log(
          `[AlertEngine] Perangkat ${device.deviceId} offline, alert dibuat.`,
        );
      }
    } catch (error) {
      console.error('[Cron] Gagal memeriksa perangkat offline:', error);
    }
  });
}
