import { DeviceStatus, MonitoringMode, Prisma, Role } from '@prisma/client';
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
    microClusterId: true,
    // Data Minimization: VOLUNTEER dilarang melihat medicalHistory dan catatan sensitif
    ...(isVolunteer
      ? {}
      : {
          medicalHistory: true,
          notes: true,
          explicitConsent: true,
          consentGivenAt: true,
        }),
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
    ...(isVolunteer
      ? {}
      : {
          device: {
            select: {
              id: true,
              deviceId: true,
              status: true,
              isOnline: true,
              isPaired: true,
              lastSeenAt: true,
              battery: true,
              charging: true,
              worn: true,
              wifiProvisioned: true,
              pairedAt: true,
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
        }),
    // Data Minimization: VOLUNTEER hanya melihat status check-in miliknya sendiri tanpa photoUrl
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
        microClusterRef: {
          select: {
            rosters: {
              select: { activeVolunteerId: true },
            },
          },
        },
      },
    });

    if (!exists) {
      res.status(404).json({
        error: 'NOT_FOUND',
        message: 'Profil lansia tidak ditemukan.',
      });
      return;
    }

    const activeInCluster =
      exists.microClusterRef?.rosters.some(
        (r) => r.activeVolunteerId === user.id,
      ) ?? false;

    const inScope =
      (user.role === Role.ADMIN_RT && exists.rtId === user.rtId) ||
      (user.role === Role.FAMILY && exists.familyUserId === user.id) ||
      (user.role === Role.VOLUNTEER &&
        exists.rtId === user.rtId &&
        (exists.microCluster === user.microCluster ||
          exists.primaryVolunteerId === user.id ||
          activeInCluster));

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

// POST /api/v1/elders (Khusus ADMIN_RT) — FR-DEV-01 & FR-PRV-01
eldersRoutes.post(
  '/',
  demoAuth,
  requireRoles(Role.ADMIN_RT),
  async (req, res) => {
    try {
      const user = req.user!;
      const body = req.body as {
        name?: unknown;
        age?: unknown;
        address?: unknown;
        houseNumber?: unknown;
        medicalHistory?: unknown;
        notes?: unknown;
        microClusterId?: unknown;
        microCluster?: unknown;
        explicitConsent?: unknown;
        monitoringMode?: unknown;
        familyUserId?: unknown;
      };

      // Wajib Explicit Consent === true
      if (body.explicitConsent !== true) {
        res.status(400).json({
          error: 'EXPLICIT_CONSENT_REQUIRED',
          message:
            'Persetujuan eksplisit (Explicit Consent) dari lansia atau wali wajib disetujui sebelum mendaftarkan profil.',
        });
        return;
      }

      const name = typeof body.name === 'string' ? body.name.trim() : '';
      const address =
        typeof body.address === 'string' ? body.address.trim() : '';
      const ageNum = Number(body.age);

      if (!name || !address || !Number.isInteger(ageNum) || ageNum < 1 || ageNum > 130) {
        res.status(400).json({
          error: 'VALIDATION_ERROR',
          message:
            'Nama lengkap, usia yang valid (1–130), dan alamat/nomor rumah wajib diisi.',
        });
        return;
      }

      const houseNumber =
        typeof body.houseNumber === 'string' && body.houseNumber.trim().length > 0
          ? body.houseNumber.trim()
          : '-';
      const medicalHistory =
        typeof body.medicalHistory === 'string' &&
        body.medicalHistory.trim().length > 0
          ? body.medicalHistory.trim()
          : null;
      const notes =
        typeof body.notes === 'string' && body.notes.trim().length > 0
          ? body.notes.trim()
          : null;
      const microClusterId =
        typeof body.microClusterId === 'string' &&
        body.microClusterId.trim().length > 0
          ? body.microClusterId.trim()
          : null;

      let clusterName =
        typeof body.microCluster === 'string' &&
        body.microCluster.trim().length > 0
          ? body.microCluster.trim()
          : 'Belum Ditentukan';
      let primaryVolunteerId: string | null = null;
      let backupVolunteerId: string | null = null;

      if (microClusterId) {
        const cluster = await prisma.microCluster.findFirst({
          where: { id: microClusterId, rtId: user.rtId },
          include: {
            _count: { select: { elders: true } },
            rosters: {
              take: 1,
              select: {
                primaryVolunteerId: true,
                backupVolunteerId: true,
              },
            },
          },
        });

        if (!cluster) {
          res.status(400).json({
            error: 'INVALID_MICRO_CLUSTER',
            message: 'Mikro-klaster yang dipilih tidak ditemukan di RT ini.',
          });
          return;
        }

        if (cluster._count.elders >= 3) {
          res.status(400).json({
            error: 'CLUSTER_LIMIT_EXCEEDED',
            message:
              'Mikro-klaster ini sudah penuh (maksimal 3 rumah lansia). Silakan pilih klaster lain.',
          });
          return;
        }

        clusterName = cluster.name;
        primaryVolunteerId = cluster.rosters[0]?.primaryVolunteerId ?? null;
        backupVolunteerId = cluster.rosters[0]?.backupVolunteerId ?? null;
      }

      const requestedMode =
        body.monitoringMode === MonitoringMode.CONTINGENCY_VISIT_ONLY
          ? MonitoringMode.CONTINGENCY_VISIT_ONLY
          : MonitoringMode.SMARTBAND;

      const familyUserId =
        typeof body.familyUserId === 'string' &&
        body.familyUserId.trim().length > 0
          ? body.familyUserId.trim()
          : null;

      const createdElder = await prisma.$transaction(async (tx) => {
        const elder = await tx.elder.create({
          data: {
            rtId: user.rtId,
            name,
            age: ageNum,
            address,
            houseNumber,
            microCluster: clusterName,
            microClusterId,
            medicalHistory,
            notes,
            explicitConsent: true,
            consentGivenAt: new Date(),
            monitoringMode: requestedMode,
            familyUserId,
            primaryVolunteerId,
            backupVolunteerId,
          },
        });

        await tx.threshold.create({
          data: {
            elderId: elder.id,
            spo2Min: 95,
            bpmMin: 60,
            bpmMax: 100,
            skinTempMin: 32.0,
            skinTempMax: 35.0,
            usingGeneralBaseline: true,
          },
        });

        return tx.elder.findUnique({
          where: { id: elder.id },
          select: buildElderSelect(user),
        });
      });

      res.status(201).json({
        message: `Profil ${name} berhasil didaftarkan.`,
        elder: createdElder,
      });
    } catch (error) {
      console.error('Error creating elder:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal mendaftarkan profil lansia.',
      });
    }
  },
);

