import logger from "../lib/logger.mjs";
import { ErreurApi } from "../lib/erreurs.mjs";
import {
  getCommandes,
  insertCommande,
  updateCommande,
  deleteCommande,
} from "../models/sbdd_commandes.mjs";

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

function idValide(id) {
  if (!/^\d+$/.test(id ?? "")) {
    throw new ErreurApi(400, "Paramètres invalides",
      "L'id de la commande doit être un entier positif.", "-1");
  }
  return Number(id);
}

function corpsValide(body) {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    throw new ErreurApi(400, "Paramètre commande invalide",
      "Le corps de la requête doit être un objet JSON.", "-1");
  }
  return body;
}

export async function lireCommandes(req, res) {
  const id = req.params.id === undefined ? undefined : idValide(req.params.id);
  repondre(res, await getCommandes(id));
}

export async function creerCommande(req, res) {
  repondre(res, await insertCommande(corpsValide(req.body)), 201);
}

export async function modifierCommande(req, res) {
  const id = idValide(req.params.id);
  repondre(res, await updateCommande(id, corpsValide(req.body)));
}

export async function supprimerCommande(req, res) {
  repondre(res, await deleteCommande(idValide(req.params.id)));
}
