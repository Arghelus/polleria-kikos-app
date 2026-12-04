import { RowDataPacket } from 'mysql2';
import { db } from '../../config/database';

export const dashboardRepository = {
  async summary(sedeId: number | undefined, from: string, to: string) {
    const sedeFilter = sedeId ? ' AND p.id_sede=?' : '';
    const orderParams: unknown[] = [from, to, ...(sedeId ? [sedeId] : [])];

    const [orders] = await db.query<Array<RowDataPacket & { pedidos:number;entregados:number;ventas:number;ticket:number;cancelados:number }>>(
      `SELECT COUNT(*) pedidos,
              SUM(p.estado='ENTREGADO') entregados,
              COALESCE(SUM(CASE WHEN p.estado='ENTREGADO' THEN p.total ELSE 0 END),0) ventas,
              COALESCE(AVG(CASE WHEN p.estado='ENTREGADO' THEN p.total END),0) ticket,
              SUM(p.estado IN ('RECHAZADO','CANCELADO')) cancelados
       FROM pedido p
       WHERE p.fecha_pedido BETWEEN ? AND ?${sedeFilter}`,
      orderParams,
    );

    const [orderStates] = await db.query<Array<RowDataPacket & { estado:string;total:number }>>(
      `SELECT p.estado,COUNT(*) total FROM pedido p WHERE p.fecha_pedido BETWEEN ? AND ?${sedeFilter} GROUP BY p.estado ORDER BY total DESC`,
      orderParams,
    );

    const [trend] = await db.query<Array<RowDataPacket & { fecha:string;pedidos:number;ventas:number }>>(
      `SELECT DATE_FORMAT(p.fecha_pedido,'%Y-%m-%d') fecha,
              COUNT(*) pedidos,
              COALESCE(SUM(CASE WHEN p.estado='ENTREGADO' THEN p.total ELSE 0 END),0) ventas
       FROM pedido p
       WHERE p.fecha_pedido BETWEEN ? AND ?${sedeFilter}
       GROUP BY DATE_FORMAT(p.fecha_pedido,'%Y-%m-%d')
       ORDER BY DATE_FORMAT(p.fecha_pedido,'%Y-%m-%d')`,
      orderParams,
    );

    const reservationFilter = sedeId ? ' AND r.id_sede=?' : '';
    const reservationParams: unknown[] = [from, to, ...(sedeId ? [sedeId] : [])];
    const [reservations] = await db.query<Array<RowDataPacket & { reservas:number;finalizadas:number;no_show:number }>>(
      `SELECT COUNT(*) reservas,SUM(r.estado='FINALIZADA') finalizadas,SUM(r.estado='NO_ASISTIO') no_show
       FROM reserva r WHERE r.fecha_creacion BETWEEN ? AND ?${reservationFilter}`,
      reservationParams,
    );
    const [reservationStates] = await db.query<Array<RowDataPacket & { estado:string;total:number }>>(
      `SELECT r.estado,COUNT(*) total FROM reserva r WHERE r.fecha_creacion BETWEEN ? AND ?${reservationFilter} GROUP BY r.estado ORDER BY total DESC`,
      reservationParams,
    );

    const ratingParams: unknown[] = [from, to, ...(sedeId ? [sedeId] : [])];
    const [csat] = await db.query<Array<RowDataPacket & { promedio:number;total:number }>>(
      `SELECT COALESCE(AVG(c.puntuacion),0) promedio,COUNT(*) total
       FROM calificacion c JOIN pedido p ON p.id_pedido=c.id_pedido
       WHERE c.fecha_calificacion BETWEEN ? AND ?${sedeId ? ' AND p.id_sede=?' : ''}`,
      ratingParams,
    );

    const timeParams: unknown[] = [from, to, ...(sedeId ? [sedeId] : [])];
    const [times] = await db.query<Array<RowDataPacket & { preparacion:number;delivery:number;total:number }>>(
      `SELECT
         COALESCE(AVG(TIMESTAMPDIFF(MINUTE,h.preparacion,h.listo)),0) preparacion,
         COALESCE(AVG(TIMESTAMPDIFF(MINUTE,h.ruta,h.entregado)),0) delivery,
         COALESCE(AVG(TIMESTAMPDIFF(MINUTE,h.pendiente,h.entregado)),0) total
       FROM pedido p
       LEFT JOIN (
         SELECT id_pedido,
           MIN(CASE WHEN estado_nuevo='PENDIENTE' THEN fecha_hora END) pendiente,
           MIN(CASE WHEN estado_nuevo='EN_PREPARACION' THEN fecha_hora END) preparacion,
           MIN(CASE WHEN estado_nuevo='LISTO_PARA_ENTREGA' THEN fecha_hora END) listo,
           MIN(CASE WHEN estado_nuevo='EN_RUTA' THEN fecha_hora END) ruta,
           MIN(CASE WHEN estado_nuevo='ENTREGADO' THEN fecha_hora END) entregado
         FROM historial_estado_pedido GROUP BY id_pedido
       ) h ON h.id_pedido=p.id_pedido
       WHERE p.fecha_pedido BETWEEN ? AND ?${sedeId ? ' AND p.id_sede=?' : ''}`,
      timeParams,
    );

    return {
      pedidos: Number(orders[0]?.pedidos ?? 0),
      entregados: Number(orders[0]?.entregados ?? 0),
      ventas: Number(orders[0]?.ventas ?? 0),
      ticketPromedio: Number(orders[0]?.ticket ?? 0),
      cancelados: Number(orders[0]?.cancelados ?? 0),
      reservas: Number(reservations[0]?.reservas ?? 0),
      reservasFinalizadas: Number(reservations[0]?.finalizadas ?? 0),
      noShow: Number(reservations[0]?.no_show ?? 0),
      csat: Number(csat[0]?.promedio ?? 0),
      calificaciones: Number(csat[0]?.total ?? 0),
      tiempoPreparacionMin: Number(times[0]?.preparacion ?? 0),
      tiempoDeliveryMin: Number(times[0]?.delivery ?? 0),
      tiempoTotalMin: Number(times[0]?.total ?? 0),
      pedidosPorEstado: orderStates.map((row) => ({ estado: row.estado, total: Number(row.total) })),
      reservasPorEstado: reservationStates.map((row) => ({ estado: row.estado, total: Number(row.total) })),
      tendenciaVentas: trend.map((row) => ({ fecha: row.fecha, pedidos: Number(row.pedidos), ventas: Number(row.ventas) })),
    };
  },

  async bySede(from: string, to: string) {
    const [rows] = await db.query<Array<RowDataPacket & { id_sede:number;sede:string;pedidos:number;ventas:number;entregados:number;reservas:number }>>(
      `SELECT s.id_sede,s.nombre sede,COUNT(DISTINCT p.id_pedido) pedidos,
              COALESCE(SUM(CASE WHEN p.estado='ENTREGADO' THEN p.total ELSE 0 END),0) ventas,
              COUNT(DISTINCT CASE WHEN p.estado='ENTREGADO' THEN p.id_pedido END) entregados,
              (SELECT COUNT(*) FROM reserva r WHERE r.id_sede=s.id_sede AND r.fecha_creacion BETWEEN ? AND ?) reservas
       FROM sede s
       LEFT JOIN pedido p ON p.id_sede=s.id_sede AND p.fecha_pedido BETWEEN ? AND ?
       WHERE s.estado='ACTIVA'
       GROUP BY s.id_sede,s.nombre
       ORDER BY ventas DESC`,
      [from, to, from, to],
    );
    return rows.map((row) => ({ ...row, pedidos:Number(row.pedidos), entregados:Number(row.entregados), reservas:Number(row.reservas), ventas:Number(row.ventas) }));
  },

  async riders(sedeId: number | undefined, from: string, to: string) {
    const params: unknown[] = [from, to, ...(sedeId ? [sedeId] : [])];
    const [rows] = await db.query<Array<RowDataPacket & { id_empleado:number;motorizado:string;entregas:number;promedio_min:number }>>(
      `SELECT e.id_empleado,CONCAT(u.nombres,' ',u.apellidos) motorizado,
              COUNT(lp.id_pedido) entregas,
              COALESCE(AVG(TIMESTAMPDIFF(MINUTE,le.fecha_inicio,lp.fecha_entrega)),0) promedio_min
       FROM empleado e
       JOIN usuario u ON u.id_usuario=e.id_usuario
       JOIN rol r ON r.id_rol=u.id_rol
       LEFT JOIN lote_entrega le ON le.id_motorizado=e.id_empleado AND le.fecha_asignacion BETWEEN ? AND ?
       LEFT JOIN lote_pedido lp ON lp.id_lote=le.id_lote AND lp.fecha_entrega IS NOT NULL
       WHERE r.nombre='MOTORIZADO'${sedeId ? ' AND e.id_sede=?' : ''}
       GROUP BY e.id_empleado,u.nombres,u.apellidos
       ORDER BY entregas DESC`,
      params,
    );
    return rows.map((row) => ({ ...row, entregas:Number(row.entregas), promedio_min:Number(row.promedio_min) }));
  },
};
