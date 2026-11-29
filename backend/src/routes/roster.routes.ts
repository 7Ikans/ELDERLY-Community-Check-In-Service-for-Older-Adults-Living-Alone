import { Role } from '@prisma/client';
import { Router } from 'express';
import { prisma } from '../lib/prisma';
import { demoAuth, requireRoles } from '../middleware/demoAuth';

export const rosterRoutes = Router();

const VOLUNTEER_SELECT = {
  id: true,
  name: true,
  phone: true,
  microCluster: true,
  isAvailable: true,
  isUnavailable: true,
} as const;

const ADMIN_ELDER_SELECT = {
  id: true,
  name: true,
  age: true,
  address: true,
  houseNumber: true,
  microCluster: true,
  microClusterId: true,
  currentStatusColor: true,
  monitoringMode: true,
  isPausedAway: true,
  notes: true,
} as const;

// Data Minimization: VOLUNTEER tidak menerima medicalHistory maupun photoUrl
const VOLUNTEER_ELDER_SELECT = {
  id: true,
  name: true,
  age: true,
  address: true,
  houseNumber: true,
  microCluster: true,
  currentStatusColor: true,
  monitoringMode: true,
  isPausedAway: true,
  notes: true,
} as const;

function buildRosterInclude(isVolunteer: boolean) {
  return {
    microCluster: {
      select: {
        id: true,
        name: true,
        areaNote: true,
        elders: {
          orderBy: { houseNumber: 'asc' as const },
          select: isVolunteer ? VOLUNTEER_ELDER_SELECT : ADMIN_ELDER_SELECT,
        },
      },
    },
    primaryVolunteer: { select: VOLUNTEER_SELECT },
    backupVolunteer: { select: VOLUNTEER_SELECT },
    activeVolunteer: { select: VOLUNTEER_SELECT },
  };
}

// GET /api/v1/roster
rosterRoutes.get(
  '/',
  demoAuth,
  requireRoles(Role.ADMIN_RT, Role.VOLUNTEER),
  async (req, res) => {
    try {
      const user = req.user!;
      const isVolunteer = user.role === Role.VOLUNTEER;

      if (isVolunteer) {
        const [currentUser, rosters] = await Promise.all([
          prisma.user.findUnique({
            where: { id: user.id },
            select: VOLUNTEER_SELECT,
          }),
          prisma.dutyRoster.findMany({
            where: {
              rtId: user.rtId,
              OR: [
                { primaryVolunteerId: user.id },
                { activeVolunteerId: user.id },
                { backupVolunteerId: user.id },
              ],
            },
            orderBy: [
              { microCluster: { name: 'asc' } },
              { visitWindowStart: 'asc' },
            ],
            include: buildRosterInclude(true),
          }),
        ]);

        res.json({
          role: user.role,
          dataMinimizationActive: true,
          currentUser,
          rosters,
        });
        return;
      }

      const [rosters, volunteers, elders] = await Promise.all([
        prisma.dutyRoster.findMany({
          where: { rtId: user.rtId },
          orderBy: [
            { microCluster: { name: 'asc' } },
            { visitWindowStart: 'asc' },
          ],
          include: buildRosterInclude(false),
        }),
        prisma.user.findMany({
          where: { rtId: user.rtId, role: Role.VOLUNTEER },
          orderBy: { name: 'asc' },
          select: VOLUNTEER_SELECT,
        }),
        prisma.elder.findMany({
          where: { rtId: user.rtId },
          orderBy: { name: 'asc' },
          select: ADMIN_ELDER_SELECT,
        }),
      ]);

      res.json({
        role: user.role,
        dataMinimizationActive: false,
        rosters,
        volunteers,
        elders,
      });
    } catch (error) {
      console.error('Error fetching roster:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal memuat jadwal piket dan mikro-klaster.',
      });
    }
  },
);

