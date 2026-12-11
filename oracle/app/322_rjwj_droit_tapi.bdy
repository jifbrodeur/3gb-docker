create or replace PACKAGE BODY droit_api AS

    gc_scope_prefix CONSTANT VARCHAR2(261) := lower($$plsql_unit_owner || '.' || $$plsql_unit) || '.';

    ex_nom_droit_null   EXCEPTION;
    ex_description_null EXCEPTION;
    ex_id_is_null     EXCEPTION;
    ex_id_inexistant  EXCEPTION;
    ex_aucun_droit    EXCEPTION;
    ex_droit_utilise  EXCEPTION;  
    PRAGMA EXCEPTION_INIT(ex_droit_utilise, -2292);


    FUNCTION reponse_erreur (
        p_status VARCHAR2,
        p_title  VARCHAR2,
        p_detail VARCHAR2,
        p_code   NUMBER
    ) RETURN VARCHAR2 IS
    BEGIN
        RETURN JSON_OBJECT(
            'errors' VALUE JSON_ARRAY(
                JSON_OBJECT(
                    'status' VALUE p_status,
                    'title'  VALUE p_title,
                    'detail' VALUE p_detail,
                    'code'   VALUE TO_CHAR(p_code),
                    'meta'   VALUE JSON_OBJECT(
                        'timestamp' VALUE TO_CHAR(SYSDATE, 'YYYY-MM-DD"T"HH24:MI:SS')
                    )
                )
            )
        );
    END reponse_erreur;

-- FONCTION INSERT


    /**
     * Description   fonction pour insérer un droit
     *
     * @version      1.0                 Création de la fonction ins_droit
     * @version      1.1                 p_description obligatoire: retourne 400 si elle est NULL (au lieu de 500)
     *
     * @example      l_reponse := droit_api.ins_droit('lecture', 'Peut consulter le catalogue', 'O');
     *
     * @issue        p_description NULL retournait 500 (ORA-01400); corrigé en 1.1
     *
     * @author       Jules Venne
     * @created      2026-11-03
     * @param        p_nom_droit         nom du droit (obligatoire)
     * @param        p_description       description du droit (obligatoire)
     * @param        p_test              paramètre pour ne pas sauvegarder les tests, si 'N' alors commit
     * @return       l_reponse           objet JSON:API avec data (id du droit créé) et meta 201, ou errors (400, 409, 500)
     * @exception    ex_nom_droit_null   si p_nom_droit est NULL, retourne une erreur JSON 400 avec le code d erreur -1
     * @exception    ex_description_null si p_description est NULL, retourne une erreur JSON 400 avec le code d erreur -1
     * @exception    DUP_VAL_ON_INDEX    si une valeur unique existe déjà dans droit, retourne une erreur JSON 409
     * @exception    OTHERS              toute autre erreur imprévue, journalisée avec Logger, retourne une erreur JSON 500
     */
    FUNCTION ins_droit (
        p_nom_droit   droit.nom_droit%TYPE,
        p_description droit.description%TYPE,
        p_test        VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS

        l_scope    logger_logs.scope%TYPE := gc_scope_prefix || 'ins_droit';
        l_params   logger.tab_param;
        l_id_droit droit.id_droit%TYPE;
        l_reponse  VARCHAR2(4000);

 
     
    BEGIN


        logger.append_param(l_params, 'p_nom_droit: ', p_nom_droit);
        logger.append_param(l_params, 'p_description: ', p_description);
        logger.append_param(l_params, 'p_test: ', p_test);
        logger.log('>>>DÉBUT de la fonction', l_scope, NULL, l_params);

        IF p_nom_droit IS NULL THEN
            RAISE ex_nom_droit_null;
        END IF;

        IF p_description IS NULL THEN
            RAISE ex_description_null;
        END IF;

        INSERT INTO droit (nom_droit, description)
        VALUES (p_nom_droit, p_description)
        RETURNING id_droit INTO l_id_droit;

        logger.append_param(l_params, 'l_id_droit: ', l_id_droit);

        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type'       VALUE 'droits',
                'id'         VALUE l_id_droit,
                'attributes' VALUE JSON_OBJECT(
                    'nomDroit'    VALUE p_nom_droit,
                    'description' VALUE p_description
                )
            ),
            'meta' VALUE JSON_OBJECT(
                'status'     VALUE 'success',
                'statusCode' VALUE 201
            )
        );

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        logger.log('>>>FIN de la fonction', l_scope, NULL, l_params);
        RETURN l_reponse;

    EXCEPTION
        WHEN ex_nom_droit_null THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_nom_droit_null', l_scope, NULL, l_params);
            RETURN reponse_erreur('400', 'Nom du droit requis',
                'Le paramètre p_nom_droit est null lors de l insertion dans droit', -1);

        WHEN ex_description_null THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_description_null', l_scope, NULL, l_params);
            RETURN reponse_erreur('400', 'Description du droit requise',
                'Le paramètre p_description est null lors de l insertion dans droit', -1);

        WHEN DUP_VAL_ON_INDEX THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type DUP_VAL_ON_INDEX', l_scope, NULL, l_params);
            RETURN reponse_erreur('409', 'Droit déjà existant',
                'Une valeur unique existe déjà dans droit', SQLCODE);

        WHEN OTHERS THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);
            RETURN reponse_erreur('500', 'Erreur système',
                'Erreur lors de l insertion dans droit', SQLCODE);
    END ins_droit;


