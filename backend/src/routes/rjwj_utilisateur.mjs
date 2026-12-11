// =====================================================================
// routes/rjwj_utilisateur.mjs - GABARIT : verbe HTTP + URL -> controleur
//
// Pour l'activer, une fois rjwj_utilisateur_api cree dans la base, ajouter
// dans server.js :
//   import rjwj_utilisateurRouter from "./routes/rjwj_utilisateur.mjs";
//   app.use("/api/rjwj/utilisateurs", rjwj_utilisateurRouter);
//
//   GET    /api/rjwj/utilisateurs      -> getUtilisateur()
//   GET    /api/rjwj/utilisateurs/5    -> getUtilisateur(5)
//   POST   /api/rjwj/utilisateurs      -> insertUtilisateur(body)
//   PUT    /api/rjwj/utilisateurs/5    -> updateUtilisateur(5, body)
//   PUT    /api/rjwj/utilisateurs      -> 400 : id requis
//   DELETE /api/rjwj/utilisateurs/5    -> deleteUtilisateur(5)
// =====================================================================

import { Router } from "express";
import * as ctrl from "../controllers/rjwj_utilisateur.mjs";

const router = Router();

router.get("/",       ctrl.lireUtilisateur);
router.get("/:id",    ctrl.lireUtilisateur);
router.post("/",      ctrl.creerUtilisateur);
router.put("/:id",    ctrl.modifierUtilisateur);
router.put("/",       ctrl.modifierUtilisateur);
router.delete("/:id", ctrl.supprimerUtilisateur);

export default router;
