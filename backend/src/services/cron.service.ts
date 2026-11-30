import cron from 'node-cron';
import { prisma } from '../lib/prisma';
import fs from 'fs';
import path from 'path';

// Jalankan setiap 1 menit untuk cek status offline (FR-ALR-01 & FR-DSH-06)
cron.schedule('* * * * *', async () => {
  const tenMinutesAgo = new Date(Date.now() - 10 * 60 * 1000);

  // Cari perangkat yang online tapi belum mengirim data > 10 menit
  const offlineDevices = await prisma.device.findMany({
    where: {
      isOnline: true,
      lastSeenAt: { lt: tenMinutesAgo },
    },
    include: { elder: true },
  });

  for (const device of offlineDevices) {
    // 1. Update status di DB
    await prisma.device.update({
      where: { id: device.id },
      data: { isOnline: false, status: 'OFFLINE' },
    });

    // 2. Picu Alert BAND_OFFLINE
    await prisma.alert.create({
      data: {
        elderId: device.elderId!,
        type: 'BAND_OFFLINE',
        state: 'SEARCHING',
        title: 'Gelang Lansia Offline',
        description: `Gelang ${device.deviceId} tidak mengirim data > 10 menit.`,
      },
    });
    
    console.log(`[AlertEngine] Perangkat ${device.deviceId} offline, alert dibuat.`);
  }
});
