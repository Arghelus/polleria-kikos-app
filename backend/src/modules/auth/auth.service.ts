import bcrypt from "bcryptjs";
import jwt, { SignOptions } from "jsonwebtoken";
import { env } from "../../config/env";
import { AppError } from "../../core/app-error";
import { AuthUser } from "../../types/auth";
import { numericOtp } from "../../utils/codes";
import { notificationService, OtpChannel } from "../../services/notification.service";
import { userRepository } from "../users/user.repository";
import { verificationRepository, VerificationType } from "./verification.repository";

interface VerificationPayload { phone:string; type:VerificationType; verified:true; }

function signUser(user: Awaited<ReturnType<typeof userRepository.findById>> extends infer T ? NonNullable<T> : never) {
  const authUser: AuthUser = { id:user.id,nombre:user.nombre,rol:user.rol,empleadoId:user.empleadoId,sedeId:user.sedeId };
  const options: SignOptions = { expiresIn: env.jwtExpiresIn as SignOptions["expiresIn"] };
  return { token: jwt.sign(authUser,env.jwtSecret,options), usuario:authUser };
}

export const authService = {
  async login(identifier: string, password: string) {
    const user = await userRepository.findByIdentifier(identifier);
    if (!user || !(await bcrypt.compare(password, user.passwordHash))) throw new AppError(401, "Identificador o contraseña incorrectos");
    return signUser(user);
  },

  async requestCode(phone:string,channel:OtpChannel,type:VerificationType){
    if(type==="REGISTRO" && await userRepository.findByPhone(phone)) throw new AppError(409,"El teléfono ya está registrado");
    if(type==="RECUPERACION_PASSWORD" && !(await userRepository.findByPhone(phone))) throw new AppError(404,"No existe una cuenta con ese teléfono");
    const code=numericOtp(); const hash=await bcrypt.hash(code,10); const user=await userRepository.findByPhone(phone);
    await verificationRepository.create(phone,hash,type,channel,user?.id); await notificationService.sendOtp(phone,code,channel,type);
    return env.otpDevMode ? { enviado:true, codigoDesarrollo:code } : { enviado:true };
  },

  async verifyCode(phone:string,code:string,type:VerificationType){
    const record=await verificationRepository.latest(phone,type); if(!record) throw new AppError(400,"El código expiró o no existe");
    if(record.intentos>=5) throw new AppError(429,"Superaste el máximo de intentos. Solicita un código nuevo");
    if(!(await bcrypt.compare(code,record.codigo_hash))){await verificationRepository.fail(record.id_codigo);throw new AppError(400,"Código incorrecto");}
    await verificationRepository.use(record.id_codigo);
    const payload:VerificationPayload={phone,type,verified:true};
    return { verificationToken: jwt.sign(payload,env.verificationSecret,{expiresIn:"15m"}) };
  },

  async register(input:{verificationToken:string;nombres:string;apellidos:string;password:string;direccion:string;referencia?:string;latitud:number;longitud:number}){
    let payload:VerificationPayload; try{payload=jwt.verify(input.verificationToken,env.verificationSecret) as VerificationPayload}catch{throw new AppError(401,"La verificación de teléfono expiró")}
    if(payload.type!=="REGISTRO"||!payload.verified) throw new AppError(401,"Verificación no válida");
    if(await userRepository.findByPhone(payload.phone)) throw new AppError(409,"El teléfono ya está registrado");
    const id=await userRepository.createClient({telefono:payload.phone,nombres:input.nombres,apellidos:input.apellidos,passwordHash:await bcrypt.hash(input.password,10),direccion:input.direccion,referencia:input.referencia,latitud:input.latitud,longitud:input.longitud});
    const user=await userRepository.findById(id); if(!user) throw new AppError(500,"No se pudo recuperar la cuenta creada"); return signUser(user);
  },

  async resetPassword(verificationToken:string,password:string){
    let payload:VerificationPayload; try{payload=jwt.verify(verificationToken,env.verificationSecret) as VerificationPayload}catch{throw new AppError(401,"La verificación expiró")}
    if(payload.type!=="RECUPERACION_PASSWORD"||!payload.verified) throw new AppError(401,"Verificación no válida");
    await userRepository.updatePasswordByPhone(payload.phone,await bcrypt.hash(password,10)); return {actualizada:true};
  }
};
