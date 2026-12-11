-- =========================================================================
-- 339_exec_tests_rjwj.sql
--
-- Execute toutes les suites utPLSQL du schema rjwj
--
-- joue en dernier par linstaller car 339 est plus grand que le numero
-- des tapi (321 a 324) et des tests (331 a 334)
--
-- =========================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED

BEGIN
    ut.run();
END;
/

ROLLBACK;

EXIT;
