// =====================================================================
// routes/sbdd_produits.mjs - verbe HTTP + URL -> controleur (produits)
//
// Branche dans routes/sbdd.mjs (routeur de l'equipe) :
//   GET    /api/sbdd/produits      -> lireProduits()
//   GET    /api/sbdd/produits/5    -> lireProduits(5)
//   POST   /api/sbdd/produits      -> creerProduit(body)
//   PUT    /api/sbdd/produits/5    -> modifierProduit(5, body)
//   PUT    /api/sbdd/produits      -> 400 : id requis
//   DELETE /api/sbdd/produits/5    -> supprimerProduit(5)
// =====================================================================

import { Router } from "express";
import * as ctrl from "../controllers/sbdd_produits.mjs";

const router = Router();

router.get("/",       ctrl.lireProduits);
router.get("/:id",    ctrl.lireProduits);
router.post("/",      ctrl.creerProduit);
router.put("/:id",    ctrl.modifierProduit);
router.put("/",       ctrl.modifierProduit);
router.delete("/:id", ctrl.supprimerProduit);

export default router;
