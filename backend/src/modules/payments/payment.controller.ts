import { NextFunction,Request,Response } from "express";
import { z } from "zod";
import { env } from "../../config/env";
import { AppError } from "../../core/app-error";
import { paymentService } from "./payment.service";
export async function createPayment(req:Request,res:Response,next:NextFunction){try{const {metodo}=z.object({metodo:z.enum(["TARJETA","YAPE","PLIN","OTRO"])}).parse(req.body);res.status(201).json({ok:true,pago:await paymentService.create(req.user!,Number(req.params.id),metodo)});}catch(e){next(e)}}
export async function listPayments(req:Request,res:Response,next:NextFunction){try{res.json({ok:true,pagos:await paymentService.list(req.user!,Number(req.params.id))});}catch(e){next(e)}}
export async function paymentCallback(req:Request,res:Response,next:NextFunction){try{if(!env.paymentWebhookSecret||req.header('x-webhook-secret')!==env.paymentWebhookSecret)throw new AppError(401,'Webhook no autorizado');const b=z.object({paymentId:z.number().int().positive(),status:z.enum(["APROBADO","RECHAZADO"]),externalId:z.string().optional()}).parse(req.body);await paymentService.callback(b.paymentId,b.status,b.externalId);res.json({ok:true});}catch(e){next(e)}}