// PUT /api/v1/roster (Khusus ADMIN_RT)
rosterRoutes.put(
  '/',
  demoAuth,
  requireRoles(Role.ADMIN_RT),
  async (req, res) => {
    try {
      const user = req.user!;
      const body = req.body as {
        rosterId?: string;
        microClusterId?: string;
        microClusterName?: string;
        areaNote?: string;
        elderIds?: unknown;
        scheduleLabel?: string;
        visitWindowStart?: string;
        visitWindowEnd?: string;
        visitDays?: string;
        primaryVolunteerId?: string;
        backupVolunteerId?: string;
      };

      const microClusterName = body.microClusterName?.trim();
      const scheduleLabel = body.scheduleLabel?.trim();
      const visitWindowStart = body.visitWindowStart?.trim();
      const visitWindowEnd = body.visitWindowEnd?.trim();
      const visitDays = body.visitDays?.trim() || 'Setiap Hari';
      const primaryVolunteerId = body.primaryVolunteerId?.trim();
      const backupVolunteerId = body.backupVolunteerId?.trim();
      const areaNote = body.areaNote?.trim() || null;

      if (
        !microClusterName ||
        !scheduleLabel ||
        !visitWindowStart ||
        !visitWindowEnd ||
        !primaryVolunteerId ||
        !backupVolunteerId
      ) {
        res.status(400).json({
          error: 'VALIDATION_ERROR',
          message:
            'Nama mikro-klaster, label jadwal, jam kunjungan, Relawan Utama, dan Relawan Cadangan wajib diisi.',
        });
        return;
      }

      if (primaryVolunteerId === backupVolunteerId) {
        res.status(400).json({
          error: 'VALIDATION_ERROR',
          message: 'Relawan Utama dan Relawan Cadangan harus orang yang berbeda.',
        });
        return;
      }

      const [primaryVolunteer, backupVolunteer] = await Promise.all([
        prisma.user.findFirst({
          where: {
            id: primaryVolunteerId,
            rtId: user.rtId,
            role: Role.VOLUNTEER,
          },
          select: VOLUNTEER_SELECT,
        }),
        prisma.user.findFirst({
          where: {
            id: backupVolunteerId,
            rtId: user.rtId,
            role: Role.VOLUNTEER,
          },
          select: VOLUNTEER_SELECT,
        }),
      ]);

      if (!primaryVolunteer || !backupVolunteer) {
        res.status(400).json({
          error: 'VALIDATION_ERROR',
          message: 'Relawan Utama atau Relawan Cadangan tidak ditemukan di RT ini.',
        });
        return;
      }

      let uniqueElderIds: string[] | undefined;
      if (body.elderIds !== undefined) {
        if (!Array.isArray(body.elderIds)) {
          res.status(400).json({
            error: 'VALIDATION_ERROR',
            message: 'Daftar elderIds harus berupa array.',
          });
          return;
        }
        uniqueElderIds = Array.from(
          new Set(
            body.elderIds
              .filter((id): id is string => typeof id === 'string')
              .map((id) => id.trim())
              .filter(Boolean),
          ),
        );

        if (uniqueElderIds.length > 3) {
          res.status(400).json({
            error: 'CLUSTER_LIMIT_EXCEEDED',
            message:
              'Maksimal 3 rumah lansia per mikro-klaster/relawan sesuai pedoman beban piket (2–3 rumah).',
          });
          return;
        }

        if (uniqueElderIds.length > 0) {
          const validElders = await prisma.elder.findMany({
            where: { id: { in: uniqueElderIds }, rtId: user.rtId },
            select: { id: true },
          });
          if (validElders.length !== uniqueElderIds.length) {
            res.status(400).json({
              error: 'VALIDATION_ERROR',
              message: 'Sebagian ID lansia tidak valid atau bukan bagian dari RT ini.',
            });
            return;
          }
        }
      }

      if (body.rosterId) {
        const existingRoster = await prisma.dutyRoster.findFirst({
          where: { id: body.rosterId, rtId: user.rtId },
          select: { id: true, microClusterId: true },
        });
        if (!existingRoster) {
          res.status(404).json({
            error: 'NOT_FOUND',
            message: 'Jadwal piket tidak ditemukan.',
          });
          return;
        }
      }

      const isPrimaryAvailable = primaryVolunteer.isAvailable;
      const activeVolunteerId = isPrimaryAvailable
        ? primaryVolunteerId
        : backupVolunteerId;
      const isRedirected = !isPrimaryAvailable;
      const redirectedAt = isRedirected ? new Date() : null;
      const redirectReason = isRedirected
        ? 'Relawan Utama sedang berstatus Tidak Tersedia (Unavailable)'
        : null;

      const savedRoster = await prisma.$transaction(async (tx) => {
        let clusterId = body.microClusterId?.trim();

        if (!clusterId && body.rosterId) {
          const currentRoster = await tx.dutyRoster.findUnique({
            where: { id: body.rosterId },
            select: { microClusterId: true },
          });
          clusterId = currentRoster?.microClusterId;
        }

        const cluster = clusterId
          ? await tx.microCluster.update({
              where: { id: clusterId },
              data: { name: microClusterName, areaNote },
            })
          : await tx.microCluster.create({
              data: {
                rtId: user.rtId,
                name: microClusterName,
                areaNote,
              },
            });

        if (uniqueElderIds !== undefined) {
          await tx.elder.updateMany({
            where: {
              rtId: user.rtId,
              microClusterId: cluster.id,
              id: { notIn: uniqueElderIds },
            },
            data: {
              microClusterId: null,
            },
          });

          if (uniqueElderIds.length > 0) {
            await tx.elder.updateMany({
              where: {
                rtId: user.rtId,
                id: { in: uniqueElderIds },
              },
              data: {
                microClusterId: cluster.id,
                microCluster: cluster.name,
                primaryVolunteerId,
                backupVolunteerId,
              },
            });
          }
        }

        if (body.rosterId) {
          return tx.dutyRoster.update({
            where: { id: body.rosterId },
            data: {
              microClusterId: cluster.id,
              scheduleLabel,
              visitWindowStart,
              visitWindowEnd,
              visitDays,
              primaryVolunteerId,
              backupVolunteerId,
              activeVolunteerId,
              isRedirected,
              redirectedAt,
              redirectReason,
            },
            include: buildRosterInclude(false),
          });
        }

        return tx.dutyRoster.create({
          data: {
            rtId: user.rtId,
            microClusterId: cluster.id,
            scheduleLabel,
            visitWindowStart,
            visitWindowEnd,
            visitDays,
            primaryVolunteerId,
            backupVolunteerId,
            activeVolunteerId,
            isRedirected,
            redirectedAt,
            redirectReason,
          },
          include: buildRosterInclude(false),
        });
      });

      res.status(body.rosterId ? 200 : 201).json({
        message: 'Pembagian mikro-klaster dan jadwal piket berhasil disimpan.',
        roster: savedRoster,
      });
    } catch (error) {
      console.error('Error saving roster:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal menyimpan pengaturan mikro-klaster dan jadwal piket.',
      });
    }
  },
);

