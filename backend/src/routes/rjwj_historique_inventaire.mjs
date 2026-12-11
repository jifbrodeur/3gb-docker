// =====================================================================
// routes/rjwj_historique_inventaire.mjs - GABARIT : verbe HTTP + URL -> controleur
//
// Pour l'activer, une fois historique_inventaire_api cree dans la base, ajouter
// dans server.js :
//   import historiqueInventaireRouter from "./routes/rjwj_historique_inventaire.mjs";
//   app.use("/api/rjwj/historique_inventaire", historiqueInventaireRouter);
//
//   GET    /api/rjwj/historique_inventaire      -> get_historique_inventaire()
//   GET    /api/rjwj/historique_inventaire/5    -> get_historique_inventaire(5)
//   POST   /api/rjwj/historique_inventaire      -> insert_historique_inventaire(body)
//   PUT    /api/rjwj/historique_inventaire/5    -> update_historique_inventaire(5, body)
//   PUT    /api/rjwj/historique_inventaire      -> 400 : id requis
//   DELETE /api/rjwj/historique_inventaire/5    -> delete_historique_inventaire(5)
// =====================================================================

import { Router } from "express";
import * as ctrl from "../controllers/rjwj_historique_inventaire.mjs";

const router = Router();

router.get("/",       ctrl.lire_historique_inventaire);
router.get("/:id",    ctrl.lire_historique_inventaire);
router.post("/",      ctrl.creer_historique_inventaire);
router.put("/:id",    ctrl.modifier_historique_inventaire);
router.put("/",       ctrl.modifier_historique_inventaire);
router.delete("/:id", ctrl.supprimer_historique_inventaire);

export default router;