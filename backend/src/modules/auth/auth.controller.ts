import { NextFunction, Request, Response } from "express";
import { z } from "zod";
import { authService } from "./auth.service";

const loginSchema=z.object({identificador:z.string().min(8),password:z.string().min(6)});
const phoneSchema=z.object({telefono:z.string().regex(/^9\d{8}$/),canal:z.enum(["SMS","WHATSAPP"])});
const verifySchema=z.object({telefono:z.string().regex(/^9\d{8}$/),codigo:z.string().regex(/^\d{6}$/)});

export async function login(req:Request,res:Response,next:NextFunction){try{const d=loginSchema.parse(req.body);res.json({ok:true,...await authService.login(d.identificador,d.password)});}catch(e){next(e)}}
export function profile(req:Request,res:Response){res.json({ok:true,usuario:req.user})}
export async function requestRegisterCode(req:Request,res:Response,next:NextFunction){try{const d=phoneSchema.parse(req.body);res.json({ok:true,...await authService.requestCode(d.telefono,d.canal,"REGISTRO")});}catch(e){next(e)}}
export async function verifyRegisterCode(req:Request,res:Response,next:NextFunction){try{const d=verifySchema.parse(req.body);res.json({ok:true,...await authService.verifyCode(d.telefono,d.codigo,"REGISTRO")});}catch(e){next(e)}}
export async function completeRegister(req:Request,res:Response,next:NextFunction){try{const d=z.object({verificationToken:z.string(),nombres:z.string().min(2),apellidos:z.string().min(2),password:z.string().min(6),direccion:z.string().min(5),referencia:z.string().optional(),latitud:z.number(),longitud:z.number()}).parse(req.body);res.status(201).json({ok:true,...await authService.register(d)});}catch(e){next(e)}}
export async function requestRecoveryCode(req:Request,res:Response,next:NextFunction){try{const d=phoneSchema.parse(req.body);res.json({ok:true,...await authService.requestCode(d.telefono,d.canal,"RECUPERACION_PASSWORD")});}catch(e){next(e)}}
export async function verifyRecoveryCode(req:Request,res:Response,next:NextFunction){try{const d=verifySchema.parse(req.body);res.json({ok:true,...await authService.verifyCode(d.telefono,d.codigo,"RECUPERACION_PASSWORD")});}catch(e){next(e)}}
export async function resetPassword(req:Request,res:Response,next:NextFunction){try{const d=z.object({verificationToken:z.string(),password:z.string().min(6)}).parse(req.body);res.json({ok:true,...await authService.resetPassword(d.verificationToken,d.password)});}catch(e){next(e)}}
