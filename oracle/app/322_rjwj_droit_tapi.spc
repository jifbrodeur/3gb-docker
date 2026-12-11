create or replace PACKAGE droit_api AS

   
    FUNCTION ins_droit (
        p_nom_droit   droit.nom_droit%TYPE,
        p_description droit.description%TYPE,
        p_test        VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

  
    FUNCTION upd_droit (
        p_id_droit    droit.id_droit%TYPE,
        p_nom_droit   droit.nom_droit%TYPE DEFAULT NULL,
        p_description droit.description%TYPE DEFAULT NULL,
        p_test        VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

   
    FUNCTION del_droit (
        p_id_droit droit.id_droit%TYPE,
        p_test     VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2;

   
    FUNCTION get_droit (
        p_id_droit droit.id_droit%TYPE DEFAULT NULL,
        p_debut    NUMBER DEFAULT 0,
        p_taille   NUMBER DEFAULT 25
    ) RETURN VARCHAR2;

END droit_api;
/
SHOW ERRORS;