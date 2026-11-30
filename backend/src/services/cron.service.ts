import { AlertState, AlertType, DeviceStatus } from '@prisma/client';
import cron from 'node-cron';
import { prisma } from '../lib/prisma';

// Jalankan setiap 1 menit untuk cek status offline (FR-ALR-01 & FR-DSH-06)
export function startCronJobs() {
  return cron.schedule('* * * * *', async () => {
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

      if (!device.elderId) continue;

      await prisma.alert.create({
        data: {
          elderId: device.elderId,
          type: AlertType.BAND_OFFLINE,
          state: AlertState.SEARCHING,
          title: 'Gelang Lansia Offline',
          description: `Gelang ${device.deviceId} tidak mengirim data > 10 menit.`,
        },
      });

      console.log(
        `[AlertEngine] Perangkat ${device.deviceId} offline, alert dibuat.`,
      );
    }
  });
}
