
CREATE OR REPLACE PACKAGE BODY historique_inventaire_api_tests IS

   --%aftereach ROLLBACK

   PROCEDURE ins_historique_inventaire IS
      l_resultat VARCHAR2(4000);
      l_id       NUMBER;
   BEGIN
      l_resultat := historique_inventaire_tapi.ins_historique_inventaire(
         SYSDATE, 2, 1, 'O'
      );

      l_id := JSON_VALUE(l_resultat, '$.data.id');

      ut.expect(l_id).to_be_greater_than(0);
   END ins_historique_inventaire;


   PROCEDURE ins_historique_inventaire_null IS
      l_resultat    VARCHAR2(4000);
      l_code_erreur NUMBER;
   BEGIN
      l_resultat := historique_inventaire_tapi.ins_historique_inventaire(
         NULL, 2, 1, 'O'
      );

      l_code_erreur := JSON_VALUE(l_resultat, '$.errors[0].status');

      ut.expect(l_code_erreur).to_equal(400);
   END ins_historique_inventaire_null;


   PROCEDURE get_historique_inventaire IS
      l_resultat_get VARCHAR2(4000);
      l_id           NUMBER;
      l_id_retourne  NUMBER;
   BEGIN
      l_id := 1;

      l_resultat_get := historique_inventaire_tapi.get_historique_inventaire(
         l_id
      );

      l_id_retourne := JSON_VALUE(l_resultat_get, '$.data[0].id');

      ut.expect(l_id_retourne).to_equal(l_id);
   END get_historique_inventaire;


   PROCEDURE get_historique_inventaire_inexistant IS
      l_resultat    VARCHAR2(4000);
      l_code_erreur NUMBER;
   BEGIN
      l_resultat := historique_inventaire_tapi.get_historique_inventaire(-1);

      l_code_erreur := JSON_VALUE(l_resultat, '$.errors[0].status');

      ut.expect(l_code_erreur).to_equal(404);
   END get_historique_inventaire_inexistant;


   PROCEDURE upd_historique_inventaire IS
      l_resultat    VARCHAR2(4000);
      l_id          NUMBER;
      l_id_retourne NUMBER;
   BEGIN
      l_id := 2;

      l_resultat := historique_inventaire_tapi.upd_historique_inventaire(
         DATE '2026-11-05',
         l_id,
         NULL,
         NULL,
         'O'
      );

      l_id_retourne := JSON_VALUE(l_resultat, '$.data.id');

      ut.expect(l_id_retourne).to_equal(l_id);
   END upd_historique_inventaire;


   PROCEDURE upd_historique_inventaire_inexistant IS
      l_resultat    VARCHAR2(4000);
      l_code_erreur NUMBER;
   BEGIN
      l_resultat := historique_inventaire_tapi.upd_historique_inventaire(
         NULL,
         -1,
         NULL,
         NULL,
         'O'
      );

      l_code_erreur := JSON_VALUE(l_resultat, '$.errors[0].status');

      ut.expect(l_code_erreur).to_equal(404);
   END upd_historique_inventaire_inexistant;


   PROCEDURE del_historique_inventaire IS
      l_resultat    VARCHAR2(4000);
      l_id          NUMBER;
      l_code_statut NUMBER;
   BEGIN
      l_id := 3;

      l_resultat := historique_inventaire_tapi.del_historique_inventaire(
         l_id, 'O'
      );

      l_code_statut := JSON_VALUE(l_resultat, '$.meta.statusCode');

      ut.expect(l_code_statut).to_equal(200);
   END del_historique_inventaire;


   PROCEDURE del_historique_inventaire_inexistant IS
      l_resultat    VARCHAR2(4000);
      l_code_erreur NUMBER;
   BEGIN
      l_resultat := historique_inventaire_tapi.del_historique_inventaire(
         -1, 'O'
      );

      l_code_erreur := JSON_VALUE(l_resultat, '$.errors[0].status');

      ut.expect(l_code_erreur).to_equal(404);
   END del_historique_inventaire_inexistant;

END historique_inventaire_api_tests;
/

SHOW ERRORS;
