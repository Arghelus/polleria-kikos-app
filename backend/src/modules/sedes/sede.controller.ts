import { NextFunction, Request, Response } from "express";
import { z } from "zod";
import { sedeRepository } from "./sede.repository";

export async function listSedes(_req: Request, res: Response, next: NextFunction) {
  try { res.json({ ok: true, sedes: await sedeRepository.list() }); } catch (e) { next(e); }
}
export async function nearestSedes(req: Request, res: Response, next: NextFunction) {
  try {
    const q = z.object({ latitud:z.coerce.number(), longitud:z.coerce.number() }).parse(req.query);
    res.json({ ok:true, sedes: await sedeRepository.nearest(q.latitud,q.longitud) });
  } catch(e) { next(e); }
}
