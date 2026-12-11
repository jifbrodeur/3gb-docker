CREATE OR REPLACE PACKAGE test_categorie_tapi AS
    -- %suite(Tests unitaires pour le package Categorie TAPI)
    -- %suitepath(tapi.categorie)
    -- %rollback(manual)

    -- %test(Tester l insertion d une categorie avec succes)
    PROCEDURE test_ins_categorie;

    -- %test(Tester l insertion d une categorie avec un nom NULL (Erreur ORA-01400))
    PROCEDURE test_ins_categorie_null;

    -- %test(Tester l insertion d un doublon (Erreur 409))
    PROCEDURE test_ins_categorie_doublon;

    -- %test(Tester la recuperation get_categorie par ID)
    PROCEDURE test_get_categorie_par_id;

    -- %test(Tester la recuperation get_categorie avec un ID inexistant (Erreur 404))
    PROCEDURE test_get_categorie_inexistant;

    -- %test(Tester la mise a jour d une categorie)
    PROCEDURE test_upd_categorie;

    -- %test(Tester la mise a jour avec un ID NULL (Erreur 400))
    PROCEDURE test_upd_categorie_null;

    -- %test(Tester la mise a jour avec un ID inexistant (Erreur 404))
    PROCEDURE test_upd_categorie_inexistant;

    -- %test(Tester la suppression d une categorie)
    PROCEDURE test_del_categorie;

    -- %test(Tester la suppression d un ID inexistant (Erreur -2))
    PROCEDURE test_del_categorie_inexistant;

    -- %test(Tester la suppression d une categorie utilisee (Erreur 409))
    PROCEDURE test_del_categorie_utilisee;

END test_categorie_tapi;

/


