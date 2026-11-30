import { AlertState, AlertType } from '@prisma/client';
import { prisma } from '../lib/prisma';

export const AlertManager = {
  async createAlert(elderId: string, type: AlertType, title?: string) {
    const defaultTitle =
      type === AlertType.SMART_FALL_ALERT
        ? 'Kemungkinan jatuh terdeteksi pada gelang'
        : type === AlertType.MEDICAL_EARLY_WARNING
          ? 'Indikasi anomali tanda vital (non-diagnostik)'
          : type === AlertType.BAND_OFFLINE
            ? 'Gelang pemantauan tidak aktif (> 10 menit)'
            : 'Peringatan pemantauan komunitas';

    const alert = await prisma.alert.create({
      data: {
        elderId,
        type,
        state: AlertState.SEARCHING,
        title: title ?? defaultTitle,
        escalationLevel: 1, // Relawan Utama
      },
    });

    // Mulai timer eskalasi 3 menit
    setTimeout(() => {
      void this.escalate(alert.id);
    }, 180000);

    return alert;
  },

  async escalate(alertId: string) {
    const alert = await prisma.alert.findUnique({ where: { id: alertId } });
    if (
      !alert ||
      alert.state === AlertState.RESOLVED ||
      alert.state === AlertState.CLAIMED
    ) {
      return;
    }

    // Logika pindah ke Relawan Cadangan / RT
    console.log(`[AlertEngine] Eskalasi alert ${alertId} ke tingkat berikutnya.`);
  },
};
