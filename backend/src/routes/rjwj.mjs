
// =====================================================================
// routes/rjwj.mjs - ROUTEUR DE L'EQUIPE RJWJ : monte sous /api/rjwj
//
// server.js branche deja ce fichier (app.use("/api/rjwj", ...)) :
// l'equipe ne modifie JAMAIS server.js. Chaque membre ajoute ici
// l'import et la ligne router.use() de son entite.
//
// Entite historique_inventaire :
//   GET    /api/rjwj/historique_inventaire
//   GET    /api/rjwj/historique_inventaire/5
//   POST   /api/rjwj/historique_inventaire
//   PUT    /api/rjwj/historique_inventaire/5
//   DELETE /api/rjwj/historique_inventaire/5
// =====================================================================

import { Router } from "express";
import historiqueInventaireRouter from "./rjwj_historique_inventaire.mjs";

const router = Router();

// Entites de l'equipe
router.use("/historique_inventaire", historiqueInventaireRouter);

export default router;
