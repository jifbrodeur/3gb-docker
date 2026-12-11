
 // =====================================================================
 // models/rjwj_historique_inventaire.mjs - GABARIT : acces aux donnees de l'historique_inventaire
 //
 // A COMPLETER : ce fichier suppose une table HISTORIQUE_INVENTAIRE et un paquetage
 // historique_inventaire_api qui suivent le meme contrat que cours_tapi (chaque
 // fonction retourne un VARCHAR2 au format JSON:API).
 //
 // EQUIPES : votre TAPI est dans le schema de votre equipe. Qualifiez
 // chaque appel par ce schema, par exemple :
 //   BEGIN :reto := rjwj.historique_inventaire_api.get_historique_inventaire(:id_action_inventaire); END;
 // Les noms de liaison (:id_action_inventaire) sont libres : l'appel est positionnel.
 //
 // Comme models/cours.mjs, ce fichier ne connait PAS HTTP.
 // =====================================================================

import { appelerTapi } from "../lib/tapi.mjs";

/**
 * Recupere une action de l'historique_inventaire par son ID, ou toutes les actions si l'ID est absent.
 * @param {number} [id_action_inventaire] - undefined pour GET /api/rjwj/historique_inventaire
 */
export function get_historique_inventaire(id_action_inventaire, limite, debut, taille) {
  return appelerTapi(
    `BEGIN
       :reto := rjwj.historique_inventaire_api.get_historique_inventaire(
         :id_action_inventaire, :limite, :debut, :taille
       );
     END;`,
    {
      id_action_inventaire: id_action_inventaire ?? null,
      limite: limite ?? 25,
      debut: debut ?? 0,
      taille: taille ?? 25,
    }
  );
}

/**
 * Insere une nouvelle action dans l'historique_inventaire.
 * @param {Object} historique_inventaire - { DATE_AJOUT, ID_UTILISATEUR, ID_ALBUM }
 */
export function insert_historique_inventaire(historique_inventaire) {
  return appelerTapi(
    `BEGIN
       :reto := rjwj.historique_inventaire_api.ins_historique_inventaire(
         TO_DATE(:date_ajout, 'YYYY-MM-DD"T"HH24:MI:SS'),
         :id_utilisateur,
         :id_album,
         :test
       );
     END;`,
    {
      date_ajout: historique_inventaire.DATE_AJOUT,
      id_utilisateur: historique_inventaire.ID_UTILISATEUR,
      id_album: historique_inventaire.ID_ALBUM,
      test: "N",
    },
    { commit: true }
  );
}

/**
 * Met a jour une action dans l'historique_inventaire.
 * @param {number} id_action_inventaire - ID de l'action a modifier
 * @param {Object} historique_inventaire - { DATE_AJOUT, ID_UTILISATEUR, ID_ALBUM }
 */
export function update_historique_inventaire(id_action_inventaire, historique_inventaire) {
  return appelerTapi(
    `BEGIN
       :reto := rjwj.historique_inventaire_api.upd_historique_inventaire(
         :id_action_inventaire,
          TO_DATE(:date_ajout, 'YYYY-MM-DD"T"HH24:MI:SS'),
          :id_utilisateur,
          :id_album,
          :test
       );
     END;`,
    {
      id_action_inventaire: id_action_inventaire,
      date_ajout: historique_inventaire.DATE_AJOUT,
      id_utilisateur: historique_inventaire.ID_UTILISATEUR,
      id_album: historique_inventaire.ID_ALBUM,
      test: "N",
    },
    { commit: true }
  );
}

/**
 * Supprime une action de l'historique_inventaire.
 * @param {number} id_action_inventaire - ID de l'action a supprimer
 */
export function delete_historique_inventaire(id_action_inventaire) {
  return appelerTapi(
    `BEGIN :reto := rjwj.historique_inventaire_api.del_historique_inventaire(:id_action_inventaire, :test); END;`,
    { id_action_inventaire: id_action_inventaire, test: "N" },
    { commit: true }
  );
}
