import { AlertState, AlertType, CheckInStatus, Role } from '@prisma/client';
import { NextFunction, Request, Response, Router } from 'express';
import fs from 'fs';
import multer from 'multer';
import path from 'path';
import { prisma } from '../lib/prisma';
import { broadcastEvent } from '../lib/ws';
import { demoAuth, requireRoles } from '../middleware/demoAuth';

const uploadDir = path.resolve(process.cwd(), 'uploads');
fs.mkdirSync(uploadDir, { recursive: true });

const upload = multer({ dest: uploadDir });
export const checkinRoutes = Router();

const VALID_CHECKIN_STATUSES = new Set<string>(Object.values(CheckInStatus));

function optionalPhotoUpload(req: Request, res: Response, next: NextFunction) {
  const contentType = req.headers['content-type'] ?? '';
  if (contentType.includes('multipart/form-data')) {
    upload.single('photo')(req, res, next);
    return;
  }
  next();
}

checkinRoutes.post(
  '/:id/check-in',
  demoAuth,
  requireRoles(Role.VOLUNTEER),
  optionalPhotoUpload,
  async (req, res) => {
    try {
      const user = req.user!;
      const elderId = String(req.params.id);
      const { status, complaints, conscious, foodMedicine, noPhotoReason } =
        (req.body ?? {}) as {
          status?: unknown;
          complaints?: unknown;
          conscious?: unknown;
          foodMedicine?: unknown;
          noPhotoReason?: unknown;
        };

      const statusStr =
        typeof status === 'string' && status.trim().length > 0
          ? status.trim().toUpperCase()
          : CheckInStatus.AMAN;

      if (!VALID_CHECKIN_STATUSES.has(statusStr)) {
        res.status(400).json({
          error: 'VALIDATION_ERROR',
          message:
            'Status kunjungan harus salah satu dari: AMAN, BUTUH_PERHATIAN, atau DARURAT.',
        });
        return;
      }

      const elder = await prisma.elder.findFirst({
        where: { id: elderId, rtId: user.rtId },
        select: {
          id: true,
          rtId: true,
          name: true,
          address: true,
          photoRetentionDays: true,
        },
      });

      if (!elder) {
        res.status(404).json({
          error: 'NOT_FOUND',
          message: 'Profil lansia tidak ditemukan.',
        });
        return;
      }

      const photoUrl = req.file ? `/uploads/${req.file.filename}` : null;
      const cleanNoPhotoReason =
        !photoUrl && typeof noPhotoReason === 'string' && noPhotoReason.trim()
          ? noPhotoReason.trim()
          : null;

      if (!photoUrl && !cleanNoPhotoReason) {
        res.status(400).json({
          error: 'VALIDATION_ERROR',
          message:
            'Wajib melampirkan foto kamera langsung atau memilih alasan tanpa foto.',
        });
        return;
      }

      const retentionDays = elder.photoRetentionDays || 30;
      const photoExpiresAt = photoUrl
        ? new Date(Date.now() + retentionDays * 24 * 60 * 60 * 1000)
        : null;

      const checkInStatus = statusStr as CheckInStatus;
      const cleanComplaints =
        typeof complaints === 'string' && complaints.trim()
          ? complaints.trim()
          : null;

      const checkIn = await prisma.checkIn.create({
        data: {
          elderId: elder.id,
          volunteerId: user.id,
          status: checkInStatus,
          complaints: cleanComplaints,
          consciousResponsive: conscious === 'true' || conscious === true,
          foodMedicineOk: foodMedicine === 'true' || foodMedicine === true,
          photoUrl,
          noPhotoReason: cleanNoPhotoReason,
          photoExpiresAt,
        },
      });

      broadcastEvent(
        {
          type: 'checkin.created',
          elderId: elder.id,
          status: checkIn.status,
          hasPhoto: Boolean(photoUrl),
          ts: checkIn.serverTimestamp.toISOString(),
        },
        [`rt:${elder.rtId}`, `elder:${elder.id}`],
      );

      if (checkInStatus === CheckInStatus.DARURAT) {
        const alert = await prisma.alert.create({
          data: {
            elderId: elder.id,
            type: AlertType.MEDICAL_EARLY_WARNING,
            state: AlertState.SEARCHING,
            title: `Laporan Kondisi Darurat saat Kunjungan (${elder.name})`,
            description:
              cleanComplaints ??
              'Relawan melaporkan indikasi kondisi darurat saat kunjungan berkala.',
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
            createdAt: alert.createdAt.toISOString(),
          },
          [`rt:${elder.rtId}`, `elder:${elder.id}`],
        );
      }

      res.status(201).json({
        message: 'Check-in kunjungan berhasil dikirim.',
        checkIn,
      });
    } catch (error) {
      console.error('Error submitting check-in:', error);
      res.status(500).json({
        error: 'INTERNAL_SERVER_ERROR',
        message: 'Gagal memproses check-in kunjungan.',
      });
    }
  },
);

// GET /api/v1/checkin/photos/:filename — Foto bukti kunjungan tertutup (ADMIN_RT & FAMILY)
checkinRoutes.get(
  '/photos/:filename',
  demoAuth,
  requireRoles(Role.ADMIN_RT, Role.FAMILY),
  (req, res) => {
    const safeName = path.basename(String(req.params.filename));
    const filePath = path.join(uploadDir, safeName);
    if (!fs.existsSync(filePath)) {
      res.status(404).json({
        error: 'NOT_FOUND',
        message: 'Foto kunjungan tidak ditemukan atau sudah melewati masa retensi.',
      });
      return;
    }
    res.sendFile(filePath);
  },
);
