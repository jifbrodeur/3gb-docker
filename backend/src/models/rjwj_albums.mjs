// =====================================================================
// models/rjwj_albums.mjs - acces aux donnees des albums (couche « modele »)
//
// Ne connait PAS HTTP : ni req, ni res, ni code de statut. Chaque
// fonction appelle album_api et retourne le document JSON:API qu'elle
// produit. Les cas d'erreur sont lances (throw) par appelerTapi().
// =====================================================================

import { appelerTapi } from "../lib/tapi.mjs";

/**
 * Recupere un album par son ID, ou tous les album si l'ID est absent.
 * @param {number} [idAlbum] - undefined pour GET /api/rjwj/album
 */
export function getAlbums(idAlbum) {
  return appelerTapi(
    `BEGIN :reto := rjwj.album_api.get_album(:id_album); END;`,
    // null : album_api.get_album retourne tous les album
    { id_album: idAlbum ?? null }
  );
}

/**
 * Insere un nouveau album.
 * @param {Object} album - { TITRE, ARTISTE, ANNEE_SORTIE, ID_GENRE, FORMAT, STATUT_DISPO }
 */
export function insertAlbum(album) {
  return appelerTapi(
    `BEGIN
       :reto := rjwj.album_api.ins_album(:titre, :artiste, TO_DATE(:annee_sortie, 'YYYY-MM-DD'), :id_genre, :format, :statut_dispo, :test);
     END;`,
    {
      titre:          album.TITRE,
      artiste:        album.ARTISTE,
      annee_sortie:   album.ANNEE_SORTIE,
      id_genre:       album.ID_GENRE,
      format:         album.FORMAT,
      statut_dispo:   album.STATUT_DISPO,
      test: "N",
    },
    { commit: true }
  );
}

/**
 * Met a jour un album (les attributs absents restent inchanges).
 * @param {number} idAlbum - ID de l'album a modifier
 * @param {Object} album   - { TITRE, ARTISTE, ANNEE_SORTIE, ID_GENRE, FORMAT, STATUT_DISPO }
 */
export function updateAlbum(idAlbum, album) {
  return appelerTapi(
    `BEGIN
       :reto := rjwj.album_api.upd_album(:id_album, :titre, :artiste, TO_DATE(:annee_sortie, 'YYYY-MM-DD'), :id_genre, :format, :statut_dispo, :test);
     END;`,
    {
      id_album:       idAlbum,
      titre:          album.TITRE ?? null,
      artiste:        album.ARTISTE ?? null,
      annee_sortie:   album.ANNEE_SORTIE ?? null,
      id_genre:       album.ID_GENRE ?? null,
      format:         album.FORMAT ?? null,
      statut_dispo:   album.STATUT_DISPO ?? null,
      test: "N",
    },
    { commit: true }
  );
}

/**
 * Supprime un album.
 * @param {number} idAlbum - ID du album a supprimer
 */
export function deleteAlbum(idAlbum) {
  return appelerTapi(
    `BEGIN :reto := rjwj.album_api.del_album(:id_album, :test); END;`,
    { id_album: idAlbum, test: "N" },
    { commit: true }
  );
}
