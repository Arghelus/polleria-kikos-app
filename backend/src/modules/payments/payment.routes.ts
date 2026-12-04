import { Router } from "express"; import { requireAuth,allowRoles } from "../../middlewares/auth.middleware"; import { createPayment,listPayments,paymentCallback } from "./payment.controller";
const router=Router();router.post("/callback",paymentCallback);router.use(requireAuth);router.get("/:id",listPayments);router.post("/:id",allowRoles("CLIENTE"),createPayment);export default router;