// PATCH /api/v1/roster/availability (Khusus VOLUNTEER)
rosterRoutes.patch(
  '/availability',
  demoAuth,
  requireRoles(Role.VOLUNTEER),
  async (req, res) => {
    try {
      const user = req.user!;
      const body = req.body as { isAvailable?: unknown; reason?: unknown };

      if (typeof body.isAvailable !== 'boolean') {
        res.status(400).json({
          error: 'VALIDATION_ERROR',
          message: 'Field isAvailable (boolean) wajib disertakan.',
        });
        return;
      }

      const isAvailable = body.isAvailable;
      const customReason =
        typeof body.reason === 'string' && body.reason.trim().length > 0
          ? body.reason.trim()
          : 'Relawan Utama menandai Tidak Tersedia (Unavailable) — dialihkan otomatis ke Relawan Cadangan';

      const result = await prisma.$transaction(async (tx) => {
        const updatedUser = await tx.user.update({
          where: { id: user.id },
          data: {
            isAvailable,
            isUnavailable: !isAvailable,
          },
          select: VOLUNTEER_SELECT,
        });

        const primaryRosters = await tx.dutyRoster.findMany({
          where: {
            rtId: user.rtId,
            primaryVolunteerId: user.id,
          },
          select: {
            id: true,
            primaryVolunteerId: true,
            backupVolunteerId: true,
            isRedirected: true,
          },
        });

        let redirectedCount = 0;

        if (!isAvailable) {
          for (const roster of primaryRosters) {
            await tx.dutyRoster.update({
              where: { id: roster.id },
              data: {
                activeVolunteerId: roster.backupVolunteerId,
                isRedirected: true,
                redirectedAt: new Date(),
                redirectReason: customReason,
              },
            });
            redirectedCount += 1;
          }
        } else {
          for (const roster of primaryRosters) {
            if (roster.isRedirected) {
              await tx.dutyRoster.update({
                where: { id: roster.id },
                data: {
                  activeVolunteerId: roster.primaryVolunteerId,
                  isRedirected: false,
                  redirectedAt: null,
                  redirectReason: null,
                },
              });
            }
          }
        }

        const affectedRosters = await tx.dutyRoster.findMany({
          where: {
            rtId: user.rtId,
            OR: [
              { primaryVolunteerId: user.id },
              { activeVolunteerId: user.id },
              { backupVolunteerId: user.id },
            ],
          },
          orderBy: [
            { microCluster: { name: 'asc' } },
            { visitWindowStart: 'asc' },
          ],
          include: buildRosterInclude(true),
        });

        return { updatedUser, redirectedCount, affectedRosters };
      });

      const backupNames = Array.from(
        new Set(
          result.affectedRosters
            .filter((r) => r.primaryVolunteer.id === user.id && r.isRedirected)
            .map((r) => r.backupVolunteer.name),
        ),
      );

      const message = !isAvailable
        ? backupNames.length > 0
          ? `Status Anda kini Tidak Tersedia. Jadwal kunjungan dan piket darurat dialihkan otomatis ke ${backupNames.join(', ')}.`
          : 'Status Anda kini Tidak Tersedia.'
        : 'Status Anda kembali Tersedia. Jadwal piket utama telah diaktifkan kembali.';

      res.json({
        message,
        user: result.updatedUser,
        redirectedCount: result.redirectedCount,
        affectedRosters: result.affectedRosters,
      });
    } catch (error) {
      console.error('Error updating volunteer availability:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal memperbarui status ketersediaan relawan.',
      });
    }
  },
);
