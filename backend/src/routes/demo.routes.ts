import { Role } from '@prisma/client';
import { Router } from 'express';
import { prisma } from '../lib/prisma';
import { demoAuth } from '../middleware/demoAuth';

export const demoRoutes = Router();

const ROLE_ORDER: Record<Role, number> = {
  ADMIN_RT: 0,
  VOLUNTEER: 1,
  FAMILY: 2,
};

demoRoutes.get('/users', async (_req, res) => {
  try {
    const users = await prisma.user.findMany({
      select: {
        id: true,
        name: true,
        role: true,
        phone: true,
        rtId: true,
        microCluster: true,
        isUnavailable: true,
      },
    });

    users.sort((a, b) => ROLE_ORDER[a.role] - ROLE_ORDER[b.role]);
    res.json({ users });
  } catch (error) {
    console.error('Error fetching demo users:', error);
    res.status(500).json({
      error: 'INTERNAL_SERVER_ERROR',
      message: 'Gagal memuat daftar pengguna demo.',
    });
  }
});

demoRoutes.get('/me', demoAuth, (req, res) => {
  res.json({ user: req.user });
});
