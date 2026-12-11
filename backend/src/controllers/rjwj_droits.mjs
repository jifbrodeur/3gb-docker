// =====================================================================
// controllers/rjwj_droits.mjs - lit req, valide, choisit le code HTTP
//
// Aucun SQL ici : il reste dans models/rjwj_droits.mjs.
// Pas de try/catch : Express 5 envoie une promesse rejetee (ou une
// ErreurApi lancee) au middleware d'erreur de server.js.
// =====================================================================

import logger from "../lib/logger.mjs";
import { ErreurApi } from "../lib/erreurs.mjs";
import {
  getDroits,
  insertDroit,
  updateDroit,
  deleteDroit,
} from "../models/rjwj_droits.mjs";

// Le code HTTP vient du document JSON:API retourne par droit_api :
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

// /api/rjwj/droits/abc : 400 plutot qu'une erreur Oracle (ORA-06502 -> 500)
function idValide(id) {
  if (!/^\d+$/.test(id ?? "")) {
    throw new ErreurApi(400, "Paramètres invalides",
      "L'id du droit doit être un entier positif.", "-1");
  }
  return Number(id);
}

function corpsValide(body) {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    throw new ErreurApi(400, "Paramètre droit invalide",
      "Le corps de la requête doit être un objet JSON.", "-1");
  }
  return body;
}

// GET /api/rjwj/droits et GET /api/rjwj/droits/:id
// req.params.id est undefined sur /api/rjwj/droits : getDroits() renvoie la liste.
export async function lireDroits(req, res) {
  const id = req.params.id === undefined ? undefined : idValide(req.params.id);
  repondre(res, await getDroits(id));
}

// POST /api/rjwj/droits : req.body est deja converti par express.json()
export async function creerDroit(req, res) {
  repondre(res, await insertDroit(corpsValide(req.body)), 201);
}

// PUT /api/rjwj/droits/:id (et PUT /api/rjwj/droits, sans id : 400)
export async function modifierDroit(req, res) {
  const id = idValide(req.params.id);
  repondre(res, await updateDroit(id, corpsValide(req.body)));
}

// DELETE /api/rjwj/droits/:id
export async function supprimerDroit(req, res) {
  repondre(res, await deleteDroit(idValide(req.params.id)));
}
