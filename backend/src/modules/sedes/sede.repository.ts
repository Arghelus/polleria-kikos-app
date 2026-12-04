import { RowDataPacket } from "mysql2";
import { db } from "../../config/database";
import { distanceKm } from "../../utils/geo";

export interface Sede {
  id: number; nombre: string; direccion: string; latitud: number; longitud: number;
  telefono?: string; apertura: string; cierre: string; radioKm?: number; limiteReservas: number;
}

type Row = RowDataPacket & {
  id_sede: number; nombre: string; direccion: string; latitud: number; longitud: number;
  telefono: string | null; hora_apertura: string; hora_cierre: string; radio_cobertura_km: number | null;
  limite_reservas_por_turno: number;
};

const map = (r: Row): Sede => ({
  id: r.id_sede, nombre: r.nombre, direccion: r.direccion, latitud: Number(r.latitud), longitud: Number(r.longitud),
  telefono: r.telefono ?? undefined, apertura: r.hora_apertura, cierre: r.hora_cierre,
  radioKm: r.radio_cobertura_km == null ? undefined : Number(r.radio_cobertura_km), limiteReservas: r.limite_reservas_por_turno,
});

export const sedeRepository = {
  async list(): Promise<Sede[]> {
    const [rows] = await db.query<Row[]>(`SELECT * FROM sede WHERE estado='ACTIVA' ORDER BY nombre`);
    return rows.map(map);
  },
  async findById(id: number): Promise<Sede | undefined> {
    const [rows] = await db.query<Row[]>(`SELECT * FROM sede WHERE id_sede=? AND estado='ACTIVA' LIMIT 1`, [id]);
    return rows[0] ? map(rows[0]) : undefined;
  },
  async nearest(latitud: number, longitud: number, exclude: number[] = []): Promise<(Sede & { distanciaKm: number })[]> {
    const sedes = await this.list();
    return sedes.filter((s) => !exclude.includes(s.id)).map((s) => ({ ...s, distanciaKm: distanceKm({latitud,longitud}, s) }))
      .sort((a,b) => a.distanciaKm-b.distanciaKm);
  },
};
