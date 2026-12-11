-- =====================================================================
-- 302_rjwj_donnees.sql
-- =====================================================================

SET DEFINE OFF

-- 1. Genres Musicaux
INSERT INTO  GENRE_MUSICAL  (id_genre, nom_genre) VALUES (1, 'Rock');
INSERT INTO  GENRE_MUSICAL  (id_genre, nom_genre) VALUES (2, 'Pop');
INSERT INTO  GENRE_MUSICAL  (id_genre, nom_genre) VALUES (3, 'Jazz');
INSERT INTO  GENRE_MUSICAL  (id_genre, nom_genre) VALUES (4, 'Classique');
INSERT INTO  GENRE_MUSICAL  (id_genre, nom_genre) VALUES (5, 'Hip-Hop');
INSERT INTO  GENRE_MUSICAL  (id_genre, nom_genre) VALUES (6, 'Électronique');
INSERT INTO  GENRE_MUSICAL  (id_genre, nom_genre) VALUES (7, 'Blues');
INSERT INTO  GENRE_MUSICAL  (id_genre, nom_genre) VALUES (8, 'Reggae');

-- 2. Albums
INSERT INTO  ALBUM  (id_album, titre, artiste, annee_sortie, statut_dispo, format, id_genre) 
VALUES (1, 'Abbey Road', 'The Beatles', TO_DATE('1969-09-26', 'YYYY-MM-DD'), 'Y', 'Vinyle', 1);
INSERT INTO  ALBUM  (id_album, titre, artiste, annee_sortie, statut_dispo, format, id_genre) 
VALUES (2, 'Thriller', 'Michael Jackson', TO_DATE('1982-11-30', 'YYYY-MM-DD'), 'N', 'CD', 2);
INSERT INTO  ALBUM  (id_album, titre, artiste, annee_sortie, statut_dispo, format, id_genre) 
VALUES (3, 'Kind of Blue', 'Miles Davis', TO_DATE('1959-08-17', 'YYYY-MM-DD'), 'Y', 'Vinyle', 3);
INSERT INTO  ALBUM  (id_album, titre, artiste, annee_sortie, statut_dispo, format, id_genre) 
VALUES (4, 'The Dark Side of the Moon', 'Pink Floyd', TO_DATE('1973-03-01', 'YYYY-MM-DD'), 'Y', 'Vinyle', 1);
INSERT INTO  ALBUM  (id_album, titre, artiste, annee_sortie, statut_dispo, format, id_genre) 
VALUES (5, 'Symphonie No. 5', 'Beethoven', TO_DATE('1808-12-22', 'YYYY-MM-DD'), 'Y', 'CD', 4);

-- 3. Droits (Droits système d''accès)
INSERT INTO  DROIT  (id_droit, nom_droit, description) VALUES (1, 'Abonné Standard', 'Peut consulter le catalogue et louer jusqu''à 3 items simultanément');
INSERT INTO  DROIT  (id_droit, nom_droit, description) VALUES (2, 'Bibliothécaire', 'Peut modifier l''inventaire, ajouter des albums et gérer les utilisateurs');
INSERT INTO  DROIT  (id_droit, nom_droit, description) VALUES (3, 'Super-Admin', 'Possède tous les privilèges système globaux');

-- 4. Utilisateurs (Localisés au Québec)
INSERT INTO  UTILISATEURS  (id_utilisateur, nom, prenom, courriel, adresse, type_utilisateur, id_droit)
VALUES (1, 'Dupont', 'Jean', 'jean.dupont@email.ca', '123 Rue Saint-Denis, Montréal, QC', 'Régulier', 1);
INSERT INTO  UTILISATEURS  (id_utilisateur, nom, prenom, courriel, adresse, type_utilisateur, id_droit)
VALUES (2, 'Tremblay', 'Marie', 'marie.tremblay@email.ca', '456 Boul. Charest, Québec, QC', 'Personnel', 2);
INSERT INTO  UTILISATEURS  (id_utilisateur, nom, prenom, courriel, adresse, type_utilisateur, id_droit)
VALUES (3, 'Gagnon', 'Pierre', 'pierre.gagnon@email.ca', '789 Rue Dorion, Sherbrooke, QC', 'Régulier', 1);
INSERT INTO UTILISATEURS (id_utilisateur, nom, prenom, courriel, adresse, type_utilisateur, id_droit)
VALUES (4, 'Lavoie', 'Alexandre', 'alexandre.lavoie@email.ca', '100 Rue Sainte-Catherine, Montréal, QC', 'Régulier', 1);
INSERT INTO UTILISATEURS (id_utilisateur, nom, prenom, courriel, adresse, type_utilisateur, id_droit)
VALUES (5, 'Bouchard', 'Sophie', 'sophie.bouchard@email.ca', '200 Rue King, Sherbrooke, QC', 'Personnel', 2);

