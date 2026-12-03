// =====================================================================
// routes/accord.mjs - ROUTEUR DE L'EQUIPE ACCORD : monte sous /api/accord
//
// server.js branche deja ce fichier (app.use("/api/accord", ...)) :
// l'equipe ne modifie JAMAIS server.js. Chaque membre ajoute ici
// l'import et la ligne router.use() de son entite.
//
// Exemple, pour l'entite employes (fichier routes/accord_employes.mjs) :
//   import employesRouter from "./accord_employes.mjs";
//   router.use("/employes", employesRouter);      ->  /api/accord/employes
//
// Tant qu'aucune entite n'est branchee, /api/accord/... repond 404
// « la route est invalide » : le routeur vide laisse passer la requete.
// =====================================================================

import { Router } from "express";

const router = Router();

// Entites de l'equipe : une ligne import + une ligne router.use() chacune

export default router;
