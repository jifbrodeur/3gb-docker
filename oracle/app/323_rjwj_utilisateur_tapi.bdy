
CREATE OR REPLACE PACKAGE BODY utilisateur_api AS

    gc_scope_prefix CONSTANT VARCHAR2(261) :=
    LOWER($$plsql_unit_owner || '.' || $$plsql_unit) || '.';

    /**
    * Description    Fonction pour ajouter un nouvel utilisateur
    *
    * @version       1.0.0
    *
    * @example       l_reponse := utilisateur_api.ins_utilisateur(
    *                    'Tremblay', 'Jean', 'jean@email.com',
    *                    'Montreal', 'membre', 'N'
    *                );
    *
    * @author        Joan Llusku
    * @created       2026-11-26
    * @param         p_nom                 nom de l'utilisateur
    * @param         p_prenom              prénom de l'utilisateur
    * @param         p_courriel            adresse courriel de l'utilisateur
    * @param         p_adresse             adresse de l'utilisateur
    * @param         p_type_utilisateur    type de l'utilisateur (membre ou travailleur)
    * @param         p_test                indique si la fonction est exécutée en mode test (N par défaut)
    * @return        l_reponse             objet JSON contenant les informations de l'utilisateur créé
    *                                      ainsi que le status et le code HTTP 201
    * @exception     OTHERS                erreur non traitée, retournée dans un objet JSON
    *                                      avec le code HTTP 500 et le code d'erreur SQL
    */
    FUNCTION ins_utilisateur(
        p_nom utilisateurs.nom%TYPE,
        p_prenom utilisateurs.prenom%TYPE,
        p_courriel utilisateurs.courriel%TYPE,
        p_adresse utilisateurs.adresse%TYPE,
        p_type_utilisateur utilisateurs.type_utilisateur%TYPE,
        p_test VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS

        l_scope logger_logs.scope%TYPE :=
            gc_scope_prefix || 'ins_utilisateur';

        l_params logger.tab_param;
        l_id_utilisateur utilisateurs.id_utilisateur%TYPE;
        l_id_droit droit.id_droit%TYPE;
        l_reponse VARCHAR2(4000);
        l_error_code NUMBER;
        e_parametres_manquants EXCEPTION;
        e_doublon EXCEPTION;
        PRAGMA EXCEPTION_INIT(e_doublon, -1);

    BEGIN
        logger.append_param(l_params, 'p_nom: ', p_nom);
        logger.append_param(l_params, 'p_prenom: ', p_prenom);
        logger.append_param(l_params, 'p_courriel: ', p_courriel);
        logger.append_param(l_params, 'p_adresse: ', p_adresse);
        logger.append_param(l_params, 'p_type_utilisateur: ', p_type_utilisateur);
        logger.append_param(l_params, 'p_test: ', p_test);

        logger.log('>>>DEBUT', l_scope, NULL, l_params);

   IF p_nom IS NULL
OR p_prenom IS NULL
OR p_courriel IS NULL
OR p_adresse IS NULL
OR p_type_utilisateur IS NULL THEN

    RAISE e_parametres_manquants;
END IF;

SELECT id_droit
INTO l_id_droit
FROM droit
WHERE nom_droit =
    CASE
        WHEN p_type_utilisateur = 'Régulier'
            THEN 'Abonné Standard'
        WHEN p_type_utilisateur = 'Personnel'
            THEN 'Bibliothécaire'
    END;

logger.append_param(l_params, 'l_id_droit: ', l_id_droit);
    
INSERT INTO utilisateurs (
    nom,
    prenom,
    courriel,
    adresse,
    type_utilisateur,
    id_droit
)
VALUES (
    p_nom,
    p_prenom,
    p_courriel,
    p_adresse,
    p_type_utilisateur,
    l_id_droit
)
RETURNING id_utilisateur INTO l_id_utilisateur;

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type' VALUE 'utilisateur',
                'id' VALUE l_id_utilisateur,
                'attributes' VALUE JSON_OBJECT(
                    'nom' VALUE p_nom,
                    'prenom' VALUE p_prenom,
                    'courriel' VALUE p_courriel,
                    'adresse' VALUE p_adresse,
                    'typeUtilisateur' VALUE p_type_utilisateur
                )
            ),
            'meta' VALUE JSON_OBJECT(
    'status' VALUE 'success',
    'statusCode' VALUE 201,
    'timestamp' VALUE TO_CHAR(
        SYSDATE,
        'YYYY-MM-DD"T"HH24:MI:SS'
    )
)
        );

        logger.log('>>>FIN', l_scope, NULL, l_params);

        RETURN l_reponse;

    EXCEPTION
    WHEN e_parametres_manquants THEN
        ROLLBACK;

        logger.log_error(
            '>>>PARAMETRES OBLIGATOIRES MANQUANTS',
            l_scope,
            NULL,
            l_params
        );

      RETURN JSON_OBJECT(
        'errors' VALUE JSON_ARRAY(
            JSON_OBJECT(
                'status' VALUE '400',
                'title' VALUE 'Paramètres obligatoires manquants',
                'detail' VALUE 'Tous les champs obligatoires doivent être remplis'
            )
        ),
        'meta' VALUE JSON_OBJECT(
            'timestamp' VALUE TO_CHAR(
                SYSDATE,
                'YYYY-MM-DD"T"HH24:MI:SS'
            )
        )
    );

    WHEN e_doublon THEN
    ROLLBACK;

    logger.log_error(
        '>>>UTILISATEUR DUPLIQUE',
        l_scope,
        NULL,
        l_params
    );

    RETURN JSON_OBJECT(
        'errors' VALUE JSON_ARRAY(
            JSON_OBJECT(
                'status' VALUE '409',
                'title' VALUE 'Utilisateur déjà existant',
                'detail' VALUE 'Une valeur unique existe déjà'
            )
        ),
        'meta' VALUE JSON_OBJECT(
            'timestamp' VALUE TO_CHAR(
                SYSDATE,
                'YYYY-MM-DD"T"HH24:MI:SS'
            )
        )
    );

    WHEN OTHERS THEN
        ROLLBACK;
        l_error_code := SQLCODE;

        logger.log_error(
            '>>>ERREUR ins_utilisateur',
            l_scope,
            NULL,
            l_params
        );

       l_reponse := JSON_OBJECT(
    'errors' VALUE JSON_ARRAY(
        JSON_OBJECT(
            'status' VALUE '500',
            'title' VALUE 'Erreur insertion utilisateur',
            'detail' VALUE 'Impossible d''insérer l''utilisateur',
            'code' VALUE TO_CHAR(l_error_code)
        )
    ),
    'meta' VALUE JSON_OBJECT(
        'timestamp' VALUE TO_CHAR(
            SYSDATE,
            'YYYY-MM-DD"T"HH24:MI:SS'
        )
    )
);

        RETURN l_reponse;
