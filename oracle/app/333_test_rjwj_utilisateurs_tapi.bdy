
CREATE OR REPLACE PACKAGE BODY test_utilisateurs_api IS

    -- Variables globales
    g_id_utilisateur NUMBER := 0;
    g_reponse_obj VARCHAR2(4000);
    g_mode_test CHAR(1) := 'O';

    /*
    * Procédure privée pour créer un utilisateur temporaire.
    */
    PROCEDURE creer_utilisateur_test (
        p_id_utilisateur OUT NUMBER
    ) IS
        l_reponse VARCHAR2(4000);
        l_courriel VARCHAR2(150);
    BEGIN

        l_courriel := 'test_' || RAWTOHEX(SYS_GUID()) || '@exemple.com';

        l_reponse := utilisateurs_api.ins_utilisateur(
            'Test',
            'Utilisateur',
            l_courriel,
            'Montreal',
            'membre',
            g_mode_test
        );

        p_id_utilisateur :=
            NVL(TO_NUMBER(JSON_VALUE(l_reponse, '$.data.id')), -99999);

    END creer_utilisateur_test;


    --
    -- test ins_utilisateur
    --

    PROCEDURE ins_utilisateur IS
        l_nom VARCHAR2(100);
        l_prenom VARCHAR2(100);
        l_courriel VARCHAR2(150);
        l_adresse VARCHAR2(200);
        l_type_utilisateur VARCHAR2(50);
        l_id_utilisateur NUMBER;
    BEGIN

        -- arrange
        l_nom := 'Tremblay';
        l_prenom := 'Jean';
        l_courriel := 'test_' || RAWTOHEX(SYS_GUID()) || '@exemple.com';
        l_adresse := 'Montreal';
        l_type_utilisateur := 'membre';

        -- act
        g_reponse_obj := utilisateurs_api.ins_utilisateur(
            l_nom,
            l_prenom,
            l_courriel,
            l_adresse,
            l_type_utilisateur,
            g_mode_test
        );

        l_id_utilisateur :=
            NVL(TO_NUMBER(JSON_VALUE(g_reponse_obj, '$.data.id')), -99999);

        g_id_utilisateur := l_id_utilisateur;

        DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
        DBMS_OUTPUT.PUT_LINE('l_id_utilisateur: ' || l_id_utilisateur);

        -- assert
        ut.expect(l_id_utilisateur).to_be_greater_or_equal(1);

        ROLLBACK;

    END ins_utilisateur;


    --
    -- test ins_utilisateur_null
    --

    PROCEDURE ins_utilisateur_null IS
        l_nom VARCHAR2(100);
        l_prenom VARCHAR2(100);
        l_courriel VARCHAR2(150);
        l_adresse VARCHAR2(200);
        l_type_utilisateur VARCHAR2(50);
        l_status_code VARCHAR2(20);
    BEGIN

        -- arrange
        l_nom := NULL;
        l_prenom := 'Jean';
        l_courriel := 'test_' || RAWTOHEX(SYS_GUID()) || '@exemple.com';
        l_adresse := 'Montreal';
        l_type_utilisateur := 'membre';

        -- act
        g_reponse_obj := utilisateurs_api.ins_utilisateur(
            l_nom,
            l_prenom,
            l_courriel,
            l_adresse,
            l_type_utilisateur,
            g_mode_test
        );

        l_status_code :=
            COALESCE(JSON_VALUE(g_reponse_obj, '$.errors[0].code'), '-99999');

        DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
        DBMS_OUTPUT.PUT_LINE('l_status_code: ' || l_status_code);

        -- assert
        ut.expect(l_status_code).to_equal('-1400');

        ROLLBACK;

    END ins_utilisateur_null;


    --
    -- test upd_utilisateur
    --

    PROCEDURE upd_utilisateur IS
        l_id_utilisateur NUMBER;
        l_id_utilisateur_ret NUMBER;
        l_nom VARCHAR2(100);
    BEGIN

        -- arrange
        creer_utilisateur_test(l_id_utilisateur);

        l_nom := 'Nom modifie';

        -- act
        g_reponse_obj := utilisateurs_api.upd_utilisateur(
            l_id_utilisateur,
            l_nom,
            p_test => g_mode_test
        );

        l_id_utilisateur_ret :=
            NVL(TO_NUMBER(JSON_VALUE(g_reponse_obj, '$.data.id')), -99999);

        DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
        DBMS_OUTPUT.PUT_LINE('l_id_utilisateur_ret: ' || l_id_utilisateur_ret);

        -- assert
        ut.expect(l_id_utilisateur_ret).to_equal(l_id_utilisateur);

        ROLLBACK;

    END upd_utilisateur;


    --
    -- test upd_utilisateur_inexistant
    --

    PROCEDURE upd_utilisateur_inexistant IS
        l_id_utilisateur NUMBER;
        l_status_code VARCHAR2(20);
    BEGIN

        -- arrange
        l_id_utilisateur := -999999;

        -- act
        g_reponse_obj := utilisateurs_api.upd_utilisateur(
            l_id_utilisateur,
            p_test => g_mode_test
        );

        l_status_code :=
            COALESCE(JSON_VALUE(g_reponse_obj, '$.errors[0].code'), '-99999');

        DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
        DBMS_OUTPUT.PUT_LINE('l_status_code: ' || l_status_code);

        -- assert
        ut.expect(l_status_code).to_equal('-2');

        ROLLBACK;

    END upd_utilisateur_inexistant;


    --
    -- test del_utilisateur
    --

    PROCEDURE del_utilisateur IS
        l_id_utilisateur NUMBER;
        l_id_utilisateur_ret NUMBER;
    BEGIN

        -- arrange
        creer_utilisateur_test(l_id_utilisateur);

        -- act
        g_reponse_obj := utilisateurs_api.del_utilisateur(
            l_id_utilisateur,
            g_mode_test
        );

        l_id_utilisateur_ret :=
            NVL(TO_NUMBER(JSON_VALUE(g_reponse_obj, '$.data.id')), -99999);

        DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
        DBMS_OUTPUT.PUT_LINE('l_id_utilisateur_ret: ' || l_id_utilisateur_ret);

        -- assert
        ut.expect(l_id_utilisateur_ret).to_equal(l_id_utilisateur);

        ROLLBACK;

    END del_utilisateur;


    --
    -- test del_utilisateur_inexistant
    --

    PROCEDURE del_utilisateur_inexistant IS
        l_id_utilisateur NUMBER;
        l_status_code VARCHAR2(20);
    BEGIN

        -- arrange
        l_id_utilisateur := -999999;

        -- act
        g_reponse_obj := utilisateurs_api.del_utilisateur(
            l_id_utilisateur,
            g_mode_test
        );

        l_status_code :=
            COALESCE(JSON_VALUE(g_reponse_obj, '$.errors[0].code'), '-99999');

        DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
        DBMS_OUTPUT.PUT_LINE('l_status_code: ' || l_status_code);

        -- assert
        ut.expect(l_status_code).to_equal('-2');

        ROLLBACK;

    END del_utilisateur_inexistant;


    --
    -- test get_utilisateur
    --

    PROCEDURE get_utilisateur IS
        l_id_utilisateur NUMBER;
        l_id_utilisateur_ret NUMBER;
    BEGIN

        -- arrange
        creer_utilisateur_test(l_id_utilisateur);

        -- act
        g_reponse_obj := utilisateurs_api.get_utilisateur(
            l_id_utilisateur
        );

        l_id_utilisateur_ret :=
            NVL(TO_NUMBER(JSON_VALUE(g_reponse_obj, '$.data[0].id')), -99999);

        DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
        DBMS_OUTPUT.PUT_LINE('l_id_utilisateur_ret: ' || l_id_utilisateur_ret);

        -- assert
        ut.expect(l_id_utilisateur_ret).to_equal(l_id_utilisateur);

        ROLLBACK;

    END get_utilisateur;


    --
    -- test get_utilisateur_inexistant
    --

    PROCEDURE get_utilisateur_inexistant IS
        l_id_utilisateur NUMBER;
        l_status_code VARCHAR2(20);
    BEGIN

        -- arrange
        l_id_utilisateur := -999999;

        -- act
        g_reponse_obj := utilisateurs_api.get_utilisateur(
            l_id_utilisateur
        );

        l_status_code :=
            COALESCE(JSON_VALUE(g_reponse_obj, '$.errors[0].code'), '-99999');

        DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
        DBMS_OUTPUT.PUT_LINE('l_status_code: ' || l_status_code);

        -- assert
        ut.expect(l_status_code).to_equal('-2');

        ROLLBACK;

    END get_utilisateur_inexistant;


END test_utilisateurs_api;
/
SHOW ERRORS;
