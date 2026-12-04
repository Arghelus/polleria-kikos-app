import "dotenv/config";

function boolEnv(name: string, fallback = false): boolean {
  const value = process.env[name];
  if (value == null) return fallback;
  return ["1", "true", "yes", "on"].includes(value.toLowerCase());
}

export const env = {
  nodeEnv: process.env.NODE_ENV ?? "development",
  port: Number(process.env.PORT ?? 3000),
  jwtSecret: process.env.JWT_SECRET ?? "cambia-esta-clave-en-produccion",
  jwtExpiresIn: process.env.JWT_EXPIRES_IN ?? "8h",
  verificationSecret: process.env.VERIFICATION_SECRET ?? process.env.JWT_SECRET ?? "cambia-verification-secret",
  deliveryCodeSecret: process.env.DELIVERY_CODE_SECRET ?? process.env.JWT_SECRET ?? "cambia-delivery-secret",
  otpDevMode: boolEnv("OTP_DEV_MODE", true),
  otpWebhookUrl: process.env.OTP_WEBHOOK_URL,
  otpWebhookToken: process.env.OTP_WEBHOOK_TOKEN,
  paymentProviderUrl: process.env.PAYMENT_PROVIDER_URL,
  paymentProviderToken: process.env.PAYMENT_PROVIDER_TOKEN,
  paymentWebhookSecret: process.env.PAYMENT_WEBHOOK_SECRET ?? process.env.PAYMENT_PROVIDER_TOKEN,
  paymentDevMode: boolEnv("PAYMENT_DEV_MODE", true),
  reservationToleranceMinutes: Number(process.env.RESERVATION_TOLERANCE_MINUTES ?? 10),
  reservationBufferMinutes: Number(process.env.RESERVATION_BUFFER_MINUTES ?? 30),
  deliveryFee: Number(process.env.DELIVERY_FEE ?? 5),
  dbTimezone: process.env.DB_TIMEZONE ?? "-05:00",
  corsOrigins: (process.env.CORS_ORIGINS ?? "*").split(",").map((x) => x.trim()).filter(Boolean),
};


export function validateEnv(): void {
  if (env.nodeEnv === "production") {
    const weak = [env.jwtSecret, env.verificationSecret, env.deliveryCodeSecret].some((secret) => secret.length < 32 || secret.includes("cambia"));
    if (weak) throw new Error("Configura JWT_SECRET, VERIFICATION_SECRET y DELIVERY_CODE_SECRET con al menos 32 caracteres en producción");
    if (!process.env.MYSQL_URL && !process.env.MYSQLHOST && !process.env.MYSQL_HOST) throw new Error("Falta la conexión MySQL");
  }
}
