
 // =====================================================================
 // controllers/rjwj_historique_inventaire.mjs - GABARIT : lit req, valide, choisit le code HTTP
 //
 // Aucun SQL ici : il reste dans models/rjwj_historique_inventaire.mjs.
 // Pas de try/catch : Express 5 envoie une promesse rejetee (ou une
 // ErreurApi lancee) au middleware d'erreur de server.js.
 // =====================================================================

import logger from "../lib/logger.mjs";
import { ErreurApi } from "../lib/erreurs.mjs";
import {
  get_historique_inventaire,
  insert_historique_inventaire,
  update_historique_inventaire,
  delete_historique_inventaire,
} from "../models/rjwj_historique_inventaire.mjs";

// Le code HTTP vient du document JSON:API retourne par historique_inventaire_api :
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

// /api/rjwj/historique_inventaire/abc : 400 plutot qu'une erreur Oracle (ORA-06502 -> 500)
function idValide(id) {
  if (!/^\d+$/.test(id ?? "")) {
    throw new ErreurApi(400, "Paramètres invalides",
      "L'id_action_inventaire doit être un entier positif.", "-1");
  }
  return Number(id);
}

function corpsValide(body) {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    throw new ErreurApi(400, "Paramètre historique_inventaire invalide",
      "Le corps de la requête doit être un objet JSON.", "-1");
  }
  return body;
}

// GET /api/rjwj/historique_inventaire et GET /api/rjwj/historique_inventaire/:id
// req.params.id est undefined sur /api/rjwj/historique_inventaire :
// get_historique_inventaire() renvoie la liste.
export async function lire_historique_inventaire(req, res) {
  const id = req.params.id === undefined ? undefined : idValide(req.params.id);
  repondre(res, await get_historique_inventaire(id));
}

// POST /api/rjwj/historique_inventaire : req.body est deja converti par express.json()
export async function creer_historique_inventaire(req, res) {
  repondre(res, await insert_historique_inventaire(corpsValide(req.body)), 201);
}

// PUT /api/rjwj/historique_inventaire/:id (et PUT /api/rjwj/historique_inventaire, sans id : 400)
export async function modifier_historique_inventaire(req, res) {
  const id = idValide(req.params.id);
  repondre(res, await update_historique_inventaire(id, corpsValide(req.body)));
}

// DELETE /api/rjwj/historique_inventaire/:id
export async function supprimer_historique_inventaire(req, res) {
  repondre(res, await delete_historique_inventaire(idValide(req.params.id)));
}
