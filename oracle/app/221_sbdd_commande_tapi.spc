CREATE OR REPLACE PACKAGE COMMANDE_tapi IS

    FUNCTION ins_commande (
        p_prix_total          IN commande.prix_total%TYPE,
        p_date_livraison      IN commande.date_livraison%TYPE,
        p_status              IN commande.status%TYPE,
        p_utilisateur_id_user IN commande.utilisateur_id_user%TYPE,
        p_date_création       IN commande.date_création%TYPE DEFAULT NULL,
        p_test                IN VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

    FUNCTION get_commande (
        p_id_commande IN commande.id_commande%TYPE DEFAULT NULL,
        p_limite      IN NUMBER DEFAULT 25,
        p_debut       IN NUMBER DEFAULT 0,
        p_taille      IN NUMBER DEFAULT 25
    ) RETURN VARCHAR2;

    FUNCTION upd_commande (
        p_id_commande         IN commande.id_commande%TYPE,
        p_prix_total          IN commande.prix_total%TYPE DEFAULT NULL,
        p_date_livraison      IN commande.date_livraison%TYPE DEFAULT NULL,
        p_status              IN commande.status%TYPE DEFAULT NULL,
        p_utilisateur_id_user IN commande.utilisateur_id_user%TYPE DEFAULT NULL,
        p_date_création       IN commande.date_création%TYPE DEFAULT NULL,
        p_test                IN VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

    FUNCTION del_commande (
        p_id_commande IN commande.id_commande%TYPE,
        p_test        IN VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

END COMMANDE_tapi;
/
SHOW ERRORS;

EXIT;
