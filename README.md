# Cours 3GB — Environnement de laboratoire API REST

Trois conteneurs Docker : **Oracle 23ai Free**, une **API Node.js** et **nginx**.
Guide d'installation pour les postes Windows (x86) et Mac (Apple Silicon).

---

## 1. L'architecture en un coup d'œil

```
        POSTE DE L'ÉTUDIANT                    RÉSEAU DOCKER « 3gb-net »
                                     ┌──────────────────────────────────────┐
 Navigateur ──── :8080 ─────────────►│  web (nginx)                         │
                                     │    /        → fichiers statiques     │
                                     │    /api/    → proxy vers api:3010    │
                                     │                    │                 │
 Postman / curl ─ :3010 ────────────►│  api (Node.js + node-oracledb)       │
                                     │                    │                 │
                                     │                    ▼                 │
 SQL Developer ── :1521 ────────────►│  oracle-db (Oracle 23ai Free)        │
 DBeaver                             │    service : FREEPDB1                │
                                     └──────────────────────────────────────┘

  Volumes partagés :  ./frontend     →  nginx  (HTML / CSS / JS)
                      ./backend/logs ←  api    (journaux winston)
  Synchronisé :       ./backend/src  →  api    (docker compose watch)
  Ports publiés sur 127.0.0.1 seulement : invisibles depuis le réseau du collège.
```

Trois choses à retenir, et ce sont les trois sources de confusion classiques :

| Question | Réponse |
|---|---|
| Depuis le **navigateur**, quelle URL ? | `http://localhost:8080` — le navigateur ne parle **qu'à nginx**. |
| Depuis le **code Node**, quelle adresse pour Oracle ? | `oracle-db:1521/FREEPDB1` — le **nom du service**, jamais `localhost`. |
| Depuis **Postman** ou **SQL Developer** ? | `localhost:3010` et `localhost:1521` — ce sont des ports *publiés* sur l'hôte. |

Dans un conteneur, `localhost` désigne **le conteneur lui-même**. C'est pour ça que
`localhost:1521` fonctionne depuis votre poste mais échoue depuis le code Node.

---

## 2. Prérequis

| | Minimum |
|---|---|
| Docker Desktop | version récente (pour `docker compose watch`), **démarré** |
| Mémoire allouée à Docker | **4 Go** (Settings → Resources → Memory) |
| Espace disque | ~4 Go |
| Éditeur | VS Code (ou autre) |

**Mac Apple Silicon (M1 à M4)** : l'image `gvenzl/oracle-free` est multi-plateforme
depuis la version 23.5, donc elle tourne **nativement en arm64**. Vérifiez que
*Settings → General → « Use Rosetta for x86/amd64 emulation »* est **décoché** —
sinon vous perdez la moitié des performances sans raison.

**Windows** : utilisez le backend WSL 2 (*Settings → General → « Use the WSL 2 based
engine »*). Placez le projet dans votre dossier utilisateur Windows, pas dans un
partage réseau : les volumes montés y sont beaucoup plus lents.

> **Toutes les commandes de ce guide tiennent sur une seule ligne**, sans caractère
> de continuation, et leurs arguments sont entre **guillemets doubles**. Elles se
> collent telles quelles dans PowerShell, dans l'invite de commandes, dans le Terminal
> macOS et dans un shell WSL.
>
> Trois pièges PowerShell valent la peine d'être connus, parce qu'ils reviennent dès
> qu'on sort de ce guide :
>
> | Piège | Symptôme | Parade |
> |---|---|---|
> | `\` en fin de ligne | la commande est tronquée | continuation = `` ` `` en PowerShell, `^` en `cmd.exe` — ou tout sur une ligne |
> | `@` en début d'argument | `Jeton non reconnu dans le texte source` | entourer l'argument de guillemets doubles : `"@/sql/x.sql"` |
> | `curl` | sortie inattendue, options refusées | c'est un alias d'`Invoke-WebRequest` en PowerShell 5.1 — écrire `curl.exe` |
>
> Les guillemets **doubles** sont le seul style compris par les quatre interpréteurs.
> N'utilisez pas de guillemets simples : `cmd.exe` les transmettrait tels quels dans
> l'argument. Corollaire pour le `.env` : évitez le caractère `$` dans vos mots de
> passe, il est interprété entre guillemets doubles par PowerShell comme par bash.

Vérification :

```bash
docker --version
docker compose version
docker info | grep -i "Total Memory"
```

---

## 3. Installation

```bash
# 1. Récupérer le projet
git clone <url-du-depot> 3gb-docker
cd 3gb-docker

# 2. Créer le fichier de configuration
cp .env.example .env        # Windows : copy .env.example .env

# 3. Télécharger les images, construire l'API et démarrer les trois conteneurs
docker compose up -d --build
```

Les images (Oracle, Node, nginx) sont téléchargées de Docker Hub à ce moment-là :
environ 2 Go la première fois.

Pour travailler, lancez ensuite la synchronisation du code Node dans un terminal
(celui de VS Code, par exemple) **que vous laissez ouvert** :

```bash
docker compose watch
```

> **Pourquoi `docker compose watch` ?** Le dossier `backend/src` n'est **pas**
> monté dans le conteneur : sur Windows, une sauvegarde dans VS Code ne serait
> jamais vue par Node. `docker compose watch` surveille votre poste et **copie**
> chaque fichier modifié dans le conteneur, où `node --watch-path=src` redémarre
> le serveur. Sans lui, l'API tourne avec le code de la dernière construction de
> l'image : vos modifications n'ont aucun effet.
>
> Ctrl-C arrête la synchronisation, **pas** les conteneurs. N'ajoutez pas `-d` :
> `docker compose up -d --watch` est refusé par Docker Compose.

Au **premier** démarrage, Oracle crée la base : comptez **2 à 4 minutes**. Suivez
la progression :

```bash
docker compose logs -f oracle-db
```

Attendez la ligne `DATABASE IS READY TO USE!`. Le conteneur `api` ne démarre pas
avant : c'est le rôle du `healthcheck` et du `depends_on: service_healthy` dans le
fichier `docker-compose.yml`.

État des trois services :

```bash
docker compose ps
```

Les trois doivent être `running`, et `3gb-oracle` doit afficher `(healthy)`.

---

## 4. Créer le compte et le schéma applicatifs

Le script `oracle/init/001_schema_base.sql` s'est joué **tout seul** à la création de
la base. Il a préparé le terrain : tablespace `TBS_3GB`, rôle `R_APP_3GB`, profil
`P_COURS_3GB`. Il ne se rejouera **jamais** tant que le volume `oracle-data` existe.

Le compte applicatif et les tables se créent avec **une seule commande**, puis on
redémarre l'API pour qu'elle ouvre son pool avec le compte qui existe désormais :

