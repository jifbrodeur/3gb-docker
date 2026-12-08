// =====================================================================
// routes/rjwj_droits.mjs - verbe HTTP + URL -> controleur
//
// Branche dans routes/rjwj.mjs (routeur de l'equipe), sous /api/rjwj :
//   GET    /api/rjwj/droits      -> getDroits()
//   GET    /api/rjwj/droits/5    -> getDroits(5)
//   POST   /api/rjwj/droits      -> insertDroit(body)
//   PUT    /api/rjwj/droits/5    -> updateDroit(5, body)
//   PUT    /api/rjwj/droits      -> 400 : id requis
//   DELETE /api/rjwj/droits/5    -> deleteDroit(5)
// =====================================================================

import { Router } from "express";
import * as ctrl from "../controllers/rjwj_droits.mjs";

const router = Router();

router.get("/",       ctrl.lireDroits);
router.get("/:id",    ctrl.lireDroits);
router.post("/",      ctrl.creerDroit);
router.put("/:id",    ctrl.modifierDroit);
router.put("/",       ctrl.modifierDroit);
router.delete("/:id", ctrl.supprimerDroit);

export default router;
