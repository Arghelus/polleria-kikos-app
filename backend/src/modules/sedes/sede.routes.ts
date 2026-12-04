import { Router } from "express";
import { listSedes, nearestSedes } from "./sede.controller";
const router=Router();
router.get("/", listSedes);
router.get("/cercanas", nearestSedes);
export default router;
