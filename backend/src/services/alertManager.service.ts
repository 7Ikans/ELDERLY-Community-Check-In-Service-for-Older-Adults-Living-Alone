import { AlertState, AlertType, Prisma } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { broadcastEvent } from '../lib/ws';

export interface CreateAlertOptions {
  title?: string;
  description?: string;
  vitalSnapshot?: Prisma.InputJsonValue;
  deduplicateActive?: boolean;
}

export const AlertManager = {
  async createAlert(
    elderId: string,
    type: AlertType,
    optionsOrTitle?: string | CreateAlertOptions,
  ) {
    const options: CreateAlertOptions =
      typeof optionsOrTitle === 'string'
        ? { title: optionsOrTitle }
        : (optionsOrTitle ?? {});

    const deduplicateActive = options.deduplicateActive ?? true;
    if (deduplicateActive) {
      const existingActive = await prisma.alert.findFirst({
        where: {
          elderId,
          type,
          state: { not: AlertState.RESOLVED },
        },
        include: {
          elder: {
            select: {
              id: true,
              rtId: true,
              name: true,
              address: true,
              houseNumber: true,
              microCluster: true,
            },
          },
        },
        orderBy: { createdAt: 'desc' },
      });

      if (existingActive) {
        if (options.vitalSnapshot) {
          await prisma.alert.update({
            where: { id: existingActive.id },
            data: { vitalSnapshot: options.vitalSnapshot },
          });
        }
        return existingActive;
      }
    }

    const defaultTitle =
      type === AlertType.SMART_FALL_ALERT
        ? 'Kemungkinan jatuh terdeteksi pada gelang'
        : type === AlertType.MEDICAL_EARLY_WARNING
          ? 'Indikasi anomali tanda vital (non-diagnostik)'
          : type === AlertType.BAND_REMOVED
            ? 'Gelang pemantauan terlepas (> batas waktu)'
            : type === AlertType.BAND_OFFLINE
              ? 'Gelang pemantauan tidak aktif (> 10 menit)'
              : 'Peringatan pemantauan komunitas';

    const defaultDescription =
      'Peringatan dini non-diagnostik: disarankan pengecekan fisik oleh relawan piket atau keluarga.';

    const alert = await prisma.alert.create({
      data: {
        elderId,
        type,
        state: AlertState.SEARCHING,
        title: options.title ?? defaultTitle,
        description: options.description ?? defaultDescription,
        vitalSnapshot: options.vitalSnapshot,
        escalationLevel: 1, // Relawan Utama
      },
      include: {
        elder: {
          select: {
            id: true,
            rtId: true,
            name: true,
            address: true,
            houseNumber: true,
            microCluster: true,
          },
        },
      },
    });

    broadcastEvent(
      {
        type: 'alert.created',
        alertId: alert.id,
        elderId: alert.elder.id,
        elderName: alert.elder.name,
        address: alert.elder.address,
        alertCategory: alert.type,
        alertType: alert.title,
        state: alert.state,
        vitalSnapshot: alert.vitalSnapshot,
        createdAt: alert.createdAt.toISOString(),
      },
      [`rt:${alert.elder.rtId}`, `elder:${alert.elder.id}`],
    );

    // Mulai timer eskalasi 3 menit
    setTimeout(() => {
      void this.escalate(alert.id);
    }, 180000);

    return alert;
  },

  async escalate(alertId: string) {
    const alert = await prisma.alert.findUnique({
      where: { id: alertId },
      include: {
        elder: { select: { id: true, rtId: true, name: true } },
      },
    });
    if (
      !alert ||
      alert.state === AlertState.RESOLVED ||
      alert.state === AlertState.CLAIMED
    ) {
      return;
    }

    const updated = await prisma.alert.update({
      where: { id: alertId },
      data: { escalationLevel: alert.escalationLevel + 1 },
    });

    broadcastEvent(
      {
        type: 'alert.escalated',
        alertId: updated.id,
        elderId: alert.elder.id,
        escalationLevel: updated.escalationLevel,
      },
      [`rt:${alert.elder.rtId}`, `elder:${alert.elder.id}`],
    );

    console.log(
      `[AlertEngine] Eskalasi alert ${alertId} ke level ${updated.escalationLevel}.`,
    );
  },
};