-- FONCTION UPDATE

    /**
     * Description   fonction pour modifier un droit - un paramètre NULL conserve l ancienne valeur
     *
     * @version      1.0                 Création de la fonction upd_droit
     *
     * @example      l_reponse := droit_api.upd_droit(1, 'ecriture', NULL, 'O');
     *
     * @issue        n/a
     *
     * @author       Jules Venne
     * @created      2026-11-02
     * @param        p_id_droit          clé primaire du droit à modifier (obligatoire)
     * @param        p_nom_droit         nouveau nom du droit (optionnel)
     * @param        p_description       nouvelle description du droit (optionnel)
     * @param        p_test              paramètre pour ne pas sauvegarder les tests, si 'N' alors commit
     * @return       l_reponse           objet JSON:API avec data (valeurs enregistrées) et meta 200, ou errors (400, 404, 409, 500)
     * @exception    ex_id_is_null       si p_id_droit est NULL, retourne une erreur JSON 400 avec le code d erreur -1
     * @exception    ex_id_inexistant    si aucune rangée n est modifiée, retourne une erreur JSON 404 avec le code d erreur -2
     * @exception    DUP_VAL_ON_INDEX    si une valeur unique existe déjà dans droit, retourne une erreur JSON 409
     * @exception    OTHERS              toute autre erreur imprévue, journalisée avec Logger, retourne une erreur JSON 500
     */
    FUNCTION upd_droit (
        p_id_droit    droit.id_droit%TYPE,
        p_nom_droit   droit.nom_droit%TYPE DEFAULT NULL,
        p_description droit.description%TYPE DEFAULT NULL,
        p_test        VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS

        l_scope       logger_logs.scope%TYPE := gc_scope_prefix || 'upd_droit';
        l_params      logger.tab_param;
        l_nom_droit   droit.nom_droit%TYPE;
        l_description droit.description%TYPE;
        l_nbre_rangee NUMBER;
        l_reponse     VARCHAR2(4000);

  

    BEGIN


        logger.append_param(l_params, 'p_id_droit: ', p_id_droit);
        logger.append_param(l_params, 'p_nom_droit: ', p_nom_droit);
        logger.append_param(l_params, 'p_description: ', p_description);
        logger.append_param(l_params, 'p_test: ', p_test);
        logger.log('>>>DÉBUT de la fonction', l_scope, NULL, l_params);

        IF p_id_droit IS NULL THEN
            RAISE ex_id_is_null;
        END IF;


        UPDATE droit
        SET nom_droit   = coalesce(p_nom_droit, nom_droit),
            description = coalesce(p_description, description)
        WHERE id_droit = p_id_droit
        RETURNING nom_droit, description INTO l_nom_droit, l_description;

        l_nbre_rangee := sql%rowcount;
        logger.append_param(l_params, 'sql%rowcount: ', l_nbre_rangee);

        IF l_nbre_rangee = 0 THEN
            RAISE ex_id_inexistant;
        END IF;

        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type'       VALUE 'droits',
                'id'         VALUE p_id_droit,
                'attributes' VALUE JSON_OBJECT(
                    'nomDroit'    VALUE l_nom_droit,
                    'description' VALUE l_description
                )
            ),
            'meta' VALUE JSON_OBJECT(
                'status'     VALUE 'success',
                'statusCode' VALUE 200
            )
        );

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        logger.log('>>>FIN de la fonction', l_scope, NULL, l_params);
        RETURN l_reponse;

    EXCEPTION
        WHEN ex_id_is_null THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_id_is_null', l_scope, NULL, l_params);
            RETURN reponse_erreur('400', 'ID du droit requis',
                'Le paramètre p_id_droit est null lors de la mise à jour de droit', -1);

        WHEN ex_id_inexistant THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_id_inexistant', l_scope, NULL, l_params);
            RETURN reponse_erreur('404', 'Droit non trouvé',
                'Aucun droit avec l id ' || p_id_droit || ' lors de la mise à jour', -2);

        WHEN DUP_VAL_ON_INDEX THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type DUP_VAL_ON_INDEX', l_scope, NULL, l_params);
            RETURN reponse_erreur('409', 'Droit déjà existant',
                'Une valeur unique existe déjà dans droit', SQLCODE);

        WHEN OTHERS THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);
            RETURN reponse_erreur('500', 'Erreur système',
                'Erreur lors de la mise à jour de droit', SQLCODE);
    END upd_droit;


