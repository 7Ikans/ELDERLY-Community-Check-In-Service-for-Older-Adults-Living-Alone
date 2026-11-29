import { Prisma, Role } from '@prisma/client';
import { Router } from 'express';
import { prisma } from '../lib/prisma';
import { demoAuth, DemoAuthUser, requireRoles } from '../middleware/demoAuth';

export const eldersRoutes = Router();

function buildElderScopeWhere(user: DemoAuthUser): Prisma.ElderWhereInput {
  if (user.role === Role.ADMIN_RT) {
    return { rtId: user.rtId };
  }

  if (user.role === Role.VOLUNTEER) {
    return {
      rtId: user.rtId,
      OR: [
        { microCluster: user.microCluster ?? '__none__' },
        { primaryVolunteerId: user.id },
        {
          microClusterRef: {
            rosters: {
              some: { activeVolunteerId: user.id },
            },
          },
        },
      ],
    };
  }

  return { familyUserId: user.id };
}

function buildElderSelect(user: DemoAuthUser): Prisma.ElderSelect {
  const isVolunteer = user.role === Role.VOLUNTEER;

  return {
    id: true,
    rtId: true,
    name: true,
    age: true,
    address: true,
    houseNumber: true,
    microCluster: true,
    // Data Minimization: VOLUNTEER dilarang melihat medicalHistory
    ...(isVolunteer ? {} : { medicalHistory: true }),
    notes: true,
    explicitConsent: true,
    consentGivenAt: true,
    monitoringMode: true,
    isPausedAway: true,
    pausedAwayReason: true,
    photoRetentionDays: true,
    currentStatusColor: true,
    familyUserId: true,
    primaryVolunteerId: true,
    backupVolunteerId: true,
    createdAt: true,
    updatedAt: true,
    device: {
      select: {
        id: true,
        deviceId: true,
        isOnline: true,
        lastSeenAt: true,
        battery: true,
        charging: true,
        worn: true,
        wifiProvisioned: true,
      },
    },
    threshold: {
      select: {
        id: true,
        spo2Min: true,
        bpmMin: true,
        bpmMax: true,
        skinTempMin: true,
        skinTempMax: true,
        usingGeneralBaseline: true,
      },
    },
    vitalLogs: {
      orderBy: { recordedAt: 'desc' },
      take: 1,
      select: {
        id: true,
        bpm: true,
        spo2: true,
        temp: true,
        signalQuality: true,
        battery: true,
        charging: true,
        worn: true,
        statusColor: true,
        recordedAt: true,
      },
    },
    // Data Minimization: VOLUNTEER hanya melihat riwayat check-in miliknya sendiri
    checkIns: {
      ...(isVolunteer ? { where: { volunteerId: user.id } } : {}),
      orderBy: { createdAt: 'desc' },
      take: 1,
      select: {
        id: true,
        volunteerId: true,
        status: true,
        noPhotoReason: true,
        ...(isVolunteer ? {} : { photoUrl: true }),
        serverTimestamp: true,
      },
    },
    alerts: {
      where: { state: { not: 'RESOLVED' } },
      orderBy: { createdAt: 'desc' },
      take: 3,
      select: {
        id: true,
        type: true,
        state: true,
        title: true,
        escalationLevel: true,
        createdAt: true,
      },
    },
  };
}

eldersRoutes.get('/', demoAuth, async (req, res) => {
  try {
    const user = req.user!;
    const elders = await prisma.elder.findMany({
      where: buildElderScopeWhere(user),
      orderBy: { name: 'asc' },
      select: buildElderSelect(user),
    });

    res.json({
      role: user.role,
      dataMinimizationActive: user.role === Role.VOLUNTEER,
      elders,
    });
  } catch (error) {
    console.error('Error fetching elders:', error);
    res.status(500).json({
      error: 'INTERNAL_SERVER_ERROR',
      message: 'Gagal mengambil daftar data lansia.',
    });
  }
});

eldersRoutes.get('/:id', demoAuth, async (req, res) => {
  try {
    const user = req.user!;
    const id = String(req.params.id);

    const exists = await prisma.elder.findUnique({
      where: { id },
      select: {
        id: true,
        rtId: true,
        microCluster: true,
        familyUserId: true,
        primaryVolunteerId: true,
        backupVolunteerId: true,
      },
    });

    if (!exists) {
      res.status(404).json({
        error: 'NOT_FOUND',
        message: 'Profil lansia tidak ditemukan.',
      });
      return;
    }

    const inScope =
      (user.role === Role.ADMIN_RT && exists.rtId === user.rtId) ||
      (user.role === Role.FAMILY && exists.familyUserId === user.id) ||
      (user.role === Role.VOLUNTEER &&
        exists.rtId === user.rtId &&
        (exists.microCluster === user.microCluster ||
          exists.primaryVolunteerId === user.id ||
          exists.backupVolunteerId === user.id));

    if (!inScope) {
      res.status(403).json({
        error: 'FORBIDDEN',
        message: 'Anda tidak memiliki akses untuk melihat profil lansia ini.',
      });
      return;
    }

    const elder = await prisma.elder.findUnique({
      where: { id },
      select: buildElderSelect(user),
    });

    res.json({
      role: user.role,
      dataMinimizationActive: user.role === Role.VOLUNTEER,
      elder,
    });
  } catch (error) {
    console.error('Error fetching elder detail:', error);
    res.status(500).json({
      error: 'INTERNAL_SERVER_ERROR',
      message: 'Gagal mengambil detail lansia.',
    });
  }
});

eldersRoutes.get(
  '/:id/check-ins',
  demoAuth,
  requireRoles(Role.ADMIN_RT, Role.FAMILY),
  async (req, res) => {
    try {
      const user = req.user!;
      const id = String(req.params.id);

      const elder = await prisma.elder.findUnique({
        where: { id },
        select: { id: true, rtId: true, familyUserId: true },
      });

      if (!elder) {
        res.status(404).json({
          error: 'NOT_FOUND',
          message: 'Profil lansia tidak ditemukan.',
        });
        return;
      }

      if (
        (user.role === Role.ADMIN_RT && elder.rtId !== user.rtId) ||
        (user.role === Role.FAMILY && elder.familyUserId !== user.id)
      ) {
        res.status(403).json({
          error: 'FORBIDDEN',
          message: 'Anda tidak memiliki akses ke riwayat foto kunjungan lansia ini.',
        });
        return;
      }

      const checkIns = await prisma.checkIn.findMany({
        where: { elderId: id },
        orderBy: { createdAt: 'desc' },
        include: {
          volunteer: {
            select: { id: true, name: true, role: true },
          },
        },
      });

      res.json({ checkIns });
    } catch (error) {
      console.error('Error fetching check-ins:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal mengambil riwayat kunjungan.',
      });
    }
  },
);
