// =====================================================================
// models/rjwj_droits.mjs - acces aux donnees des droits (equipe RJWJ)
//
// Chaque fonction appelle une fonction de la TAPI droit_api, qui est dans
// le schema rjwj : l'appel est donc qualifie par ce schema (rjwj.droit_api),
// car l'API se connecte avec le compte app3gb.
// Les noms de liaison (:nom_droit) sont libres : l'appel est positionnel.
//
// Comme models/cours.mjs, ce fichier ne connait PAS HTTP.
// =====================================================================

import { appelerTapi } from "../lib/tapi.mjs";

/**
 * Recupere un droit par son ID, ou tous les droits si l'ID est absent.
 * @param {number} [idDroit] - undefined pour GET /api/rjwj/droits
 */
export function getDroits(idDroit) {
  return appelerTapi(
    `BEGIN :reto := rjwj.droit_api.get_droit(:id_droit); END;`,
    { id_droit: idDroit ?? null }
  );
}

/**
 * Insere un nouveau droit.
 * @param {Object} droit - { NOM_DROIT, DESCRIPTION }
 */
export function insertDroit(droit) {
  return appelerTapi(
    `BEGIN
       :reto := rjwj.droit_api.ins_droit(:nom_droit, :description, :test);
     END;`,
    {
      nom_droit: droit.NOM_DROIT ?? null,
      description: droit.DESCRIPTION ?? null,
      test: "N",
    },
    { commit: true }
  );
}

/**
 * Met a jour un droit.
 * @param {number} idDroit - ID du droit a modifier
 * @param {Object} droit   - { NOM_DROIT, DESCRIPTION }
 */
export function updateDroit(idDroit, droit) {
  return appelerTapi(
    `BEGIN
       :reto := rjwj.droit_api.upd_droit(:id_droit, :nom_droit, :description, :test);
     END;`,
    {
      id_droit: idDroit,
      nom_droit: droit.NOM_DROIT ?? null,
      description: droit.DESCRIPTION ?? null,
      test: "N",
    },
    { commit: true }
  );
}

/**
 * Supprime un droit.
 * @param {number} idDroit - ID du droit a supprimer
 */
export function deleteDroit(idDroit) {
  return appelerTapi(
    `BEGIN :reto := rjwj.droit_api.del_droit(:id_droit, :test); END;`,
    { id_droit: idDroit, test: "N" },
    { commit: true }
  );
}