// PATCH /api/v1/elders/:id (Khusus ADMIN_RT) — FR-DEV-01
eldersRoutes.patch(
  '/:id',
  demoAuth,
  requireRoles(Role.ADMIN_RT),
  async (req, res) => {
    try {
      const user = req.user!;
      const id = String(req.params.id);
      const body = req.body as {
        name?: unknown;
        age?: unknown;
        address?: unknown;
        houseNumber?: unknown;
        medicalHistory?: unknown;
        notes?: unknown;
        microClusterId?: unknown;
        microCluster?: unknown;
        monitoringMode?: unknown;
        isPausedAway?: unknown;
        pausedAwayReason?: unknown;
      };

      const existing = await prisma.elder.findFirst({
        where: { id, rtId: user.rtId },
        select: { id: true, microClusterId: true },
      });

      if (!existing) {
        res.status(404).json({
          error: 'NOT_FOUND',
          message: 'Profil lansia tidak ditemukan.',
        });
        return;
      }

      const data: Prisma.ElderUpdateInput = {};

      if (body.name !== undefined) {
        const name = typeof body.name === 'string' ? body.name.trim() : '';
        if (!name) {
          res.status(400).json({
            error: 'VALIDATION_ERROR',
            message: 'Nama lansia tidak boleh kosong.',
          });
          return;
        }
        data.name = name;
      }

      if (body.age !== undefined) {
        const ageNum = Number(body.age);
        if (!Number.isInteger(ageNum) || ageNum < 1 || ageNum > 130) {
          res.status(400).json({
            error: 'VALIDATION_ERROR',
            message: 'Usia lansia harus di antara 1 sampai 130 tahun.',
          });
          return;
        }
        data.age = ageNum;
      }

      if (body.address !== undefined) {
        const address =
          typeof body.address === 'string' ? body.address.trim() : '';
        if (!address) {
          res.status(400).json({
            error: 'VALIDATION_ERROR',
            message: 'Alamat tidak boleh kosong.',
          });
          return;
        }
        data.address = address;
      }

      if (body.houseNumber !== undefined) {
        data.houseNumber =
          typeof body.houseNumber === 'string' && body.houseNumber.trim()
            ? body.houseNumber.trim()
            : '-';
      }

      if (body.medicalHistory !== undefined) {
        data.medicalHistory =
          typeof body.medicalHistory === 'string' && body.medicalHistory.trim()
            ? body.medicalHistory.trim()
            : null;
      }

      if (body.notes !== undefined) {
        data.notes =
          typeof body.notes === 'string' && body.notes.trim()
            ? body.notes.trim()
            : null;
      }

      if (
        body.monitoringMode === MonitoringMode.SMARTBAND ||
        body.monitoringMode === MonitoringMode.CONTINGENCY_VISIT_ONLY
      ) {
        data.monitoringMode = body.monitoringMode;
      }

      if (typeof body.isPausedAway === 'boolean') {
        data.isPausedAway = body.isPausedAway;
      }

      if (body.pausedAwayReason !== undefined) {
        data.pausedAwayReason =
          typeof body.pausedAwayReason === 'string' &&
          body.pausedAwayReason.trim()
            ? body.pausedAwayReason.trim()
            : null;
      }

      if (body.microClusterId !== undefined) {
        const clusterId =
          typeof body.microClusterId === 'string' && body.microClusterId.trim()
            ? body.microClusterId.trim()
            : null;

        if (clusterId === null) {
          data.microClusterRef = { disconnect: true };
          if (typeof body.microCluster === 'string' && body.microCluster.trim()) {
            data.microCluster = body.microCluster.trim();
          } else {
            data.microCluster = 'Belum Ditentukan';
          }
        } else {
          const cluster = await prisma.microCluster.findFirst({
            where: { id: clusterId, rtId: user.rtId },
            include: {
              elders: { select: { id: true } },
              rosters: {
                take: 1,
                select: {
                  primaryVolunteerId: true,
                  backupVolunteerId: true,
                },
              },
            },
          });

          if (!cluster) {
            res.status(400).json({
              error: 'INVALID_MICRO_CLUSTER',
              message: 'Mikro-klaster yang dipilih tidak ditemukan.',
            });
            return;
          }

          const otherCount = cluster.elders.filter((e) => e.id !== id).length;
          if (otherCount >= 3) {
            res.status(400).json({
              error: 'CLUSTER_LIMIT_EXCEEDED',
              message:
                'Mikro-klaster ini sudah penuh (maksimal 3 rumah lansia).',
            });
            return;
          }

          data.microClusterRef = { connect: { id: cluster.id } };
          data.microCluster = cluster.name;
          if (cluster.rosters[0]?.primaryVolunteerId) {
            data.primaryVolunteer = {
              connect: { id: cluster.rosters[0].primaryVolunteerId },
            };
          }
          if (cluster.rosters[0]?.backupVolunteerId) {
            data.backupVolunteer = {
              connect: { id: cluster.rosters[0].backupVolunteerId },
            };
          }
        }
      } else if (
        typeof body.microCluster === 'string' &&
        body.microCluster.trim()
      ) {
        data.microCluster = body.microCluster.trim();
      }

      const updated = await prisma.elder.update({
        where: { id },
        data,
        select: buildElderSelect(user),
      });

      res.json({
        message: 'Profil lansia berhasil diperbarui.',
        elder: updated,
      });
    } catch (error) {
      console.error('Error updating elder:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal memperbarui profil lansia.',
      });
    }
  },
);

