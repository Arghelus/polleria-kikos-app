import { NextFunction, Request, Response } from "express";
import { userRepository } from "./user.repository";

export async function listRiders(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const riders = await userRepository.findActiveRidersBySede(req.user?.sedeId);
    res.json({ ok: true, motorizados: riders.map((r) => ({ id: r.empleadoId, nombre: r.nombre })) });
  } catch (error) { next(error); }
}
