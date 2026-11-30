import { Router } from 'express';
import multer from 'multer';
import { prisma } from '../lib/prisma';
import { demoAuth, requireRoles } from '../middleware/demoAuth';
import { Role } from '@prisma/client';
import path from 'path';

const upload = multer({ dest: 'uploads/' });
export const checkinRoutes = Router();

checkinRoutes.post('/:id/check-in', demoAuth, requireRoles(Role.VOLUNTEER), upload.single('photo'), async (req, res) => {
  try {
    const { status, complaints, conscious, foodMedicine, noPhotoReason } = req.body;
    const elderId = req.params.id;
    const photoUrl = req.file ? `/uploads/${req.file.filename}` : null;

    const checkIn = await prisma.checkIn.create({
      data: {
        elderId,
        volunteerId: req.user!.id,
        status,
        complaints,
        consciousResponsive: conscious === 'true',
        foodMedicineOk: foodMedicine === 'true',
        photoUrl,
        noPhotoReason,
        photoExpiresAt: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000)
      }
    });

    // Otomatis picu alert jika status DARURAT
    if (status === 'DARURAT') {
      await prisma.alert.create({
        data: {
          elderId,
          type: 'MEDICAL_EARLY_WARNING',
          state: 'SEARCHING',
          title: 'Laporan Darurat Relawan',
          description: complaints || 'Relawan melaporkan kondisi darurat saat kunjungan.'
        }
      });
    }

    res.status(201).json({ message: 'Check-in berhasil.', checkIn });
  } catch (error) {
    res.status(500).json({ error: 'Gagal memproses check-in.' });
  }
});