// DELETE /api/v1/elders/:id/data — FR-PRV: Hapus seluruh data lansia
eldersRoutes.delete(
  '/:id/data',
  demoAuth,
  requireRoles(Role.ADMIN_RT, Role.FAMILY),
  async (req, res) => {
    try {
      const id = String(req.params.id);
      
      // Transaksi hapus data (Data Minimization & Rights)
      await prisma.$transaction([
        prisma.threshold.deleteMany({ where: { elderId: id } }),
        prisma.checkIn.deleteMany({ where: { elderId: id } }),
        prisma.vitalLog.deleteMany({ where: { elderId: id } }),
        prisma.alert.deleteMany({ where: { elderId: id } }),
        prisma.elder.delete({ where: { id } })
      ]);

      res.json({ message: 'Seluruh data lansia telah dihapus permanen.' });
    } catch (error) {
      res.status(500).json({ error: 'Gagal menghapus data lansia.' });
    }
  }
);
eldersRoutes.post(
  '/:id/device',
  demoAuth,
  requireRoles(Role.ADMIN_RT),
  async (req, res) => {
    try {
      const user = req.user!;
      const elderId = String(req.params.id);
      const body = req.body as { deviceId?: unknown; wifiProvisioned?: unknown };

      const deviceId =
        typeof body.deviceId === 'string'
          ? body.deviceId.trim().toUpperCase()
          : '';

      if (!deviceId) {
        res.status(400).json({
          error: 'VALIDATION_ERROR',
          message: 'Kode Device ID gelang wajib diisi (contoh: BAND-001).',
        });
        return;
      }

      const elder = await prisma.elder.findFirst({
        where: { id: elderId, rtId: user.rtId },
        include: { device: true },
      });

      if (!elder) {
        res.status(404).json({
          error: 'NOT_FOUND',
          message: 'Profil lansia tidak ditemukan.',
        });
        return;
      }

      const existingDevice = await prisma.device.findUnique({
        where: { deviceId },
        include: {
          elder: { select: { id: true, name: true } },
        },
      });

      // Aturan keras: 1 gelang = 1 lansia aktif -> tolak dengan HTTP 409
      if (existingDevice?.elderId && existingDevice.elderId !== elder.id) {
        res.status(409).json({
          error: 'DEVICE_ALREADY_PAIRED',
          message: `Gelang ${deviceId} sudah terpasang pada profil ${existingDevice.elder?.name ?? 'lansia lain'}. Lepas pairing (unpair) terlebih dahulu agar bisa dipakai ulang.`,
        });
        return;
      }

      if (elder.device && elder.device.deviceId !== deviceId) {
        res.status(409).json({
          error: 'ELDER_ALREADY_HAS_DEVICE',
          message: `${elder.name} sudah terhubung dengan gelang ${elder.device.deviceId}. Lepas pairing (unpair) terlebih dahulu untuk mengganti gelang.`,
        });
        return;
      }

      const now = new Date();
      const wifiProvisioned = Boolean(body.wifiProvisioned);

      const pairedDevice = await prisma.$transaction(async (tx) => {
        const device = await tx.device.upsert({
          where: { deviceId },
          update: {
            elderId: elder.id,
            isPaired: true,
            status: DeviceStatus.ONLINE,
            isOnline: true,
            wifiProvisioned: wifiProvisioned || undefined,
            pairedAt: existingDevice?.pairedAt ?? now,
            lastSeenAt: now,
          },
          create: {
            deviceId,
            elderId: elder.id,
            isPaired: true,
            status: DeviceStatus.ONLINE,
            isOnline: true,
            battery: 100,
            charging: false,
            worn: true,
            wifiProvisioned,
            pairedAt: now,
            lastSeenAt: now,
          },
        });

        await tx.elder.update({
          where: { id: elder.id },
          data: { monitoringMode: MonitoringMode.SMARTBAND },
        });

        return device;
      });

      res.json({
        message: `Gelang ${deviceId} berhasil dipasangkan ke ${elder.name}.`,
        device: pairedDevice,
      });
    } catch (error) {
      console.error('Error pairing device:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal melakukan pairing perangkat gelang.',
      });
    }
  },
);

