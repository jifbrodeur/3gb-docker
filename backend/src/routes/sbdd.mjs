// =====================================================================
// routes/sbdd.mjs - ROUTEUR DE L'EQUIPE SBDD : monte sous /api/sbdd
//
// server.js branche deja ce fichier (app.use("/api/sbdd", ...)) :
// l'equipe ne modifie JAMAIS server.js. Chaque membre ajoute ici
// l'import et la ligne router.use() de son entite.
//
// Exemple, pour l'entite produits (fichier routes/sbdd_produits.mjs) :
//   import produitsRouter from "./sbdd_produits.mjs";
//   router.use("/produits", produitsRouter);      ->  /api/sbdd/produits
//
// Tant qu'aucune entite n'est branchee, /api/sbdd/... repond 404
// « la route est invalide » : le routeur vide laisse passer la requete.
// =====================================================================

import { Router } from "express";
import commandesRouter from "./sbdd_commandes.mjs";

const router = Router();

router.use("/commandes", commandesRouter);

export default router;
