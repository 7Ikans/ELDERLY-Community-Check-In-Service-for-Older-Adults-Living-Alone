import {
  AlertState,
  AlertType,
  Prisma,
  Role,
  VisitOutcome,
  VitalStatusColor,
} from '@prisma/client';
import { Router } from 'express';
import { prisma } from '../lib/prisma';
import { broadcastEvent } from '../lib/ws';
import { demoAuth, DemoAuthUser, requireRoles } from '../middleware/demoAuth';

export const alertsRoutes = Router();

const VALID_VISIT_OUTCOMES = new Set<string>(Object.values(VisitOutcome));

function buildAlertElderWhere(user: DemoAuthUser): Prisma.ElderWhereInput {
  if (user.role === Role.ADMIN_RT) {
    return { rtId: user.rtId };
  }
  if (user.role === Role.VOLUNTEER) {
    return {
      rtId: user.rtId,
      OR: [
        { microCluster: user.microCluster ?? '__none__' },
        { primaryVolunteerId: user.id },
        { backupVolunteerId: user.id },
      ],
    };
  }
  return { familyUserId: user.id };
}

alertsRoutes.get('/', demoAuth, async (req, res) => {
  try {
    const user = req.user!;
    const alerts = await prisma.alert.findMany({
      where: {
        elder: buildAlertElderWhere(user),
      },
      orderBy: { createdAt: 'desc' },
      include: {
        elder: {
          select: {
            id: true,
            name: true,
            address: true,
            houseNumber: true,
            microCluster: true,
          },
        },
        claimedBy: {
          select: { id: true, name: true, phone: true, role: true },
        },
        resolvedBy: {
          select: { id: true, name: true, role: true },
        },
      },
    });

    res.json({ alerts });
  } catch (error) {
    console.error('Error fetching alerts:', error);
    res.status(500).json({
      error: 'INTERNAL_SERVER_ERROR',
      message: 'Gagal mengambil daftar peringatan.',
    });
  }
});

// POST /api/v1/alerts/simulate — Simulasi alarm non-diagnostik untuk demo Live Dispatch
alertsRoutes.post(
  '/simulate',
  demoAuth,
  requireRoles(Role.ADMIN_RT, Role.VOLUNTEER),
  async (req, res) => {
    try {
      const user = req.user!;
      const body = (req.body ?? {}) as {
        elderId?: unknown;
        type?: unknown;
        title?: unknown;
      };

      const elder =
        typeof body.elderId === 'string' && body.elderId.trim()
          ? await prisma.elder.findFirst({
              where: { id: body.elderId.trim(), rtId: user.rtId },
              select: { id: true, rtId: true, name: true, address: true },
            })
          : await prisma.elder.findFirst({
              where: { rtId: user.rtId },
              orderBy: { createdAt: 'asc' },
              select: { id: true, rtId: true, name: true, address: true },
            });

      if (!elder) {
        res.status(404).json({
          error: 'NOT_FOUND',
          message: 'Tidak ada profil lansia untuk simulasi alarm.',
        });
        return;
      }

      const alertType =
        body.type === AlertType.MEDICAL_EARLY_WARNING
          ? AlertType.MEDICAL_EARLY_WARNING
          : AlertType.SMART_FALL_ALERT;

      const defaultTitle =
        alertType === AlertType.SMART_FALL_ALERT
          ? 'Kemungkinan jatuh terdeteksi oleh gelang pintar'
          : 'Indikasi penurunan SpO2 & kenaikan BPM (non-diagnostik)';

      const title =
        typeof body.title === 'string' && body.title.trim()
          ? body.title.trim()
          : defaultTitle;

      const alert = await prisma.alert.create({
        data: {
          elderId: elder.id,
          type: alertType,
          state: AlertState.SEARCHING,
          title,
          description:
            'Peringatan dini non-diagnostik: disarankan pengecekan fisik segera.',
          vitalSnapshot: { bpm: 112, spo2: 91, temp: 35.1 },
          escalationLevel: 1,
        },
        include: {
          elder: {
            select: {
              id: true,
              name: true,
              address: true,
              houseNumber: true,
              microCluster: true,
            },
          },
          claimedBy: {
            select: { id: true, name: true, phone: true, role: true },
          },
          resolvedBy: {
            select: { id: true, name: true, role: true },
          },
        },
      });

      broadcastEvent(
        {
          type: 'alert.created',
          alertId: alert.id,
          elderId: elder.id,
          elderName: elder.name,
          address: elder.address,
          alertType: alert.title,
          state: alert.state,
          vitalSnapshot: alert.vitalSnapshot,
          createdAt: alert.createdAt.toISOString(),
        },
        [`rt:${elder.rtId}`, `elder:${elder.id}`],
      );

      res.status(201).json({
        message: `Simulasi peringatan dini untuk ${elder.name} berhasil dipicu.`,
        alert,
      });
    } catch (error) {
      console.error('Error simulating alert:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal memicu simulasi peringatan.',
      });
    }
  },
);

