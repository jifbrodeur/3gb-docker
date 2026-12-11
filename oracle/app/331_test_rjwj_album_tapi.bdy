create or replace package body album_api_tests is

   /**
    * Description   tests unitaires du package album_tapi (ins_album, upd_album, del_album, get_album)
    *
    * @version      1.0                 Création du package de tests (généré par utPLSQL pour SQL Developer)
    * @version      1.1                 Données de test créées avant chaque test, ROLLBACK après chaque test,
    *                                   paramètres nommés, vérification des valeurs modifiées dans upd_album
    * @version      1.2                 Migration 3gb-docker: erreurs vérifiées par leur statut HTTP (errors[0].status),
    *                                   del_album vérifie meta.statusCode
    * @version      1.3                 Le package testé s'appelle album_tapi (321_rjwj_album_tapi)
    *
    * @example      exec ut.run('album_api_tests');
    *
    * @issue        n/a
    *
    * @author       Jules Venne
    * @created      2026-11-05
    */

   -- données créées pour chaque test dans preparer_donnees
   g_id_genre NUMBER;
   g_id_album NUMBER;

   --
   -- crée un genre et un album avant chaque test, pour ne pas dépendre des données de peuplement
   --
   procedure preparer_donnees is
   begin
      insert into genre_musical (nom_genre)
      values ('Genre test utPLSQL')
      returning id_genre into g_id_genre;

      insert into album (titre, artiste, annee_sortie, statut_dispo, format, id_genre)
      values ('Album de test', 'Artiste test', DATE '2000-01-01', 'Y', 'CD', g_id_genre)
      returning id_album into g_id_album;
   end preparer_donnees;

   --
   -- annule après chaque test tout ce que le test et preparer_donnees ont fait (rien n est commité avec p_test 'O')
   --
   procedure annuler_donnees is
   begin
      rollback;
   end annuler_donnees;

   --
   -- test ins_album
   --
   procedure ins_album is
      l_reponse  VARCHAR2(4000);
      l_id_album NUMBER;
      l_nbre     NUMBER;
   begin
      -- arrange (le genre est créé dans preparer_donnees)
      -- act
      l_reponse := album_api.ins_album(
         p_titre        => 'Album inséré par le test',
         p_artiste      => 'jeff',
         p_annee_sortie => DATE '2000-01-01',
         p_id_genre     => g_id_genre,
         p_format       => 'CD',
         p_test         => 'O');
      l_id_album := to_number(coalesce(JSON_VALUE(l_reponse, '$.data.id'), '-99999'));
      dbms_output.put_line('l_reponse: ' || l_reponse);
      dbms_output.put_line('l_id_album: ' || l_id_album);

      select count(*) into l_nbre from album where id_album = l_id_album;

      -- assert
      ut.expect(l_id_album).to_be_greater_or_equal(1);
      ut.expect(l_nbre).to_equal(1);
   end ins_album;

   --
   -- test ins_album_null
   --
   procedure ins_album_null is
      l_reponse         VARCHAR2(4000);
      l_status_code     NUMBER;
      l_status_expected NUMBER;
   begin
      -- arrange
      l_status_expected := 400;
      -- act (paramètres nommés: 'O' va dans p_test et non dans p_format)
      l_reponse := album_api.ins_album(
         p_titre        => NULL,
         p_artiste      => 'joe',
         p_annee_sortie => DATE '2001-01-01',
         p_id_genre     => g_id_genre,
         p_format       => 'CD',
         p_test         => 'O');
      l_status_code := to_number(coalesce(JSON_VALUE(l_reponse, '$.errors[0].status'), '-99999'));
      dbms_output.put_line('l_reponse: ' || l_reponse);
      dbms_output.put_line('l_status_code: ' || l_status_code);
      -- assert
      ut.expect(l_status_code).to_equal(l_status_expected);
   end ins_album_null;

   --
   -- test upd_album
   --
   procedure upd_album is
      l_reponse      VARCHAR2(4000);
      l_id_album     album.id_album%type;
      l_id_album_ret album.id_album%type;
      l_titre        album.titre%type;
      l_artiste      album.artiste%type;
      l_annee_sortie album.annee_sortie%type;
      l_id_genre     album.id_genre%type;
   begin
      -- arrange (l id est initialisé avec l album créé dans preparer_donnees)
      l_id_album := g_id_album;
      -- act
      l_reponse := album_api.upd_album(
         p_id_album     => l_id_album,
         p_titre        => 'Album modifié',
         p_artiste      => 'jeremy',
         p_annee_sortie => DATE '1999-01-01',
         p_test         => 'O');
      l_id_album_ret := JSON_VALUE(l_reponse, '$.data.id');
      dbms_output.put_line('l_reponse: ' || l_reponse);
      dbms_output.put_line('l_id_album_ret: ' || l_id_album_ret);

      -- on relit la rangée pour vérifier ce qui est réellement enregistré
      select titre, artiste, annee_sortie, id_genre
        into l_titre, l_artiste, l_annee_sortie, l_id_genre
        from album
       where id_album = l_id_album;

      -- assert
      ut.expect(l_id_album_ret).to_equal(l_id_album);
      ut.expect(l_titre).to_equal('Album modifié');
      ut.expect(l_artiste).to_equal('jeremy');
      ut.expect(l_annee_sortie).to_equal(DATE '1999-01-01');
      ut.expect(l_id_genre).to_equal(g_id_genre);   -- non fourni: l ancienne valeur est conservée
   end upd_album;

   --
   -- test upd_album_inexistant
   --
   procedure upd_album_inexistant is
      l_reponse         VARCHAR2(4000);
      l_status_code     NUMBER;
      l_status_expected NUMBER;
   begin
      -- arrange
      l_status_expected := 404;
      -- act
      l_reponse := album_api.upd_album(
         p_id_album     => -1,
         p_titre        => 'Titre valide',
         p_artiste      => 'stephane',
         p_annee_sortie => DATE '2000-01-01',
         p_id_genre     => g_id_genre,
         p_test         => 'O');
      l_status_code := to_number(coalesce(JSON_VALUE(l_reponse, '$.errors[0].status'), '-99999'));
      dbms_output.put_line('l_reponse: ' || l_reponse);
      dbms_output.put_line('l_status_code: ' || l_status_code);
      -- assert
      ut.expect(l_status_code).to_equal(l_status_expected);
   end upd_album_inexistant;

   --
   -- test del_album
   --
   procedure del_album is
      l_reponse     VARCHAR2(4000);
      l_id_album    album.id_album%type;
      l_status_code NUMBER;
      l_nbre        NUMBER;
   begin
      -- arrange (l album à supprimer est créé dans preparer_donnees)
      l_id_album := g_id_album;
      -- act
      l_reponse     := album_api.del_album(p_id_album => l_id_album, p_test => 'O');
      l_status_code := to_number(coalesce(JSON_VALUE(l_reponse, '$.meta.statusCode'), '-99999'));
      dbms_output.put_line('l_reponse: ' || l_reponse);
      dbms_output.put_line('l_status_code: ' || l_status_code);

      select count(*) into l_nbre from album where id_album = l_id_album;

      -- assert
      ut.expect(l_status_code).to_equal(200);
      ut.expect(l_nbre).to_equal(0);
   end del_album;

   --
   -- test del_album_inexistant
   --
   procedure del_album_inexistant is
      l_reponse         VARCHAR2(4000);
      l_status_code     NUMBER;
      l_status_expected NUMBER;
   begin
      -- arrange
      l_status_expected := 404;
      -- act
      l_reponse     := album_api.del_album(p_id_album => -1, p_test => 'O');
      l_status_code := to_number(coalesce(JSON_VALUE(l_reponse, '$.errors[0].status'), '-99999'));
      dbms_output.put_line('l_reponse: ' || l_reponse);
      dbms_output.put_line('l_status_code: ' || l_status_code);
      -- assert
      ut.expect(l_status_code).to_equal(l_status_expected);
   end del_album_inexistant;

   --
   -- test get_album
   --
   procedure get_album is
      l_reponse  VARCHAR2(4000);
      l_id_album album.id_album%type;
      l_expected album.id_album%type;
   begin
      -- arrange (l album à lire est créé dans preparer_donnees)
      l_expected := g_id_album;
      -- act
      l_reponse  := album_api.get_album(p_id_album => l_expected);
      l_id_album := JSON_VALUE(l_reponse, '$.data[0].id');
      dbms_output.put_line('l_reponse: ' || l_reponse);
      dbms_output.put_line('l_id_album: ' || l_id_album);
      -- assert
      ut.expect(l_id_album).to_equal(l_expected);
   end get_album;

   --
   -- test get_album_inexistant
   --
   procedure get_album_inexistant is
      l_reponse         VARCHAR2(4000);
      l_status_code     NUMBER;
      l_status_expected NUMBER;
   begin
      -- arrange
      l_status_expected := 404;
      -- act
      l_reponse     := album_api.get_album(p_id_album => -1);
      l_status_code := to_number(coalesce(JSON_VALUE(l_reponse, '$.errors[0].status'), '-99999'));
      dbms_output.put_line('l_reponse: ' || l_reponse);
      dbms_output.put_line('l_status_code: ' || l_status_code);
      -- assert
      ut.expect(l_status_code).to_equal(l_status_expected);
   end get_album_inexistant;

end album_api_tests;
/
SHOW ERRORS;
