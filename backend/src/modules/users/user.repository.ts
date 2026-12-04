import { ResultSetHeader, RowDataPacket } from "mysql2";
import { db } from "../../config/database";
import { Role } from "../../types/auth";

export interface UserRecord {
  id: number;
  nombre: string;
  identificador: string;
  passwordHash: string;
  rol: Role;
  empleadoId?: number;
  sedeId?: number;
  telefono?: string;
}

type UserRow = RowDataPacket & {
  id_usuario: number;
  nombre_completo: string;
  telefono: string | null;
  dni: string | null;
  password_hash: string;
  rol: Role;
  id_empleado: number | null;
  id_sede: number | null;
};

const baseQuery = `
  SELECT
    u.id_usuario,
    CONCAT(u.nombres, ' ', u.apellidos) AS nombre_completo,
    u.telefono,
    e.dni,
    u.password_hash,
    r.nombre AS rol,
    e.id_empleado,
    e.id_sede
  FROM usuario u
  INNER JOIN rol r ON r.id_rol = u.id_rol
  LEFT JOIN empleado e ON e.id_usuario = u.id_usuario AND e.estado_laboral = 'ACTIVO'
  WHERE u.estado = 'ACTIVO'
`;

function mapUser(row: UserRow): UserRecord {
  return {
    id: row.id_usuario,
    nombre: row.nombre_completo,
    identificador: row.telefono ?? row.dni ?? "",
    passwordHash: row.password_hash,
    rol: row.rol,
    empleadoId: row.id_empleado ?? undefined,
    sedeId: row.id_sede ?? undefined,
    telefono: row.telefono ?? undefined,
  };
}

export const userRepository = {
  async findByIdentifier(identifier: string): Promise<UserRecord | undefined> {
    const [rows] = await db.query<UserRow[]>(`${baseQuery} AND (u.telefono = ? OR e.dni = ?) LIMIT 1`, [identifier, identifier]);
    return rows[0] ? mapUser(rows[0]) : undefined;
  },

  async findByPhone(phone: string): Promise<UserRecord | undefined> {
    const [rows] = await db.query<UserRow[]>(`${baseQuery} AND u.telefono = ? LIMIT 1`, [phone]);
    return rows[0] ? mapUser(rows[0]) : undefined;
  },

  async findById(id: number): Promise<UserRecord | undefined> {
    const [rows] = await db.query<UserRow[]>(`${baseQuery} AND u.id_usuario = ? LIMIT 1`, [id]);
    return rows[0] ? mapUser(rows[0]) : undefined;
  },

  async createClient(data: { telefono:string; nombres:string; apellidos:string; passwordHash:string; direccion:string; referencia?:string; latitud:number; longitud:number }): Promise<number> {
    const conn=await db.getConnection();
    try{
      await conn.beginTransaction();
      const [roles]=await conn.query<(RowDataPacket&{id_rol:number})[]>("SELECT id_rol FROM rol WHERE nombre='CLIENTE' LIMIT 1");
      if(!roles[0]) throw new Error("Falta el rol CLIENTE");
      const [result]=await conn.execute<ResultSetHeader>(`INSERT INTO usuario(id_rol,telefono,nombres,apellidos,password_hash,estado) VALUES (?,?,?,?,?,'ACTIVO')`,[roles[0].id_rol,data.telefono,data.nombres,data.apellidos,data.passwordHash]);
      await conn.execute(`INSERT INTO direccion_cliente(id_usuario,alias,direccion,referencia,latitud,longitud,es_predeterminada,estado) VALUES (?, 'Casa', ?, ?, ?, ?, TRUE, 'ACTIVA')`,[result.insertId,data.direccion,data.referencia??null,data.latitud,data.longitud]);
      await conn.commit(); return result.insertId;
    }catch(e){await conn.rollback();throw e}finally{conn.release()}
  },

  async updatePasswordByPhone(phone:string,passwordHash:string): Promise<void> {
    await db.execute("UPDATE usuario SET password_hash=? WHERE telefono=?",[passwordHash,phone]);
  },

  async findActiveRidersBySede(sedeId?: number): Promise<UserRecord[]> {
    const params: unknown[] = [];
    let query = `${baseQuery} AND r.nombre = 'MOTORIZADO'`;
    if (sedeId) { query += " AND e.id_sede = ?"; params.push(sedeId); }
    query += " ORDER BY nombre_completo";
    const [rows] = await db.query<UserRow[]>(query, params);
    return rows.map(mapUser);
  },
};