// POST /api/v1/alerts/:id/claim — FR-ESC-01: Klaim Kasus / Saya Tangani Sendiri
alertsRoutes.post('/:id/claim', demoAuth, async (req, res) => {
  try {
    const user = req.user!;
    const alertId = String(req.params.id);
    const body = (req.body ?? {}) as { handledByFamily?: unknown };

    const existing = await prisma.alert.findFirst({
      where: {
        id: alertId,
        elder: buildAlertElderWhere(user),
      },
      include: {
        elder: { select: { id: true, rtId: true } },
      },
    });

    if (!existing) {
      res.status(404).json({
        error: 'NOT_FOUND',
        message: 'Peringatan tidak ditemukan atau di luar cakupan akses Anda.',
      });
      return;
    }

    const handledByFamily =
      user.role === Role.FAMILY || body.handledByFamily === true;

    const alert = await prisma.alert.update({
      where: { id: alertId },
      data: {
        state: AlertState.CLAIMED,
        claimedById: user.id,
        claimedAt: new Date(),
        handledByFamily,
      },
      include: {
        elder: {
          select: {
            id: true,
            name: true,
            address: true,
            houseNumber: true,
            microCluster: true,
          },
        },
        claimedBy: {
          select: { id: true, name: true, phone: true, role: true },
        },
        resolvedBy: {
          select: { id: true, name: true, role: true },
        },
      },
    });

    broadcastEvent(
      {
        type: 'alert.claimed',
        alertId: alert.id,
        state: alert.state,
        handledByFamily: alert.handledByFamily,
        claimedBy: alert.claimedBy,
        claimedAt: alert.claimedAt?.toISOString(),
      },
      [`rt:${existing.elder.rtId}`, `elder:${existing.elder.id}`],
    );

    res.json({ message: 'Kasus berhasil diklaim.', alert });
  } catch (error) {
    console.error('Error claiming alert:', error);
    res.status(500).json({
      error: 'INTERNAL_SERVER_ERROR',
      message: 'Gagal mengklaim kasus.',
    });
  }
});

// POST /api/v1/alerts/:id/resolve — FR-ESC-02: Tutup kasus
alertsRoutes.post('/:id/resolve', demoAuth, async (req, res) => {
  try {
    const user = req.user!;
    const alertId = String(req.params.id);
    const { outcome, notes } = (req.body ?? {}) as {
      outcome?: unknown;
      notes?: unknown;
    };

    const outcomeStr =
      typeof outcome === 'string' ? outcome.trim().toUpperCase() : '';
    if (!VALID_VISIT_OUTCOMES.has(outcomeStr)) {
      res.status(400).json({
        error: 'VALIDATION_ERROR',
        message:
          'Hasil kunjungan (outcome) wajib diisi dengan salah satu dari: AMAN, BUTUH_BANTUAN_MEDIS, TIDAK_DI_RUMAH, atau ALARM_PALSU.',
      });
      return;
    }

    const existing = await prisma.alert.findFirst({
      where: {
        id: alertId,
        elder: buildAlertElderWhere(user),
      },
      include: {
        elder: { select: { id: true, rtId: true } },
      },
    });

    if (!existing) {
      res.status(404).json({
        error: 'NOT_FOUND',
        message: 'Peringatan tidak ditemukan atau di luar cakupan akses Anda.',
      });
      return;
    }

    const resolutionNotes =
      typeof notes === 'string' && notes.trim().length > 0
        ? notes.trim()
        : null;

    const resolved = await prisma.alert.update({
      where: { id: alertId },
      data: {
        state: AlertState.RESOLVED,
        visitOutcome: outcomeStr as VisitOutcome,
        resolutionNotes,
        resolvedAt: new Date(),
        resolvedById: user.id,
      },
      include: {
        elder: {
          select: {
            id: true,
            name: true,
            address: true,
            houseNumber: true,
            microCluster: true,
          },
        },
        claimedBy: {
          select: { id: true, name: true, phone: true, role: true },
        },
        resolvedBy: {
          select: { id: true, name: true, role: true },
        },
      },
    });

    const remainingActiveAlerts = await prisma.alert.count({
      where: {
        elderId: existing.elder.id,
        state: { not: AlertState.RESOLVED },
      },
    });

    if (
      remainingActiveAlerts === 0 &&
      (outcomeStr === VisitOutcome.AMAN ||
        outcomeStr === VisitOutcome.ALARM_PALSU)
    ) {
      await prisma.elder.update({
        where: { id: existing.elder.id },
        data: { currentStatusColor: VitalStatusColor.HIJAU },
      });
    }

    broadcastEvent(
      {
        type: 'alert.resolved',
        alertId: resolved.id,
        elderId: existing.elder.id,
        state: resolved.state,
        outcome: resolved.visitOutcome,
        notes: resolved.resolutionNotes,
        resolvedAt: resolved.resolvedAt?.toISOString(),
      },
      [`rt:${existing.elder.rtId}`, `elder:${existing.elder.id}`],
    );

    res.json({ message: 'Kasus berhasil ditutup.', alert: resolved });
  } catch (error) {
    console.error('Error resolving alert:', error);
    res.status(500).json({
      error: 'INTERNAL_SERVER_ERROR',
      message: 'Gagal menutup kasus.',
    });
  }
});