-- FONCTION DELETE

    /**
     * Description   fonction pour supprimer un droit
     *
     * @version      1.0                 Création de la fonction del_droit
     *
     * @example      l_reponse := droit_api.del_droit(1, 'O');
     *
     * @issue        n/a
     *
     * @author       Jules Venne
     * @created      2026-11-02
     * @param        p_id_droit          clé primaire du droit à supprimer (obligatoire)
     * @param        p_test              paramètre pour ne pas sauvegarder les tests, si 'N' alors commit
     * @return       l_reponse           objet JSON:API avec data (id supprimé) et meta 200, ou errors (400, 404, 409, 500)
     * @exception    ex_id_is_null       si p_id_droit est NULL, retourne une erreur JSON 400 avec le code d erreur -1
     * @exception    ex_id_inexistant    si aucune rangée n est supprimée, retourne une erreur JSON 404 avec le code d erreur -2
     * @exception    ex_droit_utilise    si le droit est référencé ailleurs (ORA-02292), retourne une erreur JSON 409
     * @exception    OTHERS              toute autre erreur imprévue, journalisée avec Logger, retourne une erreur JSON 500
     */
    FUNCTION del_droit (
        p_id_droit droit.id_droit%TYPE,
        p_test     VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS

        l_scope       logger_logs.scope%TYPE := gc_scope_prefix || 'del_droit';
        l_params      logger.tab_param;
        l_nbre_rangee NUMBER;
        l_reponse     VARCHAR2(4000);



    BEGIN


        logger.append_param(l_params, 'p_id_droit: ', p_id_droit);
        logger.append_param(l_params, 'p_test: ', p_test);
        logger.log('>>>DÉBUT de la fonction', l_scope, NULL, l_params);

        IF p_id_droit IS NULL THEN
            RAISE ex_id_is_null;
        END IF;

        DELETE FROM droit
        WHERE id_droit = p_id_droit;

        l_nbre_rangee := sql%rowcount;
        logger.append_param(l_params, 'sql%rowcount: ', l_nbre_rangee);

        IF l_nbre_rangee = 0 THEN
            RAISE ex_id_inexistant;
        END IF;

        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type' VALUE 'droits',
                'id'   VALUE p_id_droit
            ),
            'meta' VALUE JSON_OBJECT(
                'status'     VALUE 'success',
                'statusCode' VALUE 200
            )
        );

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        logger.log('>>>FIN de la fonction', l_scope, NULL, l_params);
        RETURN l_reponse;

    EXCEPTION
        WHEN ex_id_is_null THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_id_is_null', l_scope, NULL, l_params);
            RETURN reponse_erreur('400', 'ID du droit requis',
                'Le paramètre p_id_droit est null lors de la suppression de droit', -1);

        WHEN ex_id_inexistant THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_id_inexistant', l_scope, NULL, l_params);
            RETURN reponse_erreur('404', 'Droit non trouvé',
                'Aucun droit avec l id ' || p_id_droit || ' lors de la suppression', -2);

        WHEN ex_droit_utilise THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type ex_droit_utilise', l_scope, NULL, l_params);
            RETURN reponse_erreur('409', 'Droit utilisé',
                'Le droit ' || p_id_droit || ' est référencé ailleurs et ne peut pas être supprimé', SQLCODE);

        WHEN OTHERS THEN
            ROLLBACK;
            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);
            RETURN reponse_erreur('500', 'Erreur système',
                'Erreur lors de la suppression de droit', SQLCODE);
    END del_droit;


