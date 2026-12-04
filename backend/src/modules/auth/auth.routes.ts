import { Router } from "express";
import { requireAuth } from "../../middlewares/auth.middleware";
import { completeRegister, login, profile, requestRecoveryCode, requestRegisterCode, resetPassword, verifyRecoveryCode, verifyRegisterCode } from "./auth.controller";
const router=Router();
router.post("/login",login);router.get("/perfil",requireAuth,profile);
router.post("/registro/codigo",requestRegisterCode);router.post("/registro/verificar",verifyRegisterCode);router.post("/registro/completar",completeRegister);
router.post("/recuperacion/codigo",requestRecoveryCode);router.post("/recuperacion/verificar",verifyRecoveryCode);router.post("/recuperacion/restablecer",resetPassword);
export default router;
