import crypto from "crypto";
import { env } from "../../config/env";
import { AppError } from "../../core/app-error";
import { PaymentMethod } from "./payment.repository";

export interface PaymentIntent { provider:string; externalId:string; status:"PENDIENTE"|"APROBADO"; redirectUrl?:string; }

export const paymentGateway={
 async create(orderCode:string,amount:number,method:PaymentMethod):Promise<PaymentIntent>{
   if(env.paymentProviderUrl){
     const response=await fetch(`${env.paymentProviderUrl.replace(/\/$/,"")}/payments`,{method:"POST",headers:{"Content-Type":"application/json",...(env.paymentProviderToken?{Authorization:`Bearer ${env.paymentProviderToken}`}:{})},body:JSON.stringify({orderCode,amount,method,currency:"PEN"})});
     if(!response.ok) throw new AppError(502,"No se pudo iniciar el pago con el proveedor");
     const data=await response.json() as {id?:string;status?:string;redirectUrl?:string;provider?:string};
     if(!data.id) throw new AppError(502,"El proveedor de pago devolvió una respuesta inválida");
     return {provider:data.provider??"EXTERNO",externalId:data.id,status:data.status==="APROBADO"?"APROBADO":"PENDIENTE",redirectUrl:data.redirectUrl};
   }
   if(env.paymentDevMode){
     return {provider:"KIKOS_DEV",externalId:`dev_${crypto.randomUUID()}`,status:"APROBADO"};
   }
   throw new AppError(503,"No hay una pasarela de pagos configurada");
 }
};
