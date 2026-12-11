
CREATE OR REPLACE PACKAGE historique_inventaire_api_tests IS

   --%suite(test_historique_inventaire_tapi)
   --%suitepath(alltests)
   --%rollback(manual)

   --%test(ins_historique_inventaire normal: insertion d'une action dans l'historique)
   PROCEDURE ins_historique_inventaire;

   --%test(ins_historique_inventaire_null: insertion d'une action avec une date NULL)
   PROCEDURE ins_historique_inventaire_null;

   --%test(get_historique_inventaire normal: extraction d'une action de l'historique)
   PROCEDURE get_historique_inventaire;

   --%test(get_historique_inventaire_inexistant: extraction d'une action inexistante)
   PROCEDURE get_historique_inventaire_inexistant;

   --%test(upd_historique_inventaire normal: modification d'une action dans l'historique)
   PROCEDURE upd_historique_inventaire;

   --%test(upd_historique_inventaire_inexistant: modification d'une action inexistante)
   PROCEDURE upd_historique_inventaire_inexistant;

   --%test(del_historique_inventaire normal: suppression d'une action dans l'historique)
   PROCEDURE del_historique_inventaire;

   --%test(del_historique_inventaire_inexistant: suppression d'une action inexistante)
   PROCEDURE del_historique_inventaire_inexistant;

END historique_inventaire_api_tests;
/

SHOW ERRORS;

