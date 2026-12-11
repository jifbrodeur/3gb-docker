create or replace PACKAGE BODY droit_api_tests IS

    g_id_droit NUMBER := 0;
    g_reponse_obj VARCHAR2(4000);
    g_mode_test CHAR(1) :='O';


    /*
    * Test ins_droit
    */
    
    PROCEDURE ins_droit IS
       l_nom_droit           droit.nom_droit%type;
       l_description         droit.description%type;

       -- Arrange
    BEGIN
       l_nom_droit:= 'Droit test 1';
       l_description := 'Test pour les droits';

        -- Act
        g_reponse_obj := droit_api.ins_droit(l_nom_droit, l_description, g_mode_test);
        g_id_droit := coalesce(JSON_VALUE(g_reponse_obj, '$.data.id'),-99999);

        DBMS_OUTPUT.PUT_LINE('g_reponse_obj ' || g_reponse_obj);
        dbms_output.put_line('g_id_droit: ' || g_id_droit);

        -- Assert
        ut.expect(g_id_droit).to_be_greater_or_equal(1);
    END ins_droit; 


    -- Test ins_droit_null
    PROCEDURE ins_droit_null IS
       l_nom_droit           droit.nom_droit%type;
       l_description         droit.description%type;
       l_status_code       NUMBER;

       -- Arrange
    BEGIN
       l_nom_droit := NULL; --Inserer une erreur ici
       l_description := 'Test pour les droits sans le nom';

        -- Act
        g_reponse_obj := droit_api.ins_droit(l_nom_droit, l_description, g_mode_test);
        l_status_code := coalesce(JSON_VALUE(g_reponse_obj, '$.errors[0].status'),'-99999');

        DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
        DBMS_OUTPUT.PUT_LINE('l_status_code: ' || l_status_code);

        -- Assert
        ut.expect(l_status_code).to_equal(400);
    END ins_droit_null; 
    

    /*
    * Test upd_droit
    */

   
PROCEDURE upd_droit IS
    l_nom_droit       droit.nom_droit%TYPE;
    l_description     droit.description%TYPE;
    l_id_droit        droit.id_droit%TYPE;
    l_id_droit_ret    droit.id_droit%TYPE;

BEGIN
    -- Arrange: create a right specifically for this test
    l_nom_droit := 'Droit update test';
    l_description := 'Test pour les droits';

    g_reponse_obj := droit_api.ins_droit(
        l_nom_droit,
        l_description,
        g_mode_test
    );

    l_id_droit := JSON_VALUE(g_reponse_obj, '$.data.id');

    -- Act: update the right we just created
    g_reponse_obj := droit_api.upd_droit(
        l_id_droit,
        'Droit update modifie',
        l_description,
        g_mode_test
    );

    l_id_droit_ret := JSON_VALUE(g_reponse_obj, '$.data.id');

    DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
    DBMS_OUTPUT.PUT_LINE('l_id_droit: ' || l_id_droit);
    DBMS_OUTPUT.PUT_LINE('l_id_droit_ret: ' || l_id_droit_ret);

    -- Assert
    ut.expect(l_id_droit_ret).to_equal(l_id_droit);
END upd_droit;

    -- Test upd_droit_inexistant

    PROCEDURE upd_droit_inexistant IS
        l_nom_droit             droit.nom_droit%type;
        l_description           droit.description%type;
        l_id_droit              droit.id_droit%type;
        l_status_code           NUMBER;
        l_status_expected       NUMBER;

        -- Arrange
    BEGIN
        l_id_droit := -1;
        l_nom_droit := NULL;
        l_description := 'Test pour les droits sans id et nom';
        l_status_expected := 404;

        -- Act
        g_reponse_obj := droit_api.upd_droit(l_id_droit, l_nom_droit, l_description, g_mode_test);
        l_status_code := coalesce(JSON_VALUE(g_reponse_obj, '$.errors[0].status'),'-99999');

        dbms_output.put_line('g_reponse_obj ' || g_reponse_obj);
        dbms_output.put_line('l_status_code: ' || l_status_code);

        -- Assert
        ut.expect(l_status_code).to_equal(l_status_expected);
    END upd_droit_inexistant; 
    

    /*
    * Test del_droit
    */

    
PROCEDURE del_droit IS
    l_id_droit      droit.id_droit%TYPE;
    l_id_droit_ret  droit.id_droit%TYPE;
    l_nom_droit     droit.nom_droit%TYPE;
    l_description   droit.description%TYPE;

BEGIN
    -- Arrange: create a right specifically for this test
    l_nom_droit := 'Droit delete test';
    l_description := 'Test pour suppression';

    g_reponse_obj := droit_api.ins_droit(
        l_nom_droit,
        l_description,
        g_mode_test
    );

    l_id_droit := JSON_VALUE(g_reponse_obj, '$.data.id');

    -- Act: delete the right we just created
    g_reponse_obj := droit_api.del_droit(
        l_id_droit,
        g_mode_test
    );

    l_id_droit_ret := JSON_VALUE(g_reponse_obj, '$.data.id');

    DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
    DBMS_OUTPUT.PUT_LINE('l_id_droit: ' || l_id_droit);
    DBMS_OUTPUT.PUT_LINE('l_id_droit_ret: ' || l_id_droit_ret);

    -- Assert
    ut.expect(l_id_droit_ret).to_equal(l_id_droit);
END del_droit;

-- Test del_droit_inexistant
PROCEDURE del_droit_inexistant IS
    l_id_droit       droit.id_droit%TYPE;
    l_status_code    NUMBER;
    l_status_expected NUMBER;

BEGIN
    -- Arrange
    l_id_droit := -1;
    l_status_expected := 404;

    -- Act
    g_reponse_obj := droit_api.del_droit(l_id_droit, g_mode_test);
    l_status_code := COALESCE(
        JSON_VALUE(g_reponse_obj, '$.errors[0].status'),
        '-99999'
    );

    DBMS_OUTPUT.PUT_LINE('g_reponse_obj: ' || g_reponse_obj);
    DBMS_OUTPUT.PUT_LINE('l_status_code: ' || l_status_code);

    -- Assert
    ut.expect(l_status_code).to_equal(l_status_expected);
END del_droit_inexistant;

    /*
    * Test get_droit
    */

    PROCEDURE get_droit IS
        l_expected   NUMBER;
        l_id_droit   droit.id_droit%type;

        -- Arrange
    BEGIN
        l_expected := 1;
        l_id_droit := 1;

        -- Act
        g_reponse_obj :=droit_api.get_droit(l_id_droit);
        l_id_droit := JSON_VALUE(g_reponse_obj, '$.data[0].id');

        dbms_output.put_line('g_reponse_obj: ' || g_reponse_obj);
        dbms_output.put_line('l_id_droit: ' || l_id_droit);

        -- Assert
        ut.expect(l_id_droit).to_equal(l_expected);
    END get_droit;

    -- Test get_droit_inexistant
 
    PROCEDURE get_droit_inexistant IS
       l_id_droit droit.id_droit%type;

         -- Arrange
    BEGIN
        l_id_droit  := -1;

        -- act
        g_reponse_obj := droit_api.get_droit(l_id_droit);
        dbms_output.put_line('g_reponse_obj: ' || g_reponse_obj);
        -- Extraction du code d'erreur du JSON
      DECLARE
            l_error_code VARCHAR2(20);
      BEGIN
            l_error_code := JSON_VALUE(g_reponse_obj, '$.errors[0].status');
            ut.expect(l_error_code).to_equal('404');
      END;
    END get_droit_inexistant;
END droit_api_tests;
/
SHOW ERRORS;