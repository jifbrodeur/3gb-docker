
/**
* Package historique_inventaire_api
* Description API de gestion de l'historique de l'inventaire
*
* @author    Wissale Elhamidi
* @version   2.1.0
*/

CREATE OR REPLACE PACKAGE historique_inventaire_api AS

    TYPE historique_inventaire_api_rec IS RECORD (
        id_action_inventaire historique_inventaire.id_action_inventaire%TYPE,
        date_ajout historique_inventaire.date_ajout%TYPE,
        id_utilisateur historique_inventaire.id_utilisateur%TYPE,
        id_album historique_inventaire.id_album%TYPE
    );

    TYPE historique_inventaire_api_tab IS
        TABLE OF historique_inventaire_api_rec;

    FUNCTION ins_historique_inventaire (
        p_date_ajout       historique_inventaire.date_ajout%TYPE,
        p_id_utilisateur   historique_inventaire.id_utilisateur%TYPE,
        p_id_album         historique_inventaire.id_album%TYPE,
        p_test             VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

    FUNCTION upd_historique_inventaire (
        p_id_action_inventaire   IN historique_inventaire.id_action_inventaire%TYPE,
        p_date_ajout             IN historique_inventaire.date_ajout%TYPE DEFAULT NULL,
        p_id_utilisateur         IN historique_inventaire.id_utilisateur%TYPE DEFAULT NULL,
        p_id_album               IN historique_inventaire.id_album%TYPE DEFAULT NULL,
        p_test                   VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

    FUNCTION del_historique_inventaire (
        p_id_action_inventaire IN historique_inventaire.id_action_inventaire%TYPE,
        p_test                 VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

    FUNCTION get_historique_inventaire (
        p_id_action_inventaire IN historique_inventaire.id_action_inventaire%TYPE DEFAULT NULL,
        p_limite               IN NUMBER DEFAULT 25,
        p_debut                IN NUMBER DEFAULT 0,
        p_taille               IN NUMBER DEFAULT 25
    ) RETURN VARCHAR2;
    
END historique_inventaire_api;
/