END ins_utilisateur;
    /**
    * Description    Fonction pour modifier les informations d'un utilisateur.
    *                ATTENTION : cette fonction ne peut pas mettre une colonne à NULL.
    *
    * @version       1.0.0
    *
    * @example       l_reponse := utilisateur_api.upd_utilisateur(
    *                    12, 'Tremblay', NULL, NULL, NULL, NULL , 'N'
    *                );
    *
    * @author        Joan Llusku
    * @created       2026-11-26
    * @param         p_id_utilisateur      clé primaire de l'utilisateur à modifier
    * @param         p_nom                 nouveau nom de l'utilisateur
    * @param         p_prenom              nouveau prénom de l'utilisateur
    * @param         p_courriel            nouvelle adresse courriel
    * @param         p_adresse             nouvelle adresse de l'utilisateur
    * @param         p_type_utilisateur    nouveau type d'utilisateur
    * @param         p_test                indique si la fonction est exécutée en mode test (N par défaut)
    * @return        l_reponse             objet JSON contenant les informations modifiées
    *                                      ainsi que le status et le code HTTP
    * @exception     p_id_utilisateur NULL si l'identifiant est NULL, retourne un objet JSON
    *                                      avec le code d'erreur -1
    * @exception     NO_DATA_FOUND         si aucun utilisateur ne correspond à l'identifiant,
    *                                      retourne un objet JSON avec le code d'erreur -2
    * @exception     OTHERS                erreur non traitée, retournée dans un objet JSON
    *                                      avec le code HTTP 500 et le code d'erreur SQL
    */
    FUNCTION upd_utilisateur(
        p_id_utilisateur utilisateurs.id_utilisateur%TYPE,
        p_nom utilisateurs.nom%TYPE DEFAULT NULL,
        p_prenom utilisateurs.prenom%TYPE DEFAULT NULL,
        p_courriel utilisateurs.courriel%TYPE DEFAULT NULL,
        p_adresse utilisateurs.adresse%TYPE DEFAULT NULL,
        p_type_utilisateur utilisateurs.type_utilisateur%TYPE DEFAULT NULL,
        p_test VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS

        l_scope logger_logs.scope%TYPE :=
            gc_scope_prefix || 'upd_utilisateur';

        l_params logger.tab_param;
        r_utilisateur utilisateurs%ROWTYPE;
        l_reponse VARCHAR2(4000);
        l_error_code NUMBER;
        l_id_utilisateur utilisateurs.id_utilisateur%TYPE;
        e_id_utilisateur_requis EXCEPTION;

    BEGIN
        logger.append_param(l_params, 'p_id_utilisateur: ', p_id_utilisateur);
        logger.append_param(l_params, 'p_nom: ', p_nom);
        logger.append_param(l_params, 'p_prenom: ', p_prenom);
        logger.append_param(l_params, 'p_courriel: ', p_courriel);
        logger.append_param(l_params, 'p_adresse: ', p_adresse);
        logger.append_param(l_params, 'p_type_utilisateur: ', p_type_utilisateur);
        logger.append_param(l_params, 'p_test: ', p_test);

        logger.log('>>>DEBUT', l_scope, NULL, l_params);

    IF p_id_utilisateur IS NULL THEN
        RAISE e_id_utilisateur_requis;
    END IF;

        SELECT *
        INTO r_utilisateur
        FROM utilisateurs
        WHERE id_utilisateur = p_id_utilisateur;

       UPDATE utilisateurs
SET
    nom = COALESCE(p_nom, r_utilisateur.nom),
    prenom = COALESCE(p_prenom, r_utilisateur.prenom),
    courriel = COALESCE(p_courriel, r_utilisateur.courriel),
    adresse = COALESCE(p_adresse, r_utilisateur.adresse),

    type_utilisateur = COALESCE(
        p_type_utilisateur, r_utilisateur.type_utilisateur
    ),

    id_droit = (
        SELECT id_droit
        FROM droit
        WHERE nom_droit =
            CASE
                WHEN COALESCE(
                    p_type_utilisateur, r_utilisateur.type_utilisateur
                ) = 'Régulier'
                    THEN 'Abonné Standard'

                WHEN COALESCE(
                    p_type_utilisateur, r_utilisateur.type_utilisateur
                ) = 'Personnel'
                    THEN 'Bibliothécaire'
            END
    )

WHERE id_utilisateur = p_id_utilisateur
RETURNING id_utilisateur INTO l_id_utilisateur;

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type' VALUE 'utilisateur',
                'id' VALUE l_id_utilisateur,
                'attributes' VALUE JSON_OBJECT(
                    'nom' VALUE COALESCE(p_nom, r_utilisateur.nom),
                    'prenom' VALUE COALESCE(p_prenom, r_utilisateur.prenom),
                    'courriel' VALUE COALESCE(p_courriel, r_utilisateur.courriel),
                    'adresse' VALUE COALESCE(p_adresse, r_utilisateur.adresse),
                    'typeUtilisateur' VALUE COALESCE(
                        p_type_utilisateur, r_utilisateur.type_utilisateur
                    )
                )
            ),
            'meta' VALUE JSON_OBJECT(
    'status' VALUE 'success',
    'statusCode' VALUE 200,
    'timestamp' VALUE TO_CHAR(
        SYSDATE,
        'YYYY-MM-DD"T"HH24:MI:SS'
    )
)
        );

        logger.log('>>>FIN', l_scope, NULL, l_params);

        RETURN l_reponse;

    EXCEPTION
    WHEN e_id_utilisateur_requis THEN
    ROLLBACK;

    logger.log_error(
        '>>>ID UTILISATEUR REQUIS',
        l_scope,
        NULL,
        l_params
    );

    RETURN JSON_OBJECT(
        'errors' VALUE JSON_ARRAY(
            JSON_OBJECT(
                'status' VALUE '400',
                'title' VALUE 'ID utilisateur requis',
                'detail' VALUE 'L''identifiant est obligatoire',
                'code' VALUE '-1'
            )
        ),
        'meta' VALUE JSON_OBJECT(
            'timestamp' VALUE TO_CHAR(
                SYSDATE,
                'YYYY-MM-DD"T"HH24:MI:SS'
            )
        )
    );
       WHEN NO_DATA_FOUND THEN
    ROLLBACK;

    logger.log_error(
        '>>>UTILISATEUR NON TROUVE',
        l_scope,
        NULL,
        l_params
    );

    RETURN JSON_OBJECT(
        'errors' VALUE JSON_ARRAY(
            JSON_OBJECT(
                'status' VALUE '404',
                'title' VALUE 'Utilisateur non trouvé',
                'detail' VALUE 'Aucun utilisateur ne correspond à cet ID',
                'code' VALUE '-2'
            )
        ),
        'meta' VALUE JSON_OBJECT(
            'timestamp' VALUE TO_CHAR(
                SYSDATE,
                'YYYY-MM-DD"T"HH24:MI:SS'
            )
        )
    );

        WHEN OTHERS THEN
    ROLLBACK;
    l_error_code := SQLCODE;

    logger.log_error(
        '>>>ERREUR upd_utilisateur',
        l_scope,
        NULL,
        l_params
    );

    RETURN JSON_OBJECT(
        'errors' VALUE JSON_ARRAY(
            JSON_OBJECT(
                'status' VALUE '500',
                'title' VALUE 'Erreur système',
                'detail' VALUE 'Erreur lors de la modification',
                'code' VALUE TO_CHAR(l_error_code)
            )
        ),
        'meta' VALUE JSON_OBJECT(
            'timestamp' VALUE TO_CHAR(
                SYSDATE,
                'YYYY-MM-DD"T"HH24:MI:SS'
            )
        )
    );
