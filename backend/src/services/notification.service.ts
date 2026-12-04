import { env } from "../config/env";
import { AppError } from "../core/app-error";

export type OtpChannel = "SMS" | "WHATSAPP";

export const notificationService = {
  async sendOtp(phone: string, code: string, channel: OtpChannel, purpose: "REGISTRO" | "RECUPERACION_PASSWORD") {
    if (env.otpWebhookUrl) {
      const response = await fetch(env.otpWebhookUrl, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          ...(env.otpWebhookToken ? { Authorization: `Bearer ${env.otpWebhookToken}` } : {}),
        },
        body: JSON.stringify({ phone, code, channel, purpose }),
      });
      if (!response.ok) throw new AppError(502, "El proveedor de verificación no respondió correctamente");
      return;
    }
    if (env.otpDevMode) {
      console.log(`[OTP ${channel}] ${phone} -> ${code} (${purpose})`);
      return;
    }
    throw new AppError(503, "No hay un proveedor SMS/WhatsApp configurado");
  },
};
