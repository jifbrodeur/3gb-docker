/**
 * Implémentation de l'API de gestion de l'historique de l'inventaire.
 *
 * @author Wissale Elhamidi
 * @version 2.1.0
 */

CREATE OR REPLACE PACKAGE BODY historique_inventaire_api AS

    -- Variable globale pour logger afin de contenir le nom du package
    gc_scope_prefix CONSTANT VARCHAR2(261) :=
        LOWER($$plsql_unit_owner || '.' || $$plsql_unit) || '.';


    /**
    * Description   Fonction pour insérer une action dans l'historique inventaire
    *
    * @version      2.1.0
    * @author       Wissale Elhamidi
    * @created      2026-11-05
    *
    * @param        p_date_ajout       Date de l'ajout
    * @param        p_id_utilisateur   Identifiant de l'utilisateur
    * @param        p_id_album         Identifiant de l'album
    * @param        p_test             Si 'N', effectue un COMMIT
    *
    * @return       Objet JSON contenant l'identifiant créé
    */

    FUNCTION ins_historique_inventaire (
        p_date_ajout       historique_inventaire.date_ajout%TYPE,
        p_id_utilisateur   historique_inventaire.id_utilisateur%TYPE,
        p_id_album         historique_inventaire.id_album%TYPE,
        p_test             VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 AS

        l_scope                  logger_logs.scope%TYPE := gc_scope_prefix || 'ins_historique_inventaire';
        l_params                 logger.tab_param;
        l_id_action_inventaire   historique_inventaire.id_action_inventaire%TYPE;
        l_nbre_utilisateur       NUMBER;
        l_nbre_album             NUMBER;
        l_reponse                VARCHAR2(4000);
        l_error_code             NUMBER;

        ex_date_ajout_null       EXCEPTION;
        ex_utilisateur_null      EXCEPTION;
        ex_album_null            EXCEPTION;
        ex_utilisateur_inexistant EXCEPTION;
        ex_album_inexistant      EXCEPTION;

    BEGIN

        logger.append_param(l_params, 'p_date_ajout: ', p_date_ajout);
        logger.append_param(l_params, 'p_id_utilisateur: ', p_id_utilisateur);
        logger.append_param(l_params, 'p_id_album: ', p_id_album);
        logger.append_param(l_params, 'p_test: ', p_test);

        logger.log('>>>DÉBUT de la procédure', l_scope, NULL, l_params);

        -- Vérification des paramètres obligatoires
        IF p_date_ajout IS NULL THEN
            RAISE ex_date_ajout_null;
        END IF;

        IF p_id_utilisateur IS NULL THEN
            RAISE ex_utilisateur_null;
        END IF;

        IF p_id_album IS NULL THEN
            RAISE ex_album_null;
        END IF;

        -- Vérification de l'existence de l'utilisateur
        SELECT COUNT(*)
        INTO l_nbre_utilisateur
        FROM utilisateurs
        WHERE id_utilisateur = p_id_utilisateur;

        IF l_nbre_utilisateur = 0 THEN
            RAISE ex_utilisateur_inexistant;
        END IF;

        -- Vérification de l'existence de l'album
        SELECT COUNT(*)
        INTO l_nbre_album
        FROM album
        WHERE id_album = p_id_album;

        IF l_nbre_album = 0 THEN
            RAISE ex_album_inexistant;
        END IF;

        -- Insertion d'une action dans historique_inventaire
        INSERT INTO historique_inventaire (
            date_ajout,
            id_utilisateur,
            id_album
        )
        VALUES (
            p_date_ajout,
            p_id_utilisateur,
            p_id_album
        )
        RETURNING id_action_inventaire INTO l_id_action_inventaire;

        logger.append_param(l_params, 'l_id_action_inventaire: ', l_id_action_inventaire);

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        -- Création de la réponse JSON
        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type' VALUE 'historique_inventaire',
                'id' VALUE l_id_action_inventaire,
                'attributes' VALUE JSON_OBJECT(
                    'dateAjout' VALUE p_date_ajout,
                    'idUtilisateur' VALUE p_id_utilisateur,
                    'idAlbum' VALUE p_id_album
                )
            ),
            'meta' VALUE JSON_OBJECT(
                'status' VALUE 'success',
                'statusCode' VALUE 201
            )
        );

        logger.log('>>>FIN de la procédure', l_scope, NULL, l_params);

        RETURN l_reponse;

    EXCEPTION

        WHEN ex_date_ajout_null OR ex_utilisateur_null OR ex_album_null THEN

            ROLLBACK;

            logger.log_error('>>>ERREUR de paramètre obligatoire', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '400',
                        'title' VALUE 'Paramètre obligatoire manquant',
                        'detail' VALUE 'La date, l utilisateur et l album sont obligatoires',
                        'code' VALUE TO_CHAR(-1),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

        WHEN ex_utilisateur_inexistant THEN

            ROLLBACK;

            logger.log_error('>>>ERREUR utilisateur inexistant', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '404',
                        'title' VALUE 'Utilisateur non trouvé',
                        'detail' VALUE 'L utilisateur indiqué n existe pas',
                        'code' VALUE TO_CHAR(-2),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

        WHEN ex_album_inexistant THEN

            ROLLBACK;

            logger.log_error('>>>ERREUR album inexistant', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '404',
                        'title' VALUE 'Album non trouvé',
                        'detail' VALUE 'L album indiqué n existe pas',
                        'code' VALUE TO_CHAR(-3),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

        WHEN DUP_VAL_ON_INDEX THEN

            ROLLBACK;

            logger.log_error('>>>ERREUR doublon', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '409',
                        'title' VALUE 'Conflit',
                        'detail' VALUE 'Une valeur en double empêche l insertion',
                        'code' VALUE TO_CHAR(SQLCODE),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

        WHEN OTHERS THEN

            ROLLBACK;

            l_error_code := SQLCODE;

            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);

            -- ORA-01400 : insertion d'une valeur NULL dans une colonne obligatoire
            IF l_error_code = -1400 THEN

                l_reponse := JSON_OBJECT(
                    'errors' VALUE JSON_ARRAY(
                        JSON_OBJECT(
                            'status' VALUE '400',
                            'title' VALUE 'Valeur obligatoire manquante',
                            'detail' VALUE 'Une colonne obligatoire ne peut pas être NULL',
                            'code' VALUE TO_CHAR(l_error_code),
                            'meta' VALUE JSON_OBJECT(
                                'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                            )
                        )
                    )
                );

            ELSE

                l_reponse := JSON_OBJECT(
                    'errors' VALUE JSON_ARRAY(
                        JSON_OBJECT(
                            'status' VALUE '500',
                            'title' VALUE 'Erreur système',
                            'detail' VALUE 'Erreur lors de l insertion dans historique_inventaire',
                            'code' VALUE TO_CHAR(l_error_code),
                            'meta' VALUE JSON_OBJECT(
                                'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                            )
                        )
                    )
                );

            END IF;

            RETURN l_reponse;

    END ins_historique_inventaire;


    /**
    * Description   Fonction pour mettre à jour une action de l'historique inventaire
    *
    * @version      2.1.0
    * @author       Wissale Elhamidi
    * @created      2026-11-05
    *
    * @param        p_id_action_inventaire   Clé primaire de l'action
    * @param        p_date_ajout             Nouvelle date d'ajout
    * @param        p_id_utilisateur         Nouvel identifiant utilisateur
    * @param        p_id_album               Nouvel identifiant album
    * @param        p_test                   Si 'N', effectue un COMMIT
    *
    * @return       Objet JSON contenant les informations modifiées
    */

    FUNCTION upd_historique_inventaire (
        p_id_action_inventaire   IN historique_inventaire.id_action_inventaire%TYPE,
        p_date_ajout             IN historique_inventaire.date_ajout%TYPE DEFAULT NULL,
        p_id_utilisateur         IN historique_inventaire.id_utilisateur%TYPE DEFAULT NULL,
        p_id_album               IN historique_inventaire.id_album%TYPE DEFAULT NULL,
        p_test                   VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS

        l_scope                  logger_logs.scope%TYPE := gc_scope_prefix || 'upd_historique_inventaire';
        l_params                 logger.tab_param;
        l_id_action_inventaire   historique_inventaire.id_action_inventaire%TYPE;
        r_historique             historique_inventaire%ROWTYPE;
        l_nbre_utilisateur       NUMBER;
        l_nbre_album             NUMBER;
        l_reponse                VARCHAR2(4000);
        l_error_code             NUMBER;

        ex_id_is_null            EXCEPTION;
        ex_utilisateur_inexistant EXCEPTION;
        ex_album_inexistant      EXCEPTION;

    BEGIN

        logger.append_param(l_params, 'p_id_action_inventaire: ', p_id_action_inventaire);
        logger.append_param(l_params, 'p_date_ajout: ', p_date_ajout);
        logger.append_param(l_params, 'p_id_utilisateur: ', p_id_utilisateur);
        logger.append_param(l_params, 'p_id_album: ', p_id_album);
        logger.append_param(l_params, 'p_test: ', p_test);

        logger.log('>>>DÉBUT de la procédure', l_scope, NULL, l_params);

        -- Vérification de la clé primaire
        IF p_id_action_inventaire IS NULL THEN
            RAISE ex_id_is_null;
        END IF;

        -- Vérification de l'existence de l'action
        SELECT *
        INTO r_historique
        FROM historique_inventaire
        WHERE id_action_inventaire = p_id_action_inventaire;

        -- Vérification de l'existence de l'utilisateur si un nouvel ID est fourni
        IF p_id_utilisateur IS NOT NULL THEN

            SELECT COUNT(*)
            INTO l_nbre_utilisateur
            FROM utilisateurs
            WHERE id_utilisateur = p_id_utilisateur;

            IF l_nbre_utilisateur = 0 THEN
                RAISE ex_utilisateur_inexistant;
            END IF;

        END IF;

        -- Vérification de l'existence de l'album si un nouvel ID est fourni
        IF p_id_album IS NOT NULL THEN

            SELECT COUNT(*)
            INTO l_nbre_album
            FROM album
            WHERE id_album = p_id_album;

            IF l_nbre_album = 0 THEN
                RAISE ex_album_inexistant;
            END IF;

        END IF;

        -- Mise à jour des informations
        -- COALESCE conserve l'ancienne valeur si le paramètre est NULL
        UPDATE historique_inventaire
        SET
            date_ajout = COALESCE(p_date_ajout, r_historique.date_ajout),
            id_utilisateur = COALESCE(p_id_utilisateur, r_historique.id_utilisateur),
            id_album = COALESCE(p_id_album, r_historique.id_album)
        WHERE id_action_inventaire = p_id_action_inventaire
        RETURNING id_action_inventaire INTO l_id_action_inventaire;

        -- Récupération des valeurs réellement enregistrées
        SELECT *
        INTO r_historique
        FROM historique_inventaire
        WHERE id_action_inventaire = l_id_action_inventaire;

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        -- Création de la réponse JSON
        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type' VALUE 'historique_inventaire',
                'id' VALUE l_id_action_inventaire,
                'attributes' VALUE JSON_OBJECT(
                    'dateAjout' VALUE r_historique.date_ajout,
                    'idUtilisateur' VALUE r_historique.id_utilisateur,
                    'idAlbum' VALUE r_historique.id_album
                )
            ),
            'meta' VALUE JSON_OBJECT(
                'status' VALUE 'success',
                'statusCode' VALUE 200
            )
        );

        logger.log('>>>FIN de la procédure', l_scope, NULL, l_params);

        RETURN l_reponse;

    EXCEPTION

        WHEN ex_id_is_null THEN

            ROLLBACK;

            logger.log_error('>>>ERREUR de type ex_id_is_null', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '400',
                        'title' VALUE 'ID de l action requis',
                        'detail' VALUE 'L identifiant ne peut pas être NULL',
                        'code' VALUE TO_CHAR(-1),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

        WHEN NO_DATA_FOUND THEN

            ROLLBACK;

            logger.log_error('>>>ERREUR action inexistante', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '404',
                        'title' VALUE 'Action non trouvée',
                        'detail' VALUE 'Aucune action ne correspond à cet identifiant',
                        'code' VALUE TO_CHAR(-2),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

        WHEN ex_utilisateur_inexistant THEN

            ROLLBACK;

            logger.log_error('>>>ERREUR utilisateur inexistant', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '404',
                        'title' VALUE 'Utilisateur non trouvé',
                        'detail' VALUE 'Le nouvel utilisateur indiqué n existe pas',
                        'code' VALUE TO_CHAR(-3),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

        WHEN ex_album_inexistant THEN

            ROLLBACK;

            logger.log_error('>>>ERREUR album inexistant', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '404',
                        'title' VALUE 'Album non trouvé',
                        'detail' VALUE 'Le nouvel album indiqué n existe pas',
                        'code' VALUE TO_CHAR(-4),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

        WHEN OTHERS THEN

            ROLLBACK;

            l_error_code := SQLCODE;

            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '500',
                        'title' VALUE 'Erreur système',
                        'detail' VALUE 'Erreur lors de la mise à jour de historique_inventaire',
                        'code' VALUE TO_CHAR(l_error_code),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

    END upd_historique_inventaire;


    /**
    * Description   Fonction pour effacer une action de l'historique inventaire
    *
    * @version      2.1.0
    * @author       Wissale Elhamidi
    * @created      2026-11-05
    *
    * @param        p_id_action_inventaire   Clé primaire de l'action à supprimer
    * @param        p_test                   Si 'N', effectue un COMMIT
    *
    * @return       Objet JSON contenant l'identifiant supprimé
    */

    FUNCTION del_historique_inventaire (
        p_id_action_inventaire IN historique_inventaire.id_action_inventaire%TYPE,
        p_test                 VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS

        l_scope          logger_logs.scope%TYPE := gc_scope_prefix || 'del_historique_inventaire';
        l_params         logger.tab_param;
        l_nbre_rangee    NUMBER;
        l_reponse        VARCHAR2(4000);
        l_error_code     NUMBER;

        ex_id_is_null    EXCEPTION;
        ex_id_inexistant EXCEPTION;

    BEGIN

        logger.append_param(l_params, 'p_id_action_inventaire: ', p_id_action_inventaire);
        logger.append_param(l_params, 'p_test: ', p_test);

        logger.log('>>>DÉBUT de la procédure', l_scope, NULL, l_params);

        -- Vérification de la clé primaire
        IF p_id_action_inventaire IS NULL THEN
            RAISE ex_id_is_null;
        END IF;

        -- Suppression de l'action
        DELETE FROM historique_inventaire
        WHERE id_action_inventaire = p_id_action_inventaire;

        l_nbre_rangee := SQL%ROWCOUNT;

        logger.append_param(l_params, 'SQL%ROWCOUNT: ', l_nbre_rangee);

        IF l_nbre_rangee = 0 THEN
            RAISE ex_id_inexistant;
        END IF;

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type' VALUE 'historique_inventaire',
                'id' VALUE p_id_action_inventaire
            ),
            'meta' VALUE JSON_OBJECT(
                'status' VALUE 'success',
                'statusCode' VALUE 200
            )
        );

        logger.log('>>>FIN de la procédure', l_scope, NULL, l_params);

        RETURN l_reponse;

    EXCEPTION

        WHEN ex_id_is_null THEN

            ROLLBACK;

            logger.log_error('>>>ERREUR de type ex_id_is_null', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '400',
                        'title' VALUE 'ID de l action requis',
                        'detail' VALUE 'L identifiant ne peut pas être NULL',
                        'code' VALUE TO_CHAR(-1),
                        'meta' VALUE JSON_OBJECT(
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
                        'status' VALUE '404',
                        'title' VALUE 'Action non trouvée',
                        'detail' VALUE 'Aucune action ne correspond à cet identifiant',
                        'code' VALUE TO_CHAR(-2),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

        WHEN OTHERS THEN

            ROLLBACK;

            l_error_code := SQLCODE;

            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '500',
                        'title' VALUE 'Erreur système',
                        'detail' VALUE 'Erreur lors de l effacement de historique_inventaire',
                        'code' VALUE TO_CHAR(l_error_code),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

    END del_historique_inventaire;


        /**
    * Description   Fonction pour retourner les informations d'une ou plusieurs actions de l'inventaire
    *
    * @version      2.1.0
    * @author       Wissale Elhamidi
    * @created      2026-11-05
    *
    * @param        p_id_action_inventaire   Clé primaire à rechercher, NULL retourne toutes les actions
    * @param        p_limite                 Nombre maximum de rangées à retourner
    * @param        p_debut                  Rangée de départ
    * @param        p_taille                 Taille maximale de la page
    *
    * @return       l_reponse                Tableau JSON contenant les informations de l'historique
    */

    FUNCTION get_historique_inventaire (
        p_id_action_inventaire IN historique_inventaire.id_action_inventaire%TYPE DEFAULT NULL,
        p_limite               IN NUMBER DEFAULT 25,
        p_debut                IN NUMBER DEFAULT 0,
        p_taille               IN NUMBER DEFAULT 25
    ) RETURN VARCHAR2 IS

        l_scope             logger_logs.scope%TYPE := gc_scope_prefix || 'get_historique_inventaire';
        l_params            logger.tab_param;
        l_reponse           VARCHAR2(4000);
        l_json_historique   VARCHAR2(4000);
        l_error_mess        VARCHAR2(4000);
        l_error_code        NUMBER;

        ex_aucun_historique EXCEPTION;

    BEGIN

        logger.append_param(l_params, 'p_id_action_inventaire: ', p_id_action_inventaire);
        logger.append_param(l_params, 'p_limite: ', p_limite);
        logger.append_param(l_params, 'p_debut: ', p_debut);
        logger.append_param(l_params, 'p_taille: ', p_taille);

        logger.log('>>>DÉBUT de la procédure', l_scope, NULL, l_params);

        -- Récupération des actions avec pagination
        -- La pagination est appliquée dans la sous-requête avant JSON_ARRAYAGG

        SELECT JSON_ARRAYAGG(
            JSON_OBJECT(
                'type' VALUE 'historique_inventaire',
                'id' VALUE id_action_inventaire,
                'attributes' VALUE JSON_OBJECT(
                    'dateAjout'       VALUE date_ajout,
                    'idUtilisateur'   VALUE id_utilisateur,
                    'idAlbum'         VALUE id_album
                )
            )
            ORDER BY id_action_inventaire
        )
        INTO l_json_historique
        FROM (
            SELECT
                id_action_inventaire,
                date_ajout,
                id_utilisateur,
                id_album
            FROM historique_inventaire
            WHERE id_action_inventaire = COALESCE(
                p_id_action_inventaire,
                id_action_inventaire
            )
            ORDER BY id_action_inventaire
            OFFSET p_debut ROWS
            FETCH NEXT
                CASE
                    WHEN p_limite > 0 THEN LEAST(p_limite, p_taille)
                    ELSE p_taille
                END
            ROWS ONLY
        );

        IF l_json_historique IS NULL THEN
            RAISE ex_aucun_historique;
        END IF;

        -- Création de la réponse JSON au format JSON:API
        l_reponse := JSON_OBJECT(
            'data' VALUE l_json_historique FORMAT JSON,
            'meta' VALUE JSON_OBJECT(
                'status' VALUE 'success',
                'statusCode' VALUE 200,
                'pagination' VALUE JSON_OBJECT(
                    'offset' VALUE p_debut,
                    'limit' VALUE
                        CASE
                            WHEN p_limite > 0 THEN LEAST(p_limite, p_taille)
                            ELSE p_taille
                        END
                )
            )
        );

        logger.append_param(l_params, 'l_reponse: ', l_reponse);

        logger.log('>>>FIN de la procédure', l_scope, NULL, l_params);

        RETURN l_reponse;

    EXCEPTION

        WHEN ex_aucun_historique THEN

            logger.log_error('>>>ERREUR de type ex_aucun_historique', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '404',
                        'title' VALUE 'Historique inventaire non trouvé',
                        'detail' VALUE 'Aucune action trouvée pour cette recherche',
                        'code' VALUE TO_CHAR(-20001),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

        WHEN OTHERS THEN

            l_error_mess := SQLERRM;
            l_error_code := SQLCODE;

            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);

            l_reponse := JSON_OBJECT(
                'errors' VALUE JSON_ARRAY(
                    JSON_OBJECT(
                        'status' VALUE '500',
                        'title' VALUE 'Erreur système',
                        'detail' VALUE 'Erreur lors de la récupération de historique_inventaire',
                        'code' VALUE TO_CHAR(l_error_code),
                        'meta' VALUE JSON_OBJECT(
                            'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                        )
                    )
                )
            );

            RETURN l_reponse;

    END get_historique_inventaire;

END historique_inventaire_api;
/