// DELETE /api/v1/elders/:id/device (Khusus ADMIN_RT) — FR-DEV-04 (Unpair tanpa hapus jadwal kunjungan)
eldersRoutes.delete(
  '/:id/device',
  demoAuth,
  requireRoles(Role.ADMIN_RT),
  async (req, res) => {
    try {
      const user = req.user!;
      const elderId = String(req.params.id);

      const elder = await prisma.elder.findFirst({
        where: { id: elderId, rtId: user.rtId },
        include: { device: true },
      });

      if (!elder) {
        res.status(404).json({
          error: 'NOT_FOUND',
          message: 'Profil lansia tidak ditemukan.',
        });
        return;
      }

      if (!elder.device) {
        res.status(404).json({
          error: 'DEVICE_NOT_PAIRED',
          message: 'Profil lansia ini belum memiliki gelang yang terpasang.',
        });
        return;
      }

      const unpairedDeviceId = elder.device.deviceId;

      await prisma.$transaction(async (tx) => {
        await tx.device.update({
          where: { id: elder.device!.id },
          data: {
            elderId: null,
            isPaired: false,
            status: DeviceStatus.OFFLINE,
            isOnline: false,
            wifiProvisioned: false,
            pairedAt: null,
          },
        });

        await tx.elder.update({
          where: { id: elder.id },
          data: { monitoringMode: MonitoringMode.CONTINGENCY_VISIT_ONLY },
        });
      });

      res.json({
        message: `Pairing gelang ${unpairedDeviceId} berhasil dilepas dan dapat dipakai ulang. Jadwal kunjungan relawan tetap aktif.`,
        deviceId: unpairedDeviceId,
      });
    } catch (error) {
      console.error('Error unpairing device:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal melepas pairing perangkat gelang.',
      });
    }
  },
);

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
          message:
            'Anda tidak memiliki akses ke riwayat foto kunjungan lansia ini.',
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

