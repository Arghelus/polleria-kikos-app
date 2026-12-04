import { ResultSetHeader, RowDataPacket } from "mysql2";
import { db } from "../../config/database";

export type VerificationType = "REGISTRO" | "RECUPERACION_PASSWORD";
export type VerificationChannel = "SMS" | "WHATSAPP";

type CodeRow = RowDataPacket & { id_codigo:number; codigo_hash:string; intentos:number; usado:number; id_usuario:number|null; };

export const verificationRepository = {
  async create(phone:string, hash:string, type:VerificationType, channel:VerificationChannel, userId?:number) {
    await db.execute(`INSERT INTO codigo_verificacion(id_usuario,telefono,codigo_hash,tipo,canal,fecha_expiracion) VALUES (?,?,?,?,?,DATE_ADD(NOW(),INTERVAL 10 MINUTE))`, [userId??null,phone,hash,type,channel]);
  },
  async latest(phone:string,type:VerificationType): Promise<CodeRow|undefined> {
    const [rows]=await db.query<CodeRow[]>(`SELECT id_codigo,codigo_hash,intentos,usado,id_usuario FROM codigo_verificacion WHERE telefono=? AND tipo=? AND usado=FALSE AND fecha_expiracion>NOW() ORDER BY id_codigo DESC LIMIT 1`,[phone,type]);
    return rows[0];
  },
  async fail(id:number) { await db.execute(`UPDATE codigo_verificacion SET intentos=intentos+1 WHERE id_codigo=?`,[id]); },
  async use(id:number) { await db.execute(`UPDATE codigo_verificacion SET usado=TRUE WHERE id_codigo=?`,[id]); },
};
