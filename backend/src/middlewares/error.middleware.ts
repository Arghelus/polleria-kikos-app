import { NextFunction, Request, Response } from "express";
import { ZodError } from "zod";
import { AppError } from "../core/app-error";
import { env } from "../config/env";

export function notFound(req: Request, res: Response): void {
  res.status(404).json({
    ok: false,
    mensaje: "La ruta solicitada no existe",
    ruta: req.originalUrl,
  });
}

export function errorHandler(
  error: unknown,
  _req: Request,
  res: Response,
  _next: NextFunction,
): void {
  if (error instanceof ZodError) {
    res.status(400).json({
      ok: false,
      mensaje: "Los datos enviados no son válidos",
      errores: error.issues.map((issue) => ({
        campo: issue.path.join("."),
        mensaje: issue.message,
      })),
    });
    return;
  }

  if (error instanceof AppError) {
    res.status(error.statusCode).json({ ok: false, mensaje: error.message });
    return;
  }

  console.error(error);
  const detail = env.nodeEnv === "development" && error instanceof Error ? error.message : undefined;
  res.status(500).json({ ok: false, mensaje: "Ocurrió un error interno", ...(detail ? { detalle: detail } : {}) });
}
