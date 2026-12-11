CREATE OR REPLACE package test_commande_tapi
is

   --%suite(Tests unitaires de COMMANDE_tapi)
   --%suitepath(alltests)
   --%rollback(manual)

   --%aftereach
   procedure rollback_apres_test;

   --%test(Insertion et lecture d'une commande valide)
   procedure test_ins_get;
   --%test(Insertion avec colonne obligatoire NULL -> 400)
   procedure test_ins_null;
   --%test(Insertion avec prix <= 0 ou date invalide -> 400)
   procedure test_ins_invalide;
   --%test(Insertion avec utilisateur inexistant -> 404)
   procedure test_ins_user_inexistant;

   --%test(Lecture sans ID -> liste 200)
   procedure test_get_null;
   --%test(Lecture d'une commande inexistante -> 404)
   procedure test_get_non_trouve;

   --%test(Mise à jour valide d'une commande)
   procedure test_upd;
   --%test(Mise à jour avec ID NULL ou valeurs invalides -> 400)
   procedure test_upd_invalide;
   --%test(Mise à jour d'une commande ou utilisateur inexistant -> 404)
   procedure test_upd_non_trouve;

   --%test(Suppression valide d'une commande)
   procedure test_del;
   --%test(Suppression avec ID NULL -> 400)
   procedure test_del_null;
   --%test(Suppression d'une commande inexistante -> 404)
   procedure test_del_non_trouve;
   --%test(Suppression d'une commande ayant des lignes -> 409)
   procedure test_del_avec_lignes;

end test_commande_tapi;
/
SHOW ERRORS;

EXIT;
