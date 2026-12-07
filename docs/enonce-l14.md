# Exercice – Migrer ton API PL/SQL dans 3gb-docker et l'exposer en REST

2026-12-03 · Jean-François Brodeur

## Objectif

Ton équipe migre son Livrable 3 (modèle de données, TAPI, tests utPLSQL) dans 3gb-docker, puis l'expose en **API REST** testée avec une **collection Postman**. Chaque membre reste responsable de son entité : sa TAPI, son API REST, et les tests de la TAPI d'un coéquipier, comme au Livrable 3.

L'API REST est une enveloppe mince. C'est ta TAPI qui valide les données, exécute le SQL, produit la réponse JSON:API et choisit le code de statut. Express la reçoit et la renvoie avec ce code. Le modèle à suivre est déjà dans 3gb-docker : la table `COURS`, le paquetage `cours_tapi`, la route `/api/cours` et la collection `postman/cours.postman_collection.json`.

Chaque équipe a **son propre schéma Oracle**. Tes tables et tes TAPI gardent donc leurs noms du Livrable 3, même si une autre équipe a aussi une table `UTILISATEUR`. Dans tout l'énoncé, `N` est le premier chiffre de ta plage, `<eq>` le nom de ton équipe en minuscules et `k` ton numéro de membre (1 à 4) :

| Équipe | Plage | N | Schéma Oracle | Fichiers JS | Routes |
| --- | --- | --- | --- | --- | --- |
| SBDD | 200 à 299 | 2 | `sbdd` | `sbdd.mjs`, `sbdd_<entites>.mjs` | `/api/sbdd/<entites>` |
| RJWJ | 300 à 399 | 3 | `rjwj` | `rjwj.mjs`, `rjwj_<entites>.mjs` | `/api/rjwj/<entites>` |
| Bibli | 400 à 499 | 4 | `bibli` | `bibli.mjs`, `bibli_<entites>.mjs` | `/api/bibli/<entites>` |
| Accord | 500 à 599 | 5 | `accord` | `accord.mjs`, `accord_<entites>.mjs` | `/api/accord/<entites>` |

Le mot de passe des quatre comptes d'équipe est `Equipe3GB_2026`. Détails : README, section 9, « Travail d'équipe ».

| Couche | Fichier modèle dans 3gb-docker | Ton fichier | Qui |
| --- | --- | --- | --- |
| Schéma | `oracle/app/30_cours.sql` | `oracle/app/N10_<eq>_schema.sql` | équipe |
| Données de départ | fin de `30_cours.sql` | `oracle/app/N11_<eq>_donnees.sql` | équipe |
| API PL/SQL | `31_cours_tapi.spc` et `.bdy` | `N2k_<eq>_<entite>_tapi.spc` et `.bdy` | membre k |
| Tests PL/SQL | `40_test_cours_tapi.spc` et `.bdy` | `N3k_test_<eq>_<entite>_tapi.spc` et `.bdy` | testeur de l'entité k |
| Exécution des tests | `41_exec_tests_cours_tapi.sql` | `N39_exec_tests_<eq>.sql` | équipe |
| Accès aux données | `backend/src/models/voitures.mjs` | `backend/src/models/<eq>_<entites>.mjs` | membre k |
| Contrôleur | `backend/src/controllers/voitures.mjs` | `backend/src/controllers/<eq>_<entites>.mjs` | membre k |
| Routes de l'entité | `backend/src/routes/voitures.mjs` | `backend/src/routes/<eq>_<entites>.mjs` | membre k |
| Routeur de l'équipe | déjà créé | `backend/src/routes/<eq>.mjs` (une ligne par entité) | chaque membre |
| Tests REST | `postman/cours.postman_collection.json` | `postman/<eq>.postman_collection.json` | équipe |

Exemple, Bibli, membre 2, entité `emprunt` : `422_bibli_emprunt_tapi.spc`, `432_test_bibli_emprunt_tapi.bdy`, `models/bibli_emprunts.mjs`, route `/api/bibli/emprunts`.

## Avant de commencer

