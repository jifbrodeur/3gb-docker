-- ============================================================
-- N11 : donnees de depart (rejouees a chaque installation)
-- Parents d'abord, id fixes, dates en DATE '...'
-- ============================================================

-- 1. Parents
INSERT INTO utilisateur (id_user, nom, email, motdepasse) VALUES (1, 'Marie Dupont',   'marie.dupont@patisserie.fr', 'Admin123!');
INSERT INTO utilisateur (id_user, nom, email, motdepasse) VALUES (2, 'Jean Martin',    'jean.martin@email.com',      'Client123!');
INSERT INTO utilisateur (id_user, nom, email, motdepasse) VALUES (3, 'Sophie Bernard', 'sophie.bernard@email.com',   'Client456!');

INSERT INTO categorie (id_categorie, nom) VALUES (1, 'Tartes');
INSERT INTO categorie (id_categorie, nom) VALUES (2, 'Viennoiseries');
INSERT INTO categorie (id_categorie, nom) VALUES (3, 'Gateaux');

INSERT INTO allergene (id_allergene, nom) VALUES (1, 'Gluten');
INSERT INTO allergene (id_allergene, nom) VALUES (2, 'Lait');
INSERT INTO allergene (id_allergene, nom) VALUES (3, 'Oeufs');
INSERT INTO allergene (id_allergene, nom) VALUES (4, 'Fruits a coque');

-- 2. Roles, droits, sessions
INSERT INTO role (id_role, nom, utilisateur_id_user) VALUES (1, 'Administrateur', 1);
INSERT INTO role (id_role, nom, utilisateur_id_user) VALUES (2, 'Client', 2);

INSERT INTO droit (id_droit, nom, role_id_role) VALUES (1, 'Gerer les produits', 1);
INSERT INTO droit (id_droit, nom, role_id_role) VALUES (2, 'Passer commande', 2);

INSERT INTO sessions (id_session, utilisateur_id_user) VALUES (1, 1);
INSERT INTO sessions (id_session, utilisateur_id_user) VALUES (2, 2);

-- 3. Produits et allergenes
INSERT INTO produits (id_produit, nom, prix, qte_dispo, description, categorie_id_categorie) VALUES (1, 'Tarte aux Fraises',  6.5, 12, 'Tarte sablee aux fraises fraiches', 1);
INSERT INTO produits (id_produit, nom, prix, qte_dispo, description, categorie_id_categorie) VALUES (2, 'Croissant Beurre',   1.3, 40, 'Croissant pur beurre', 2);
INSERT INTO produits (id_produit, nom, prix, qte_dispo, description, categorie_id_categorie) VALUES (3, 'Paris-Brest',       4.9, 10, 'Pate a choux creme praline', 3);
INSERT INTO produits (id_produit, nom, prix, qte_dispo, description, categorie_id_categorie) VALUES (4, 'Eclair au Chocolat', 3.8, 15, 'Eclair creme au chocolat', 3);

INSERT INTO allergene_produit (produits_id_produit, allergene_id_allergene) VALUES (1, 1);
INSERT INTO allergene_produit (produits_id_produit, allergene_id_allergene) VALUES (1, 2);
INSERT INTO allergene_produit (produits_id_produit, allergene_id_allergene) VALUES (2, 1);
INSERT INTO allergene_produit (produits_id_produit, allergene_id_allergene) VALUES (3, 1);
INSERT INTO allergene_produit (produits_id_produit, allergene_id_allergene) VALUES (3, 4);

-- 4. Commandes et lignes
INSERT INTO commande (id_commande, prix_total, date_creation, date_livraison, status, utilisateur_id_user)
VALUES (1, 9.1, DATE '2026-09-29', DATE '2026-09-30', 'En preparation', 2);
INSERT INTO commande (id_commande, prix_total, date_creation, date_livraison, status, utilisateur_id_user)
VALUES (2, 8.7, DATE '2026-09-29', DATE '2026-10-01', 'Confirmee', 3);

INSERT INTO produit_commande (id_produits_commande, qte_commande, commande_id_commande, produits_id_produit) VALUES (1, 1, 1, 1);
INSERT INTO produit_commande (id_produits_commande, qte_commande, commande_id_commande, produits_id_produit) VALUES (2, 2, 1, 2);
INSERT INTO produit_commande (id_produits_commande, qte_commande, commande_id_commande, produits_id_produit) VALUES (3, 1, 2, 3);
INSERT INTO produit_commande (id_produits_commande, qte_commande, commande_id_commande, produits_id_produit) VALUES (4, 1, 2, 4);

-- 5. Gateaux sur mesure
INSERT INTO gateau_sur_mesure (id_sur_mesure, description, prix, status, utilisateur_id_user)
VALUES (1, 'Gateau anniversaire 15 personnes, theme Licorne', 75, 'Devis envoye', 3);
INSERT INTO gateau_sur_mesure (id_sur_mesure, description, prix, status, utilisateur_id_user)
VALUES (2, 'Piece montee mariage 40 invites, praline', 180, 'Accepte', 2);

COMMIT;

SELECT COUNT(*) AS nb_utilisateur        FROM utilisateur;
SELECT COUNT(*) AS nb_categorie          FROM categorie;
SELECT COUNT(*) AS nb_allergene          FROM allergene;
SELECT COUNT(*) AS nb_role               FROM role;
SELECT COUNT(*) AS nb_droit              FROM droit;
SELECT COUNT(*) AS nb_sessions           FROM sessions;
SELECT COUNT(*) AS nb_produits           FROM produits;
SELECT COUNT(*) AS nb_allergene_produit  FROM allergene_produit;
SELECT COUNT(*) AS nb_commande           FROM commande;
SELECT COUNT(*) AS nb_produit_commande   FROM produit_commande;
SELECT COUNT(*) AS nb_gateau_sur_mesure  FROM gateau_sur_mesure;

EXIT;