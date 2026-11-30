import { Prisma, Role } from '@prisma/client';
import { Router } from 'express';
import { prisma } from '../lib/prisma';
import { demoAuth, DemoAuthUser } from '../middleware/demoAuth';

export const alertsRoutes = Router();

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

// POST /api/v1/alerts/:id/claim — FR-ESC-01: Klaim Kasus
alertsRoutes.post('/:id/claim', demoAuth, async (req, res) => {
  const alertId = req.params.id;
  try {
    const alert = await prisma.alert.update({
      where: { id: alertId },
      data: {
        state: 'CLAIMED',
        claimedById: req.user!.id,
        claimedAt: new Date(),
      },
      include: { claimedBy: true }
    });

    // TODO: Emit via WebSocket ke channel keluarga/RT
    res.json({ message: 'Kasus berhasil diklaim.', alert });
  } catch (error) {
    res.status(500).json({ error: 'Gagal mengklaim kasus.' });
  }
});

// POST /api/v1/alerts/:id/resolve — FR-ESC-02: Tutup kasus
alertsRoutes.post('/:id/resolve', demoAuth, async (req, res) => {
  const { outcome, notes } = req.body;
  const alertId = req.params.id;

  try {
    const resolved = await prisma.alert.update({
      where: { id: alertId },
      data: {
        state: 'RESOLVED',
        visitOutcome: outcome, // Pastikan ada field ini di schema
        notes,
        resolvedAt: new Date(),
        resolvedById: req.user!.id,
      },
    });
    res.json({ message: 'Kasus ditutup.', alert: resolved });
  } catch (error) {
    res.status(500).json({ error: 'Gagal menutup kasus.' });
  }
});

