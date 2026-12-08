
create or replace PACKAGE droit_api_tests IS

   --%suite(droit_api_tests)
   --%suitepath(alltests)
   --%rollback(manual)
   --%aftereach(ROLLBACK) 

   --%test(ins_droit : insertion d'un droit dans la table des droits)
    PROCEDURE ins_droit;

    --%test(ins_droit_null: insertion d'un droit dans la table des droits avec un nom null)
    PROCEDURE ins_droit_null;

    --%test(get_droit : extraction du droit inséré dans la table des droit)
    PROCEDURE get_droit;

    --%test(get_droit_inexistant: extraction du droit non présent dans la table des droits)
    PROCEDURE get_droit_inexistant;

   --%test(upd_droit: modification du droit inséré dans la table des droit)
    PROCEDURE upd_droit;

   --%test(upd_droit_inexistant: modification du droit inséré non présent dans la table des droits)
    PROCEDURE upd_droit_inexistant;

   --%test(del_droit : effacement du droit inséré dans la table des droit)
    PROCEDURE del_droit;

   --%test(del_droit_inexistant: effacement du droit inexistant dans la table des droit)
    PROCEDURE del_droit_inexistant;

END droit_api_tests;
/
SHOW ERRORS;