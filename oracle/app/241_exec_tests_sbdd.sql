SET SERVEROUTPUT ON SIZE UNLIMITED

Prompt Exécution des tests unitaires.
BEGIN
    ut.run();
END;
/

ROLLBACK;

EXIT;
