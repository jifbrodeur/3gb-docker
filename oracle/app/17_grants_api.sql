-- =====================================================================
-- 17_grants_api.sql
--
-- Permet a l'API REST d'appeler les paquetages d'une equipe.
--
-- L'API se connecte toujours avec le compte applicatif (app3gb). Elle
-- appelle une TAPI en la qualifiant par le schema de l'equipe :
--     BEGIN :reto := sbdd.produits_tapi.get_produit(:id); END;
-- La TAPI s'execute avec les droits de son proprietaire (l'equipe) :
-- app3gb n'a besoin d'aucun droit sur les tables, seulement EXECUTE
-- sur le paquetage.
--
-- Joue par 00_installer.sh APRES les scripts de la plage, connecte
-- avec le compte de l'equipe. Accorde EXECUTE sur TOUS ses paquetages,
-- tests compris (sans consequence), car leurs noms ne suivent pas une
-- convention commune. Les GRANT disparaissent avec un paquetage
-- supprime, mais pas avec CREATE OR REPLACE : rejouer ce script est
-- sans effet de bord.
-- =====================================================================

SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE

-- Doit correspondre a APP_USER du fichier .env
DEFINE app_user = app3gb

DECLARE
    v_nb NUMBER := 0;
BEGIN
    FOR r IN (SELECT object_name
                FROM user_objects
               WHERE object_type = 'PACKAGE'
               ORDER BY object_name) LOOP
        EXECUTE IMMEDIATE 'GRANT EXECUTE ON "' || r.object_name || '" TO &app_user';
        DBMS_OUTPUT.PUT_LINE('[3GB] EXECUTE sur ' || r.object_name || ' accorde a &app_user');
        v_nb := v_nb + 1;
    END LOOP;
    IF v_nb = 0 THEN
        DBMS_OUTPUT.PUT_LINE('[3GB] Aucun paquetage dans ce schema.');
    END IF;
END;
/

EXIT;