Vérifie que ton environnement est complet :

- Ton fork est à jour : **Sync fork** sur GitHub, puis `git pull`, puis `docker compose up -d --build`, puis `docker compose watch` dans un terminal que tu laisses ouvert.
- Le cours est installé : `docker compose exec oracle-db bash /sql/00_installer.sh` se termine sans `ECHEC`, et http://localhost:8080/api/cours répond 200. Sinon : README, section 4, puis Dépannage.
- utPLSQL est installé : `41_exec_tests_cours_tapi.sql` affiche `8 tests, 0 failed`. Sinon : README, « Installer utPLSQL ».
- Le compte de ton équipe existe : lance une première fois `docker compose exec oracle-db bash /sql/00_installer.sh <eq>`. Il affiche « Compte \<eq> cree » et « Aucun script dans la plage ». Dans SQL Developer, connecte-toi avec l'utilisateur `<eq>`, le mot de passe `Equipe3GB_2026`, l'hôte `localhost`, le port `1521` et le service `FREEPDB1`.

**Quand ton compte d'équipe est-il créé ?** La première fois que tu lances l'installeur avec le nom de ton équipe. Ni `docker compose up` ni l'installation du cours ne le créent. L'installeur :

1. vérifie que le cours est installé (logger dans `app3gb`) ; sinon, il s'arrête **avant** de créer le compte : lance d'abord l'installeur sans argument ;
2. crée le compte s'il n'existe pas, ou le **conserve avec ses objets** (« Compte \<eq> existe deja ») : le relancer ne casse rien ;
3. joue les scripts de ta plage avec le compte de ton équipe ;
4. donne à l'API (`app3gb`) le droit d'exécuter tes paquetages.

Chaque poste a **sa propre base** : chaque membre de l'équipe lance l'installeur sur son poste pour y créer le compte.

