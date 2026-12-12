// =====================================================================
// controllers/sbdd_produits.mjs - lit req, valide, choisit le code HTTP
//
// Copie de controllers/voitures.mjs adaptee aux produits.
// Aucun SQL ici : il reste dans models/sbdd_produits.mjs.
// Pas de try/catch : Express 5 envoie une promesse rejetee (ou une
// ErreurApi lancee) au middleware d'erreur de server.js.
// =====================================================================

import logger from "../lib/logger.mjs";
import { ErreurApi } from "../lib/erreurs.mjs";
import {
  getProduits,
  insertProduit,
  updateProduit,
  deleteProduit,
} from "../models/sbdd_produits.mjs";

// Le code HTTP vient du document JSON:API retourne par sbdd.produits_tapi :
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

// /api/sbdd/produits/abc : 400 plutot qu'une erreur Oracle (ORA-06502 -> 500)
function idValide(id) {
  if (!/^\d+$/.test(id ?? "")) {
    throw new ErreurApi(400, "Paramètres invalides",
      "L'id du produit doit être un entier positif.", "-1");
  }
  return Number(id);
}

function corpsValide(body) {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    throw new ErreurApi(400, "Paramètre produit invalide",
      "Le corps de la requête doit être un objet JSON.", "-1");
  }
  return body;
}

// ?debut=0&taille=4 : entiers positifs, sinon 400
function entierQuery(valeur, nom, defaut, min) {
  if (valeur === undefined) return defaut;
  if (!/^\d+$/.test(valeur) || Number(valeur) < min) {
    throw new ErreurApi(400, "Paramètres de pagination invalides",
      `${nom} doit être un entier >= ${min}.`, "-1");
  }
  return Number(valeur);
}

// GET /api/sbdd/produits et GET /api/sbdd/produits/:id
// req.params.id est undefined sur la liste : getProduits() renvoie une page.
export async function lireProduits(req, res) {
  const id = req.params.id === undefined ? undefined : idValide(req.params.id);
  const debut = entierQuery(req.query.debut, "debut", 0, 0);
  const taille = entierQuery(req.query.taille, "taille", 25, 1);
  repondre(res, await getProduits(id, debut, taille));
}

// POST /api/sbdd/produits : req.body est deja converti par express.json()
export async function creerProduit(req, res) {
  repondre(res, await insertProduit(corpsValide(req.body)), 201);
}

// PUT /api/sbdd/produits/:id (et PUT /api/sbdd/produits, sans id : 400)
export async function modifierProduit(req, res) {
  const id = idValide(req.params.id);
  repondre(res, await updateProduit(id, corpsValide(req.body)));
}

// DELETE /api/sbdd/produits/:id
export async function supprimerProduit(req, res) {
  repondre(res, await deleteProduit(idValide(req.params.id)));
}
