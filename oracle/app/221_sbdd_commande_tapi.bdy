CREATE OR REPLACE PACKAGE BODY COMMANDE_tapi IS

    gc_scope_prefix CONSTANT VARCHAR2(261) := lower($$plsql_unit_owner || '.' || $$plsql_unit) || '.';

    FUNCTION ins_commande (
        p_prix_total          IN commande.prix_total%TYPE,
        p_date_livraison      IN commande.date_livraison%TYPE,
        p_status              IN commande.status%TYPE,
        p_utilisateur_id_user IN commande.utilisateur_id_user%TYPE,
        p_date_création       IN commande.date_création%TYPE DEFAULT NULL,
        p_test                IN VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS
        l_scope                   VARCHAR2(61) := gc_scope_prefix || 'ins_commande';
        l_params                  logger.tab_param;
        l_id_commande             commande.id_commande%TYPE;
        l_date_creation           DATE := coalesce(p_date_création, SYSDATE);
        l_reponse                 VARCHAR2(4000);
        l_error_mess              VARCHAR2(4000);
        l_error_code              NUMBER;
        ex_valeur_nulle           EXCEPTION;
        ex_utilisateur_inexistant EXCEPTION;
        ex_prix_invalide          EXCEPTION;
        ex_date_invalide          EXCEPTION;
        PRAGMA EXCEPTION_INIT(ex_valeur_nulle, -1400);
        PRAGMA EXCEPTION_INIT(ex_utilisateur_inexistant, -2291);
    BEGIN
        logger.append_param(l_params, 'p_prix_total', p_prix_total);
        logger.append_param(l_params, 'p_date_livraison', p_date_livraison);
        logger.append_param(l_params, 'p_status', p_status);
        logger.append_param(l_params, 'p_utilisateur_id_user', p_utilisateur_id_user);
        logger.append_param(l_params, 'p_date_création', l_date_creation);
        logger.append_param(l_params, 'p_test', p_test);
        logger.log('>>>DÉBUT de l''insertion', l_scope, NULL, l_params);

        IF p_prix_total IS NOT NULL AND p_prix_total <= 0 THEN
            RAISE ex_prix_invalide;
        END IF;

        IF p_date_livraison IS NOT NULL AND p_date_livraison < l_date_creation THEN
            RAISE ex_date_invalide;
        END IF;

        INSERT INTO commande (
            prix_total,
            date_création,
            date_livraison,
            status,
            utilisateur_id_user
        ) VALUES (
            p_prix_total,
            l_date_creation,
            p_date_livraison,
            p_status,
            p_utilisateur_id_user
        ) RETURNING id_commande INTO l_id_commande;

        logger.append_param(l_params, 'l_id_commande', l_id_commande);

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type'       VALUE 'commande',
                'id'         VALUE l_id_commande,
                'attributes' VALUE JSON_OBJECT(
                    'prixTotal'         VALUE p_prix_total,
                    'dateCreation'      VALUE TO_CHAR(l_date_creation, 'YYYY-MM-DD"T"HH24:MI:SS'),
                    'dateLivraison'     VALUE TO_CHAR(p_date_livraison, 'YYYY-MM-DD"T"HH24:MI:SS'),
                    'status'            VALUE p_status,
                    'utilisateurIdUser' VALUE p_utilisateur_id_user
                )
            ),
            'meta' VALUE JSON_OBJECT(
                'status'     VALUE 'success',
                'statusCode' VALUE 201
            )
        );

        logger.log('>>>FIN de l''insertion', l_scope, NULL, l_params);
        RETURN l_reponse;

    EXCEPTION
        WHEN ex_valeur_nulle THEN
            ROLLBACK;
            l_error_code := SQLCODE;
            logger.log_error('>>>ERREUR de type ex_valeur_nulle', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '400',
                        'title'   VALUE 'Champs obligatoires manquants',
                        'detail'  VALUE 'Erreur colonne obligatoire NULL lors de l''insertion ORA-01400',
                        'code'    VALUE TO_CHAR(l_error_code),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;

        WHEN ex_prix_invalide THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_prix_invalide', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '400',
                        'title'   VALUE 'Prix total invalide',
                        'detail'  VALUE 'Le prix total doit être strictement supérieur à 0',
                        'code'    VALUE TO_CHAR(-20010),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;

        WHEN ex_date_invalide THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_date_invalide', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '400',
                        'title'   VALUE 'Date de livraison invalide',
                        'detail'  VALUE 'La date de livraison doit être supérieure ou égale à la date de création',
                        'code'    VALUE TO_CHAR(-20011),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;

        WHEN ex_utilisateur_inexistant THEN
            ROLLBACK;
            l_error_code := SQLCODE;
            logger.log_error('>>>ERREUR de type ex_utilisateur_inexistant', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '404',
                        'title'   VALUE 'Utilisateur non trouvé',
                        'detail'  VALUE 'Aucun utilisateur trouvé pour l''ID ' || p_utilisateur_id_user,
                        'code'    VALUE TO_CHAR(l_error_code),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;

        WHEN DUP_VAL_ON_INDEX THEN
            ROLLBACK;
            l_error_code := SQLCODE;
            logger.log_error('>>>ERREUR de type DUP_VAL_ON_INDEX', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '409',
                        'title'   VALUE 'Doublon',
                        'detail'  VALUE 'Une commande avec cette valeur unique existe déjà',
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
            l_error_mess := SQLERRM;
            l_error_code := SQLCODE;
            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '500',
                        'title'   VALUE 'Erreur système',
                        'detail'  VALUE 'Erreur OTHERS lors de l''insertion : ' || l_error_mess,
                        'code'    VALUE TO_CHAR(l_error_code),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;
    END ins_commande;

    FUNCTION get_commande (
        p_id_commande IN commande.id_commande%TYPE DEFAULT NULL,
        p_limite      IN NUMBER DEFAULT 25,
        p_debut       IN NUMBER DEFAULT 0,
        p_taille      IN NUMBER DEFAULT 25
    ) RETURN VARCHAR2 IS
        l_scope            VARCHAR2(61) := gc_scope_prefix || 'get_commande';
        l_params           logger.tab_param;
        l_json_commandes   CLOB;
        l_reponse_clob     CLOB;
        l_reponse          VARCHAR2(32767);
        l_error_mess       VARCHAR2(4000);
        l_error_code       NUMBER;
        ex_aucune_commande EXCEPTION;
    BEGIN
        logger.append_param(l_params, 'p_id_commande', p_id_commande);
        logger.append_param(l_params, 'p_limite', p_limite);
        logger.append_param(l_params, 'p_debut', p_debut);
        logger.append_param(l_params, 'p_taille', p_taille);
        logger.log('>>>DÉBUT de la sélection', l_scope, NULL, l_params);

        SELECT JSON_ARRAYAGG(
                   JSON_OBJECT(
                       'type'       VALUE 'commande',
                       'id'         VALUE id_commande,
                       'attributes' VALUE JSON_OBJECT(
                           'prixTotal'         VALUE prix_total,
                           'dateCreation'      VALUE TO_CHAR(date_création, 'YYYY-MM-DD"T"HH24:MI:SS'),
                           'dateLivraison'     VALUE TO_CHAR(date_livraison, 'YYYY-MM-DD"T"HH24:MI:SS'),
                           'status'            VALUE status,
                           'utilisateurIdUser' VALUE utilisateur_id_user
                       )
                   )
                   ORDER BY id_commande
                   RETURNING CLOB
               )
          INTO l_json_commandes
          FROM (
              SELECT id_commande, prix_total, date_création, date_livraison, status, utilisateur_id_user
                FROM commande
               WHERE id_commande = coalesce(p_id_commande, id_commande)
               ORDER BY id_commande
              OFFSET p_debut ROWS FETCH NEXT
                  CASE WHEN p_limite > 0 THEN LEAST(p_limite, p_taille) ELSE p_taille END
              ROWS ONLY
          );

        IF l_json_commandes IS NULL THEN
            RAISE ex_aucune_commande;
        END IF;

        SELECT JSON_OBJECT(
                   'data' VALUE l_json_commandes FORMAT JSON,
                   'meta' VALUE JSON_OBJECT(
                       'status'     VALUE 'success',
                       'statusCode' VALUE 200,
                       'pagination' VALUE JSON_OBJECT(
                           'offset' VALUE p_debut,
                           'limit'  VALUE CASE WHEN p_limite > 0 THEN LEAST(p_limite, p_taille) ELSE p_taille END
                       )
                   )
                   RETURNING CLOB
               )
          INTO l_reponse_clob
          FROM dual;

        l_reponse := DBMS_LOB.SUBSTR(l_reponse_clob, 32767, 1);

        logger.log('>>>FIN de la sélection', l_scope, NULL, l_params);
        RETURN l_reponse;

    EXCEPTION
        WHEN ex_aucune_commande THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_aucune_commande', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '404',
                        'title'   VALUE 'Commande non trouvée',
                        'detail'  VALUE CASE WHEN p_id_commande IS NULL
                                          THEN 'Aucune commande trouvée'
                                          ELSE 'Aucune commande trouvée pour l''ID ' || p_id_commande
                                     END,
                        'code'    VALUE TO_CHAR(-20001),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;

        WHEN OTHERS THEN
            ROLLBACK;
            l_error_mess := SQLERRM;
            l_error_code := SQLCODE;
            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '500',
                        'title'   VALUE 'Erreur système',
                        'detail'  VALUE 'Erreur OTHERS lors de la sélection : ' || l_error_mess,
                        'code'    VALUE TO_CHAR(l_error_code),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;
    END get_commande;

    FUNCTION upd_commande (
        p_id_commande         IN commande.id_commande%TYPE,
        p_prix_total          IN commande.prix_total%TYPE DEFAULT NULL,
        p_date_livraison      IN commande.date_livraison%TYPE DEFAULT NULL,
        p_status              IN commande.status%TYPE DEFAULT NULL,
        p_utilisateur_id_user IN commande.utilisateur_id_user%TYPE DEFAULT NULL,
        p_date_création       IN commande.date_création%TYPE DEFAULT NULL,
        p_test                IN VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS
        l_scope                   VARCHAR2(61) := gc_scope_prefix || 'upd_commande';
        l_params                  logger.tab_param;
        r_commande                commande%ROWTYPE;
        l_prix_total              commande.prix_total%TYPE;
        l_date_creation           commande.date_création%TYPE;
        l_date_livraison          commande.date_livraison%TYPE;
        l_status                  commande.status%TYPE;
        l_user_id                 commande.utilisateur_id_user%TYPE;
        l_reponse                 VARCHAR2(4000);
        l_error_mess              VARCHAR2(4000);
        l_error_code              NUMBER;
        ex_id_is_null             EXCEPTION;
        ex_id_inexistant          EXCEPTION;
        ex_prix_invalide          EXCEPTION;
        ex_date_invalide          EXCEPTION;
        ex_utilisateur_inexistant EXCEPTION;
        PRAGMA EXCEPTION_INIT(ex_utilisateur_inexistant, -2291);
    BEGIN
        logger.append_param(l_params, 'p_id_commande', p_id_commande);
        logger.append_param(l_params, 'p_prix_total', p_prix_total);
        logger.append_param(l_params, 'p_date_livraison', p_date_livraison);
        logger.append_param(l_params, 'p_status', p_status);
        logger.append_param(l_params, 'p_utilisateur_id_user', p_utilisateur_id_user);
        logger.append_param(l_params, 'p_date_création', p_date_création);
        logger.append_param(l_params, 'p_test', p_test);
        logger.log('>>>DÉBUT de la mise à jour', l_scope, NULL, l_params);

        IF p_id_commande IS NULL THEN
            RAISE ex_id_is_null;
        END IF;

        BEGIN
            SELECT *
              INTO r_commande
              FROM commande
             WHERE id_commande = p_id_commande;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE ex_id_inexistant;
        END;

        l_prix_total     := coalesce(p_prix_total, r_commande.prix_total);
        l_date_creation  := coalesce(p_date_création, r_commande.date_création);
        l_date_livraison := coalesce(p_date_livraison, r_commande.date_livraison);
        l_status         := coalesce(p_status, r_commande.status);
        l_user_id        := coalesce(p_utilisateur_id_user, r_commande.utilisateur_id_user);

        IF l_prix_total <= 0 THEN
            RAISE ex_prix_invalide;
        END IF;

        IF l_date_livraison < l_date_creation THEN
            RAISE ex_date_invalide;
        END IF;

        UPDATE commande
           SET prix_total          = l_prix_total,
               date_création       = l_date_creation,
               date_livraison      = l_date_livraison,
               status              = l_status,
               utilisateur_id_user = l_user_id
         WHERE id_commande = p_id_commande;

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type'       VALUE 'commande',
                'id'         VALUE p_id_commande,
                'attributes' VALUE JSON_OBJECT(
                    'prixTotal'         VALUE l_prix_total,
                    'dateCreation'      VALUE TO_CHAR(l_date_creation, 'YYYY-MM-DD"T"HH24:MI:SS'),
                    'dateLivraison'     VALUE TO_CHAR(l_date_livraison, 'YYYY-MM-DD"T"HH24:MI:SS'),
                    'status'            VALUE l_status,
                    'utilisateurIdUser' VALUE l_user_id
                )
            ),
            'meta' VALUE JSON_OBJECT(
                'status'     VALUE 'success',
                'statusCode' VALUE 200
            )
        );

        logger.log('>>>FIN de la mise à jour', l_scope, NULL, l_params);
        RETURN l_reponse;

    EXCEPTION
        WHEN ex_id_is_null THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_id_is_null', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '400',
                        'title'   VALUE 'ID de commande requis',
                        'detail'  VALUE 'Erreur : l''ID de la commande ne peut pas être null lors de la mise à jour',
                        'code'    VALUE TO_CHAR(-1),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;

        WHEN ex_id_inexistant THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_id_inexistant', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '404',
                        'title'   VALUE 'Commande non trouvée',
                        'detail'  VALUE 'Aucune commande existante avec l''ID ' || p_id_commande,
                        'code'    VALUE TO_CHAR(-2),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;

        WHEN ex_prix_invalide THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_prix_invalide', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '400',
                        'title'   VALUE 'Prix total invalide',
                        'detail'  VALUE 'Le prix total doit être strictement supérieur à 0',
                        'code'    VALUE TO_CHAR(-20010),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;

        WHEN ex_date_invalide THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_date_invalide', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '400',
                        'title'   VALUE 'Date de livraison invalide',
                        'detail'  VALUE 'La date de livraison doit être supérieure ou égale à la date de création',
                        'code'    VALUE TO_CHAR(-20011),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;

        WHEN ex_utilisateur_inexistant THEN
            ROLLBACK;
            l_error_code := SQLCODE;
            logger.log_error('>>>ERREUR de type ex_utilisateur_inexistant', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '404',
                        'title'   VALUE 'Utilisateur non trouvé',
                        'detail'  VALUE 'Aucun utilisateur trouvé pour l''ID ' || p_utilisateur_id_user,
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
            l_error_mess := SQLERRM;
            l_error_code := SQLCODE;
            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '500',
                        'title'   VALUE 'Erreur système',
                        'detail'  VALUE 'Erreur OTHERS lors de la mise à jour : ' || l_error_mess,
                        'code'    VALUE TO_CHAR(l_error_code),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;
    END upd_commande;

    FUNCTION del_commande (
        p_id_commande IN commande.id_commande%TYPE,
        p_test        IN VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS
        l_scope                 VARCHAR2(61) := gc_scope_prefix || 'del_commande';
        l_params                logger.tab_param;
        l_nbre_rangee           NUMBER;
        l_reponse               VARCHAR2(4000);
        l_error_mess            VARCHAR2(4000);
        l_error_code            NUMBER;
        ex_id_is_null           EXCEPTION;
        ex_id_inexistant        EXCEPTION;
        ex_commande_avec_lignes EXCEPTION;
        PRAGMA EXCEPTION_INIT(ex_commande_avec_lignes, -2292);
    BEGIN
        logger.append_param(l_params, 'p_id_commande', p_id_commande);
        logger.append_param(l_params, 'p_test', p_test);
        logger.log('>>>DÉBUT de la suppression', l_scope, NULL, l_params);

        IF p_id_commande IS NULL THEN
            RAISE ex_id_is_null;
        END IF;

        DELETE FROM commande
         WHERE id_commande = p_id_commande;

        l_nbre_rangee := SQL%ROWCOUNT;
        logger.append_param(l_params, 'SQL%ROWCOUNT', l_nbre_rangee);

        IF l_nbre_rangee = 0 THEN
            RAISE ex_id_inexistant;
        END IF;

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type' VALUE 'commande',
                'id'   VALUE p_id_commande
            ),
            'meta' VALUE JSON_OBJECT(
                'status'     VALUE 'success',
                'statusCode' VALUE 200
            )
        );

        logger.log('>>>FIN de la suppression', l_scope, NULL, l_params);
        RETURN l_reponse;

    EXCEPTION
        WHEN ex_id_is_null THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_id_is_null', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '400',
                        'title'   VALUE 'ID de commande requis',
                        'detail'  VALUE 'Erreur : l''ID de la commande est obligatoire pour la suppression',
                        'code'    VALUE TO_CHAR(-1),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;

        WHEN ex_id_inexistant THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_id_inexistant', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '404',
                        'title'   VALUE 'Commande non trouvée',
                        'detail'  VALUE 'Erreur : ID inexistant ' || p_id_commande || ' lors de la suppression',
                        'code'    VALUE TO_CHAR(-2),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;

        WHEN ex_commande_avec_lignes THEN
            ROLLBACK;
            l_error_code := SQLCODE;
            logger.log_error('>>>ERREUR de type ex_commande_avec_lignes', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '409',
                        'title'   VALUE 'Conflit : commande liée à des produits',
                        'detail'  VALUE 'Impossible de supprimer la commande ' || p_id_commande || ' car elle contient des lignes dans produit_commande',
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
            l_error_mess := SQLERRM;
            l_error_code := SQLCODE;
            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);
            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status'  VALUE '500',
                        'title'   VALUE 'Erreur système',
                        'detail'  VALUE 'Erreur OTHERS lors de la suppression : ' || l_error_mess,
                        'code'    VALUE TO_CHAR(l_error_code),
                        'meta'    VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );
            RETURN l_reponse;
    END del_commande;

END COMMANDE_tapi;
/
SHOW ERRORS;

EXIT;
