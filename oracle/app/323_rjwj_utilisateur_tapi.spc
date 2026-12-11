
CREATE OR REPLACE PACKAGE utilisateur_api AS

    FUNCTION ins_utilisateur(
        p_nom utilisateurs.nom%TYPE,
        p_prenom utilisateurs.prenom%TYPE,
        p_courriel utilisateurs.courriel%TYPE,
        p_adresse utilisateurs.adresse%TYPE,
        p_type_utilisateur utilisateurs.type_utilisateur%TYPE,
        p_test VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

    FUNCTION del_utilisateur(
        p_id_utilisateur utilisateurs.id_utilisateur%TYPE,
        p_test VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

    FUNCTION upd_utilisateur(
        p_id_utilisateur utilisateurs.id_utilisateur%TYPE,
        p_nom utilisateurs.nom%TYPE DEFAULT NULL,
        p_prenom utilisateurs.prenom%TYPE DEFAULT NULL,
        p_courriel utilisateurs.courriel%TYPE DEFAULT NULL,
        p_adresse utilisateurs.adresse%TYPE DEFAULT NULL,
        p_type_utilisateur utilisateurs.type_utilisateur%TYPE DEFAULT NULL,
        p_test VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

    FUNCTION get_utilisateur(
        p_id_utilisateur utilisateurs.id_utilisateur%TYPE,
        p_limite            IN NUMBER DEFAULT 25,
        p_debut             IN NUMBER DEFAULT 0,
        p_taille            IN NUMBER DEFAULT 25
    ) RETURN VARCHAR2;

END utilisateur_api;
/
SHOW ERRORS;