import { Router } from "express";
import { allowRoles, requireAuth } from "../../middlewares/auth.middleware";
import { listRiders } from "./user.controller";

const router = Router();
router.use(requireAuth);
router.get("/motorizados", allowRoles("SUPERVISOR", "CEO"), listRiders);
export default router;
