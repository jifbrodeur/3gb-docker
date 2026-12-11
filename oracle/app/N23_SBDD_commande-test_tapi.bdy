CREATE OR REPLACE package body test_commande_tapi
is

   g_mode_test constant varchar2(1) := 'O';

   procedure rollback_apres_test is
   begin
      rollback;
   end rollback_apres_test;

   function get_valid_user_id return commande.utilisateur_id_user%type is
      l_user_id commande.utilisateur_id_user%type;
   begin
      select id_user into l_user_id from utilisateur where rownum = 1;
      return l_user_id;
   end get_valid_user_id;

   function creer_commande_test return commande.id_commande%type is
      l_rep varchar2(4000);
   begin
      l_rep := commande_tapi.ins_commande(45.50, sysdate + 5, 'EN_COURS', get_valid_user_id, sysdate, g_mode_test);
      return to_number(json_value(l_rep, '$.data.id'));
   end creer_commande_test;

   procedure test_ins_get is
      l_id_com   commande.id_commande%type;
      l_json_get varchar2(4000);
   begin
      l_id_com := creer_commande_test;
      ut.expect(l_id_com).to_be_greater_or_equal(1);

      l_json_get := commande_tapi.get_commande(l_id_com);
      ut.expect(to_number(json_value(l_json_get, '$.data[0].attributes.prixTotal'))).to_equal(45.50);
      ut.expect(json_value(l_json_get, '$.data[0].attributes.status')).to_equal('EN_COURS');
   end test_ins_get;

   procedure test_ins_null is
      l_rep varchar2(4000);
   begin
      l_rep := commande_tapi.ins_commande(null, sysdate + 5, 'EN_COURS', get_valid_user_id, sysdate, g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('400');
      ut.expect(json_value(l_rep, '$.errors[0].code')).to_equal('-1400');
   end test_ins_null;

   procedure test_ins_invalide is
      l_user_id commande.utilisateur_id_user%type := get_valid_user_id;
      l_rep     varchar2(4000);
   begin

      l_rep := commande_tapi.ins_commande(0, sysdate + 5, 'EN_COURS', l_user_id, sysdate, g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('400');

      l_rep := commande_tapi.ins_commande(50.00, sysdate - 2, 'EN_COURS', l_user_id, sysdate, g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('400');
   end test_ins_invalide;

   procedure test_ins_user_inexistant is
      l_rep varchar2(4000);
   begin
      l_rep := commande_tapi.ins_commande(50.00, sysdate + 2, 'EN_COURS', -99999, sysdate, g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('404');
   end test_ins_user_inexistant;

   procedure test_get_null is
      l_rep  varchar2(4000);
      l_code number;
   begin
      l_rep  := commande_tapi.get_commande(p_id_commande => null, p_limite => 1);
      l_code := to_number(json_value(l_rep, '$.meta.statusCode'));
      ut.expect(l_code).to_equal(200);
   end test_get_null;

   procedure test_get_non_trouve is
      l_rep varchar2(4000);
   begin
      l_rep := commande_tapi.get_commande(-99999);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('404');
      ut.expect(json_value(l_rep, '$.errors[0].code')).to_equal('-20001');
   end test_get_non_trouve;

   procedure test_upd is
      l_id_com   commande.id_commande%type := creer_commande_test;
      l_json_upd varchar2(4000);
   begin
      l_json_upd := commande_tapi.upd_commande(
         p_id_commande => l_id_com,
         p_prix_total  => 120.00,
         p_status      => 'LIVRÉE',
         p_test        => g_mode_test
      );
      ut.expect(to_number(json_value(l_json_upd, '$.data.attributes.prixTotal'))).to_equal(120.00);
      ut.expect(json_value(l_json_upd, '$.data.attributes.status')).to_equal('LIVRÉE');
   end test_upd;

   procedure test_upd_invalide is
      l_id_com commande.id_commande%type;
      l_rep    varchar2(4000);
   begin

      l_rep := commande_tapi.upd_commande(null, 120.00, p_test => g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('400');

      l_id_com := creer_commande_test;
      l_rep    := commande_tapi.upd_commande(l_id_com, -10.00, p_test => g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('400');

      l_id_com := creer_commande_test;
      l_rep    := commande_tapi.upd_commande(l_id_com, p_date_livraison => sysdate - 5, p_test => g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('400');
   end test_upd_invalide;

   procedure test_upd_non_trouve is
      l_id_com commande.id_commande%type;
      l_rep    varchar2(4000);
   begin

      l_rep := commande_tapi.upd_commande(-99999, 120.00, p_test => g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('404');

      l_id_com := creer_commande_test;
      l_rep    := commande_tapi.upd_commande(l_id_com, p_utilisateur_id_user => -99999, p_test => g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('404');
   end test_upd_non_trouve;

   procedure test_del is
      l_id_com   commande.id_commande%type := creer_commande_test;
      l_json_del varchar2(4000);
      l_json_get varchar2(4000);
   begin
      l_json_del := commande_tapi.del_commande(l_id_com, g_mode_test);
      ut.expect(json_value(l_json_del, '$.meta.status')).to_equal('success');

      l_json_get := commande_tapi.get_commande(l_id_com);
      ut.expect(json_value(l_json_get, '$.errors[0].status')).to_equal('404');
   end test_del;

   procedure test_del_null is
      l_rep varchar2(4000);
   begin
      l_rep := commande_tapi.del_commande(null, g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('400');
   end test_del_null;

   procedure test_del_non_trouve is
      l_rep varchar2(4000);
   begin
      l_rep := commande_tapi.del_commande(-99999, g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('404');
   end test_del_non_trouve;

   procedure test_del_avec_lignes is
      l_id_com     commande.id_commande%type := creer_commande_test;
      l_produit_id produits.id_produit%type;
      l_rep        varchar2(4000);
   begin
      select id_produit into l_produit_id from produits where rownum = 1;

      insert into produit_commande (qte_commande, commande_id_commande, produits_id_produit)
      values (2, l_id_com, l_produit_id);

      l_rep := commande_tapi.del_commande(l_id_com, g_mode_test);
      ut.expect(json_value(l_rep, '$.errors[0].status')).to_equal('409');
   end test_del_avec_lignes;

end test_commande_tapi;
/
SHOW ERRORS;

EXIT;