Puis, en équipe, créez le fichier `EQUIPE.md` à la racine du fork et notez-y qui est le membre `k`, son entité et qui teste sa TAPI (le même duo qu'au Livrable 3). **Ne modifiez pas le `README.md`** : il appartient au cours, et le modifier provoquerait des conflits à chaque **Sync fork**.

| k | Membre | Entité | Testeur de sa TAPI |
| --- | --- | --- | --- |
| 1 |  |  |  |
| 2 |  |  |  |
| 3 |  |  |  |
| 4 |  |  |  |

## Étape 1 – Le schéma (équipe)

Pars du script DDL de ton Livrable 3 (l'export du modeleur) et écris `oracle/app/N10_<eq>_schema.sql`. L'installeur le joue **connecté avec le compte de ton équipe**, dans ton schéma.

1. Retire ce que l'installeur fait déjà : `CREATE USER`, `GRANT`, `ALTER USER`, `CONNECT`, et toute création ou installation de logger.
2. Retire les noms de schéma devant les objets (`"SBDD".produits` devient `produits`) et les clauses `TABLESPACE` ou `STORAGE`.
3. Rends le script **rejouable**. Au début, ajoute un bloc `DROP TABLE … CASCADE CONSTRAINTS` par table, qui ignore l'erreur -942, et un bloc `DROP SEQUENCE` par séquence, qui ignore -2289 (modèle : `30_cours.sql`). Avec `CASCADE CONSTRAINTS`, l'ordre des DROP est libre.
4. Garde tes noms : aucun préfixe. Une clé générée par `GENERATED BY DEFAULT ON NULL AS IDENTITY` ou par une séquence et un déclencheur : les deux sont acceptés. `GENERATED ALWAYS` est refusé, car l'étape 2 insère des id fixes.
5. Toutes tes FK sont dans ce fichier. `ON DELETE CASCADE` est toléré.
6. Chaque table qui a une TAPI a **au moins une colonne ****`NOT NULL`** (cas 400) et **au moins une contrainte ****`UNIQUE`** (cas 409). Ajoute-les si ton modèle n'en a pas.
7. Termine par `EXIT;`.

Rejouer `N10` vide tes tables et rend tes TAPI invalides : rejoue toujours l'installeur au complet, jamais `N10` seul.

**Réussi si** `docker compose exec oracle-db bash /sql/00_installer.sh <eq>` passe sans `ECHEC` **deux fois de suite**.

## Étape 2 – Les données de départ (équipe)

Écris `oracle/app/N11_<eq>_donnees.sql`. L'installeur le joue juste après `N10`, à chaque passage : tes tests et ta collection Postman partent toujours de ces rangées.

- **De 5 à 2****5 rangées** dans chaque table qui a une TAPI, plus les rangées des tables parentes dont leurs FK ont besoin. Insère les parents d'abord. Au-delà de 25, GET liste ne montre que les 25 premières : la pagination n'est pas exposée en REST.
- Insère avec des **id fixes** (1, 2, 3…). La séquence ou l'identity doit commencer plus haut (`START WITH 100`), sinon le premier `ins_` provoque ORA-00001.
- Les dates s'écrivent `DATE '2026-11-05'` ou `TO_DATE('2026-11-05', 'YYYY-MM-DD')`, jamais `'2026-11-05'` seul : la base du conteneur est en `DD-MON-RR` et refuse ce texte (ORA-01861).
- Les décimaux s'écrivent comme des nombres (`19.99`), jamais `TO_NUMBER('19.99')`, qui dépend des réglages régionaux de la session.
- Termine par `COMMIT;`, un `SELECT COUNT(*)` par table, puis `EXIT;`.

**Réussi si** les comptes affichés sont les mêmes après deux installations de suite.

## Étape 3 – Migrer ta TAPI (membre k)

Copie la spécification et le corps de ta TAPI du Livrable 3 dans `N2k_<eq>_<entite>_tapi.spc`, puis `.bdy` (k = ton numéro). Garde son nom : elle est dans le schéma de ton équipe. Vérifie ensuite qu'elle respecte le contrat de `cours_tapi` : quatre fonctions, chacune retourne un `VARCHAR2` au format JSON:API.

| Fonction | Paramètres | Succès (`meta.statusCode`) | Erreurs (`errors[0].status`) |
| --- | --- | --- | --- |
| `get_<entite>` | `p_id` (null = toute la liste), pagination comme `get_cours` (25 rangées par défaut) | 200 | 404 : aucune rangée |
| `ins_<entite>` | une valeur par colonne **sauf la clé générée**, plus `p_test` | 201 | 400 : colonne `NOT NULL` vide (ORA-01400) ; 409 : doublon (ORA-00001) |
| `upd_<entite>` | `p_id`, les autres colonnes avec `DEFAULT NULL`, plus `p_test` | 200 | 400 : id nul ; 404 : id inexistant |
| `del_<entite>` | `p_id`, plus `p_test` | 200 | 400 : id nul ; 404 : id inexistant |

Toutes les fonctions traitent aussi `WHEN OTHERS` : `ROLLBACK`, puis 500 avec un titre générique. Si ta TAPI s'écarte de ce tableau (noms `select_` ou `create_`, pas de `p_test`, pas de `statusCode`, id passé à `ins_`), corrige-la maintenant : ce sont les écarts relevés à la correction du Livrable 3.

**Corrige ta pagination si tu l'as copiée de l'ancien ****`get_cours`****.** Celui-ci faisait `OFFSET … FETCH` dans la même requête que `JSON_ARRAYAGG`. Un agrégat sans `GROUP BY` produit une seule rangée, et `FETCH` s'applique **après** lui, donc à cette rangée unique : toutes les rangées sortaient, et `p_debut > 0` donnait une erreur 500. Mets aussi 25 comme valeur par défaut de p_limite et de p_taille, dans la spécification et dans le corps : l'API REST ne transmet pas la pagination, et la liste doit sortir au complet pour tes données de départ. Pagine dans une sous-requête triée, puis agrège (modèle corrigé : `get_cours` dans `31_cours_tapi.bdy`) :

```sql
SELECT JSON_ARRAYAGG(JSON_OBJECT(...) ORDER BY id_membre)
  INTO l_json
  FROM (SELECT ...
          FROM membre
         WHERE id_membre = coalesce(p_id_membre, id_membre)
         ORDER BY id_membre
        OFFSET p_debut ROWS FETCH NEXT
               CASE WHEN p_limite > 0 THEN LEAST(p_limite, p_taille) ELSE p_taille END
               ROWS ONLY);
```

Respecte aussi ces règles :

- Le code HTTP est dans le JSON, pas ailleurs : l'API REST le lit dans `meta.statusCode` ou `errors[0].status`.
- `p_test = 'N'` fait le `COMMIT` ; avec `'O'`, rien n'est validé.
- Journalise avec logger : `logger.log` au début et à la fin, `logger.log_error` dans chaque exception. logger est installé une seule fois, dans `app3gb` ; ton schéma y accède par les synonymes `logger` et `logger_logs`.
- **Ne copie pas** le bloc de vérification du début de `31_cours_tapi.bdy`. Il cherche `LOGGER` dans `user_objects` ; chez toi, c'est un synonyme, et l'installeur s'arrête. L'installeur vérifie déjà logger.
- Préfixe le scope de logger par ton schéma. L'API appelle toutes les TAPI avec le même compte (`app3gb`) : sans le schéma, deux équipes qui ont une TAPI du même nom écrivent le même scope dans le journal commun.

```sql
gc_scope_prefix CONSTANT VARCHAR2(261) := lower($$plsql_unit_owner || '.' || $$plsql_unit) || '.';
```

- Les noms d'attributs JSON sont en camelCase (`nomProduit`) ; les colonnes restent en snake_case.

Relance l'installeur de ton équipe. Il accorde lui-même à l'API le droit d'exécuter tes paquetages (`17_grants_api.sql`).

**Réussi si** l'installeur passe sans `ECHEC`, que `.spc` et `.bdy` affichent `No errors.`, et que ces deux appels retournent le JSON attendu :

```sql
-- dans SQL Developer, connecté avec le compte <eq>
SELECT <entite>_tapi.get_<entite>(NULL) FROM dual;
-- avec le compte app3gb, comme l'API
SELECT <eq>.<entite>_tapi.get_<entite>(NULL) FROM dual;
```

## Étape 4 – Migrer les tests utPLSQL (testeur de l'entité k)

Le testeur de l'entité k, le même qu'au Livrable 3, migre sa suite dans `N3k_test_<eq>_<entite>_tapi.spc`, puis `.bdy`. Le `k` est celui du membre **dont la TAPI est testée** : les tests se rangent à côté de la TAPI qu'ils vérifient.

Chaque suite contient **au moins 8 tests : 4 positifs et 4 négatifs**, un par fonction de la TAPI.

| Test | Appel | Vérification (`ut.expect`) |
| --- | --- | --- |
| `ins_<entite>` | insertion valide | `$.data.id` ≥ 1 |
| `get_<entite>` | id existant des données de départ | `$.data[0].id` = l'id cherché |
| `upd_<entite>` | id existant | `$.data.id` = l'id modifié |
| `del_<entite>` | id existant | `$.meta.statusCode` = 200 |
| `ins_<entite>_null` | colonne `NOT NULL` vide | `$.errors[0].status` = 400 |
| `get_<entite>_inexistant` | id -1 | `$.errors[0].status` = 404 |
| `upd_<entite>_inexistant` | id -1 | `$.errors[0].status` = 404 |
| `del_<entite>_inexistant` | id -1 | `$.errors[0].status` = 404 |

Le doublon (409) n'est pas exigé ici : il est vérifié par Postman, à l'étape 6.

Règles, déjà appliquées dans la suite de `cours` :

- Garde les annotations `--%suite`, `--%suitepath(alltests)` et `--%rollback(manual)` dans la spécification.
- Appelle toujours la TAPI avec `p_test = 'O'` : aucun test ne doit valider de données.
- Un test ne compte que sur les **données de départ** de `N11`. Il ne cherche pas « un utilisateur quelconque » qui pourrait ne pas exister.
- Compare les codes comme des nombres : range le résultat de `JSON_VALUE` dans une variable `NUMBER` avant `ut.expect` (`'404'` n'est pas égal à `404`).

L'équipe écrit **un seul** script d'exécution, `N39_exec_tests_<eq>.sql`, sur le modèle de `41_exec_tests_cours_tapi.sql`. `ut.run()` sans argument lance toutes les suites de ton schéma. Garde le `ROLLBACK;` final : sqlplus fait un `COMMIT` implicite à la sortie.

```sql
SET SERVEROUTPUT ON SIZE UNLIMITED
BEGIN
    ut.run();
END;
/
ROLLBACK;
EXIT;
```

L'installeur joue ce script sans s'arrêter si un test échoue, puis il se termine avec le **code 3**.

**Réussi si** la commande suivante affiche au moins 8 tests par entité, `0 failed, 0 errored`, puis `CODE=0` :

```bash
docker compose exec -T oracle-db bash /sql/00_installer.sh <eq> ; echo "CODE=$?"
```

## Étape 5 – Brancher l'API REST (membre k)

Le dépôt contient un gabarit en trois fichiers : `voitures`. **Copie-les** sous le nom de ton entité, préfixé par ton équipe, au lieu de les modifier : la synchronisation du fork ne créera alors aucun conflit.

- `models/<eq>_<entites>.mjs`, copie de `models/voitures.mjs`. Remplace `voitures_tapi` par ta TAPI, **qualifiée par le schéma de ton équipe** : `BEGIN :reto := bibli.membre_tapi.get_membre(:id_membre); END;`. L'API se connecte avec `app3gb` ; sans le schéma, Oracle cherche la TAPI dans `app3gb` et ne la trouve pas.
- Dans le même fichier, ajuste chaque bloc `BEGIN … END;` et ses liaisons. Chaque nom `:x` du PL/SQL doit être exactement une clé `x` de l'objet de liaisons. Ces noms sont libres : l'appel est positionnel. Écris-les en ASCII, même si un paramètre de ta TAPI est accentué. Garde `test: "N"` et `{ commit: true }` sur l'insertion, la modification et la suppression.
- `controllers/<eq>_<entites>.mjs`, copie de `controllers/voitures.mjs` : corrige l'import du modèle, renomme les fonctions et les messages. Ne touche pas à `codeHttp()` ni à `repondre()` : ils lisent le code choisi par ta TAPI.
- `routes/<eq>_<entites>.mjs`, copie de `routes/voitures.mjs` : corrige l'import du contrôleur et renomme ses fonctions.
- `routes/<eq>.mjs`, le **routeur de ton équipe**, existe déjà et `server.js` le branche sous `/api/<eq>`. Ajoutes-y deux lignes pour ton entité. **Ne modifie pas ****`server.js`****.**

```js
import membresRouter from "./bibli_membres.mjs";
router.use("/membres", membresRouter);   // -> /api/bibli/membres
```

Les clés du corps JSON envoyé par le client sont celles que lit ton modèle, par exemple `membre.NOM`. Choisis-les en majuscules, comme pour `cours` (`NOM_COURS`, `CREDIT`), et note-les : tu en auras besoin à l'étape 6.

**Réussi si** `docker compose logs -f api` affiche `API sur le port 3010` après ta dernière sauvegarde, sans erreur d'import, et que `curl.exe -i http://localhost:3010/api/<eq>/<entites>` répond 200.

## Étape 6 – Tester l'API REST avec Postman (équipe)

L'équipe construit une collection Postman, `postman/<eq>.postman_collection.json`, sur le modèle de `postman/cours.postman_collection.json`. L'enseignant la lancera telle quelle avec Newman, l'exécuteur de collections Postman en ligne de commande.

1. Dans Postman, travaille dans un espace de travail ordinaire, **pas en Local View** (Native Git) : ce mode enregistre les collections au format v3 YAML, que Newman ne lit pas.
2. Importe le modèle (**Import**, puis le fichier), duplique-le et renomme la copie `<eq> – API REST`.
3. L'adresse de l'API est la **variable de collection** `baseUrl`, qui vaut `http://localhost:3010`. Chaque requête l'utilise : `{{baseUrl}}/api/<eq>/<entites>`.
4. Crée un dossier par entité, avec ces 11 requêtes dans cet ordre. Chacune vérifie son code dans **Scripts → Post-response** (`pm.test`), comme le modèle. Le test JSON:API commun, au niveau de la collection, vient du modèle.

| Requête | Code attendu |
| --- | --- |
| GET liste | 200 |
| GET id existant des données de départ | 200 |
| GET id inexistant (`/999999`) | 404 |
| GET id non entier (`/abc`) | 400 |
| POST valide : enregistre `data.id` dans une variable de collection | 201 |
| POST sans la colonne `NOT NULL` | 400 |
| POST doublon : valeur `UNIQUE` déjà dans les données de départ | 409 |
| PUT de l'id créé | 200 |
| PUT id inexistant (`/999999`) | 404 |
| DELETE de l'id créé | 200 |
| DELETE du même id une 2e fois | 404 |

5. Dans le POST valide, rends la valeur `UNIQUE` différente à chaque exécution avec `{{$timestamp}}`, comme le modèle : la collection pourra être rejouée sans réinstaller.
6. Lance la collection (**Run collection**) : tous les tests passent. Exporte-la ensuite (**More → Export collection → Export JSON**) et remplace le fichier du fork.

Vérifie comme l'enseignant le fera, sur les deux ports (Node requis ; `npx` télécharge Newman au premier lancement) :

```bash
npx newman run postman/<eq>.postman_collection.json --env-var baseUrl=http://localhost:3010
npx newman run postman/<eq>.postman_collection.json --env-var baseUrl=http://localhost:8080
```

**Réussi si** Newman affiche 0 échec sur les deux ports, deux fois de suite, juste après une installation de l'équipe.

## Remise

La remise est l'étiquette `remise-l14` posée sur le fork de l'équipe : c'est le commit qui la porte qui est corrigé, pas l'état de `main` au moment de la correction. Avant de la créer, `main` doit contenir :

- `oracle/app/N10_<eq>_schema.sql` et `N11_<eq>_donnees.sql` ;
- pour chaque membre k : `N2k_<eq>_<entite>_tapi.spc` et `.bdy`, et `N3k_test_<eq>_<entite>_tapi.spc` et `.bdy` ;
- `oracle/app/N39_exec_tests_<eq>.sql` ;
- pour chaque entité : `backend/src/models/`, `controllers/` et `routes/<eq>_<entites>.mjs`, et ses deux lignes dans `routes/<eq>.mjs` ;
- `postman/<eq>.postman_collection.json` ;
- `EQUIPE.md`, avec le tableau de répartition ;
- trois preuves d'exécution, produites juste après une installation de l'équipe, dans un dossier `remise/` à la racine du fork (crée-le d'abord : `mkdir remise`) :

```bash
docker compose exec -T oracle-db bash /sql/00_installer.sh <eq> > remise/installation.txt 2>&1
npx newman run postman/<eq>.postman_collection.json --env-var baseUrl=http://localhost:3010 > remise/newman-3010.txt
npx newman run postman/<eq>.postman_collection.json --env-var baseUrl=http://localhost:8080 > remise/newman-8080.txt
```

L'enseignant installe le cours, puis les quatre équipes, avec `00_installer.sh tout`, et lance ta collection. Ta plage doit donc passer avec le code 0 sur une base où le cours est déjà installé. À préciser par l'enseignant : la date de remise et la pondération.

Quand tout est poussé sur `main`, **un seul** membre de l'équipe crée l'étiquette et la pousse :

```bash
git pull
git tag remise-l14
git push origin remise-l14
```

Vérifie sur GitHub que l'étiquette apparaît dans **Tags**, sur la page du fork. Pour corriger la remise avant l'échéance, déplace l'étiquette sur le dernier commit :

```bash
git tag -f remise-l14
git push -f origin remise-l14
```

Remets enfin l'adresse du fork. Les commits poussés après l'étiquette ne sont pas corrigés.

## Pièges fréquents

| Symptôme | Cause | Correctif |
| --- | --- | --- |
| L'installeur s'arrête tout de suite : « Le cours n'est pas installé », et ton compte n'est pas créé | Base neuve : logger n'est pas encore dans `app3gb` | Lance d'abord `00_installer.sh` sans argument, puis `00_installer.sh <eq>` |
| **Sync fork** propose « Discard N commits » | Un même fichier a été modifié dans le fork et dans le dépôt du cours (souvent le `README.md`) | Ne clique **jamais** sur Discard : il efface vos commits. Choisis **Open pull request** et résous le conflit, ou `git merge upstream/main` (README, « Recevoir les mises à jour du cours ») |
| L'installeur s'arrête sur ton `.bdy` : « Paquetage LOGGER absent » | Bloc de vérification copié de `31_cours_tapi.bdy` : il cherche `LOGGER` dans `user_objects`, où tu n'as qu'un synonyme | Retire ce bloc ; l'installeur vérifie déjà logger |
| ORA-01861 dans `N11` | Date écrite en texte (`'2026-11-05'`) | `DATE '2026-11-05'` |
| ORA-00001 au premier POST ou au premier `ins_` | La séquence ou l'identity démarre sous tes id fixes | `START WITH` plus grand que tes id fixes |
| ORA-06502 au premier appel de ta TAPI | `gc_scope_prefix` encore en `VARCHAR2(31)` : trop court pour le schéma et le nom | `VARCHAR2(261)` (étape 3) |
| Ta TAPI est INVALID | `N10` rejoué seul : le `DROP TABLE` invalide le paquetage | Relance l'installeur de ton équipe |
| 500 et PLS-00201 dans le journal de l'API | Appel non qualifié (`membre_tapi` au lieu de `bibli.membre_tapi`), ou installeur pas relancé après l'ajout de la TAPI (pas de droit `EXECUTE`) | Qualifie l'appel ; relance l'installeur |
| 500, avec une erreur de liaison (bind) dans le journal de l'API | Un nom `:x` du PL/SQL n'a pas de clé `x` dans les liaisons, ou l'inverse | Aligne les noms dans `models/<eq>_<entites>.mjs` |
| 404 « la route est invalide » sur `/api/<eq>/<entites>` | Ligne `router.use()` absente de `routes/<eq>.mjs`, ou fichier non synchronisé | Ajoute la ligne ; vérifie que `docker compose watch` tourne |
| GET liste s'arrête à 4 ou 5 rangées | Ta TAPI garde les anciennes valeurs par défaut de `get_cours` (`p_``limite` 5, `p_``taille` 4) | 25 pour les deux, dans la spécification et le corps (étape 3) |
| L'installeur finit avec le code 3 | Des tests utPLSQL échouent | Lis la sortie de `N39` ; corrige le test ou la TAPI |
| Les tests passent chez toi, pas chez l'enseignant | Ils dépendent de données absentes de `N11`, ou de `TO_NUMBER` sur du texte | Teste sur les données de départ ; compare des nombres |
| Un test compare `'404'` et `404` | `JSON_VALUE` retourne du texte | Range le résultat dans une variable `NUMBER` avant `ut.expect` |
| Tes données de test restent dans la table | Appel avec `p_test = 'N'`, ou `ROLLBACK` absent de `N39` | Appelle avec `'O'` et garde le `ROLLBACK;` final |
| Newman ne lit pas ta collection | Collection créée en Local View (format v3) | Recrée-la dans un espace de travail ordinaire, puis Export JSON |
| Le POST doublon répond 201 au lieu de 409 | Pas de contrainte `UNIQUE`, ou valeur absente des données de départ | Ajoute la contrainte dans `N10` ; prends une valeur de `N11` |
| L'étiquette `remise-l14` n'apparaît pas sur GitHub | `git push` envoie les commits, pas les étiquettes | `git push origin remise-l14` |