END upd_utilisateur;

    /**
    * Description    Fonction pour supprimer un utilisateur à partir de son identifiant
    *
    * @version       1.0.0
    *
    * @example       l_reponse := utilisateur_api.del_utilisateur(12);
    *
    * @author        Joan Llusku
    * @created       2026-11-26
    * @param         p_id_utilisateur      clé primaire de l'utilisateur à supprimer
    * @param         p_test                indique si la fonction est exécutée en mode test (N par défaut)
    * @return        l_reponse             objet JSON contenant l'identifiant de l'utilisateur supprimé
    *                                      ainsi que le status et le code HTTP 200
    * @exception     p_id_utilisateur NULL si l'identifiant est NULL, retourne un objet JSON
    *                                      avec le code d'erreur -1
    * @exception     utilisateur inexistant si aucune rangée ne correspond à l'identifiant,
    *                                      retourne un objet JSON avec le code d'erreur -2
    * @exception     OTHERS                erreur non traitée, retournée dans un objet JSON
    *                                      avec le code HTTP 500 et le code d'erreur SQL
    */
    FUNCTION del_utilisateur(
        p_id_utilisateur utilisateurs.id_utilisateur%TYPE,
        p_test VARCHAR2 DEFAULT 'N'
    ) RETURN VARCHAR2 IS

        l_scope logger_logs.scope%TYPE :=
            gc_scope_prefix || 'del_utilisateur';

        l_params logger.tab_param;
        l_reponse VARCHAR2(4000);
        l_nbre_rangee NUMBER;
        l_error_code NUMBER;
        e_id_utilisateur_requis EXCEPTION;
        ex_aucun_utilisateur EXCEPTION;
        e_utilisateur_reference EXCEPTION;
        PRAGMA EXCEPTION_INIT(e_utilisateur_reference, -2292);

    BEGIN
        logger.append_param(
    l_params, 'p_id_utilisateur: ', p_id_utilisateur);

    logger.append_param(l_params, 'p_test: ', p_test);

    logger.log('>>>DEBUT', l_scope, NULL, l_params);

       IF p_id_utilisateur IS NULL THEN
    RAISE e_id_utilisateur_requis;
    END IF;

        DELETE FROM utilisateurs
        WHERE id_utilisateur = p_id_utilisateur;

        l_nbre_rangee := SQL%ROWCOUNT;

       IF l_nbre_rangee = 0 THEN
    RAISE ex_aucun_utilisateur;
    END IF;

        IF p_test = 'N' THEN
            COMMIT;
        END IF;

        l_reponse := JSON_OBJECT(
            'data' VALUE JSON_OBJECT(
                'type' VALUE 'utilisateur',
                'id' VALUE p_id_utilisateur
            ),
            'meta' VALUE JSON_OBJECT(
    'status' VALUE 'success',
    'statusCode' VALUE 200,
    'timestamp' VALUE TO_CHAR(
        SYSDATE,
        'YYYY-MM-DD"T"HH24:MI:SS'
    )
)
        );

        logger.log('>>>FIN', l_scope, NULL, l_params);

        RETURN l_reponse;

