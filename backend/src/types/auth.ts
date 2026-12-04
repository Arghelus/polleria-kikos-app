export type Role = "CLIENTE" | "MOTORIZADO" | "SUPERVISOR" | "CEO";

export interface AuthUser {
  id: number;
  nombre: string;
  rol: Role;
  empleadoId?: number;
  sedeId?: number;
}

declare global {
  namespace Express {
    interface Request {
      user?: AuthUser;
    }
  }
}

export {};
