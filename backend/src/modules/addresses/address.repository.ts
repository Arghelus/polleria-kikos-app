import { ResultSetHeader, RowDataPacket } from 'mysql2';
import { db } from '../../config/database';

export interface ClientAddress {
  id:number; alias:string; direccion:string; referencia:string; latitud:number; longitud:number; predeterminada:boolean;
}
type Row = RowDataPacket & {id_direccion:number;alias:string|null;direccion:string;referencia:string|null;latitud:number;longitud:number;es_predeterminada:number};
const map=(r:Row):ClientAddress=>({id:r.id_direccion,alias:r.alias??'Dirección',direccion:r.direccion,referencia:r.referencia??'',latitud:Number(r.latitud),longitud:Number(r.longitud),predeterminada:Boolean(r.es_predeterminada)});

export const addressRepository={
 async list(userId:number){const [rows]=await db.query<Row[]>(`SELECT id_direccion,alias,direccion,referencia,latitud,longitud,es_predeterminada FROM direccion_cliente WHERE id_usuario=? AND estado='ACTIVA' ORDER BY es_predeterminada DESC,id_direccion DESC`,[userId]);return rows.map(map)},
 async find(userId:number,id:number){const [rows]=await db.query<Row[]>(`SELECT id_direccion,alias,direccion,referencia,latitud,longitud,es_predeterminada FROM direccion_cliente WHERE id_usuario=? AND id_direccion=? AND estado='ACTIVA' LIMIT 1`,[userId,id]);return rows[0]?map(rows[0]):undefined},
 async create(userId:number,data:{alias:string;direccion:string;referencia?:string;latitud:number;longitud:number;predeterminada?:boolean}){const conn=await db.getConnection();try{await conn.beginTransaction();if(data.predeterminada)await conn.execute(`UPDATE direccion_cliente SET es_predeterminada=FALSE WHERE id_usuario=?`,[userId]);const [r]=await conn.execute<ResultSetHeader>(`INSERT INTO direccion_cliente(id_usuario,alias,direccion,referencia,latitud,longitud,es_predeterminada,estado) VALUES (?,?,?,?,?,?,?,'ACTIVA')`,[userId,data.alias,data.direccion,data.referencia??null,data.latitud,data.longitud,data.predeterminada??false]);await conn.commit();return this.find(userId,r.insertId)}catch(e){await conn.rollback();throw e}finally{conn.release()}},
 async setDefault(userId:number,id:number){const conn=await db.getConnection();try{await conn.beginTransaction();const [owned]=await conn.query<RowDataPacket[]>(`SELECT id_direccion FROM direccion_cliente WHERE id_usuario=? AND id_direccion=? AND estado='ACTIVA' FOR UPDATE`,[userId,id]);if(!owned[0]){await conn.rollback();return undefined;}await conn.execute(`UPDATE direccion_cliente SET es_predeterminada=FALSE WHERE id_usuario=?`,[userId]);await conn.execute(`UPDATE direccion_cliente SET es_predeterminada=TRUE WHERE id_direccion=?`,[id]);await conn.commit();return this.find(userId,id)}catch(e){await conn.rollback();throw e}finally{conn.release()}},
};
