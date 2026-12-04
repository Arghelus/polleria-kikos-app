import { NextFunction, Request, Response } from "express";
import jwt from "jsonwebtoken";
import { env } from "../config/env";
import { AppError } from "../core/app-error";
import { AuthUser, Role } from "../types/auth";

export function requireAuth(req: Request, _res: Response, next: NextFunction): void {
  const authorization = req.headers.authorization;

  if (!authorization?.startsWith("Bearer ")) {
    next(new AppError(401, "Debes iniciar sesión"));
    return;
  }

  try {
    const token = authorization.slice(7);
    req.user = jwt.verify(token, env.jwtSecret) as AuthUser;
    next();
  } catch {
    next(new AppError(401, "La sesión no es válida o ha expirado"));
  }
}

export function allowRoles(...roles: Role[]) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    if (!req.user || !roles.includes(req.user.rol)) {
      next(new AppError(403, "No tienes permiso para realizar esta acción"));
      return;
    }
    next();
  };
}
