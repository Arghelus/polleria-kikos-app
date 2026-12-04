import { z } from "zod";
import { AppError } from "../../core/app-error";
import { productRepository } from "./product.repository";

const productSchema = z.object({
  categoriaId: z.coerce.number().int().positive(),
  nombre: z.string().trim().min(2).max(120),
  descripcion: z.string().trim().max(255).optional().default(""),
  precio: z.coerce.number().min(0),
  estado: z.enum(["ACTIVO", "INACTIVO"]).optional().default("ACTIVO"),
});

export const productService = {
  async list(category?: string, search?: string, includeInactive = false) {
    let products = await productRepository.findAll(includeInactive);
    if (category) products = products.filter((item) => item.categoria.toLowerCase() === category.toLowerCase());
    if (search) products = products.filter((item) => item.nombre.toLowerCase().includes(search.toLowerCase()));
    return products;
  },

  async categories() {
    return productRepository.listCategories();
  },

  async create(input: unknown) {
    const data = productSchema.parse(input);
    const id = await productRepository.create(data);
    return productRepository.findById(id, true);
  },

  async update(id: number, input: unknown) {
    const existing = await productRepository.findById(id, true);
    if (!existing) throw new AppError(404, "El producto no existe");
    const data = productSchema.parse(input);
    await productRepository.update(id, data);
    return productRepository.findById(id, true);
  },

  async uploadImage(id: number, buffer: Buffer, mime: string) {
    const existing = await productRepository.findById(id, true);
    if (!existing) throw new AppError(404, "El producto no existe");
    if (!buffer.length) throw new AppError(400, "Selecciona una imagen");
    if (!['image/jpeg', 'image/png', 'image/webp'].includes(mime)) {
      throw new AppError(400, "Formato no permitido. Usa JPG, PNG o WEBP");
    }
    if (buffer.length > 2 * 1024 * 1024) throw new AppError(413, "La imagen no puede superar 2 MB");
    await productRepository.saveImage(id, buffer, mime);
    return productRepository.findById(id, true);
  },

  async removeImage(id: number) {
    const existing = await productRepository.findById(id, true);
    if (!existing) throw new AppError(404, "El producto no existe");
    await productRepository.removeImage(id);
  },
};