EXCEPTION
    WHEN e_id_utilisateur_requis THEN
        ROLLBACK;

        logger.log_error(
            '>>>ID UTILISATEUR REQUIS',
            l_scope,
            NULL,
            l_params
        );

      RETURN JSON_OBJECT(
    'errors' VALUE JSON_ARRAY(
        JSON_OBJECT(
            'status' VALUE '400',
            'title' VALUE 'ID utilisateur requis',
            'detail' VALUE 'L''identifiant est obligatoire',
            'code' VALUE '-1'
        )
    ),
    'meta' VALUE JSON_OBJECT(
        'timestamp' VALUE TO_CHAR(
            SYSDATE,
            'YYYY-MM-DD"T"HH24:MI:SS'
        )
    )
);

WHEN e_utilisateur_reference THEN
    ROLLBACK;

    logger.log_error(
        '>>>UTILISATEUR REFERENCE',
        l_scope,
        NULL,
        l_params
    );

    RETURN JSON_OBJECT(
        'errors' VALUE JSON_ARRAY(
            JSON_OBJECT(
                'status' VALUE '409',
                'title' VALUE 'Utilisateur référencé',
                'detail' VALUE 'Impossible de supprimer cet utilisateur car il est utilisé dans une autre table',
                'code' VALUE '-2292'
            )
        ),
        'meta' VALUE JSON_OBJECT(
            'timestamp' VALUE TO_CHAR(
                SYSDATE,
                'YYYY-MM-DD"T"HH24:MI:SS'
            )
        )
    );

    WHEN ex_aucun_utilisateur THEN
        ROLLBACK;

        logger.log_error(
            '>>>UTILISATEUR NON TROUVE',
            l_scope,
            NULL,
            l_params
        );

        RETURN JSON_OBJECT(
    'errors' VALUE JSON_ARRAY(
        JSON_OBJECT(
            'status' VALUE '404',
            'title' VALUE 'Utilisateur non trouvé',
            'detail' VALUE 'Aucun utilisateur ne correspond à cet ID',
            'code' VALUE '-2'
        )
    ),
    'meta' VALUE JSON_OBJECT(
        'timestamp' VALUE TO_CHAR(
            SYSDATE,
            'YYYY-MM-DD"T"HH24:MI:SS'
        )
    )
);

    WHEN OTHERS THEN
        ROLLBACK;
        l_error_code := SQLCODE;

        logger.log_error(
            '>>>ERREUR del_utilisateur',
            l_scope,
            NULL,
            l_params
        );

        RETURN JSON_OBJECT(
    'errors' VALUE JSON_ARRAY(
        JSON_OBJECT(
            'status' VALUE '500',
            'title' VALUE 'Erreur système',
            'detail' VALUE 'Erreur lors de la suppression',
            'code' VALUE TO_CHAR(l_error_code)
        )
    ),
    'meta' VALUE JSON_OBJECT(
        'timestamp' VALUE TO_CHAR(
            SYSDATE,
            'YYYY-MM-DD"T"HH24:MI:SS'
        )
    )
);
END del_utilisateur;

    /**
    * Description    Fonction pour récupérer les informations d'un utilisateur
    *                à partir de son identifiant
    *
    * @version       1.0.0
    *
    * @example       l_reponse := utilisateur_api.get_utilisateur(12);
    *
    * @author        Joan Llusku
    * @created       2026-11-26
    * @param         p_id_utilisateur      clé primaire de l'utilisateur à récupérer
    * @return        l_reponse             objet JSON contenant les informations de l'utilisateur,
    *                                      incluant son nom, prénom, courriel, adresse,
    *                                      type d'utilisateur et identifiant de droit
    * @exception     utilisateur inexistant si aucun utilisateur ne correspond à l'identifiant,
    * @exception     ex_aucun_utilisateur
    *                                  Aucun utilisateur ne correspond
    *                                  aux critères de recherche.
    *                                      retourne un objet JSON avec le code d'erreur -2
    * @exception     OTHERS                erreur non traitée, retournée dans un objet JSON
    *                                      avec le code HTTP 500 et le code d'erreur SQL
    */
    FUNCTION get_utilisateur(
        p_id_utilisateur IN utilisateurs.id_utilisateur%TYPE,
        p_limite            IN NUMBER DEFAULT 25,
        p_debut             IN NUMBER DEFAULT 0,
        p_taille            IN NUMBER DEFAULT 25
    ) RETURN VARCHAR2 IS

        l_scope logger_logs.scope%TYPE :=
            gc_scope_prefix || 'get_utilisateur';

        l_params logger.tab_param;
        l_reponse VARCHAR2(4000);
        l_json_utilisateur VARCHAR2(4000);
        l_error_mess VARCHAR2 (4000);
        l_error_code NUMBER;
        ex_aucun_utilisateur EXCEPTION;
       
    BEGIN
        logger.append_param(l_params, 'p_id_utilisateur: ', p_id_utilisateur);
        logger.append_param(l_params, 'p_limite: ', p_limite);
        logger.append_param(l_params, 'p_debut: ', p_debut);
        logger.append_param(l_params, 'p_taille: ', p_taille);

        logger.log('>>>DEBUT', l_scope, NULL, l_params);

                SELECT JSON_ARRAYAGG(
            JSON_OBJECT(
                'type' VALUE 'utilisateur',
                'id' VALUE id_utilisateur,
                'attributes' VALUE JSON_OBJECT(
                    'nom' VALUE nom,
                    'prenom' VALUE prenom,
                    'courriel' VALUE courriel,
                    'adresse' VALUE adresse,
                    'typeUtilisateur' VALUE type_utilisateur,
                    'idDroit' VALUE id_droit
                )
            )
            ORDER BY id_utilisateur
        )
        INTO l_json_utilisateur
        FROM (
            SELECT id_utilisateur,
                   nom,
                   prenom,
                   courriel,
                   adresse,
                   type_utilisateur,
                   id_droit
            FROM utilisateurs
            WHERE id_utilisateur = COALESCE(
                p_id_utilisateur, id_utilisateur
            )
            ORDER BY id_utilisateur
            OFFSET p_debut ROWS FETCH NEXT
                CASE
                    WHEN p_limite > 0 THEN LEAST(p_limite, p_taille)
                    ELSE p_taille
                END
            ROWS ONLY
        );
       IF l_json_utilisateur IS NULL THEN
        RAISE ex_aucun_utilisateur;
        END IF;

        l_reponse := JSON_OBJECT(
            'data' VALUE l_json_utilisateur FORMAT JSON,
            'meta' VALUE JSON_OBJECT(
    'status' VALUE 'success',
    'statusCode' VALUE 200,
    'timestamp' VALUE TO_CHAR(
        SYSDATE,
        'YYYY-MM-DD"T"HH24:MI:SS'
    )
)
        );

        logger.log('>>>FIN', l_scope, NULL, l_params);

                RETURN l_reponse;

    EXCEPTION
        WHEN ex_aucun_utilisateur THEN
            ROLLBACK;

    logger.log_error(
        '>>>UTILISATEUR NON TROUVE',
        l_scope,
        NULL,
        l_params
    );

    RETURN JSON_OBJECT(
        'errors' VALUE JSON_ARRAY(
            JSON_OBJECT(
                'status' VALUE '404',
                'title' VALUE 'Utilisateur non trouvé',
                'detail' VALUE 'Aucun utilisateur ne correspond à cet ID',
                'code' VALUE '-2'
            )
        ),
        'meta' VALUE JSON_OBJECT(
            'timestamp' VALUE TO_CHAR(
                SYSDATE,
                'YYYY-MM-DD"T"HH24:MI:SS'
            )
        )
    );

    WHEN OTHERS THEN
    ROLLBACK;

    l_error_code := SQLCODE;

    logger.log_error(
        '>>>ERREUR get_utilisateur',
        l_scope,
        NULL,
        l_params
    );

    RETURN JSON_OBJECT(
        'errors' VALUE JSON_ARRAY(
            JSON_OBJECT(
                'status' VALUE '500',
                'title' VALUE 'Erreur système',
                'detail' VALUE 'Erreur lors de la récupération',
                'code' VALUE TO_CHAR(l_error_code)
            )
        ),
        'meta' VALUE JSON_OBJECT(
            'timestamp' VALUE TO_CHAR(
                SYSDATE,
                'YYYY-MM-DD"T"HH24:MI:SS'
            )
        )
    );
           
    END get_utilisateur;

END utilisateur_api;
/

SHOW ERRORS;