// GET /api/v1/elders/:id/vitals — FR-DSH-02 & FR-DSH-04
eldersRoutes.get(
  '/:id/vitals',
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
          message: 'Anda tidak memiliki akses ke riwayat tanda vital lansia ini.',
        });
        return;
      }

      const fromParam =
        typeof req.query.from === 'string' ? new Date(req.query.from) : null;
      const toParam =
        typeof req.query.to === 'string' ? new Date(req.query.to) : null;
      const limitParam = Number(req.query.limit ?? 100);
      const take =
        Number.isFinite(limitParam) && limitParam > 0
          ? Math.min(Math.round(limitParam), 500)
          : 100;

      const recordedAtFilter: Prisma.DateTimeFilter = {};
      if (fromParam && !Number.isNaN(fromParam.getTime())) {
        recordedAtFilter.gte = fromParam;
      }
      if (toParam && !Number.isNaN(toParam.getTime())) {
        recordedAtFilter.lte = toParam;
      }

      const vitalLogs = await prisma.vitalLog.findMany({
        where: {
          elderId: id,
          ...(Object.keys(recordedAtFilter).length > 0
            ? { recordedAt: recordedAtFilter }
            : {}),
        },
        orderBy: { recordedAt: 'desc' },
        take,
      });

      res.json({ vitalLogs });
    } catch (error) {
      console.error('Error fetching vitals:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal mengambil data tanda vital.',
      });
    }
  },
);

// GET /api/v1/elders/:id/events — FR-LOG (Riwayat Kejadian)
eldersRoutes.get('/:id/events', demoAuth, async (req, res) => {
  try {
    const user = req.user!;
    const id = String(req.params.id);

    const elder = await prisma.elder.findUnique({
      where: { id },
      select: {
        id: true,
        rtId: true,
        familyUserId: true,
        microCluster: true,
        primaryVolunteerId: true,
      },
    });

    if (!elder) {
      res.status(404).json({
        error: 'NOT_FOUND',
        message: 'Profil lansia tidak ditemukan.',
      });
      return;
    }

    const allowed =
      (user.role === Role.ADMIN_RT && elder.rtId === user.rtId) ||
      (user.role === Role.FAMILY && elder.familyUserId === user.id) ||
      (user.role === Role.VOLUNTEER &&
        elder.rtId === user.rtId &&
        (elder.microCluster === user.microCluster ||
          elder.primaryVolunteerId === user.id));

    if (!allowed) {
      res.status(403).json({
        error: 'FORBIDDEN',
        message: 'Anda tidak memiliki akses ke riwayat kejadian lansia ini.',
      });
      return;
    }

    const events = await prisma.alert.findMany({
      where: { elderId: id },
      orderBy: { createdAt: 'desc' },
    });
    res.json({ events });
  } catch (error) {
    console.error('Error fetching elder events:', error);
    res.status(500).json({
      error: 'INTERNAL_SERVER_ERROR',
      message: 'Gagal mengambil riwayat kejadian.',
    });
  }
});

// GET /api/v1/elders/:id/emergency-contacts
eldersRoutes.get(
  '/:id/emergency-contacts',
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
          message: 'Anda tidak memiliki akses ke kontak darurat lansia ini.',
        });
        return;
      }

      const contacts = await prisma.emergencyContact.findMany({
        where: { elderId: id },
        orderBy: { createdAt: 'asc' },
      });
      res.json({ contacts });
    } catch (error) {
      console.error('Error fetching emergency contacts:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal mengambil kontak darurat.',
      });
    }
  },
);

// GET /api/v1/elders/:id/export?format=pdf|csv
eldersRoutes.get(
  '/:id/export',
  demoAuth,
  requireRoles(Role.ADMIN_RT, Role.FAMILY),
  async (req, res) => {
    try {
      const user = req.user!;
      const id = String(req.params.id);
      const format =
        typeof req.query.format === 'string' ? req.query.format : 'csv';

      const elder = await prisma.elder.findUnique({
        where: { id },
        select: { id: true, rtId: true, familyUserId: true, name: true },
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
          message: 'Anda tidak memiliki akses untuk mengekspor data lansia ini.',
        });
        return;
      }

      res.json({
        message: `Menyiapkan ekspor ${format.toUpperCase()} untuk ${elder.name}`,
        format,
        disclaimer:
          'Sistem pemantauan komunitas dan peringatan dini non-diagnostik.',
      });
    } catch (error) {
      console.error('Error exporting elder report:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal mengekspor laporan.',
      });
    }
  },
);