-- FONCTION GET

    /**
     * Description   fonction pour lire un droit (si p_id_droit est fourni) ou une page de droits
     *
     * @version      1.0                 Création de la fonction get_droit
     * @version      1.1                 p_taille: défaut et maximum 25 (liste complète via l API REST)
     *
     * @example      l_reponse := droit_api.get_droit(1);
     * @example      l_reponse := droit_api.get_droit(NULL, 0, 10);
     *
     * @issue        n/a
     *
     * @author       Jules Venne
     * @created      2026-11-02
     * @param        p_id_droit          clé primaire du droit (optionnel, NULL = tous les droits)
     * @param        p_debut             nombre de rangées à sauter (pagination)
     * @param        p_taille            nombre de rangées à retourner (défaut et maximum 25)
     * @return       l_reponse           objet JSON:API avec data (tableau de droits) et meta 200 avec la pagination, ou errors (404, 500)
     * @exception    ex_aucun_droit      si aucun droit ne correspond à p_id_droit, retourne une erreur JSON 404 avec le code d erreur -3
     * @exception    OTHERS              toute autre erreur imprévue, journalisée avec Logger, retourne une erreur JSON 500
     */
    FUNCTION get_droit (
        p_id_droit droit.id_droit%TYPE DEFAULT NULL,
        p_debut    NUMBER DEFAULT 0,
        p_taille   NUMBER DEFAULT 25
    ) RETURN VARCHAR2 IS

        l_scope   logger_logs.scope%TYPE := gc_scope_prefix || 'get_droit';
        l_params  logger.tab_param;
        l_debut   NUMBER := greatest(coalesce(p_debut, 0), 0);
        l_taille  NUMBER := least(greatest(coalesce(p_taille, 25), 1), 25);
        l_json    VARCHAR2(4000);
        l_reponse VARCHAR2(4000);



    BEGIN
        logger.append_param(l_params, 'p_id_droit: ', p_id_droit);
        logger.append_param(l_params, 'p_debut: ', l_debut);
        logger.append_param(l_params, 'p_taille: ', l_taille);
        logger.log('>>>DÉBUT de la fonction', l_scope, NULL, l_params);

        SELECT JSON_ARRAYAGG(
                   JSON_OBJECT(
                       'type'       VALUE 'droits',
                       'id'         VALUE id_droit,
                       'attributes' VALUE JSON_OBJECT(
                           'nomDroit'    VALUE nom_droit,
                           'description' VALUE description
                       )
                   )
                   ORDER BY id_droit
               )
        INTO l_json
        FROM (
            SELECT id_droit, nom_droit, description
            FROM droit
            WHERE id_droit = coalesce(p_id_droit, id_droit)
            ORDER BY id_droit
            OFFSET l_debut ROWS FETCH NEXT l_taille ROWS ONLY
        );

        -- Un id précis introuvable = 404; une liste vide = 200 avec []
        IF l_json IS NULL THEN
            IF p_id_droit IS NOT NULL THEN
                RAISE ex_aucun_droit;
            END IF;
            l_json := '[]';
        END IF;

        l_reponse := JSON_OBJECT(
            'data' VALUE l_json FORMAT JSON,
            'meta' VALUE JSON_OBJECT(
                'status'     VALUE 'success',
                'statusCode' VALUE 200,
                'pagination' VALUE JSON_OBJECT(
                    'offset' VALUE l_debut,
                    'limit'  VALUE l_taille
                )
            )
        );

        logger.log('>>>FIN de la fonction', l_scope, NULL, l_params);
        RETURN l_reponse;

    EXCEPTION
        WHEN ex_aucun_droit THEN
            logger.log_error('>>>ERREUR de type ex_aucun_droit', l_scope, NULL, l_params);
            RETURN reponse_erreur('404', 'Droit non trouvé',
                'Aucun droit avec l id ' || p_id_droit, -3);

        WHEN OTHERS THEN
            logger.log_error('>>>ERREUR de type OTHERS', l_scope, NULL, l_params);
            RETURN reponse_erreur('500', 'Erreur système',
                'Erreur lors de la récupération de droit', SQLCODE);
    END get_droit;

END droit_api;
/
SHOW ERRORS;