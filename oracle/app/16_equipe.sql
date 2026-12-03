-- =====================================================================
-- 16_equipe.sql
--
-- Cree (une seule fois) le COMPTE D'UNE EQUIPE et le relie a logger,
-- installe dans le compte applicatif. Chaque equipe a son propre
-- schema : ses tables et ses TAPI gardent leurs noms du livrable
-- precedent (UTILISATEUR, DROIT... existent dans plusieurs equipes).
--
-- Joue par 00_installer.sh, connecte en SYSTEM sur la PDB FREEPDB1,
-- avec deux arguments : le nom de l'equipe et son mot de passe.
--
--   docker compose exec oracle-db sqlplus "system/<ORACLE_PASSWORD>@//localhost:1521/FREEPDB1" "@/sql/16_equipe.sql" sbdd Equipe3GB_2026
--
-- Idempotent : si le compte existe, il est conserve avec ses objets ;
-- seuls les privileges et les synonymes sont accordes de nouveau.
-- Prerequis : le cours est installe (compte app3gb et logger).
-- =====================================================================

SET VERIFY OFF
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE

-- Doit correspondre a APP_USER du fichier .env (proprietaire de logger)
DEFINE app_user = app3gb
DEFINE equipe   = &1
DEFINE mdp      = &2

DECLARE
    v_existe NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_existe
      FROM dba_users
     WHERE username = UPPER('&equipe');
    IF v_existe = 0 THEN
        EXECUTE IMMEDIATE 'CREATE USER &equipe IDENTIFIED BY "&mdp"'
            || ' DEFAULT TABLESPACE tbs_3gb TEMPORARY TABLESPACE temp'
            || ' QUOTA UNLIMITED ON tbs_3gb PROFILE p_cours_3gb';
        DBMS_OUTPUT.PUT_LINE('[3GB] Compte &equipe cree.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('[3GB] Compte &equipe existe deja : ses objets sont conserves.');
    END IF;
END;
/

-- Memes privileges que le compte applicatif, par le role
GRANT r_app_3gb TO &equipe;
ALTER USER &equipe DEFAULT ROLE ALL;

-- logger reste installe une seule fois, dans &app_user : tous les
-- journaux aboutissent dans &app_user..logger_logs.
--   EXECUTE : appeler logger.log, logger.log_error, logger.append_param
--   SELECT  : declarer l_scope logger_logs.scope%TYPE dans les TAPI
GRANT EXECUTE ON &app_user..logger      TO &equipe;
GRANT SELECT  ON &app_user..logger_logs TO &equipe;

-- Les TAPI ecrivent « logger » et « logger_logs » sans prefixe de schema
CREATE OR REPLACE SYNONYM &equipe..logger      FOR &app_user..logger;
CREATE OR REPLACE SYNONYM &equipe..logger_logs FOR &app_user..logger_logs;

-- Verification
COLUMN username       FORMAT A12
COLUMN account_status FORMAT A16
SELECT username, account_status, default_tablespace
  FROM dba_users
 WHERE username = UPPER('&equipe');

EXIT;
