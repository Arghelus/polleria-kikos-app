import { AppError } from "../../core/app-error";
import { AuthUser } from "../../types/auth";
import { orderRepository } from "../orders/order.repository";
import { paymentGateway } from "./payment.gateway";
import { PaymentMethod, paymentRepository } from "./payment.repository";
export const paymentService={
 async create(user:AuthUser,orderId:number,method:PaymentMethod){const order=await orderRepository.findById(orderId);if(!order)throw new AppError(404,"Pedido no encontrado");if(user.rol!=="CLIENTE"||order.clienteId!==user.id)throw new AppError(403,"Este pedido no pertenece a tu cuenta");if(await paymentRepository.approved(orderId))throw new AppError(409,"El pedido ya tiene un pago aprobado");const intent=await paymentGateway.create(order.codigo,order.total,method);const id=await paymentRepository.create(orderId,method,order.total,intent.provider,intent.externalId);if(intent.status==="APROBADO")await paymentRepository.update(id,"APROBADO",intent.externalId);return {id,...intent};},
 async list(user:AuthUser,orderId:number){const order=await orderRepository.findById(orderId);if(!order)throw new AppError(404,"Pedido no encontrado");if(user.rol==='CLIENTE'&&order.clienteId!==user.id)throw new AppError(403,"Pedido no autorizado");if(user.rol==='SUPERVISOR'&&order.sedeId!==user.sedeId)throw new AppError(403,"Pedido de otra sede");return paymentRepository.byOrder(orderId);},
 async callback(paymentId:number,status:"APROBADO"|"RECHAZADO",externalId?:string){await paymentRepository.update(paymentId,status,externalId);}
};
