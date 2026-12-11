// =====================================================================
// routes/rjwj_albums.mjs - associe un verbe HTTP et une URL a une fonction
//
// Le prefixe /api/rjwj/albums est donne une seule fois, dans server.js.
// Pour /api/albums/5, Express place "5" dans req.params.id.
// Les requetes OPTIONS (pre-vol CORS) sont traitees par cors().
//
//   GET    /api/albums      -> getAlbums()
//   GET    /api/albums/5    -> getAlbums(5)
//   POST   /api/albums      -> insertAlbum(body)
//   PUT    /api/albums/5    -> updateAlbum(5, body)
//   PUT    /api/albums      -> 400 : id requis
//   DELETE /api/albums/5    -> deleteAlbum(5)
// =====================================================================

import { Router } from "express";
import * as ctrl from "../controllers/rjwj_albums.mjs";

const router = Router();

router.get("/",       ctrl.lireAlbums);
router.get("/:id",    ctrl.lireAlbums);
router.post("/",      ctrl.creerAlbum);
router.put("/:id",    ctrl.modifierAlbum);
// PUT sans id : le controleur repond 400 (id requis)
// au lieu de 404 « route invalide »
router.put("/",       ctrl.modifierAlbum);
router.delete("/:id", ctrl.supprimerAlbum);

export default router;
