// =====================================================================
// controllers/rjwj_utilisateur.mjs - GABARIT : lit req, valide, choisit le code HTTP
//
// Aucun SQL ici : il reste dans models/rjwj_utilisateur.mjs.
// Pas de try/catch : Express 5 envoie une promesse rejetee (ou une
// ErreurApi lancee) au middleware d'erreur de server.js.
// =====================================================================

import logger from "../lib/logger.mjs";
import { ErreurApi } from "../lib/erreurs.mjs";
import {
  getUtilisateur,
  insertUtilisateur,
  updateUtilisateur,
  deleteUtilisateur,
} from "../models/rjwj_utilisateur.mjs";

// Le code HTTP vient du document JSON:API retourne par utilisateur_api :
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

// /api/rjwj/utilisateurs/abc : 400 plutot qu'une erreur Oracle (ORA-06502 -> 500)
function idValide(id) {
  if (!/^\d+$/.test(id ?? "")) {
    throw new ErreurApi(400, "Paramètres invalides",
      "L'id de l'utilisateur doit être un entier positif.", "-1");
  }
  return Number(id);
}

function corpsValide(body) {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    throw new ErreurApi(400, "Paramètre utilisateur invalide",
      "Le corps de la requête doit être un objet JSON.", "-1");
  }
  return body;
}

// GET /api/rjwj/utilisateurs et GET /api/rjwj/utilisateurs/:id
// req.params.id est undefined sur /api/rjwj/utilisateurs : getUtilisateur() renvoie la liste.
export async function lireUtilisateur(req, res) {
  const id = req.params.id === undefined ? undefined : idValide(req.params.id);
  repondre(res, await getUtilisateur(id));
}

// POST /api/rjwj/utilisateurs : req.body est deja converti par express.json()
export async function creerUtilisateur(req, res) {
  repondre(res, await insertUtilisateur(corpsValide(req.body)), 201);
}

// PUT /api/rjwj/utilisateurs/:id (et PUT /api/rjwj/utilisateurs, sans id : 400)
export async function modifierUtilisateur(req, res) {
  const id = idValide(req.params.id);
  repondre(res, await updateUtilisateur(id, corpsValide(req.body)));
}

// DELETE /api/rjwj/utilisateurs/:id
export async function supprimerUtilisateur(req, res) {
  repondre(res, await deleteUtilisateur(idValide(req.params.id)));
}
