import crypto from "crypto";
import bcrypt from "bcryptjs";
import { env } from "../config/env";

export function deliveryCodeFor(orderCode: string): string {
  const digest = crypto.createHmac("sha256", env.deliveryCodeSecret).update(orderCode).digest("hex").toUpperCase();
  return digest.slice(0, 6);
}

export async function hashDeliveryCode(code: string): Promise<string> {
  return bcrypt.hash(code, 10);
}

export async function verifyDeliveryCode(code: string, hash: string): Promise<boolean> {
  return bcrypt.compare(code.toUpperCase(), hash);
}

export function numericOtp(): string {
  return crypto.randomInt(0, 1_000_000).toString().padStart(6, "0");
}

export function publicCode(prefix: string, bytes = 5): string {
  return `${prefix}${crypto.randomBytes(bytes).toString("hex").toUpperCase()}`;
}
