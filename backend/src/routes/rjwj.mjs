// =====================================================================
// routes/rjwj.mjs - ROUTEUR DE L'EQUIPE RJWJ : monte sous /api/rjwj
//
// server.js branche deja ce fichier (app.use("/api/rjwj", ...)) :
// l'equipe ne modifie JAMAIS server.js. Chaque membre ajoute ici
// l'import et la ligne router.use() de son entite.
//
// Exemple, pour l'entite albums (fichier routes/rjwj_albums.mjs) :
//   import albumsRouter from "./rjwj_albums.mjs";
//   router.use("/albums", albumsRouter);      ->  /api/rjwj/albums
//
// Tant qu'aucune entite n'est branchee, /api/rjwj/... repond 404
// « la route est invalide » : le routeur vide laisse passer la requete.
// =====================================================================

import { Router } from "express";
import utilisateurRouter from "./rjwj_utilisateur.mjs";
import droitsRouter from "./rjwj_droits.mjs";
import albumsRouter from "./rjwj_albums.mjs";

const router = Router();

// Entites de l'equipe : une ligne import + une ligne router.use() chacune
router.use("/droits", droitsRouter);   // -> /api/rjwj/droits
router.use("/albums", albumsRouter) // -> api/rjwj/albums
router.use("/utilisateurs", utilisateurRouter); // -> api/rjwj/utilisateurs

export default router;

