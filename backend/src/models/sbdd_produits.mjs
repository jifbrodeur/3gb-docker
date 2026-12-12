// =====================================================================
// models/sbdd_produits.mjs - acces aux donnees des produits (equipe SBDD)
//
// Copie de models/voitures.mjs adaptee a produits_tapi.
// Ne connait PAS HTTP : ni req, ni res, ni code de statut. Chaque
// fonction appelle sbdd.produits_tapi et retourne le document JSON:API
// qu'elle produit (le code HTTP est choisi par la TAPI).
//
// L'API se connecte avec app3gb : chaque appel est donc qualifie par le
// schema de l'equipe (sbdd.produits_tapi). L'appel PL/SQL est positionnel :
// l'ordre des liaisons suit celui des parametres de la TAPI. Les noms de
// liaison (:categorie_id_categorie) sont en ASCII et correspondent
// exactement aux cles de l'objet de liaisons.
//
// Cles du corps JSON lues ici (en majuscules, comme pour cours) :
//   PRIX, QTE_DISPO, DESCRIPTION, CATEGORIE_ID_CATEGORIE, NOM
// =====================================================================

import { appelerTapi } from "../lib/tapi.mjs";

/**
 * Recupere un produit par son ID, ou une page de produits si l'ID est absent.
 * @param {number} [idProduit] - undefined pour GET /api/sbdd/produits
 * @param {number} [debut=0]   - decalage (offset) de la pagination
 * @param {number} [taille=25] - nombre de produits par page
 */
export function getProduits(idProduit, debut = 0, taille = 25) {
  return appelerTapi(
    `BEGIN :reto := sbdd.produits_tapi.get_produit(:id_produit, :debut, :taille); END;`,
    // null : produits_tapi.get_produit retourne alors tous les produits
    { id_produit: idProduit ?? null, debut: debut ?? 0, taille: taille ?? 25 }
  );
}

/**
 * Insere un nouveau produit.
 * @param {Object} produit - { PRIX, QTE_DISPO, DESCRIPTION, CATEGORIE_ID_CATEGORIE, NOM }
 */
export function insertProduit(produit) {
  return appelerTapi(
    `BEGIN
       :reto := sbdd.produits_tapi.ins_produit(:prix, :qte_dispo, :description, :categorie_id_categorie, :nom, :test);
     END;`,
    {
      prix: produit.PRIX ?? null,
      qte_dispo: produit.QTE_DISPO ?? null,
      description: produit.DESCRIPTION ?? null,
      categorie_id_categorie: produit.CATEGORIE_ID_CATEGORIE ?? null,
      nom: produit.NOM ?? null,
      test: "N",
    },
    { commit: true }
  );
}

/**
 * Met a jour un produit (les attributs absents restent inchanges).
 * @param {number} idProduit - ID du produit a modifier
 * @param {Object} produit   - { PRIX, QTE_DISPO, DESCRIPTION, CATEGORIE_ID_CATEGORIE, NOM }
 */
export function updateProduit(idProduit, produit) {
  return appelerTapi(
    `BEGIN
       :reto := sbdd.produits_tapi.upd_produit(:id_produit, :prix, :qte_dispo, :description, :categorie_id_categorie, :nom, :test);
     END;`,
    {
      id_produit: idProduit,
      prix: produit.PRIX ?? null,
      qte_dispo: produit.QTE_DISPO ?? null,
      description: produit.DESCRIPTION ?? null,
      categorie_id_categorie: produit.CATEGORIE_ID_CATEGORIE ?? null,
      nom: produit.NOM ?? null,
      test: "N",
    },
    { commit: true }
  );
}

/**
 * Supprime un produit.
 * @param {number} idProduit - ID du produit a supprimer
 */
export function deleteProduit(idProduit) {
  return appelerTapi(
    `BEGIN :reto := sbdd.produits_tapi.del_produit(:id_produit, :test); END;`,
    { id_produit: idProduit, test: "N" },
    { commit: true }
  );
}
