// =====================================================================
// routes/bibli.mjs - ROUTEUR DE L'EQUIPE BIBLI : monte sous /api/bibli
//
// server.js branche deja ce fichier (app.use("/api/bibli", ...)) :
// l'equipe ne modifie JAMAIS server.js. Chaque membre ajoute ici
// l'import et la ligne router.use() de son entite.
//
// Exemple, pour l'entite membres (fichier routes/bibli_membres.mjs) :
//   import membresRouter from "./bibli_membres.mjs";
//   router.use("/membres", membresRouter);      ->  /api/bibli/membres
//
// Tant qu'aucune entite n'est branchee, /api/bibli/... repond 404
// « la route est invalide » : le routeur vide laisse passer la requete.
// =====================================================================

import { Router } from "express";

const router = Router();

// Entites de l'equipe : une ligne import + une ligne router.use() chacune

export default router;
