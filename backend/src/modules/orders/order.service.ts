import { AppError } from "../../core/app-error";
import { env } from "../../config/env";
import { AuthUser, Role } from "../../types/auth";
import { deliveryCodeFor, hashDeliveryCode } from "../../utils/codes";
import { paymentRepository } from "../payments/payment.repository";
import { productRepository } from "../products/product.repository";
import { addressRepository } from "../addresses/address.repository";
import { sedeRepository } from "../sedes/sede.repository";
import { OrderStatus, orderRepository } from "./order.repository";

interface NewOrderInput { direccionId?:number;direccion?:string;referencia:string;alias:string;latitud?:number;longitud?:number;items:{productId:number;cantidad:number}[];observaciones?:string; }
const transitions:Record<Role,Partial<Record<OrderStatus,OrderStatus[]>>>={CLIENTE:{PENDIENTE:["CANCELADO"]},SUPERVISOR:{PENDIENTE:["APROBADO","RECHAZADO","CANCELADO"],APROBADO:["EN_PREPARACION"],EN_PREPARACION:["LISTO_PARA_ENTREGA"]},MOTORIZADO:{},CEO:{}};

export const orderService={
 async list(user:AuthUser){if(user.rol==='CLIENTE')return orderRepository.findByClient(user.id);if(user.rol==='MOTORIZADO')return user.empleadoId?orderRepository.findByRider(user.empleadoId):[];return orderRepository.findAll(user.rol==='SUPERVISOR'?user.sedeId:undefined)},
 async create(user:AuthUser,input:NewOrderInput){
  const items=[];for(const i of input.items){const p=await productRepository.findById(i.productId);if(!p)throw new AppError(404,`No existe el producto ${i.productId}`);items.push({productId:p.id,nombre:p.nombre,cantidad:i.cantidad,precio:p.precio,subtotal:Number((p.precio*i.cantidad).toFixed(2))})}
  const subtotal=Number(items.reduce((a,b)=>a+b.subtotal,0).toFixed(2));
  let addressId:number;let latitud:number;let longitud:number;
  if(input.direccionId){const saved=await addressRepository.find(user.id,input.direccionId);if(!saved)throw new AppError(404,'Dirección no encontrada');addressId=saved.id;latitud=saved.latitud;longitud=saved.longitud;}else{latitud=input.latitud!;longitud=input.longitud!;addressId=await orderRepository.ensureAddress(user.id,{direccion:input.direccion!,referencia:input.referencia,alias:input.alias,latitud,longitud});}
  const nearest=(await sedeRepository.nearest(latitud,longitud))[0];if(!nearest)throw new AppError(409,'No hay sedes activas');if(nearest.radioKm&&nearest.distanciaKm>nearest.radioKm)throw new AppError(409,'La dirección está fuera de la cobertura actual de delivery');
  const costoDelivery=env.deliveryFee;const descuento=0;const total=Number((subtotal+costoDelivery-descuento).toFixed(2));return orderRepository.create({clienteId:user.id,sedeId:nearest.id,direccionId:addressId,items,subtotal,costoDelivery,descuento,total,observaciones:input.observaciones});
 },
 async changeStatus(user:AuthUser,id:number,status:OrderStatus,observation?:string){const order=await orderRepository.findById(id);if(!order)throw new AppError(404,'Pedido no encontrado');if(user.rol==='SUPERVISOR'&&user.sedeId!==order.sedeId)throw new AppError(403,'El pedido pertenece a otra sede');const allowed=transitions[user.rol][order.estado]??[];if(!allowed.includes(status))throw new AppError(400,`No puedes cambiar el pedido de ${order.estado} a ${status}`);
  if(status==='APROBADO'){if(!(await paymentRepository.approved(order.id)))throw new AppError(409,'El pedido debe estar pagado antes de aprobarse');const code=deliveryCodeFor(order.codigo);await orderRepository.ensureConfirmation(order,await hashDeliveryCode(code));}
  const updated=await orderRepository.updateStatus(order,status,user.id,observation);
  if(status==='RECHAZADO'){const next=(await sedeRepository.nearest(order.latitud,order.longitud,[order.sedeId]))[0];if(next)await orderRepository.createRelocation(order,next.id,observation||'Producto no disponible en la sede');}
  return updated;
 },
 async deliveryCode(user:AuthUser,id:number){const order=await orderRepository.findById(id);if(!order)throw new AppError(404,'Pedido no encontrado');if(user.rol==='CLIENTE'&&order.clienteId!==user.id)throw new AppError(403,'Este pedido no pertenece a tu cuenta');if(!['APROBADO','EN_PREPARACION','LISTO_PARA_ENTREGA','ASIGNADO','EN_RUTA'].includes(order.estado))throw new AppError(409,'El código aún no está disponible');return {codigo:deliveryCodeFor(order.codigo)};},
 async relocations(user:AuthUser,id:number){const order=await orderRepository.findById(id);if(!order)throw new AppError(404,'Pedido no encontrado');if(user.rol==='CLIENTE'&&order.clienteId!==user.id)throw new AppError(403,'Este pedido no pertenece a tu cuenta');return orderRepository.relocations(id)},
 async respondRelocation(user:AuthUser,id:number,relocationId:number,accepted:boolean){const order=await orderRepository.findById(id);if(!order)throw new AppError(404,'Pedido no encontrado');if(user.rol!=='CLIENTE'||order.clienteId!==user.id)throw new AppError(403,'Solo el cliente puede responder la reubicación');const data=await orderRepository.respondRelocation(relocationId,accepted);if(!data||data.id_pedido!==id)throw new AppError(404,'Propuesta no encontrada');if(!accepted)return orderRepository.updateStatus(order,'CANCELADO',user.id,'Cliente rechazó la reubicación propuesta');return orderRepository.setSedeAndPending(order,data.id_sede_destino,user.id)},
};
