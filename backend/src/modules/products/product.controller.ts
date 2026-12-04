import { NextFunction, Request, Response } from "express";
import { AppError } from "../../core/app-error";
import { productRepository } from "./product.repository";
import { productService } from "./product.service";

function withImagePath(req: Request, product: Awaited<ReturnType<typeof productRepository.findById>>) {
  if (!product) return product;
  return {
    ...product,
    imagenUrl: product.tieneImagen ? `/productos/${product.id}/imagen` : product.imagenUrl,
  };
}

export async function listProducts(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const category = typeof req.query.categoria === "string" ? req.query.categoria : undefined;
    const search = typeof req.query.buscar === "string" ? req.query.buscar : undefined;
    const products = await productService.list(category, search, false);
    res.json({ ok: true, productos: products.map((p) => withImagePath(req, p)) });
  } catch (error) { next(error); }
}

export async function listAdminProducts(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const products = await productService.list(undefined, undefined, true);
    res.json({ ok: true, productos: products.map((p) => withImagePath(req, p)) });
  } catch (error) { next(error); }
}

export async function listCategories(_req: Request, res: Response, next: NextFunction): Promise<void> {
  try { res.json({ ok: true, categorias: await productService.categories() }); }
  catch (error) { next(error); }
}

export async function createProduct(req: Request, res: Response, next: NextFunction): Promise<void> {
  try { res.status(201).json({ ok: true, producto: withImagePath(req, await productService.create(req.body)) }); }
  catch (error) { next(error); }
}

export async function updateProduct(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const id = Number(req.params.id);
    if (!Number.isInteger(id)) throw new AppError(400, "Producto inválido");
    res.json({ ok: true, producto: withImagePath(req, await productService.update(id, req.body)) });
  } catch (error) { next(error); }
}

export async function uploadProductImage(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const id = Number(req.params.id);
    if (!Number.isInteger(id)) throw new AppError(400, "Producto inválido");
    const mime = String(req.headers['content-type'] ?? '').split(';')[0];
    const buffer = Buffer.isBuffer(req.body) ? req.body : Buffer.alloc(0);
    res.json({ ok: true, producto: withImagePath(req, await productService.uploadImage(id, buffer, mime)) });
  } catch (error) { next(error); }
}

export async function deleteProductImage(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const id = Number(req.params.id);
    if (!Number.isInteger(id)) throw new AppError(400, "Producto inválido");
    await productService.removeImage(id);
    res.json({ ok: true });
  } catch (error) { next(error); }
}

export async function getProductImage(req: Request, res: Response, next: NextFunction): Promise<void> {
  try {
    const id = Number(req.params.id);
    if (!Number.isInteger(id)) throw new AppError(400, "Producto inválido");
    const image = await productRepository.getImage(id);
    if (!image) throw new AppError(404, "El producto no tiene imagen");
    res.setHeader('Content-Type', image.mime);
    res.setHeader('Cache-Control', 'public, max-age=3600');
    res.send(image.data);
  } catch (error) { next(error); }
}