```bash
docker compose exec oracle-db bash /sql/00_installer.sh
docker compose restart api
```

L'installeur tourne **dans** le conteneur : la commande est la même sous PowerShell,
macOS et Linux. Il joue les scripts de `oracle/app/` dans cet ordre, et le DDL de
chacun défile à l'écran :

| Script | Compte | Contenu |
|---|---|---|
| `10_utilisateur.sql` | SYSTEM | Le compte `app3gb` (sauté s'il existe déjà) |
| `15_privileges_logger.sql` | SYSTEM | Les privilèges requis par logger |
| `20_schema_applicatif.sql` | app3gb | Table `etudiant` et données de test |
| `25_logger_install.sql` | app3gb | logger (sauté s'il est déjà installé : le rejouer viderait le journal) |
| `30_cours.sql` | app3gb | Table `cours` et ses 5 cours |
| `31_cours_tapi.spc/.bdy` | app3gb | Paquetage `cours_tapi` |
| `110_etudiant.spc/.bdy` | app3gb | Paquetage `etudiant_api` |

Il s'arrête au **premier script en erreur** (`ORA-`, `PLS-`, `SP2-`, erreur de
compilation) et affiche son nom. Corrigez, puis relancez la même commande : tous les
scripts sont idempotents. Attention, rejouer `20` et `30` remet `etudiant` et `cours`
à leurs données de départ.

> Les mots de passe de l'installeur sont ceux du `.env.example`. Si vous les avez
> changés, modifiez aussi `10_utilisateur.sql` et le haut de `00_installer.sh`.

Pour jouer un seul script, par exemple après l'avoir modifié :

```bash
docker compose exec oracle-db sqlplus "app3gb/App3GB_2026@//localhost:1521/FREEPDB1" "@/sql/31_cours_tapi.bdy"
```

Les tests utPLSQL (`40_*`, `41_*`) ne font pas partie de l'installeur : utPLSQL doit
d'abord être installé en SYS (voir plus bas).

### Vérifier logger

Une fois `15_privileges_logger.sql` (en SYSTEM) puis `25_logger_install.sql` (en
app3gb) joués, confirmez que logger fonctionne :

```bash
docker compose exec oracle-db sqlplus -s "app3gb/App3GB_2026@//localhost:1521/FREEPDB1" "@/sql/26_verification_logger.sql"
```

Résultat attendu :

| Élément | Valeur |
|---|---|
| Version de logger | `3.1.1` |
| Niveau de journalisation | `DEBUG` |
| Objets LOGGER invalides | `0` |
| Paquetage LOGGER | `VALID` |
| Jobs de purge actifs | `2` |
| Essai d'écriture | `OK` |

Le script écrit une ligne d'essai dans `LOGGER_LOGS`, puis l'efface : vous pouvez le
relancer autant de fois que vous voulez. Une ligne `ABSENT` ou `ECHEC` veut dire que
l'installation n'a pas abouti : rejouez `15` puis `25`.

### Installer utPLSQL (leçon 13)

Les tests unitaires de `cours_tapi` (`40_*`, `41_*`) exigent le cadriciel utPLSQL
v3.2.3, installé **une seule fois** dans son propre schéma `UT3`. Il n'est pas fourni
dans le dépôt.

1. Téléchargez `utPLSQL.zip` depuis la page de la version :
   <https://github.com/utPLSQL/utPLSQL/releases/tag/v.3.2.3>
   (attention au point dans `v.3.2.3`), puis décompressez-le. Vous obtenez un
   dossier `utPLSQL`, qui contient un sous-dossier `source`.

2. Copiez ce sous-dossier dans le conteneur Oracle. Remplacez le chemin par celui
   où vous avez décompressé l'archive :

   ```bash
   docker compose cp ~/Downloads/utPLSQL/source oracle-db:/tmp/utplsql_source
   docker compose exec -u root oracle-db chown -R oracle:oinstall /tmp/utplsql_source
   ```

   La seconde commande est **obligatoire** : `docker compose cp` garde le propriétaire
   de votre poste, et l'usager `oracle` du conteneur ne pourrait pas écrire dans le
   dossier. L'installateur y crée un fichier temporaire ; sans ce droit, il boucle
   sur `Enter value for action_type:` (sortez avec Ctrl-C).

3. Lancez l'installateur, connecté en **SYS** (il crée un usager et des synonymes
   publics). Comptez une à deux minutes :

   ```bash
   docker compose exec -w /tmp/utplsql_source oracle-db sqlplus "sys/Oracle3GB_2026@//localhost:1521/FREEPDB1 as sysdba" "@install_headless.sql"
   ```

4. Installez puis exécutez les tests, connecté avec le compte applicatif :

   ```bash
   docker compose exec oracle-db sqlplus "app3gb/App3GB_2026@//localhost:1521/FREEPDB1" "@/sql/40_test_cours_tapi.spc"
   docker compose exec oracle-db sqlplus "app3gb/App3GB_2026@//localhost:1521/FREEPDB1" "@/sql/40_test_cours_tapi.bdy"
   docker compose exec oracle-db sqlplus "app3gb/App3GB_2026@//localhost:1521/FREEPDB1" "@/sql/41_exec_tests_cours_tapi.sql"
   ```

   Résultat attendu : `8 tests, 0 failed, 0 errored`.

utPLSQL vit dans le volume `oracle-data` : il survit aux redémarrages, mais doit être
réinstallé après un `docker compose down -v`.

Si vous avez oublié le `chown` et vu la boucle `action_type`, le schéma `UT3` est déjà
installé : seuls les synonymes publics manquent. Faites le `chown` de l'étape 2, puis :

```bash
docker compose exec -w /tmp/utplsql_source oracle-db sqlplus "sys/Oracle3GB_2026@//localhost:1521/FREEPDB1 as sysdba" "@create_synonyms_and_grants_for_public.sql" UT3
```

Pour toute autre erreur d'installation, nettoyez avec `45_desinstaller_utplsql.sql` (en SYS, voir l'en-tête du
fichier), puis recommencez à l'étape 3.

---

## 5. Valider l'environnement

Faites les quatre tests dans l'ordre : chacun ajoute un maillon à la chaîne.

**Test 1 — Oracle répond**

```bash
docker compose exec oracle-db sqlplus -s "app3gb/App3GB_2026@//localhost:1521/FREEPDB1" "@/sql/99_verification.sql"
```

Résultat attendu : `PDB courante = FREEPDB1`, `Usager connecte = APP3GB`,
`Lignes dans ETUDIANT = 3`.

