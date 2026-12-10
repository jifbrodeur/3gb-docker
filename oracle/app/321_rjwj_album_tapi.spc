CREATE OR REPLACE PACKAGE album_tapi IS
    TYPE album_api_rec IS RECORD (
            id_album album.id_album%TYPE,
            titre album.titre%TYPE, 
            artiste album.artiste%TYPE, 
            annee_sortie album.annee_sortie%TYPE, 
            id_genre album.id_genre%TYPE
    );
    TYPE album_api_tab IS
        TABLE OF album_api_rec;

-- insert
   FUNCTION ins_album (
    p_titre album.titre%TYPE, 
    p_artiste album.artiste%TYPE,
    p_annee_sortie album.annee_sortie%TYPE,
    p_id_genre album.id_genre%TYPE,
    p_format album.format%TYPE,
    p_statut_dispo album.statut_dispo%TYPE DEFAULT 'Y',
    p_test VARCHAR2 DEFAULT 'N'
)
RETURN VARCHAR2;


-- update
    FUNCTION upd_album (
        p_id_album IN album.id_album%TYPE, 
        p_titre IN album.titre%TYPE DEFAULT NULL, 
        p_artiste IN album.artiste%TYPE DEFAULT NULL, 
        p_annee_sortie IN album.annee_sortie%TYPE DEFAULT NULL,
        p_id_genre IN album.id_genre%TYPE DEFAULT NULL,
        p_format IN album.format%type DEFAULT NULL,
        p_statut_dispo IN album.statut_dispo%type  DEFAULT NULL,
        p_test VARCHAR2 DEFAULT 'N'
    )
    return VARCHAR2;


-- delete
    FUNCTION del_album (
        p_id_album IN album.id_album%TYPE, 
        p_test VARCHAR2 DEFAULT 'N'
    )
    return VARCHAR2;


-- select    
    FUNCTION get_album (
        p_id_album IN album.id_album%type DEFAULT NULL,
        p_debut IN NUMBER DEFAULT 0,
        p_taille IN NUMBER DEFAULT 25
    ) RETURN VARCHAR2;
    
END album_tapi;
/
SHOW ERRORS;
