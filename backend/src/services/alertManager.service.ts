import { prisma } from '../lib/prisma';
import { AlertState, Role } from '@prisma/client';

export const AlertManager = {
  async createAlert(elderId: string, type: string) {
    const alert = await prisma.alert.create({
      data: {
        elderId,
        type,
        state: AlertState.SEARCHING,
        escalationLevel: 1, // Relawan Utama
      },
    });

    // Mulai timer eskalasi 3 menit
    setTimeout(() => this.escalate(alert.id), 180000);
    
    return alert;
  },

  async escalate(alertId: string) {
    const alert = await prisma.alert.findUnique({ where: { id: alertId } });
    if (!alert || alert.state === AlertState.RESOLVED || alert.state === AlertState.CLAIMED) return;

    // Logika pindah ke Relawan Cadangan / RT
    console.log(`[AlertEngine] Eskalasi alert ${alertId} ke tingkat berikutnya.`);
    // Kirim notifikasi via Firebase/Telegram/WhatsApp di sini
  }
};
