import { Role } from '@prisma/client';
import { NextFunction, Request, Response } from 'express';
import { prisma } from '../lib/prisma';

export interface DemoAuthUser {
  id: string;
  name: string;
  role: Role;
  phone: string | null;
  rtId: string;
  microCluster: string | null;
  isAvailable: boolean;
  isUnavailable: boolean;
}

declare global {
  namespace Express {
    interface Request {
      user?: DemoAuthUser;
    }
  }
}

const VALID_ROLES = new Set<string>(Object.values(Role));

export async function demoAuth(
  req: Request,
  res: Response,
  next: NextFunction,
): Promise<void> {
  try {
    const demoUserId = req.header('x-demo-user-id')?.trim();
    const demoRoleRaw = req.header('x-demo-role')?.trim().toUpperCase();

    if (!demoUserId && !demoRoleRaw) {
      res.status(401).json({
        error: 'UNAUTHORIZED',
        message: 'Sertakan header x-demo-user-id atau x-demo-role yang valid untuk mode demo.',
      });
      return;
    }

    let user: DemoAuthUser | null = null;

    if (demoUserId) {
      user = await prisma.user.findUnique({
        where: { id: demoUserId },
        select: {
          id: true,
          name: true,
          role: true,
          phone: true,
          rtId: true,
          microCluster: true,
          isAvailable: true,
          isUnavailable: true,
        },
      });
    } else if (demoRoleRaw && VALID_ROLES.has(demoRoleRaw)) {
      user = await prisma.user.findFirst({
        where: { role: demoRoleRaw as Role },
        orderBy: { createdAt: 'asc' },
        select: {
          id: true,
          name: true,
          role: true,
          phone: true,
          rtId: true,
          microCluster: true,
          isAvailable: true,
          isUnavailable: true,
        },
      });
    }

    if (!user) {
      res.status(401).json({
        error: 'UNAUTHORIZED',
        message: 'Sertakan header x-demo-user-id atau x-demo-role yang valid untuk mode demo.',
      });
      return;
    }

    req.user = user;
    next();
  } catch (error) {
    console.error('Demo auth middleware error:', error);
    res.status(500).json({
      error: 'INTERNAL_SERVER_ERROR',
      message: 'Terjadi kesalahan saat memverifikasi peran demo.',
    });
  }
}

export function requireRoles(...roles: Role[]) {
  return (req: Request, res: Response, next: NextFunction): void => {
    if (!req.user || !roles.includes(req.user.role)) {
      res.status(403).json({
        error: 'FORBIDDEN',
        message: 'Peran Anda tidak memiliki akses ke fitur ini.',
      });
      return;
    }
    next();
  };
}