-- 5. Historique de l''Inventaire
INSERT INTO  HISTORIQUE_INVENTAIRE  (id_action_inventaire, date_ajout, id_album, id_utilisateur)
VALUES (1, TO_DATE('2026-10-01', 'YYYY-MM-DD'), 1, 2);
INSERT INTO  HISTORIQUE_INVENTAIRE  (id_action_inventaire, date_ajout, id_album, id_utilisateur)
VALUES (2, TO_DATE('2026-10-05', 'YYYY-MM-DD'), 2, 2);
INSERT INTO  HISTORIQUE_INVENTAIRE  (id_action_inventaire, date_ajout, id_album, id_utilisateur)
VALUES (3, TO_DATE('2026-11-01', 'YYYY-MM-DD'), 5, 2);
INSERT INTO HISTORIQUE_INVENTAIRE (id_action_inventaire, date_ajout, id_album, id_utilisateur)
VALUES (4, TO_DATE('2026-11-10', 'YYYY-MM-DD'), 3, 2);
INSERT INTO HISTORIQUE_INVENTAIRE (id_action_inventaire, date_ajout, id_album, id_utilisateur)
VALUES (5, TO_DATE('2026-11-15', 'YYYY-MM-DD'), 4, 4);

-- 6. Sessions actives/passées
INSERT INTO  SESSIONS  (id_session, date_connexion, id_utilisateur) VALUES (1, TO_DATE('2026-11-05 14:20:00', 'YYYY-MM-DD HH24:MI:SS'), 1);
INSERT INTO  SESSIONS  (id_session, date_connexion, id_utilisateur) VALUES (2, TO_DATE('2026-11-05 16:45:00', 'YYYY-MM-DD HH24:MI:SS'), 2);

-- 7. Emprunts (Un retourné, un en cours en retard)
INSERT INTO  EMPRUNT  (id_emprunt, date_emprunt, date_retour_prevue, date_retour_reel, id_utilisateur, id_album)
VALUES (1, TO_DATE('2026-10-10', 'YYYY-MM-DD'), TO_DATE('2026-10-24', 'YYYY-MM-DD'), TO_DATE('2026-10-22', 'YYYY-MM-DD'), 1, 1);
INSERT INTO  EMPRUNT  (id_emprunt, date_emprunt, date_retour_prevue, date_retour_reel, id_utilisateur, id_album)
VALUES (2, TO_DATE('2026-10-15', 'YYYY-MM-DD'), TO_DATE('2026-10-29', 'YYYY-MM-DD'), NULL, 3, 2);

-- 8. Notifications de retard
INSERT INTO  NOTIFICATION_RETARD  (id_notification, date_envoi, id_emprunt)
VALUES (1, TO_DATE('2026-10-30', 'YYYY-MM-DD'), 2);

COMMIT;

SELECT COUNT(*) AS nb_genre FROM GENRE_MUSICAL;
SELECT COUNT(*) AS nb_droit FROM DROIT;
SELECT COUNT(*) AS nb_album FROM ALBUM;
SELECT COUNT(*) AS nb_utilisateurs FROM UTILISATEURS;
SELECT COUNT(*) AS nb_historique FROM HISTORIQUE_INVENTAIRE;
SELECT COUNT(*) AS nb_sessions FROM SESSIONS;
SELECT COUNT(*) AS nb_emprunt FROM EMPRUNT;
SELECT COUNT(*) AS nb_notification FROM NOTIFICATION_RETARD;

EXIT;