> **Pourquoi un fichier `.sql` plutôt qu'une requête directe ?** On pourrait être
> tenté d'écrire `... sqlplus -s app3gb/...@//... <<< "SELECT ..."`. Deux problèmes :
> le here-string `<<<` n'existe qu'en bash/zsh (donc pas en PowerShell), et
> `docker compose exec` alloue un TTY par défaut, ce qui est incompatible avec une
> entrée standard redirigée — d'où l'erreur `cannot attach stdin to a TTY-enabled
> container`. Si vous tenez à passer du SQL par l'entrée standard, il faut ajouter
> l'option `-T` : `docker compose exec -T oracle-db sqlplus ...`. Un fichier `.sql`
> évite les deux pièges et fonctionne à l'identique sur tous les postes.

**Test 2 — l'API parle à Oracle**

```bash
curl.exe http://localhost:3010/api/sante
```

Résultat attendu : `{"statut":"ok","oracle":{...,"PDB":"FREEPDB1","USAGER":"APP3GB"}}`

**Test 3 — nginx relaie vers l'API**

```bash
curl.exe http://localhost:8080/api/etudiants
```

La même liste que le test 2, mais passée par nginx. Si le test 2 fonctionne et pas
le test 3, le problème est dans `nginx/default.conf`.

**Test 4 — la chaîne complète**

Ouvrez <http://localhost:8080> et cliquez sur les trois boutons de la page.

**Connexion depuis SQL Developer / DBeaver**

| Champ | Valeur |
|---|---|
| Hôte | `localhost` |
| Port | `1521` |
| Type | Nom de service (*Service name*) |
| Service | `FREEPDB1` |
| Usager | `app3gb` |
| Mot de passe | `App3GB_2026` |

---

## 6. Travailler au quotidien

Au début de chaque séance, Docker Desktop démarré :

```bash
docker compose watch
```

Cette commande démarre les trois conteneurs s'ils sont arrêtés, puis synchronise
`backend/src`. Laissez son terminal ouvert pendant que vous travaillez.

