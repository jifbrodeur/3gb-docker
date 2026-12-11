create or replace package album_api_tests is

   --%suite(album_api_tests)
   --%suitepath(alltests)
   --%rollback(manual)

   --%beforeeach
   procedure preparer_donnees;

   --%aftereach
   procedure annuler_donnees;

   --%test(Insère un album valide: retourne un id et la rangée existe dans la table)
   procedure ins_album;

   --%test(Insère un album sans titre: retourne le statut 400)
   procedure ins_album_null;

   --%test(Modifie un album: les nouvelles valeurs sont enregistrées dans la table)
   procedure upd_album;

   --%test(Modifie un album inexistant: retourne le statut 404)
   procedure upd_album_inexistant;

   --%test(Supprime un album: retourne le statut 200 et la rangée n existe plus)
   procedure del_album;

   --%test(Supprime un album inexistant: retourne le statut 404)
   procedure del_album_inexistant;

   --%test(Lit un album existant: retourne son id)
   procedure get_album;

   --%test(Lit un album inexistant: retourne le statut 404)
   procedure get_album_inexistant;

end album_api_tests;
/
SHOW ERRORS;
