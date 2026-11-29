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

    res.json({ alerts });
  } catch (error) {
    console.error('Error fetching alerts:', error);
    res.status(500).json({
      error: 'INTERNAL_SERVER_ERROR',
      message: 'Gagal mengambil daftar peringatan.',
    });
  }
});