| Ce que vous modifiez | Ce qu'il faut faire |
|---|---|
| `frontend/*.html`, `*.js`, `*.css` | Rien — rafraîchir le navigateur |
| `backend/src/*.js`, `*.mjs` | Rien, **si** `docker compose watch` tourne — le fichier est copié et le serveur redémarre |
| `backend/package.json` (nouvelle dépendance) | Rien si `docker compose watch` tourne (l'image est reconstruite) ; sinon `docker compose up -d --build api` |
| `nginx/default.conf` | `docker compose restart web` |
| `oracle/app/*.sql` | Rejouer le script avec `docker compose exec` |
| `.env` | `docker compose up -d` (recrée les conteneurs) |
| Après un `git pull` | `docker compose up -d --build`, puis `docker compose watch` |

Les journaux de l'API s'écrivent dans **`backend/logs/serveur.log`**, sur votre
poste : ouvrez-le dans VS Code, Notepad ou TextEdit. `docker compose logs -f api`
affiche les mêmes lignes, en couleurs.

**Attention à `node_modules`.** Les dépendances sont installées **dans l'image**, pas
sur votre poste, et `./backend/node_modules` n'est jamais monté. C'est ce qui permet
au même dépôt de fonctionner sur un Mac ARM et un PC x86 : un `node_modules` installé
sur l'un ne fonctionnerait pas sur l'autre. Si vous faites un `npm install` local pour
l'autocomplétion de VS Code, tant mieux, mais le conteneur l'ignore.

**Ajouter une dépendance.** Modifiez `backend/package.json` *et*
`backend/package-lock.json` : le plus simple est `npm install <paquet>` dans le
dossier `backend` sur votre poste (Node requis), puis `docker compose up -d --build api`.
L'image installe exactement les versions du `package-lock.json` (`npm ci`) : tous
les postes obtiennent les mêmes.

Commandes utiles :

```bash
docker compose watch                # démarrer + synchroniser backend/src
docker compose logs -f api          # journal de l'API en direct
docker compose logs -f web          # journal nginx (accès + erreurs)
docker compose exec api sh          # shell dans le conteneur Node
docker compose restart api          # redémarrer un seul service
docker compose down                 # arrêter — LES DONNÉES SURVIVENT
docker compose down -v              # arrêter ET tout effacer
```

---

## 7. Repartir à zéro

```bash
docker compose down -v
docker compose up -d --build
```

`-v` détruit le volume `oracle-data`. La base est recréée de zéro, et
`001_schema_base.sql` **se rejoue**. Il faut ensuite refaire l'étape 4.

C'est la manœuvre à faire quand votre base est dans un état incohérent — et c'est
aussi la raison pour laquelle rien d'important ne doit vivre uniquement dans le
conteneur : tout ce qui compte est dans un fichier `.sql` versionné.

---

## 8. Dépannage

**`The "ORACLE_PASSWORD" variable is not set` (ou `ORACLE_PASSWORD not set`)**
Le fichier `.env` n'existe pas : il n'est jamais versionné, donc un clone ou un fork
neuf ne l'a pas (étape 2 de la section 3). Depuis la mise à jour du 3 décembre 2026,
`docker-compose.yml` prend les valeurs de `.env.example` par défaut : faites
**Sync fork**, puis `git pull`. Créez quand même le `.env` pour pouvoir changer un
port. Si Oracle a déjà été démarré sans mot de passe, recréez-le (la base est vide,
rien n'est perdu) :

```bash
cp .env.example .env        # Windows : copy .env.example .env
docker compose down -v
docker compose up -d --build
```

Puis l'étape 4 (installeur).

**`localhost:8080` ne répond pas, mais `127.0.0.1:8080` fonctionne**
Les ports sont publiés sur `127.0.0.1` seulement (IPv4), pour rester invisibles du
réseau du collège. Sur ce poste, `localhost` est résolu d'abord en `::1` (IPv6), et le
navigateur ne se rabat pas sur `127.0.0.1`. Deux causes possibles, sur Mac :

```bash
lsof -nP -iTCP:8080 -sTCP:LISTEN
grep localhost /etc/hosts
```

- `lsof` montre un autre programme que Docker : il occupe `[::1]:8080`. Fermez-le, ou
  mettez `WEB_PORT=8081` dans `.env`, puis `docker compose up -d`.
- `/etc/hosts` n'a plus la ligne `127.0.0.1	localhost` : rajoutez-la
  (`sudo nano /etc/hosts`).

En attendant, utilisez `http://127.0.0.1:8080`, et `http://127.0.0.1:3010` dans
Postman et Newman (`--env-var baseUrl=http://127.0.0.1:3010`).

**`port is already allocated` / `bind: address already in use`**
Un autre programme occupe 1521, 3010 ou 8080 sur votre poste. Changez la valeur dans `.env`
(`WEB_PORT=8081`, par exemple) puis `docker compose up -d`. Pour trouver le coupable :
`lsof -i :8080` (Mac) ou `netstat -ano | findstr :8080` (Windows).

**Oracle redémarre en boucle, ou reste `unhealthy`**
Presque toujours un manque de mémoire. Docker Desktop → Settings → Resources →
Memory ≥ 4 Go, puis `docker compose down && docker compose up -d`.

**`ORA-01017: invalid username/password`**
Le compte applicatif n'a pas encore été créé (étape 4), ou le `.env` ne correspond
pas à ce qui a été passé au script `10_utilisateur.sql`.

**`ORA-12541: TNS:no listener` ou `ORA-12514`**
Oracle n'a pas fini de démarrer, ou la chaîne de connexion est fausse. Depuis le code
Node, ce doit être `oracle-db:1521/FREEPDB1` — pas `localhost`, et pas `FREE` (qui est
le CDB, pas la PDB applicative).

**`ORA-00942: table or view does not exist`**
Le schéma applicatif n'a pas été créé, ou il a été créé sous `SYSTEM` au lieu de
`app3gb`. Vérifiez : `SELECT owner, table_name FROM all_tables WHERE table_name = 'ETUDIANT';`

**`ORA-01110` + `ORA-27037: unable to obtain file status` sur `tbs_3gb01.dbf`**
Le fichier de données du tablespace a été créé **hors du volume monté** (dans
`$ORACLE_HOME/dbs`, à l'intérieur du conteneur) : il survit à un `restart`, mais
disparaît dès que le conteneur est recréé, et la base rouvre sans son tablespace.
Vérifiez où il se trouve :

```sql
SELECT tablespace_name, file_name FROM dba_data_files WHERE tablespace_name = 'TBS_3GB';
```

Le chemin **doit** commencer par `/opt/oracle/oradata/`. S'il pointe vers `.../dbs/`,
la base est à reconstruire : `docker compose down -v && docker compose up -d`, puis
refaire l'étape 4. Depuis la correction du 26 août 2026, `001_schema_base.sql` déduit
le bon répertoire automatiquement et affiche un avertissement dans les journaux si le
fichier atterrit au mauvais endroit.

> **`Cannot find package 'cors'` (ou `'winston'`, `'express'`) et `502 Bad Gateway`**
>
> Votre image Docker date d'avant la mise à jour : `git pull` a apporté le nouveau
> code, mais pas ses nouvelles dépendances. `docker compose watch` recopie `src/`,
> pas `node_modules`. Node s'arrête au premier `import` manquant, puis attend
> (`Waiting for file changes before restarting...`) sans écouter le port 3010,
> d'où le 502 de nginx.
>
> Reconstruisez l'image une fois, puis relancez watch :
>
> ```bash
> docker compose up -d --build api
> ```
>
> `docker compose logs --tail 5 api` doit afficher `API sur le port 3010`.
>
> **Règle à retenir :** après chaque `git pull`, faites `docker compose up -d --build`,
> **puis** `docker compose watch`.

**`502 Bad Gateway` (ou JSON `"title":"API injoignable"`) sur `http://localhost:8080/api/...`**
nginx est debout, l'API ne l'est pas. `docker compose logs --tail 40 api` donne la
cause : une erreur dans le code au démarrage (`SyntaxError`, `Cannot find module`,
suivi de `Waiting for file changes...` : corrigez et sauvegardez), un module manquant
(voir l'encadré ci-dessus), ou le pool Oracle qui n'a pas pu s'ouvrir
(`[db] Tentative 10/10 echouee` : vérifiez `.env` et `docker compose ps`).

**`500` sur `/api/...` et `ORA-01017: invalid credential or not authorized` dans les logs**
Les trois conteneurs tournent, le site s'affiche, mais chaque appel à l'API répond
`500`. Le compte `app3gb` n'existe pas dans la base : c'est presque toujours ça,
rarement un mauvais mot de passe. Cela arrive avec une base neuve (première
installation, ou volume supprimé par `docker compose down -v`) : seul
`oracle/init/001_schema_base.sql` se joue tout seul, le compte et les tables se créent
à la main (étape 4). Pour le confirmer, le Test 1 de l'étape 5 échoue avec la même
erreur.

Lancez l'installeur (étape 4), puis redémarrez l'API :

```bash
docker compose exec oracle-db bash /sql/00_installer.sh
docker compose restart api
```

Le `restart` est **obligatoire** : l'API a ouvert son pool au démarrage, quand le
compte n'existait pas, et ne réessaie pas d'elle-même. Les tests utPLSQL (`40_*`, `41_*`) ne sont pas
nécessaires au fonctionnement de l'API.

**Le navigateur sert une vieille version de mon JS**
Le `Cache-Control: no-store` de `nginx/default.conf` devrait l'empêcher. Sinon,
rechargement forcé : Ctrl-Maj-R (Windows) ou Cmd-Maj-R (Mac).

**Mes modifications dans `backend/src` n'ont aucun effet**
La synchronisation ne tourne pas : relancez `docker compose watch` et laissez son
terminal ouvert (au démarrage, tout `src/` est recopié, rien n'est perdu). Vérifiez
aussi que vous éditez bien `backend/src/` et non `backend/`.

**`--detach cannot be combined with ... --watch`**
`docker compose up -d --watch` n'existe pas. Utilisez `docker compose watch`.

**Je ne peux pas me connecter depuis un autre ordinateur**
C'est voulu : les ports sont publiés sur `127.0.0.1`, donc accessibles depuis votre
poste seulement (votre base n'est pas exposée sur le réseau du collège).

**`ORA-01804: failure to initialize timezone information`**
L'image Oracle n'est pas celle qui a créé votre base. Une base ne fonctionne
qu'avec sa version d'image : voir l'étape 4 de la section 11 (variable `ORACLE_TAG`
dans `.env`).

**Je modifie `nginx/default.conf` mais nginx ne voit rien, même après un `restart`**
Ce fichier est monté seul (pas son dossier). Certains éditeurs remplacent le fichier
en sauvegardant, et le conteneur garde l'ancien. Recréez le conteneur :
`docker compose up -d --force-recreate web`.

**`cannot attach stdin to a TTY-enabled container because stdin is not a terminal`**
Vous avez redirigé l'entrée standard (`<<<`, `<`, ou un tube) vers un
`docker compose exec` qui alloue un TTY. Ajoutez `-T` :
`docker compose exec -T oracle-db sqlplus ...`. Ou mieux, passez par un fichier
`.sql` avec `@/sql/mon_script.sql`, ce qui fonctionne partout sans option.

**Le premier `docker compose up` prend une éternité**
Le téléchargement de l'image Oracle représente environ 2 Go, puis la création de la
base 2 à 4 minutes. C'est normal, et ça n'arrive qu'une fois. Faites-le **avant** le
premier cours, pas pendant.

---

## 9. Structure du projet

```
3gb-docker/
├── docker-compose.yml          Les trois services, le réseau, le volume
├── .env.example                Modèle de configuration (à copier en .env)
├── .gitignore
├── .gitattributes              *.sh en fins de ligne LF (même sous Windows)
├── README.md                   Ce guide
├── nginx/
│   └── default.conf            Statique + reverse proxy /api
├── oracle/
│   ├── init/
│   │   └── 001_schema_base.sql   AUTO, une seule fois : tablespace, rôle, profil
│   └── app/                      MANUEL, par 00_installer.sh ou un à un :
│       ├── 00_installer.sh       installe le cours (0-199) ou une équipe (200-599)
│       ├── 10_utilisateur.sql    compte applicatif
│       ├── 15_privileges_logger.sql  privilèges requis par logger
│       ├── 16_equipe.sql         compte d'une équipe + accès à logger (par l'installeur)
│       ├── 17_grants_api.sql     EXECUTE des paquetages d'une équipe → app3gb (idem)
│       ├── 20_schema_applicatif.sql  tables + données de test
│       ├── 25_logger_install.sql journalisation PL/SQL (logger)
│       ├── 26_verification_logger.sql  vérifie que logger fonctionne
│       ├── 30_cours.sql          table cours
│       ├── 31_cours_tapi.spc/.bdy  paquetage cours_tapi (JSON:API)
│       ├── 40_… à 45_…           tests utPLSQL de cours_tapi (45 : désinstaller utPLSQL)
│       ├── 99_verification.sql   test 1 de validation
│       ├── 110_etudiant.spc/.bdy paquetage etudiant_api
│       └── 200_… à 599_…         scripts des équipes, chacune dans son schéma
├── backend/
│   ├── Dockerfile              node:24 + npm ci + node --watch-path
│   ├── package.json            Dépendances, versions exactes
│   ├── package-lock.json       Versions verrouillées (npm ci)
│   ├── logs/                   serveur.log, visible sur le poste (non versionné)
│   └── src/                    Synchronisé par « docker compose watch »
│       ├── server.js           Express : middlewares, routes, erreurs
│       ├── routes/             Verbe + URL → contrôleur ; <eq>.mjs = routeur d'équipe
│       ├── controllers/        Validation, code HTTP + JSON
│       ├── models/             Appels aux TAPI (aucun HTTP)
│       └── lib/                Outils partagés
│           ├── db.js           Pool node-oracledb (mode Thin)
│           ├── tapi.mjs        Appel générique d'une TAPI (:reto JSON)
│           ├── erreurs.mjs     ErreurApi → document JSON:API { errors }
│           └── logger.mjs      Journalisation winston
├── frontend/
│   ├── index.html              Page de validation
│   ├── app.js                  Appels fetch vers /api
│   ├── cours.html, cours.js…   Interface de gestion des cours
│   └── style.css, cours.css
├── tests/
│   └── cours.json              Exemple de corps JSON pour POST/PUT /api/cours
├── postman/
│   └── cours.postman_collection.json  Tests REST de /api/cours (modèle pour les équipes)
└── docs/
    ├── annexe-docker-run.md    Les mêmes conteneurs, sans Compose
    └── enonce-l14.md           Énoncé de l'exercice de la leçon 14
```

### Le code de l'API : routes, contrôleurs, modèles

Chaque requête traverse les mêmes couches, toujours dans le même ordre. Chaque
couche a **un seul travail**. Exemple avec `PUT /api/cours/5` :

```
 requête HTTP
     │
     ▼
 server.js               app.use("/api/cours", coursRouter)
     │                   cors(), express.json() → req.body, trace dans le journal
     ▼
 routes/cours.mjs        router.put("/:id", ctrl.modifierCours)   → req.params.id = "5"
     │
     ▼
 controllers/cours.mjs   idValide("5"), corpsValide(req.body)
     │                   appelle le modèle, puis choisit le code HTTP
     ▼
 models/cours.mjs        updateCours(5, cours) : prépare le bloc PL/SQL et les liaisons
     │
     ▼
 lib/tapi.mjs            appelerTapi() : connexion, execute, commit, JSON.parse
     │
     ▼
 Oracle                  :reto := cours_tapi.upd_cours(...)   → JSON:API
```

La réponse remonte par le même chemin. La TAPI produit le document JSON, le modèle
le retourne tel quel, puis le contrôleur l'envoie avec `res.status(code).json(doc)`.

| Couche | Son travail | Ce qu'elle ne fait **jamais** |
|---|---|---|
| `server.js` | Monte les middlewares, branche chaque routeur sous son préfixe `/api/...`, répond 404 aux routes inconnues et traite toutes les erreurs dans un middleware unique | Contenir la logique d'une entité |
| `routes/` | Associe un verbe HTTP et une URL à une fonction du contrôleur | Lire le corps, valider, appeler Oracle |
| `controllers/` | Lit `req.params` et `req.body`, valide (id entier, corps objet JSON), appelle le modèle, choisit le code HTTP | Écrire du SQL ou du PL/SQL |
| `models/` | Appelle la TAPI avec les bonnes liaisons (`:id_cours`, `:test`…) et retourne le document JSON:API | Connaître HTTP : ni `req`, ni `res`, ni code de statut |
| `lib/tapi.mjs` | Code commun à tous les modèles : connexion, `execute`, `commit`, fermeture, `JSON.parse`, vérification du format | Connaître une entité précise |

**Le code HTTP vient de la TAPI.** Le contrôleur lit `meta.statusCode` en cas de
succès, ou `errors[0].status` en cas d'erreur. `POST` force `201`. C'est donc dans le
PL/SQL qu'on décide si un cas est un `400`, un `404` ou un `409`.

**Pas de `try/catch` dans les contrôleurs.** Avec Express 5, une erreur lancée
(`throw new ErreurApi(...)`) ou une promesse rejetée va directement au middleware
d'erreur de `server.js`. Ce middleware la transforme en document `{ errors: [...] }`.
Les erreurs Oracle que la TAPI n'a pas traitées deviennent un `404` (ORA-20001,
ORA-01403) ou un `500`.

### Ajouter une entité à partir du gabarit `voitures`

Les fichiers `voitures.mjs` de `routes/`, `controllers/` et `models/` sont un
**gabarit** complet. Ils ne sont **pas** branchés dans `server.js` : `/api/voitures`
répond donc 404 tant que vous ne l'avez pas activé.

L'exemple suit l'équipe Bibli et son entité `livres` (schéma `bibli`, préfixe JS
`bibli_`, voir « Travail d'équipe » ci-dessous).

1. Créez d'abord la table et la TAPI de l'entité dans la base, puis vérifiez-les avec
   SQL Developer ou utPLSQL.
2. Copiez les trois fichiers `voitures.mjs` sous le nom de votre entité, préfixé par
   votre équipe, par exemple `bibli_livres.mjs`, dans `routes/`, `controllers/` et
   `models/`.
3. Dans chaque copie, renommez les fonctions et les messages, et corrigez l'`import`
   du contrôleur dans la route et celui du modèle dans le contrôleur. Dans le modèle,
   ajustez le bloc PL/SQL, **qualifié par le schéma de l'équipe**
   (`bibli.livre_tapi.ins_livre(...)`), et les liaisons aux paramètres réels de votre
   TAPI. Les noms de liaison (`:titre`) sont libres et indépendants des noms des
   paramètres PL/SQL : l'appel est positionnel. Gardez-les en ASCII, même si un
   paramètre de la TAPI est accentué.
4. Branchez le routeur dans **le routeur de votre équipe**, `routes/bibli.mjs`.
   `server.js` le monte déjà sous `/api/bibli` : ne modifiez pas `server.js`.

   ```js
   import livresRouter from "./bibli_livres.mjs";
   router.use("/livres", livresRouter);   // -> /api/bibli/livres
   ```

5. Testez. `docker compose watch` synchronise les fichiers et l'API redémarre seule.

   ```
   curl.exe -i http://localhost:3010/api/bibli/livres
   ```

### Travail d'équipe : un fork, une plage, un schéma

> **Exercice de la leçon 14** : l'énoncé complet (migration du Livrable 3, API REST,
> collection Postman, remise) est dans [`docs/enonce-l14.md`](docs/enonce-l14.md).

Chaque équipe travaille dans **son fork** de ce dépôt. Pour que l'enseignant puisse
installer les quatre équipes dans la même base et la même API, chaque équipe a sa
plage de numéros de scripts, **son propre schéma Oracle** et son préfixe côté JS.
Aucun nom ne peut alors entrer en conflit, même si deux équipes ont une table
`UTILISATEUR` ou `DROIT`.

| Équipe | Scripts SQL | Schéma Oracle | Fichiers JS | Routes |
|---|---|---|---|---|
| SBDD | `200_…` à `299_…` | `sbdd` | `sbdd.mjs`, `sbdd_<entites>.mjs` | `/api/sbdd/…` |
| RJWJ | `300_…` à `399_…` | `rjwj` | `rjwj.mjs`, `rjwj_<entites>.mjs` | `/api/rjwj/…` |
| Bibli | `400_…` à `499_…` | `bibli` | `bibli.mjs`, `bibli_<entites>.mjs` | `/api/bibli/…` |
| Accord | `500_…` à `599_…` | `accord` | `accord.mjs`, `accord_<entites>.mjs` | `/api/accord/…` |

Dans son schéma, l'équipe garde les noms de son modèle : tables, séquences,
déclencheurs, contraintes, TAPI et paquetages de tests ne prennent **aucun préfixe**.
Le mot de passe des quatre comptes d'équipe est `Equipe3GB_2026`. Pour SQL Developer :
utilisateur `sbdd` (ou le vôtre), service `FREEPDB1`, port `1521`.

**Numéroter les scripts.** L'installeur joue les scripts de la plage dans l'ordre des
numéros et, à numéro égal, `.sql`, puis `.spc`, puis `.bdy`. Convention suggérée,
exemple pour Bibli (`k` = numéro du membre) :

```
oracle/app/
├── 410_bibli_schema.sql             DDL de l'équipe : tables, séquences, FK
├── 411_bibli_donnees.sql            rangées de départ, parents d'abord, COMMIT
├── 421_bibli_membre_tapi.spc        TAPI du membre 1
├── 421_bibli_membre_tapi.bdy
├── 422_bibli_emprunt_tapi.spc       TAPI du membre 2 …
├── 431_test_bibli_membre_tapi.spc   tests utPLSQL de la TAPI du membre 1
├── 431_test_bibli_membre_tapi.bdy
└── 439_exec_tests_bibli.sql         lance toutes les suites de l'équipe
```

Le nom du **fichier** porte le préfixe de l'équipe (on voit à qui il appartient dans
`oracle/app`), pas l'objet Oracle qu'il crée.

**Installer.** Rien à configurer : un nouveau script est pris en compte dès qu'il
porte un numéro de la plage.

```bash
docker compose exec oracle-db bash /sql/00_installer.sh bibli
docker compose restart api
```

L'installeur vérifie que le cours est installé (logger), crée le compte `bibli` s'il
n'existe pas (`16_equipe.sql`), joue la plage **connecté avec le compte de
l'équipe**, puis accorde au compte applicatif le droit `EXECUTE` sur tous les
paquetages de l'équipe (`17_grants_api.sql`). Sur une base neuve, lancez d'abord
l'installeur sans argument (le cours).

- Le compte existant est **conservé** d'une installation à l'autre : chaque script
  doit donc pouvoir être **rejoué** sans erreur, comme `30_cours.sql`. Commencez
  `N10_<eq>_schema.sql` par un bloc DROP par table (`DROP TABLE … CASCADE
  CONSTRAINTS`, erreur -942 ignorée) et par séquence (-2289 ignorée).
- L'installation s'arrête au premier script en erreur, **sauf** le script
  d'exécution des tests (`…exec_tests…`) : des tests en échec sont signalés à la
  fin, sans bloquer l'installation, et l'installeur se termine alors avec le code 3.
- Les tests utPLSQL ne passent que si utPLSQL est installé (section 4).
- logger reste installé une seule fois, dans `app3gb`. Les synonymes `logger` et
  `logger_logs` du schéma de l'équipe y mènent, et tous les journaux aboutissent
  dans `app3gb.logger_logs`.

**Quand le compte d'équipe est-il créé ?** La **première fois** que l'équipe lance
l'installeur avec son nom (`00_installer.sh bibli`). Ni `docker compose up` ni
l'installation du cours ne le créent. Dans l'ordre, l'installeur :

1. vérifie que le cours est installé (logger dans `app3gb`) ; sinon, il s'arrête
   **avant** de créer le compte : sur une base neuve, lancez d'abord l'installeur
   sans argument ;
2. joue `16_equipe.sql` en SYSTEM : il crée le compte s'il n'existe pas
   (`[3GB] Compte bibli cree.`, mot de passe `Equipe3GB_2026`), ou le **conserve avec
   ses objets** (`Compte bibli existe deja`). Dans les deux cas, il redonne le rôle,
   les droits sur logger et les synonymes : relancer l'installeur ne casse rien ;
3. joue les scripts de la plage avec le compte de l'équipe ;
4. joue `17_grants_api.sql` : `app3gb` reçoit le droit d'exécuter les paquetages.

Le compte peut donc être créé **avant** d'avoir un seul script : l'installeur
affiche « Aucun script dans la plage », et l'équipe peut déjà se connecter dans SQL
Developer. Chaque poste a **sa propre base** : chaque membre lance l'installeur sur
son poste. L'enseignant crée les quatre comptes d'un coup avec `00_installer.sh tout`.

**Appeler une TAPI d'équipe depuis l'API.** L'API se connecte toujours avec
`app3gb`. Dans le modèle JS, **qualifiez** le paquetage par le schéma de l'équipe :

```js
`BEGIN :reto := bibli.membre_tapi.get_membre(:id_membre); END;`
```

La TAPI s'exécute avec les droits de son propriétaire, l'équipe : `app3gb` n'a
besoin que du droit `EXECUTE` sur le paquetage, que l'installeur accorde.

**Marche à suivre : de la base à l'API.** Exemple : équipe Bibli, entité `membre`.

1. **Peupler la base.** Les scripts sont dans `oracle/app/`, numérotés dans la plage
   (voir l'arborescence plus haut). Une seule commande joue tout, dans le schéma de
   l'équipe : tables, données de départ, TAPI, tests, puis droits pour l'API.

   ```bash
   docker compose exec oracle-db bash /sql/00_installer.sh bibli
   ```

   `ECHEC` : corrigez le script nommé, puis relancez **la même commande**. Ne rejouez
   jamais un script seul : rejouer `N10` vide les tables et invalide les TAPI. Code 3
   à la fin : des tests utPLSQL sont rouges (lisez la sortie de `N39`).
2. **Adapter la TAPI du Livrable 3** (énoncé, étape 3) : retirer le bloc de
   vérification de logger copié de `31_cours_tapi.bdy` ; déclarer
   `gc_scope_prefix VARCHAR2(261) := lower($$plsql_unit_owner || '.' || $$plsql_unit) || '.';` ;
   paginer dans une sous-requête, avec 25 par défaut pour `p_limite` et `p_taille`
   (modèle : `get_cours`). Dans les données de départ, écrire les dates
   `DATE '2026-11-05'`.
3. **Vérifier dans SQL Developer**, avant d'écrire une ligne de JS :

   ```sql
   -- connecté avec bibli / Equipe3GB_2026
   SELECT membre_tapi.get_membre(NULL) FROM dual;
   -- connecté avec app3gb, comme l'API
   SELECT bibli.membre_tapi.get_membre(NULL) FROM dual;
   ```

   Si le deuxième appel fonctionne, l'API pourra appeler la TAPI.
4. **Modèle, contrôleur, routeur** : suivez « Ajouter une entité à partir du gabarit
   `voitures` » ci-dessus, avec `docker compose watch` ouvert. En résumé :
   copier les trois fichiers `voitures.mjs` en `bibli_membres.mjs` ; dans le modèle,
   qualifier la TAPI (`bibli.membre_tapi…`) et aligner chaque `:x` avec une clé `x`
   des liaisons ; dans le contrôleur, ne pas toucher à `codeHttp()` ni à
   `repondre()` ; brancher la route dans `routes/bibli.mjs`, jamais dans `server.js`.
5. **Tester** : `docker compose logs -f api` affiche `API sur le port 3010`, puis
   `curl.exe -i http://localhost:3010/api/bibli/membres` répond 200.

Pas besoin de redémarrer l'API : `watch` synchronise les fichiers et Node redémarre
seul. Après l'ajout d'une **nouvelle** TAPI, relancez seulement l'installeur : c'est
lui qui accorde à `app3gb` le droit de l'exécuter (sinon `500` et `PLS-00201`).

**Créer le fork.** Un membre de l'équipe clique sur **Fork** sur la page GitHub du
dépôt et ajoute les trois autres comme collaborateurs (Settings → Collaborators).
Chacun clone ensuite **le fork**, pas le dépôt du cours :

```bash
git clone https://github.com/<compte>/3gb-docker.git
```

**Le fichier de l'équipe : `EQUIPE.md`.** La répartition (qui est le membre `k`, son
entité, qui teste sa TAPI) va dans un fichier `EQUIPE.md` à la racine du fork. Ne
modifiez **pas** ce `README.md` : il appartient au cours et change souvent ; le
modifier provoquerait des conflits à chaque synchronisation.

**Recevoir les mises à jour du cours.** Sur la page du fork, bouton **Sync fork**,
puis **Update branch**, puis `git pull` dans chaque clone (des modifications non
commitées bloquent le `pull` : `git commit`, ou `git stash` puis `git stash pop`).
Comme l'équipe ne touche qu'à ses propres fichiers et `server.js` branche déjà le
routeur de chaque équipe (`routes/<eq>.mjs`), la synchronisation se fait sans
conflit : l'équipe ne modifie jamais `server.js` ni `README.md`.

> **Si Sync fork propose « Discard N commits », ne cliquez jamais dessus** : il
> efface les commits de l'équipe. Un même fichier a été modifié des deux côtés.
> Choisissez **Open pull request** et résolvez le conflit dans la PR, ou en ligne de
> commande :
>
> ```bash
> git remote add upstream https://github.com/jifbrodeur/3gb-docker.git   # une seule fois
> git fetch upstream
> git switch main
> git merge upstream/main     # résoudre les conflits, puis git add et git commit
> git push
> ```

**Travailler par branches et pull requests.** Le fork est un dépôt GitHub comme un
autre : chaque membre travaille dans une branche, ouvre une pull request (PR), un
coéquipier la relit (idéalement le testeur de cette TAPI), puis on la fusionne.

> **Attention : dans un fork, la PR vise par défaut le dépôt du cours.** Sur GitHub,
> dans « Open a pull request », changez **base repository** pour le fork de votre
> équipe (branche `main`). Avec `gh`, indiquez le fork une fois par clone :
> `gh repo set-default <compte>/<fork>`. Une PR ouverte par erreur sur le dépôt du
> cours sera fermée sans être fusionnée.

```bash
git switch main
git pull                                  # partir du main à jour de l'équipe
git switch -c membre-tapi                 # une branche par tâche
git add oracle/app/421_bibli_membre_tapi.spc oracle/app/421_bibli_membre_tapi.bdy
git commit -m "TAPI membre"
git push -u origin membre-tapi            # origin = le fork de l'équipe
gh pr create --fill                       # ou sur GitHub, base = le fork
```

Après la fusion : `git switch main`, puis `git pull`. Pour intégrer une mise à jour
du cours dans une branche en cours : **Sync fork**, `git switch main`, `git pull`,
puis `git switch membre-tapi` et `git merge main`.

Chaque membre a ses propres fichiers (`N2k`, `N3k`, `<eq>_<entites>.mjs`) : les
conflits restent rares. Trois fichiers sont partagés par l'équipe :

- `routes/<eq>.mjs` : chacun y ajoute deux lignes ; en cas de conflit, gardez les
  deux blocs ;
- `N10_<eq>_schema.sql` et `N11_<eq>_donnees.sql` : confiez-les à un seul membre, ou
  modifiez-les dans une seule PR à la fois ;
- `postman/<eq>.postman_collection.json` : un export JSON se fusionne mal ; une
  seule personne l'exporte à la fois.

L'étiquette `remise-l14` se pose sur `main`, **après** la fusion de toutes les PR :
une branche non fusionnée n'est pas corrigée.

**Tester l'API REST : une collection Postman.** L'équipe versionne sa collection dans
`postman/<eq>.postman_collection.json`, sur le modèle de
`postman/cours.postman_collection.json`.

- Travaillez dans un espace de travail Postman ordinaire, **pas** en *Local View*
  (Native Git) : ce mode enregistre les collections au format v3 YAML, que Newman ne
  lit pas.
- L'adresse de l'API est la **variable de collection** `baseUrl`
  (`http://localhost:3010`). Chaque requête l'utilise : `{{baseUrl}}/api/bibli/membres`.
- Chaque requête vérifie son code et la forme JSON:API dans l'onglet *Scripts →
  Post-response* (`pm.test`).
- Exportez : **More → Export collection → Export JSON**, puis remplacez le fichier
  du fork.

L'enseignant lance la collection avec Newman, sur les deux ports, juste après une
installation de l'équipe (Node requis ; `npx` télécharge Newman) :

```bash
npx newman run postman/bibli.postman_collection.json --env-var baseUrl=http://localhost:3010
npx newman run postman/bibli.postman_collection.json --env-var baseUrl=http://localhost:8080
```

**Remettre le travail : l'étiquette `remise-l14`.** Ce qui est corrigé, c'est le
commit qui porte l'étiquette, pas l'état de `main` au moment de la correction. Une
fois tout poussé sur `main`, **un seul** membre de l'équipe crée l'étiquette et la
pousse :

```bash
git pull
git tag remise-l14
git push origin remise-l14
```

Vérifiez sur GitHub : l'étiquette apparaît dans **Tags**, sur la page du fork. Pour
corriger la remise avant l'échéance, déplacez l'étiquette sur le dernier commit
(`-f` remplace l'ancienne) :

```bash
git tag -f remise-l14
git push -f origin remise-l14
```

Remettez ensuite l'adresse du fork. Les commits poussés après l'étiquette ne sont pas
corrigés.

**Correction (enseignant).** Toutes les équipes utilisent le même nom d'étiquette :
chaque fork est donc ajouté **sans ses étiquettes** (`--no-tags`), et la remise est
copiée sous un nom propre à l'équipe :

```bash
git remote add --no-tags sbdd https://github.com/<compte>/3gb-docker.git
git fetch sbdd refs/tags/remise-l14:refs/tags/sbdd-remise-l14
git checkout -b correction-sbdd sbdd-remise-l14
```

Une fois les quatre remises récupérées, l'enseignant les fusionne dans une branche
et lance `00_installer.sh tout`, qui joue le cours puis les quatre plages.

---

## 10. Annexe pédagogique

Compose est une **traduction déclarative** de commandes `docker` que l'on pourrait
taper à la main. Voir [`docs/annexe-docker-run.md`](docs/annexe-docker-run.md) : le
même environnement, monté conteneur par conteneur, pour comprendre ce que Compose
fait à votre place.

---

## 11. Mise à jour de novembre 2026 — à faire une seule fois

> Message transmis aux étudiants. À suivre si votre dépôt date d'avant le
> 12 novembre 2026. Pour une installation neuve, ignorez cette section.

J'ai mis à jour le dépôt `3gb-docker`. Les principaux changements :

- **Sous Windows, le serveur Node redémarre enfin tout seul** quand vous sauvegardez
  un fichier dans `backend/src`.
- **Les journaux de l'API sont visibles sur votre poste**, dans
  `backend/logs/serveur.log`.
- **Oracle, l'API et nginx ne sont plus accessibles depuis le réseau du collège**,
  seulement depuis votre propre poste.
- **Tout le monde a les mêmes versions** de Node, Express, oracledb et nginx.

**Vos données Oracle sont conservées.** N'utilisez surtout pas `docker compose down -v`.

**Étape 1 : noter votre version d'Oracle** (dans le dossier `3gb-docker`, *avant*
le `git pull`)

```bash
docker compose exec oracle-db sqlplus -v
```

Notez la version affichée sur la ligne `Version 23.26.…`.

**Étape 2 : mettre de côté vos modifications**

Si vous avez modifié des fichiers du dépôt (par exemple `server.js` ou
`models/cours.mjs`), mettez-les de côté pour éviter un conflit :

```bash
git stash
```

**Étape 3 : récupérer la mise à jour**

```bash
git pull
```

**Étape 4 : adapter `.env` à votre version d'Oracle**

| Version notée à l'étape 1 | Quoi faire |
|---|---|
| `23.26.3` | Rien. |
| `23.26.2` | Ouvrez `.env` et ajoutez, sur une nouvelle ligne : `ORACLE_TAG=23.26.2-slim` |
| Une autre version | **Arrêtez-vous ici** et écrivez-moi en indiquant la version. |

Pourquoi ? Une base Oracle ne fonctionne qu'avec la version d'image qui l'a créée.
Avec la mauvaise version, la base démarre, mais tout ce qui touche aux fuseaux
horaires échoue (`ORA-01804`).

**Étape 5 : reconstruire et démarrer**

```bash
docker compose up -d --build
```

Le premier démarrage télécharge de nouvelles images. Comptez quelques minutes.

**Étape 6 : remettre vos modifications** (seulement si vous avez fait `git stash`)

```bash
git stash pop
```

En cas de conflit, ne paniquez pas : apportez votre poste au prochain cours.

**Étape 7 : vérifier que tout fonctionne**

Ouvrez <http://localhost:8080/api/sante>. Vous devez voir `"statut":"ok"`.

**⚠️ Ce qui change dans vos habitudes**

À partir de maintenant, travaillez avec **`docker compose watch`** ouvert dans un
terminal (celui de VS Code, par exemple) :

```bash
docker compose watch
```

Sans lui, vos modifications dans `backend/src` **n'ont aucun effet** : l'API continue
d'exécuter l'ancien code. Si vous avez l'impression que vos changements sont ignorés,
c'est presque toujours la raison. Relancez la commande ci-dessus. Ctrl-C l'arrête sans
arrêter les conteneurs.

Les autres outils ne changent pas : le navigateur sur `localhost:8080`, Postman sur
`localhost:3010` et SQL Developer sur `localhost:1521` fonctionnent comme avant.

**`ORA-01804` après la mise à jour ?** Vous avez sauté l'étape 4. Ajoutez la ligne
`ORACLE_TAG=…` qui correspond à votre version dans `.env`, puis relancez
`docker compose up -d`.

---

## Références

- Image Oracle : [gvenzl/oci-oracle-free](https://github.com/gvenzl/oci-oracle-free)
- Pilote Node : [node-oracledb — mode Thin](https://node-oracledb.readthedocs.io/en/latest/user_guide/appendix_a.html)
