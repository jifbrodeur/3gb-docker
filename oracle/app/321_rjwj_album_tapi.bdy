CREATE OR REPLACE PACKAGE BODY album_api AS
    -- variable global pour logger afin de contenir le nom du package
    gc_scope_prefix CONSTANT VARCHAR2(31) := lower($$plsql_unit) || '.';
 /**
    * Description   fonction pour insérer un album
    *
    * @version      1.0                 Création de la fonction ins_album
    *
    * @example      l_resultant := album_api.ins_album ('Titre de album','Artiste inconnu', 2026, 1, 'N');
    *
    * @issue: n/a
    *
    * @author       Rayan Eddeghai
    * @created      2026-11-02

    * @param        p_titre             titre de l'album
    * @param        p_artiste           artiste de l'album
    * @param        p_annee_sortie      année de sortie de l'album
    * @param        p_id_genre          clé étrangère vers le genre de l'album
    * @param        p_test              paramètre pour ne pas sauvegarder les tests, si 'N' alors commit
    * @return       l_reponse           objet JSON avec un status et la clé primaire id_album de l'album créé
    * @exception    ex_titre_album_null si le nom de l'album est null, retourné dans un objet JSON avec status et code d erreur -1400
    * @exception    OTHERS              excepttion autre non traitée, retourné dans un objet JSON avec status et code d erreur -999
    */
   FUNCTION ins_album (
    p_titre album.titre%type,
    p_artiste album.artiste%type, 
    p_annee_sortie album.annee_sortie%type, 
    p_id_genre album.id_genre%type,
    p_format album.format%type,
    p_statut_dispo album.statut_dispo%type DEFAULT 'Y',
    p_test VARCHAR2 DEFAULT 'N'
) RETURN VARCHAR2 AS
        -- variable pour journaliser (logger) afin de peupler la colonne scope avec package + fonction de logger_logs
        l_scope           logger_logs.scope%type := gc_scope_prefix || 'ins_album';
        -- variable pour logger afin de peupler la colonne des paramètres (param) de logger_logs
        l_params          logger.tab_param;
        l_id_album        album.id_album%type;
        l_reponse         VARCHAR2(4000);
        l_error_mess      VARCHAR2(4000);
        l_error_code      NUMBER;
        ex_titre_album_null EXCEPTION;
        PRAGMA EXCEPTION_INIT(ex_titre_album_null, -1400);
    BEGIN
        -- affectation de tous les paramètres passés à la fonction pour aider au débuggage
        logger.append_param(l_params, 'p_titre: ', p_titre);
        logger.append_param(l_params, 'p_artiste: ', p_artiste);
        logger.append_param(l_params, 'p_annee_sortie: ', p_annee_sortie);
        logger.append_param(l_params, 'p_id_genre: ', p_id_genre);
        logger.append_param(l_params, 'p_format: ', p_format);
        logger.append_param(l_params, 'p_statut_dispo: ', p_statut_dispo);
        logger.append_param(l_params, 'p_test: ', p_test);

        -- Validation ajouté 
        IF p_titre        IS NULL THEN RAISE_APPLICATION_ERROR(-20001, 'Titre de l''album requis');        END IF;
        IF p_artiste      IS NULL THEN RAISE_APPLICATION_ERROR(-20002, 'Artiste de l''album requis');      END IF;
        IF p_annee_sortie IS NULL THEN RAISE_APPLICATION_ERROR(-20003, 'Année de sortie requise');         END IF;
        IF p_id_genre     IS NULL THEN RAISE_APPLICATION_ERROR(-20004, 'Genre de l''album requis');        END IF;
        IF p_format       IS NULL THEN RAISE_APPLICATION_ERROR(-20005, 'Format de l''album requis');       END IF;


        -- écriture de tous les paramètres dans le journal (logger) 
        logger.log('>>>DÉBUT de la procédure', l_scope, NULL, l_params);
        INSERT INTO album (
    titre, artiste, annee_sortie, id_genre, format, statut_dispo
    ) VALUES (
    p_titre, p_artiste, p_annee_sortie, p_id_genre, p_format, p_statut_dispo
    ) RETURNING id_album INTO l_id_album;
        logger.append_param(l_params, 'l_id_album: ', l_id_album);
        IF p_test = 'N' THEN
            COMMIT;
        END IF;
        --creation d un objet JSON avec le status et l id_album inséré
        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
            'type'       VALUE 'album',
            'id'         VALUE l_id_album,
            'attributes' VALUE JSON_OBJECT(
                'titre'         VALUE p_titre,
                'artiste'       VALUE p_artiste,
                'anneeSortie'   VALUE TO_CHAR (p_annee_sortie, 'YYYY-MM-DD'),
                'idGenre'       VALUE p_id_genre,
                'format'        VALUE p_format,
                'statutDispo' VALUE p_statut_dispo
            )
            ),
            'meta' VALUE JSON_OBJECT(
            'status'     VALUE 'success',
            'statusCode' VALUE 201
            )
        );
        logger.log('>>>FIN de la procédure', l_scope, NULL, l_params);
    RETURN l_reponse;
    EXCEPTION
        -- Dans ce bloc d exception le traitement de l erreur est fait dans le bloc d exception et non dans la partie js
        WHEN dup_val_on_index THEN    
        ROLLBACK;
        logger.log_error('>>>ERREUR ins_album : doublon', l_scope, NULL, l_params);
        RETURN JSON_OBJECT(
            'errors' VALUE JSON_ARRAY(
                JSON_OBJECT(
                    'status' VALUE '409',
                    'title'  VALUE 'Album en double',
                    'detail' VALUE 'Un album avec ce titre et cet artiste existe déjà',
                    'code'   VALUE '-1',
                    'meta'   VALUE JSON_OBJECT('timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS'))
                )
            )
        );

        -- L'IA m'as aidé à faire le WHEN OTHERS
        WHEN OTHERS THEN
            ROLLBACK;
            l_error_code := sqlcode;
            logger.log_error('>>>ERREUR de de type OTHERS', l_scope, null, l_params);
            --creation d un objet JSON avec un status et un code d erreur
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                JSON_OBJECT(
                    'status' VALUE CASE
                                WHEN l_error_code BETWEEN -20005 AND -20001 THEN '400'
                                WHEN l_error_code = -1400 THEN '400'
                                ELSE '500'
                              END,
                    'title'  VALUE CASE
                                WHEN l_error_code BETWEEN -20005 AND -20001 THEN SQLERRM
                                WHEN l_error_code = -1400 THEN 'Champ obligatoire manquant'
                                ELSE 'Erreur système'
                              END,
                    'detail' VALUE SQLERRM,
                    'code'   VALUE TO_CHAR(l_error_code),
                    'meta'   VALUE JSON_OBJECT('timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS'))
                )
                )
            );
            RETURN l_reponse;
    END ins_album; 
    
    /*
    * Description   fonction pour mettre à jour un album - ATTENTION cette fonction ne peut pas mettre une colonne à null
    *
    * @version      1.0                 Création de la fonction upd_album
    *
    * @example      l_resultat := album_api.upd_album (2, 'Titre de l''album', 'Artiste inconnu', 2026, 1);
    *
    * @issue: n/a
    *
    * @author       Rayan Eddeghai
    * @created      2026-11-02
    * @param        p_titre             titre de l'album
    * @param        p_artiste           artiste de l'album
    * @param        p_annee_sortie      année de sortie de l'album
    * @param        p_id_genre          clé étrangère vers le genre de l'album
    * @param        p_id_album          la clé primaire de l'album à mettre à jour
    * @param        p_test              paramètre pour ne pas sauvegarder les tests, si 'N' alors commit
    * @return       l_reponse           objet JSON avec un status et la clé primaire id_album de l'album créée
    * @exception    ex_id_is_null       si le paramètre p_id_album de l'album est null, retourne dans un objet JSON avec status et code d erreur -1
    * @exception    ex_id_inexistant    si aucune rangée dans la table ne correspond au p_id_album, code d erreur -2
    * @exception    OTHERS              excepttion autre non traitée, retourné dans un objet JSON avec status et code d erreur -999
    */
    FUNCTION upd_album (
        p_id_album IN album.id_album%type, 
        p_titre IN album.titre%type DEFAULT NULL, 
        p_artiste IN album.artiste%type DEFAULT NULL, 
        p_annee_sortie IN album.annee_sortie%type DEFAULT NULL, 
        p_id_genre IN album.id_genre%type DEFAULT NULL,
        p_format IN album.format%type DEFAULT NULL,
        p_statut_dispo IN album.statut_dispo%type DEFAULT NULL, 
        p_test VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS
        l_scope              logger_logs.scope%type := gc_scope_prefix || 'upd_album';
        l_params             logger.tab_param;
        l_id_album           album.id_album%type;
        r_album              album%rowtype;
        l_nbre_rangee        NUMBER;
        l_reponse            VARCHAR2(4000);
        l_error_mess         VARCHAR2(4000);
        l_error_code         NUMBER;
        ex_id_is_null        EXCEPTION;
        ex_id_inexistant     EXCEPTION;
    BEGIN
        logger.append_param(l_params, 'p_id_album: ', p_id_album);
        logger.append_param(l_params, 'p_titre: ', p_titre);
        logger.append_param(l_params, 'p_artiste: ', p_artiste);
        logger.append_param(l_params, 'p_annee_sortie: ', p_annee_sortie);
        logger.append_param(l_params, 'p_id_genre: ', p_id_genre);
        logger.append_param(l_params, 'p_format: ', p_format);   
        logger.append_param(l_params, 'p_statut_dispo: ', p_statut_dispo);
        logger.append_param(l_params, 'p_test: ', p_test);
        logger.log('>>>DÉBUT de la procédure', l_scope, NULL, l_params);
        IF p_id_album IS NULL THEN
            RAISE ex_id_is_null;
        END IF;
        -- afin de faire un seul update, on peuple un record avec toutes qui peuvent être mis à jour
        SELECT * INTO r_album
        FROM album
        WHERE id_album = p_id_album;
        UPDATE album
        SET
            titre = coalesce(
                p_titre, r_album.titre
            ), artiste = coalesce(
                p_artiste, r_album.artiste
            ), annee_sortie = coalesce(
                p_annee_sortie, r_album.annee_sortie
            ), id_genre = coalesce(
                p_id_genre, r_album.id_genre
            ),  format = coalesce(
                p_format, r_album.format
            ), statut_dispo = coalesce(
                p_statut_dispo, r_album.statut_dispo
            )
        WHERE
            id_album = p_id_album;
        -- RETURNING id_album, titre, artiste, annee_sortie, id_genre INTO r_album;
        l_nbre_rangee := sql%rowcount;
        logger.append_param(l_params, 'sql%l_nbre_rangee: ', l_nbre_rangee);
        logger.log('>>>FIN de la procédure', l_scope, NULL, l_params);
        IF p_test = 'N' THEN
            COMMIT;
        END IF;
        --creation d un objet JSON avec le status et l id_album maj en format JSON:API
        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type'       VALUE 'album',
                'id'         VALUE r_album.id_album,
                'attributes' VALUE JSON_OBJECT(
                    'titre'             VALUE r_album.titre,
                    'artiste'           VALUE r_album.artiste,
                    'anneeSortie'       VALUE TO_CHAR(r_album.annee_sortie, 'YYYY-MM-DD'),
                    'idGenre'           VALUE r_album.id_genre,
                    'format'            VALUE r_album.format,
                    'statutDispo'       VALUE r_album.statut_dispo
                )
            ),
            'meta' VALUE JSON_OBJECT(
                'status'     VALUE 'success',
                'statusCode' VALUE 200
            )
        );
        RETURN l_reponse;
    EXCEPTION
        WHEN ex_id_is_null THEN
            -- pas d utilisation de SQLERRM et SQLCODE car on a une exception personnalisée
            ROLLBACK;
            logger.log_error('>>>ERREUR de de type ex_id_is_null la procédure', l_scope, null, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '400',
                        'title'   VALUE 'ID de l''album requis',
                        'detail'  VALUE 'Erreur id est null lors de la maj de l''album',
                        'code'    VALUE TO_CHAR(-1),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;
        WHEN no_data_found THEN
            l_error_mess := sqlerrm;
            l_error_code := sqlcode;
            ROLLBACK;
            logger.log_error('>>>ERREUR de de type ex_id_inexistant la procédure', l_scope, null, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '404',
                        'title'   VALUE 'Album non trouvé',
                        'detail'  VALUE 'Erreur id inexistant '|| p_id_album || ' lors de la maj de l''album',
                        'code'    VALUE TO_CHAR(l_error_code),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;
        WHEN OTHERS THEN
            ROLLBACK;
            l_error_mess := sqlerrm;
            l_error_code := sqlcode;
            logger.log_error('>>>ERREUR de de type OTHERS la procédure', l_scope, null, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '500',
                        'title'   VALUE 'Erreur système',
                        'detail'  VALUE 'Erreur OTHERS lors de la mise à jour de l''album',
                        'code'    VALUE TO_CHAR(l_error_code),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;
    END upd_album; 
    /**
    * Description fonction pour effacer un album
    *
    * @version      1.0               Création de la fonction del_album
    *
    * @example      album_api.del_album (2);
    *
    * @issue: n/a
    *
    * @author       Rayan Eddeghai
    * @created      2026-11-02
    * @param        id_album            la clé primaire de l'album à mettre à jour
    * @param        p_test              paramètre pour ne pas sauvegarder les tests, si 'N' alors commit
    * @return       l_reponse           objet JSON avec un status et la clé primaire id_album de l'album créée
    * @exception    ex_id_is_null       si le paramètre p_id_album de l'album est null, retourne dans un objet JSON avec status et code d erreur -1
    * @exception    ex_id_inexistant    si aucune rangée dans la table ne correspond au p_id_album, code d erreur -2
    * @exception    OTHERS              exception autre non traitée, retourné dans un objet JSON avec status et code d erreur -999
    */
    FUNCTION del_album (
        p_id_album IN album.id_album%type, 
        p_test VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS
        l_scope              logger_logs.scope%type := gc_scope_prefix || 'del_album';
        l_params             logger.tab_param;
        l_nbre_rangee        NUMBER;
        l_reponse            VARCHAR2(4000);
        l_error_mess         VARCHAR2(4000);
        l_error_code         NUMBER;
        ex_id_is_null        EXCEPTION;
        ex_id_inexistant     EXCEPTION;
    BEGIN
        logger.append_param(l_params, 'p_id_album: ', p_id_album);
        logger.append_param(l_params, 'p_test: ', p_test);
        logger.log('>>>DÉBUT de la procédure', l_scope, NULL, l_params);
        IF p_id_album IS NULL THEN
            RAISE ex_id_is_null;
        END IF;        
        DELETE FROM album
        WHERE
            id_album = p_id_album;
        l_nbre_rangee := sql%rowcount;
        logger.append_param(l_params, 'SQL%ROWCOUNT: ', sql%rowcount);
        logger.log('>>>FIN de la procédure', l_scope, NULL, l_params);
        IF l_nbre_rangee = 0 THEN
            RAISE ex_id_inexistant;
        END IF;
        IF p_test = 'N' THEN
            COMMIT;
        END IF;
        --creation d un objet JSON avec le status et l id_album effacé en format JSON:API
        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type'  VALUE 'album',
                'id'    VALUE p_id_album
            ),
            'meta' VALUE JSON_OBJECT(
                'status'     VALUE 'success',
                'statusCode' VALUE 200
            )
        );
        RETURN l_reponse;
    EXCEPTION
            WHEN ex_id_is_null THEN
            l_error_mess := sqlerrm;
            l_error_code := sqlcode;
            ROLLBACK;
            logger.log_error('>>>ERREUR de de type ex_id_is_null', l_scope, null, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '400',
                        'title'   VALUE 'ID de l''album requis',
                        'detail'  VALUE 'Erreur id est null lors de l effacement de l''album',
                        'code'    VALUE TO_CHAR(-1),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;
        WHEN ex_id_inexistant THEN
            l_error_mess := sqlerrm;
            l_error_code := sqlcode;
            ROLLBACK;
            logger.log_error('>>>ERREUR de de type ex_id_inexistant', l_scope, null, l_params);
            --creation d un objet JSON avec un status error et un code d erreur
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '404',
                        'title'   VALUE 'Album non trouvé',
                        'detail'  VALUE 'Erreur id inexistant '|| p_id_album ||' lors de l effacement de l''album',
                        'code'    VALUE TO_CHAR(-2),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;
        WHEN OTHERS THEN
            ROLLBACK;
            l_error_mess := sqlerrm;
            l_error_code := sqlcode;
            logger.log_error('>>>ERREUR de de type OTHERS la procédure', l_scope, null, l_params);

            IF l_error_code = -2292 THEN
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '409',
                        'title'  VALUE 'Album référencé',
                        'detail' VALUE 'Impossible d''effacer l''album ' || p_id_album || ' : il est référencé par d''autres tables',
                        'code'   VALUE TO_CHAR(-2292),
                        'meta'   VALUE JSON_OBJECT('timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS'))
                    )
                )
            );
        ELSE
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '500',
                        'title'  VALUE 'Erreur système',
                        'detail' VALUE 'Erreur OTHERS lors de l''effacement de l''album',
                        'code'   VALUE TO_CHAR(l_error_code),
                        'meta'   VALUE JSON_OBJECT('timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS'))
                    )
                )
            );
        END IF;
            RETURN l_reponse;
    END del_album; /**
    * Description fonction pour retourner les information d un ou plusieurs albums
    *
    * @version      1.0                 Création de la fonction get_album
    *
    * @example      l_resultat := album_api.get_album (2);
    *
    * @issue        n/a
    *
    * @author       Rayan Eddeghai
    * @created      2026-11-02
    * @param        id_album            la clé primaire de l'album à retourner les informations, si null retourne tous les albums
    * @param        p_debut             rangée de départ
    * @param        p_taille            nombre de rangées à retourner
    * @return       l_reponse           tableau JSON qui contient les informations des albums
    * @exception    ex_aucun_album      si aucun album ne correspond aux critères une exception Oracle est levée avec un code d erreur -20001
    * @exception    OTHERS              excepttion autre non traitée, retourné dans un objet JSON avec status et code d erreur -999
    */
    FUNCTION get_album (
        p_id_album IN album.id_album%type DEFAULT NULL,
        p_debut IN NUMBER DEFAULT 0,
        p_taille IN NUMBER DEFAULT 25
    ) RETURN VARCHAR2 IS
        l_scope         logger_logs.scope%type := gc_scope_prefix || 'get_album';
        l_params        logger.tab_param;
        l_reponse       VARCHAR2(20000);
        l_json_album    VARCHAR2(20000);
        l_error_mess    VARCHAR2(4000);
        l_error_code    NUMBER;
        ex_aucun_album  EXCEPTION;
    BEGIN
        logger.append_param(l_params, 'p_id_album: ', p_id_album);
        logger.append_param(l_params, 'p_debut: ',    p_debut);
        logger.append_param(l_params, 'p_taille: ',   p_taille);

        logger.log('>>>DÉBUT de la procédure', l_scope, NULL, l_params);
        -- Requête pour récupérer les albums au format JSON:API
        SELECT JSON_ARRAYAGG(
            JSON_OBJECT(
                'type'  VALUE 'album',
                'id'    VALUE id_album,
                'attributes' VALUE JSON_OBJECT(
                    'titre'             VALUE titre,
                    'artiste'           VALUE artiste,
                    'anneeSortie'       VALUE TO_CHAR(annee_sortie, 'YYYY-MM-DD'),
                    'idGenre'           VALUE id_genre,
                    'format'            VALUE format,
                    'statutDispo'       VALUE statut_dispo
                )
            )
            ORDER BY id_album

        ) INTO l_json_album
        FROM (
            SELECT
            id_album,
            titre,
            artiste,
            annee_sortie,
            id_genre,
            format,                                                    -- [AJOUT]
            statut_dispo

            FROM album
            WHERE id_album=coalesce(p_id_album, id_album)
            ORDER BY id_album
            OFFSET p_debut ROWS FETCH NEXT p_taille ROWS ONLY
        );
        
        IF l_json_album IS NULL THEN
            RAISE ex_aucun_album;
        END IF;
        
        -- Formatage de la réponse conforme à JSON:API
        l_reponse := JSON_OBJECT(
            'data' VALUE l_json_album FORMAT JSON,
            'meta' VALUE JSON_OBJECT(
                'status'     VALUE 'success',
                'statusCode' VALUE 200,
                'pagination' VALUE JSON_OBJECT(
                    'offset' VALUE p_debut,
                    'limit'  VALUE p_taille
                )
            )
        );
        logger.append_param(l_params, 'l_reponse: ', l_reponse);
        logger.log('>>>FIN de la procédure', l_scope, NULL, l_params);
        RETURN l_reponse;
    EXCEPTION
        WHEN ex_aucun_album THEN
            logger.log_error('>>>ERREUR de de type ex_aucun_album', l_scope, null, l_params);
            -- Gestion de l'exception directement en PL/SQL au lieu de faire un RAISE_APPLICATION_ERROR
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '404',
                        'title'   VALUE 'Album non trouvé',
                        'detail'  VALUE 'Aucun album trouvé pour cette recherche',
                        'code'    VALUE TO_CHAR(-20001),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;
        WHEN OTHERS THEN
            l_error_mess := sqlerrm;
            l_error_code := sqlcode;
            logger.log_error('>>>ERREUR de de type OTHERS la procédure', l_scope, null, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '500',
                        'title'   VALUE 'Erreur système',
                        'detail'  VALUE 'Erreur OTHERS lors de la récupération de l''album',
                        'code'    VALUE TO_CHAR(l_error_code),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;
    END get_album;
END album_api;
/
SHOW ERRORS;