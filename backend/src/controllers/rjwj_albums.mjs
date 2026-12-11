// =====================================================================
// controllers/rjwj_album.mjs - lit req, valide, choisit le code HTTP
//
// Aucun SQL ici : il reste dans models/album.mjs.
// Pas de try/catch : Express 5 envoie une promesse rejetee (ou une
// ErreurApi lancee) au middleware d'erreur de server.js.
// =====================================================================

import logger from "../lib/logger.mjs";
import { ErreurApi } from "../lib/erreurs.mjs";
import {
  getAlbums,
  insertAlbum,
  updateAlbum,
  deleteAlbum,
} from "../models/rjwj_albums.mjs";

// Le code HTTP vient du document JSON:API retourne par album_tapi :
// meta.statusCode en cas de succes, errors[0].status sinon.
function codeHttp(doc) {
  if (doc?.meta?.statusCode)
    return Number(doc.meta.statusCode);
  if (doc?.errors?.[0]?.status)
    return Number(doc.errors[0].status);
  return 200;
}

function repondre(res, doc, codeSucces) {
  const code = doc.errors ? codeHttp(doc) : (codeSucces ?? codeHttp(doc));
  logger.log("info", `Code HTTP envoyé: ${code}`);
  res.status(code).json(doc);
}

// /api/rjwj/albums/abc : 400 plutot qu'une erreur Oracle (ORA-06502 -> 500)
function idValide(id) {
  if (!/^\d+$/.test(id ?? "")) {
    throw new ErreurApi(400, "Paramètres invalides",
      "L'id de l'album doit être un entier positif.", "-1");
  }
  return Number(id);
}

function corpsValide(body) {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    throw new ErreurApi(400, "Paramètre album invalide",
      "Le corps de la requête doit être un objet JSON.", "-1");
  }
  return body;
}

// GET /api/rjwj/albums et GET /api/rjwj/albums/:id
// req.params.id est undefined sur /api/rjwj/album : getAlbum() renvoie la liste.
export async function lireAlbums(req, res) {
  const id = req.params.id === undefined ? undefined : idValide(req.params.id);
  repondre(res, await getAlbums(id));
}

// POST /api/rjwj/albums : req.body est deja converti par express.json()
export async function creerAlbum(req, res) {
  repondre(res, await insertAlbum(corpsValide(req.body)), 201);
}

// PUT /api/rjwj/albums/:id (et PUT /api/rjwj/albums, sans id : 400)
export async function modifierAlbum(req, res) {
  const id = idValide(req.params.id);
  repondre(res, await updateAlbum(id, corpsValide(req.body)));
}

// DELETE /api/rjwj/albums/:id
export async function supprimerAlbum(req, res) {
  repondre(res, await deleteAlbum(idValide(req.params.id)));
}