// GET /api/v1/elders/:id/thresholds
eldersRoutes.get(
  '/:id/thresholds',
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
          message: 'Anda tidak memiliki akses ke pengaturan batas aman lansia ini.',
        });
        return;
      }

      const threshold = await prisma.threshold.findFirst({
        where: { elderId: id },
      });
      if (!threshold) {
        res.status(404).json({
          error: 'NOT_FOUND',
          message: 'Pengaturan batas aman belum tersedia.',
        });
        return;
      }

      res.json({ threshold });
    } catch (error) {
      console.error('Error fetching thresholds:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal mengambil pengaturan batas aman.',
      });
    }
  },
);

// PUT /api/v1/elders/:id/thresholds — FR-THR: Hard Safety Guardrails
eldersRoutes.put(
  '/:id/thresholds',
  demoAuth,
  requireRoles(Role.ADMIN_RT, Role.FAMILY),
  async (req, res) => {
    try {
      const user = req.user!;
      const id = String(req.params.id);
      const { spo2Min, bpmMin, bpmMax, skinTempMin, skinTempMax } = req.body as {
        spo2Min?: unknown;
        bpmMin?: unknown;
        bpmMax?: unknown;
        skinTempMin?: unknown;
        skinTempMax?: unknown;
      };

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
          message: 'Anda tidak memiliki akses untuk mengubah batas aman lansia ini.',
        });
        return;
      }

      const parsedSpo2Min = Number(spo2Min);
      const parsedBpmMin = Number(bpmMin);
      const parsedBpmMax = Number(bpmMax);
      const parsedTempMin = Number(skinTempMin ?? 32.0);
      const parsedTempMax = Number(skinTempMax);

      if (
        !Number.isFinite(parsedSpo2Min) ||
        !Number.isFinite(parsedBpmMin) ||
        !Number.isFinite(parsedBpmMax) ||
        !Number.isFinite(parsedTempMin) ||
        !Number.isFinite(parsedTempMax) ||
        parsedSpo2Min < 88 ||
        parsedBpmMin < 40 ||
        parsedBpmMax > 130 ||
        parsedBpmMin >= parsedBpmMax ||
        parsedTempMin >= parsedTempMax ||
        parsedTempMax > 37.5
      ) {
        res.status(400).json({
          error: 'INVALID_THRESHOLD',
          message:
            'Nilai di luar rentang aman non-diagnostik (SpO2 >= 88%, BPM 40–130, Suhu kulit <= 37.5°C).',
        });
        return;
      }

      const existingThreshold = await prisma.threshold.findUnique({
        where: { elderId: id },
      });

      if (!existingThreshold) {
        res.status(404).json({
          error: 'NOT_FOUND',
          message: 'Pengaturan batas aman tidak ditemukan.',
        });
        return;
      }

      const updated = await prisma.$transaction(async (tx) => {
        const nextThreshold = await tx.threshold.update({
          where: { elderId: id },
          data: {
            spo2Min: Math.round(parsedSpo2Min),
            bpmMin: Math.round(parsedBpmMin),
            bpmMax: Math.round(parsedBpmMax),
            skinTempMin: parsedTempMin,
            skinTempMax: parsedTempMax,
            usingGeneralBaseline: false,
          },
        });

        await tx.thresholdAuditLog.create({
          data: {
            thresholdId: existingThreshold.id,
            userId: user.id,
            oldValue: {
              spo2Min: existingThreshold.spo2Min,
              bpmMin: existingThreshold.bpmMin,
              bpmMax: existingThreshold.bpmMax,
              skinTempMin: existingThreshold.skinTempMin,
              skinTempMax: existingThreshold.skinTempMax,
            },
            newValue: {
              spo2Min: nextThreshold.spo2Min,
              bpmMin: nextThreshold.bpmMin,
              bpmMax: nextThreshold.bpmMax,
              skinTempMin: nextThreshold.skinTempMin,
              skinTempMax: nextThreshold.skinTempMax,
            },
          },
        });

        return nextThreshold;
      });

      res.json({
        message: 'Batas aman pemantauan berhasil diperbarui.',
        threshold: updated,
      });
    } catch (error) {
      console.error('Error updating thresholds:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal memperbarui batas aman pemantauan.',
      });
    }
  },
);
