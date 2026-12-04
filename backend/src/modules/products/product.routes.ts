import { Router, raw } from "express";
import { allowRoles, requireAuth } from "../../middlewares/auth.middleware";
import {
  createProduct,
  deleteProductImage,
  getProductImage,
  listAdminProducts,
  listCategories,
  listProducts,
  updateProduct,
  uploadProductImage,
} from "./product.controller";

const router = Router();

router.get("/", listProducts);
router.get("/admin/listado", requireAuth, allowRoles("SUPERVISOR", "CEO"), listAdminProducts);
router.get("/admin/categorias", requireAuth, allowRoles("SUPERVISOR", "CEO"), listCategories);
router.get("/:id/imagen", getProductImage);
router.post("/", requireAuth, allowRoles("SUPERVISOR", "CEO"), createProduct);
router.patch("/:id", requireAuth, allowRoles("SUPERVISOR", "CEO"), updateProduct);
router.post("/:id/imagen", requireAuth, allowRoles("SUPERVISOR", "CEO"), raw({ type: ['image/jpeg', 'image/png', 'image/webp'], limit: '2mb' }), uploadProductImage);
router.delete("/:id/imagen", requireAuth, allowRoles("SUPERVISOR", "CEO"), deleteProductImage);

export default router;
