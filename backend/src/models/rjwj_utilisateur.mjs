// =====================================================================
// models/utilisateurs.mjs - GABARIT : acces aux donnees des utilisateurs
//
// Le paquetage utilisateur_api est installe dans le schema RJWJ.
// Chaque fonction retourne un VARCHAR2 au format JSON:API.
//
// EQUIPES : votre TAPI est dans le schema de votre equipe. Qualifiez
// chaque appel par ce schema, par exemple :
//   BEGIN :reto := bibli.membre_tapi.get_membre(:id_membre); END;
// Les noms de liaison (:marque) sont libres : l'appel est positionnel.
//
// Comme models/cours.mjs, ce fichier ne connait PAS HTTP.
// =====================================================================

import { appelerTapi } from "../lib/tapi.mjs";

/**
 * Recupere un utilisateur par son ID, ou tous les utilisateurs si l'ID est absent.
 * @param {number} [idUtilisateur] - undefined pour GET /api/rjwj/utilisateurs
 */   
export function getUtilisateur(idUtilisateur) {
  return appelerTapi(
    `BEGIN :reto := rjwj.utilisateur_api.get_utilisateur(:id_utilisateur); END;`,
    { id_utilisateur: idUtilisateur ?? null }
  );
}

/**
 * Insere un nouvel utilisateur.
 * @param {Object} utilisateur - A COMPLETER : { NOM, PRENOM, COURRIEL, ADRESSE, TYPE_UTILISATEUR}
 */
export function insertUtilisateur(utilisateur) {
  return appelerTapi(
    `BEGIN
       :reto := rjwj.utilisateur_api.ins_utilisateur(:nom, :prenom, :courriel, :adresse, :type_utilisateur, :test);
     END;`,
    {
      nom: utilisateur.NOM,
      prenom: utilisateur.PRENOM,
      courriel: utilisateur.COURRIEL,
      adresse: utilisateur.ADRESSE,
      type_utilisateur: utilisateur.TYPE_UTILISATEUR,
      test: "N",
    },
    { commit: true }
  );
}

/**
 * Met a jour un utilisateur.
 * @param {number} idUtilisateur - ID de l'utilisateur a modifier
 * @param {Object} utilisateur   - A COMPLETER : { NOM, PRENOM, COURRIEL, ADRESSE, TYPE_UTILISATEUR}
 */
export function updateUtilisateur(idUtilisateur, utilisateur) {
  return appelerTapi(
    `BEGIN
       :reto := rjwj.utilisateur_api.upd_utilisateur(:id_utilisateur, :nom, :prenom, :courriel, :adresse, :type_utilisateur, :test);
     END;`,
    {
      id_utilisateur: idUtilisateur,
      nom: utilisateur.NOM,
      prenom: utilisateur.PRENOM,
      courriel: utilisateur.COURRIEL,
      adresse: utilisateur.ADRESSE,
      type_utilisateur: utilisateur.TYPE_UTILISATEUR,
      test: "N",
    },
    { commit: true }
  );
}

/**
 * Supprime un utilisateur.
 * @param {number} idUtilisateur - ID de l'utilisateur a supprimer
 */
export function deleteUtilisateur(idUtilisateur) {
  return appelerTapi(
    `BEGIN :reto := rjwj.utilisateur_api.del_utilisateur(:id_utilisateur, :test); END;`,
    { id_utilisateur: idUtilisateur, test: "N" },
    { commit: true }
  );
}
