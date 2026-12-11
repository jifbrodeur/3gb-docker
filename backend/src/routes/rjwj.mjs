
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
import utilisateurRouter from "./rjwj_utilisateur.mjs";
import droitsRouter from "./rjwj_droits.mjs";
import albumsRouter from "./rjwj_albums.mjs";

const router = Router();

// Entites de l'equipe : une ligne import + une ligne router.use() chacune
router.use("/droits", droitsRouter);   // -> /api/rjwj/droits
router.use("/albums", albumsRouter) // -> api/rjwj/albums
router.use("/utilisateurs", utilisateurRouter); // -> api/rjwj/utilisateurs
router.use("/historique_inventaire", historiqueInventaireRouter);

export default router;

