
CREATE OR REPLACE PACKAGE test_utilisateurs_api AS

    --%suite(test_utilisateurs_api)
    --%suitepath(alltests)
    --%rollback(manual)

    --%test
    PROCEDURE ins_utilisateur;

    --%test
    PROCEDURE ins_utilisateur_null;

    --%test
    PROCEDURE upd_utilisateur;

    --%test
    PROCEDURE upd_utilisateur_inexistant;

    --%test
    PROCEDURE del_utilisateur;

    --%test
    PROCEDURE del_utilisateur_inexistant;

    --%test
    PROCEDURE get_utilisateur;
    
    --%test
    PROCEDURE get_utilisateur_inexistant;

END test_utilisateurs_api;
/
SHOW ERRORS;
