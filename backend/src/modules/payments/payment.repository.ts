import { ResultSetHeader, RowDataPacket } from "mysql2";
import { db } from "../../config/database";

export type PaymentMethod="TARJETA"|"YAPE"|"PLIN"|"OTRO";
export type PaymentStatus="PENDIENTE"|"APROBADO"|"RECHAZADO"|"REEMBOLSADO";
export interface Payment { id:number; pedidoId:number; metodo:PaymentMethod; proveedor?:string; transaccion?:string; monto:number; estado:PaymentStatus; fechaSolicitud:string; fechaConfirmacion?:string; }

type Row=RowDataPacket & { id_pago:number;id_pedido:number;metodo_pago:PaymentMethod;proveedor:string|null;id_transaccion_externa:string|null;monto:number;estado:PaymentStatus;fecha_solicitud:string;fecha_confirmacion:string|null; };
const map=(r:Row):Payment=>({id:r.id_pago,pedidoId:r.id_pedido,metodo:r.metodo_pago,proveedor:r.proveedor??undefined,transaccion:r.id_transaccion_externa??undefined,monto:Number(r.monto),estado:r.estado,fechaSolicitud:r.fecha_solicitud,fechaConfirmacion:r.fecha_confirmacion??undefined});
export const paymentRepository={
 async byOrder(orderId:number){const [rows]=await db.query<Row[]>(`SELECT *,DATE_FORMAT(fecha_solicitud,'%Y-%m-%dT%H:%i:%s') fecha_solicitud,DATE_FORMAT(fecha_confirmacion,'%Y-%m-%dT%H:%i:%s') fecha_confirmacion FROM pago WHERE id_pedido=? ORDER BY id_pago DESC`,[orderId]); return rows.map(map);},
 async create(orderId:number,method:PaymentMethod,amount:number,provider?:string,externalId?:string){const [r]=await db.execute<ResultSetHeader>(`INSERT INTO pago(id_pedido,metodo_pago,proveedor,id_transaccion_externa,monto,estado) VALUES (?,?,?,?,?,'PENDIENTE')`,[orderId,method,provider??null,externalId??null,amount]); return r.insertId;},
 async update(id:number,status:PaymentStatus,externalId?:string){await db.execute(`UPDATE pago SET estado=?,id_transaccion_externa=COALESCE(?,id_transaccion_externa),fecha_confirmacion=CASE WHEN ? IN ('APROBADO','RECHAZADO','REEMBOLSADO') THEN NOW() ELSE fecha_confirmacion END WHERE id_pago=?`,[status,externalId??null,status,id]);},
 async approved(orderId:number){const [rows]=await db.query<(RowDataPacket&{ok:number})[]>(`SELECT EXISTS(SELECT 1 FROM pago WHERE id_pedido=? AND estado='APROBADO') ok`,[orderId]);return Boolean(rows[0]?.ok);},
};
