import { appelerTapi } from "../lib/tapi.mjs";

export function getCommandes(idCommande) {
  return appelerTapi(
    `BEGIN :reto := sbdd.commande_tapi.get_commande(:id_commande); END;`,
    { id_commande: idCommande ?? null }
  );
}

export function insertCommande(commande) {
  return appelerTapi(
    `BEGIN
       :reto := sbdd.commande_tapi.ins_commande(
                  :prix_total,
                  TO_DATE(:date_livraison, 'YYYY-MM-DD'),
                  :status,
                  :utilisateur_id_user,
                  TO_DATE(:date_creation, 'YYYY-MM-DD'),
                  :test);
     END;`,
    {
      prix_total: commande.PRIX_TOTAL ?? null,
      date_livraison: commande.DATE_LIVRAISON ?? null,
      status: commande.STATUS ?? null,
      utilisateur_id_user: commande.UTILISATEUR_ID_USER ?? null,
      date_creation: commande.DATE_CREATION ?? null,
      test: "N",
    },
    { commit: true }
  );
}

export function updateCommande(idCommande, commande) {
  return appelerTapi(
    `BEGIN
       :reto := sbdd.commande_tapi.upd_commande(
                  :id_commande,
                  :prix_total,
                  TO_DATE(:date_livraison, 'YYYY-MM-DD'),
                  :status,
                  :utilisateur_id_user,
                  TO_DATE(:date_creation, 'YYYY-MM-DD'),
                  :test);
     END;`,
    {
      id_commande: idCommande,
      prix_total: commande.PRIX_TOTAL ?? null,
      date_livraison: commande.DATE_LIVRAISON ?? null,
      status: commande.STATUS ?? null,
      utilisateur_id_user: commande.UTILISATEUR_ID_USER ?? null,
      date_creation: commande.DATE_CREATION ?? null,
      test: "N",
    },
    { commit: true }
  );
}

export function deleteCommande(idCommande) {
  return appelerTapi(
    `BEGIN :reto := sbdd.commande_tapi.del_commande(:id_commande, :test); END;`,
    { id_commande: idCommande, test: "N" },
    { commit: true }
  );
}