CREATE OR REPLACE PACKAGE BODY test_categorie_tapi AS

    /**
     * Annule les modifications après chaque test pour garder une base propre.
     *
     * @author Julien Pelletier
     */
    --%aftereach
    PROCEDURE after_each IS
    BEGIN
        ROLLBACK;
    END after_each;


    /**
     * Teste l'insertion d'une catégorie avec génération d'ID par séquence.
     */
    PROCEDURE test_ins_categorie IS
        l_res    VARCHAR2(4000);
        l_id     catégorie.id_categorie%TYPE;
        l_nom_bd catégorie.nom%TYPE;
    BEGIN
        -- Act (p_id_categorie => NULL laisse la séquence générer l'ID)
        l_res := categorie_tapi.ins_categorie(
            p_id_categorie  => NULL,
            p_nom_categorie => 'Test Patisserie',
            p_test          => 'O'
        );

        l_id := JSON_VALUE(l_res, '$.data.id');

        -- Assert réponse JSON
        ut.expect(l_res).to_be_not_null();
        ut.expect(JSON_VALUE(l_res, '$.meta.statusCode')).to_equal('201');
        ut.expect(l_id).to_be_not_null();

        -- Assert état réel en base
        SELECT nom INTO l_nom_bd
        FROM catégorie
        WHERE id_categorie = l_id;

        ut.expect(l_nom_bd).to_equal('Test Patisserie');
    END test_ins_categorie;


    /**
     * Teste l'insertion avec un nom NULL (erreur attendue : 400 / -1400).
     */
    PROCEDURE test_ins_categorie_null IS
        l_res VARCHAR2(4000);
    BEGIN
        -- Act
        l_res := categorie_tapi.ins_categorie(
            p_id_categorie  => NULL,
            p_nom_categorie => NULL,
            p_test          => 'O'
        );

        -- Assert
        ut.expect(l_res).to_be_not_null();
        ut.expect(JSON_VALUE(l_res, '$.errors[0].status')).to_equal('400');
        ut.expect(JSON_VALUE(l_res, '$.errors[0].code')).to_equal('-1400');
    END test_ins_categorie_null;


    /**
     * Teste l'insertion d'un doublon d'ID (erreur attendue : 409).
     */
    PROCEDURE test_ins_categorie_doublon IS
        l_res_1 VARCHAR2(4000);
        l_res_2 VARCHAR2(4000);
        l_id_1  catégorie.id_categorie%TYPE;
    BEGIN
        l_res_1 := categorie_tapi.ins_categorie(
            p_id_categorie  => NULL,
            p_nom_categorie => 'Doublon Cat',
            p_test          => 'O'
        );
        l_id_1 := JSON_VALUE(l_res_1, '$.data.id');

        -- Act : réutilise l'ID généré pour provoquer un doublon de clé primaire
        l_res_2 := categorie_tapi.ins_categorie(
            p_id_categorie  => l_id_1,
            p_nom_categorie => 'Doublon Cat 2',
            p_test          => 'O'
        );

        -- Assert
        ut.expect(l_res_2).to_be_not_null();
        ut.expect(JSON_VALUE(l_res_2, '$.errors[0].status')).to_equal('409');
    END test_ins_categorie_doublon;


    /**
     * Teste la lecture d'une catégorie existante par ID.
     */
    PROCEDURE test_get_categorie_par_id IS
        l_res_ins VARCHAR2(4000);
        l_res_get VARCHAR2(4000);
        l_id      catégorie.id_categorie%TYPE;
        l_nom_bd  catégorie.nom%TYPE;
    BEGIN
        -- Arrange : insère une catégorie de test via la TAPI
        l_res_ins := categorie_tapi.ins_categorie(
            p_id_categorie  => NULL,
            p_nom_categorie => 'Test Get',
            p_test          => 'O'
        );
        l_id := JSON_VALUE(l_res_ins, '$.data.id');

        -- Act
        l_res_get := categorie_tapi.get_categorie(p_id_categorie => l_id);

        -- Assert réponse JSON et base
        ut.expect(l_res_get).to_be_not_null();
        ut.expect(JSON_VALUE(l_res_get, '$.meta.statusCode')).to_equal('200');
        ut.expect(JSON_VALUE(l_res_get, '$.data[0].id')).to_equal(TO_CHAR(l_id));
        ut.expect(JSON_VALUE(l_res_get, '$.data[0].attributes.nom')).to_equal('Test Get');

        SELECT nom INTO l_nom_bd
        FROM catégorie
        WHERE id_categorie = l_id;

        ut.expect(l_nom_bd).to_equal('Test Get');
    END test_get_categorie_par_id;


    /**
     * Teste la lecture d'une catégorie inexistante (erreur attendue : 404 / -20001).
     */
    PROCEDURE test_get_categorie_inexistant IS
        l_res           VARCHAR2(4000);
        l_id_inexistant NUMBER;
    BEGIN
        SELECT NVL(MAX(id_categorie), 0) + 100000 INTO l_id_inexistant FROM catégorie;

        -- Act
        l_res := categorie_tapi.get_categorie(p_id_categorie => l_id_inexistant);

        -- Assert
        ut.expect(l_res).to_be_not_null();
        ut.expect(JSON_VALUE(l_res, '$.errors[0].status')).to_equal('404');
        ut.expect(JSON_VALUE(l_res, '$.errors[0].code')).to_equal('-20001');
    END test_get_categorie_inexistant;


    /**
     * Teste la mise à jour d'une catégorie existante et vérifie l'état réel en base.
     */
    PROCEDURE test_upd_categorie IS
        l_res_ins VARCHAR2(4000);
        l_res_upd VARCHAR2(4000);
        l_id      catégorie.id_categorie%TYPE;
        l_nom_bd  catégorie.nom%TYPE;
    BEGIN
        -- Arrange
        l_res_ins := categorie_tapi.ins_categorie(
            p_id_categorie  => NULL,
            p_nom_categorie => 'Avant Update',
            p_test          => 'O'
        );
        l_id := JSON_VALUE(l_res_ins, '$.data.id');

        -- Act
        l_res_upd := categorie_tapi.upd_categorie(
            p_id_categorie => l_id,
            p_nom          => 'Patisserie Fine',
            p_test         => 'O'
        );

        -- Assert JSON et base
        ut.expect(l_res_upd).to_be_not_null();
        ut.expect(JSON_VALUE(l_res_upd, '$.meta.statusCode')).to_equal('200');
        ut.expect(JSON_VALUE(l_res_upd, '$.data.id')).to_equal(TO_CHAR(l_id));
        ut.expect(JSON_VALUE(l_res_upd, '$.data.attributes.nom')).to_equal('Patisserie Fine');

        SELECT nom INTO l_nom_bd
        FROM catégorie
        WHERE id_categorie = l_id;

        ut.expect(l_nom_bd).to_equal('Patisserie Fine');
    END test_upd_categorie;


    /**
     * Teste la mise à jour avec un ID NULL (erreur attendue : 400 / -1).
     */
    PROCEDURE test_upd_categorie_null IS
        l_res VARCHAR2(4000);
    BEGIN
        -- Act
        l_res := categorie_tapi.upd_categorie(
            p_id_categorie => NULL,
            p_nom          => 'Nom Test',
            p_test         => 'O'
        );

        -- Assert
        ut.expect(l_res).to_be_not_null();
        ut.expect(JSON_VALUE(l_res, '$.errors[0].status')).to_equal('400');
        ut.expect(JSON_VALUE(l_res, '$.errors[0].code')).to_equal('-1');
    END test_upd_categorie_null;


    /**
     * Teste la mise à jour d'une catégorie inexistante (erreur attendue : 404).
     */
    PROCEDURE test_upd_categorie_inexistant IS
        l_res           VARCHAR2(4000);
        l_id_inexistant NUMBER;
    BEGIN
        SELECT NVL(MAX(id_categorie), 0) + 100000 INTO l_id_inexistant FROM catégorie;

        -- Act
        l_res := categorie_tapi.upd_categorie(
            p_id_categorie => l_id_inexistant,
            p_nom          => 'Inexistant',
            p_test         => 'O'
        );

        -- Assert
        ut.expect(l_res).to_be_not_null();
        ut.expect(JSON_VALUE(l_res, '$.errors[0].status')).to_equal('404');
    END test_upd_categorie_inexistant;


    /**
     * Teste la suppression d'une catégorie existante et vérifie qu'elle n'est plus en base.
     */
    PROCEDURE test_del_categorie IS
        l_res_ins VARCHAR2(4000);
        l_res_del VARCHAR2(4000);
        l_id      catégorie.id_categorie%TYPE;
        l_count   NUMBER;
    BEGIN
        -- Arrange
        l_res_ins := categorie_tapi.ins_categorie(
            p_id_categorie  => NULL,
            p_nom_categorie => 'A Supprimer',
            p_test          => 'O'
        );
        l_id := JSON_VALUE(l_res_ins, '$.data.id');

        -- Act
        l_res_del := categorie_tapi.del_categorie(
            p_id_categorie => l_id,
            p_test         => 'O'
        );

        -- Assert JSON et base
        ut.expect(l_res_del).to_be_not_null();
        ut.expect(JSON_VALUE(l_res_del, '$.meta.statusCode')).to_equal('200');
        ut.expect(JSON_VALUE(l_res_del, '$.data.id')).to_equal(TO_CHAR(l_id));

        SELECT COUNT(*) INTO l_count
        FROM catégorie
        WHERE id_categorie = l_id;

        ut.expect(l_count).to_equal(0);
    END test_del_categorie;


    /**
     * Teste la suppression d'un ID inexistant (erreur attendue : 404 / -2).
     */
    PROCEDURE test_del_categorie_inexistant IS
        l_res           VARCHAR2(4000);
        l_id_inexistant NUMBER;
    BEGIN
        SELECT NVL(MAX(id_categorie), 0) + 100000 INTO l_id_inexistant FROM catégorie;

        -- Act
        l_res := categorie_tapi.del_categorie(
            p_id_categorie => l_id_inexistant,
            p_test         => 'O'
        );

        -- Assert
        ut.expect(l_res).to_be_not_null();
        ut.expect(JSON_VALUE(l_res, '$.errors[0].status')).to_equal('404');
        ut.expect(JSON_VALUE(l_res, '$.errors[0].code')).to_equal('-2');
    END test_del_categorie_inexistant;


    /**
     * Teste la suppression d'une catégorie utilisée par une autre table (erreur attendue : 409).
     */
    PROCEDURE test_del_categorie_utilisee IS
        l_res    VARCHAR2(4000);
        l_id_ref catégorie.id_categorie%TYPE;
    BEGIN
        SELECT MIN(c.id_categorie)
        INTO l_id_ref
        FROM catégorie c
        WHERE EXISTS (
            SELECT 1
            FROM produits p
            WHERE p."CATÉGORIE_ID_CATÉGORIE" = c.id_categorie
        );

        IF l_id_ref IS NOT NULL THEN
            l_res := categorie_tapi.del_categorie(
                p_id_categorie => l_id_ref,
                p_test         => 'O'
            );

            ut.expect(l_res).to_be_not_null();
            ut.expect(JSON_VALUE(l_res, '$.errors[0].status')).to_equal('409');
        END IF;
    END test_del_categorie_utilisee;

END test_categorie_tapi;

/
