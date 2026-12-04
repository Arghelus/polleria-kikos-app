import { ResultSetHeader, RowDataPacket } from "mysql2";
import { db } from "../../config/database";

export interface Product {
  id: number;
  categoriaId: number;
  nombre: string;
  descripcion: string;
  precio: number;
  categoria: string;
  disponible: boolean;
  estado: "ACTIVO" | "INACTIVO";
  imagenUrl?: string;
  tieneImagen: boolean;
  emoji: string;
}

export interface Category {
  id: number;
  nombre: string;
}

type ProductRow = RowDataPacket & {
  id_producto: number;
  id_categoria: number;
  nombre: string;
  descripcion: string | null;
  precio: number;
  categoria: string;
  imagen_url: string | null;
  tiene_imagen: number;
  estado: "ACTIVO" | "INACTIVO";
};

type ImageRow = RowDataPacket & { imagen_data: Buffer | null; imagen_mime: string | null };
type CategoryRow = RowDataPacket & { id_categoria: number; nombre: string };

function mapProduct(row: ProductRow): Product {
  return {
    id: row.id_producto,
    categoriaId: row.id_categoria,
    nombre: row.nombre,
    descripcion: row.descripcion ?? "",
    precio: Number(row.precio),
    categoria: row.categoria,
    disponible: row.estado === "ACTIVO",
    estado: row.estado,
    imagenUrl: row.imagen_url ?? undefined,
    tieneImagen: Boolean(row.tiene_imagen),
    emoji: row.categoria.toLowerCase().includes("pollo") ? "🍗" : "🍽️",
  };
}

const baseSelect = `
  SELECT p.id_producto, p.id_categoria, p.nombre, p.descripcion, p.precio,
         p.imagen_url, p.estado, c.nombre AS categoria,
         CASE WHEN p.imagen_data IS NULL THEN 0 ELSE 1 END AS tiene_imagen
  FROM producto p
  INNER JOIN categoria c ON c.id_categoria = p.id_categoria
`;

export const productRepository = {
  async findAll(includeInactive = false): Promise<Product[]> {
    const [rows] = await db.query<ProductRow[]>(`${baseSelect}
      WHERE c.estado = 'ACTIVA' ${includeInactive ? "" : "AND p.estado = 'ACTIVO'"}
      ORDER BY c.nombre, p.nombre
    `);
    return rows.map(mapProduct);
  },

  async findById(id: number, includeInactive = false): Promise<Product | undefined> {
    const [rows] = await db.query<ProductRow[]>(`${baseSelect}
      WHERE p.id_producto = ? AND c.estado = 'ACTIVA' ${includeInactive ? "" : "AND p.estado = 'ACTIVO'"}
      LIMIT 1
    `, [id]);
    return rows[0] ? mapProduct(rows[0]) : undefined;
  },

  async listCategories(): Promise<Category[]> {
    const [rows] = await db.query<CategoryRow[]>(`
      SELECT id_categoria, nombre FROM categoria WHERE estado = 'ACTIVA' ORDER BY nombre
    `);
    return rows.map((row) => ({ id: row.id_categoria, nombre: row.nombre }));
  },

  async create(data: { categoriaId: number; nombre: string; descripcion?: string; precio: number }): Promise<number> {
    const [result] = await db.execute<ResultSetHeader>(`
      INSERT INTO producto(id_categoria, nombre, descripcion, precio, estado)
      VALUES (?, ?, ?, ?, 'ACTIVO')
    `, [data.categoriaId, data.nombre, data.descripcion || null, data.precio]);
    return result.insertId;
  },

  async update(id: number, data: { categoriaId: number; nombre: string; descripcion?: string; precio: number; estado: "ACTIVO" | "INACTIVO" }): Promise<void> {
    await db.execute(`
      UPDATE producto
      SET id_categoria = ?, nombre = ?, descripcion = ?, precio = ?, estado = ?
      WHERE id_producto = ?
    `, [data.categoriaId, data.nombre, data.descripcion || null, data.precio, data.estado, id]);
  },

  async saveImage(id: number, buffer: Buffer, mime: string): Promise<void> {
    await db.execute(`
      UPDATE producto SET imagen_data = ?, imagen_mime = ?, imagen_url = NULL WHERE id_producto = ?
    `, [buffer, mime, id]);
  },

  async removeImage(id: number): Promise<void> {
    await db.execute(`UPDATE producto SET imagen_data = NULL, imagen_mime = NULL, imagen_url = NULL WHERE id_producto = ?`, [id]);
  },

  async getImage(id: number): Promise<{ data: Buffer; mime: string } | undefined> {
    const [rows] = await db.query<ImageRow[]>(`
      SELECT imagen_data, imagen_mime FROM producto WHERE id_producto = ? LIMIT 1
    `, [id]);
    const row = rows[0];
    if (!row?.imagen_data) return undefined;
    return { data: row.imagen_data, mime: row.imagen_mime || 'image/jpeg' };
  },
};
