---
title: "PRODUCTION : techno-tagger"
description: "Documentation opérationnelle de techno-tagger : release, distribution Windows signée, secrets, observabilité, incidents et sauvegarde des actifs critiques."
date: "2026-12-25"
keywords: ["production", "release", "tauri", "updater", "pyinstaller", "sentry", "github-releases"]
scope: ["docs", "ops"]
technologies: ["Tauri", "Angular", "Python", "PyInstaller", "GitHub Actions", "Sentry", "Docker", "Dokploy"]
---

# 🚀 Release Strategy

## Versioning

**Schéma** : SemVer. Version courante et historique : `CHANGELOG.md`, tenu par **release-please** depuis les commits Conventional.

**Aucun contrat réseau à protéger** : l'interface et le sidecar voyagent dans le même installeur ([ADR-018](adrs/018-versionnement-plan-de-run.md)), leur désaccord après une mise à jour ratée étant traité au démarrage (§ Remplacement du sidecar à la mise à jour). Le `MAJOR` porte **l'incompatibilité d'un artefact qui vit chez l'utilisateur** :

| Bump | Ce qui le déclenche |
|---|---|
| `MAJOR` | Schéma du **rapport JSON** cassé au-delà de ce que sa migration absorbe, ou schéma du **plan de run** incompatible (l'utilisateur perd ses arbitrages en cours, cf. [ADR-018](adrs/018-versionnement-plan-de-run.md)) |
| `MINOR` | Nouvelle feature visible : source supplémentaire, format de playlist, écran, réglage |
| `PATCH` | Correctif : parsing, scoring, écriture de tags, interface |

> **Régime `1.x` actif depuis le 2026-10-23** : un `feat!` bumpe le `MAJOR`. Un plan de run ou un rapport incompatible coûte ses arbitrages à un utilisateur réel : une migration d'abord, le `MAJOR` en dernier recours.

## Workflow Release

### Flow
```
<type>/<slug> → develop → main → tag vX.Y.Z → build + GitHub Release → updater   (flux normal)
hotfix/<slug> → main → tag vX.Y.Z → build + GitHub Release → updater             (flux hotfix)
```

`main` est la branche de production, `develop` celle où s'accumulent les features. Branches de travail et types : convention Git commune (CLAUDE.md user § Git & intégration).

### Flux Release

| Étape | Branch | Environnement | Déclencheur |
|-------|--------|---------------|-------------|
| Développement | `<type>/<slug>` | Local (`tauri dev`, binaire de `just build-sidecar`) | Manuel |
| Validation qualité | `<type>/<slug>` → PR | CI (GitHub Actions) | PR vers `develop` (§ Pipelines) |
| Intégration | `develop` | Local | Squash-merge `<type>/<slug>` → `develop` (`gh pr merge <n> --squash --body "" --delete-branch`) |
| Intégration prod | `main` | Aucune publication | Squash-merge `develop` → `main` (lot de features prêt) |
| PR release (CHANGELOG + bump) | `release-please--branches--main--*` | - | Auto à chaque push sur `main` (release-please) |
| Tag + **build + publication** | - | Distribution (GitHub Releases) | Merge de la PR release-please → tag `vX.Y.Z` → build chaîné (§ Pipelines) |
| Resync intégration | `develop` | - | Merge de `main` dans `develop` côté serveur (API de GitHub), après le tag ou une promotion sans release |

> **Politique de tagging** : release-please crée le tag au merge de la PR de release, jamais à la main : **le tag est ce qui construit et publie**. Ce qui est mergé sur `main` n'est que candidat et les merges `<type>/<slug> → develop` comme `develop → main` ne produisent aucun artefact. Le tag **précède** la validation : il atteste qu'une version est *publiée*, pas qu'elle est *bonne*. Smoke test rouge → `hotfix/<slug>` puis nouveau tag `PATCH`, jamais de suppression du tag fautif (§ Rollback).

### Flux Hotfix

| Étape | Branch | Environnement | Déclencheur |
|-------|--------|---------------|-------------|
| Correctif | `hotfix/<slug>` depuis `main` | Local | Manuel |
| Intégration prod | `main` | - | Squash-merge `hotfix/<slug>` → `main` (PR titrée `fix:`, `--delete-branch`) |
| Tag + **build + publication** | - | Distribution | Merge de la PR release-please (bump PATCH) → tag → build chaîné |
| Resync intégration | `develop` | - | Merge de `main` dans `develop` côté serveur (API de GitHub), après le tag |

> ⚠️ **Un hotfix n'atteint l'utilisateur qu'au prochain lancement de son application.** L'updater vérifie au démarrage, ou quand l'utilisateur lance la recherche depuis Réglages > Administration : quelqu'un qui laisse l'app ouverte sans y penser, ou qui ne la rouvre pas de la semaine, reste sur la version cassée. Il n'existe aucun canal pour forcer une mise à jour.

## Convention Commits

**Scopes** : la zone ou le module concerné, `sidecar`, `ui`, `tauri`, ou plus fin (`matching`, `playlists`, `files`, `plan`, `cache`, `settings`)

| Type | Effet sur la release |
|------|----------------------|
| `feat` | MINOR |
| `fix` | PATCH |
| `feat!` | MAJOR (§ Versioning) |
| `docs`, `refactor`, `test`, `chore`, `ci` | aucune release |

> ⚠️ **PR `develop → main`** : sa description est le seul bloc `BEGIN_COMMIT_OVERRIDE` / `END_COMMIT_OVERRIDE`, une ligne par PR mergée dans `develop` (son titre suivi de `(#<numéro>)`), base du CHANGELOG et de la version. Une montée de dépendance à livrer s'y titre `fix(deps):`. Sans ligne `feat:`, `fix:` ni breaking : pas de PR de release, pas de tag, **pas de build, donc aucune mise à jour distribuée**. Dépôt en squash seul (titre de la PR, corps vide) ; un hotfix se titre `fix:`.

**Forcer une version** : `Release-As: X.Y.Z` en dernière ligne du bloc, après une ligne vide (PR mergée directement dans `main` : `gh pr merge <n> --squash --body "Release-As: X.Y.Z"`).

## Propagation de la version

Le numéro a une seule vérité, `package.json` :

| Fichier | Qui le bump | Comment |
|---|---|---|
| `package.json` | release-please | `release-type: node`, source de vérité |
| `.release-please-manifest.json` | release-please | dernière version publiée, tenue par l'outil |
| `src-tauri/tauri.conf.json` | personne | `"version": "../package.json"` : Tauri accepte un chemin vers un `package.json` au lieu d'un littéral |
| `src-tauri/Cargo.toml` | release-please | `extra-files` (updater TOML générique sur `package.version`) |
| `sidecar/pyproject.toml` | release-please | `extra-files` (updater TOML générique sur `project.version`) |

> 🔴 **Les deux lockfiles portent aussi la version du package local**, dans un tableau `[[package]]` : `extra-files` les bumpe par un filtre sur son nom (`tagger` pour `sidecar/uv.lock`, `techno-tagger` pour `src-tauri/Cargo.lock`). Un filtre qui ne matche plus rien n'échoue pas : `test_the_lockfile_bumps_filter_on_the_local_package_name` garde le nom recopié et la CI de la PR de release échoue si un lockfile n'y figure pas. Sans ces gardes, `uv.lock` casserait le build de release (`uv sync --locked`) et `Cargo.lock` serait réécrit en silence au build.

> La version compte au-delà du CHANGELOG : c'est elle que le sidecar passe en `release=` à Sentry (`techno-tagger@X.Y.Z`) et elle que l'updater compare pour décider d'une mise à jour. Un bump manuel oublié quelque part rend le tri Sentry faux ou une mise à jour invisible.

## Checklist Release

**Automatisé par GitHub Actions** (statut à vérifier avant de merger) :
- [ ] CI verte sur la PR `develop → main`, qui teste l'état combiné de `develop` (§ Pipelines)
- [ ] Plancher de coverage 80 % tenu sur `sidecar/` et `src/` (cf. [ARCHITECTURE.md § Coverage](ARCHITECTURE.md#coverage))
- [ ] Lock files à jour et commités (`pnpm-lock.yaml`, `uv.lock`, `Cargo.lock`)

**Manuel :**
- [ ] `just audit` lu : chaque vulnérabilité remontée est corrigée, ou constatée sans correctif disponible (cf. § Dépendances)
- [ ] **Sauvegarde de la clé privée updater revérifiée** : l'entrée de la clé et celle de son mot de passe sont présentes dans le gestionnaire de mots de passe et correspondent à la clé en service. Sa perte est le seul incident sans procédure de retour (cf. § Backup & Recovery)
- [ ] **`DEMO_IMAGE` vaut `latest` dans Dokploy** (onglet Environment du compose de la démo) : laissée épinglée après un retour arrière, elle redéploierait l'ancienne version à ce tag, sans alerte (cf. § Rollback)
- [ ] Merge validé (`develop → main` pour un lot de features, ou `hotfix/<slug> → main` pour un correctif urgent)
- [ ] PR release-please relue : CHANGELOG lisible et bump cohérent avec la grille de la § Versioning
- [ ] PR de release : `sidecar/uv.lock` et `src-tauri/Cargo.lock` y portent la nouvelle version (cf. § Propagation de la version) et sa CI part sans approbation. Des runs « en attente d'approbation » signalent un retour au `GITHUB_TOKEN` : vérifier le token de la GitHub App dans `release-please.yml`
- [ ] Merge de la PR → tag `vX.Y.Z` auto-créé, build de release **vert** (§ Pipelines)
- [ ] **Démo publiée et redéployée** : la version affichée dans les Réglages de la démo égale le tag ; le parcours joué par `/verify` ne produit aucune violation CSP ni requête hors origine. Un échec ne touche pas l'installeur, déjà publié : relancer par « Re-run job »
- [ ] **Source maps rattachées à la bonne release Sentry** : un upload en échec ne bloque pas le build (`::warning::` dans son log), le lire. Symptôme d'une régression : une release Sentry sans artefact et toute stack Angular minifiée, à corriger par `sentry-cli releases new` en tête du script `sourcemaps`
- [ ] **Garde des artefacts de l'updater verte** : elle échoue si `latest.json` ou le `.sig` manquent, si le manifeste annonce une autre version que le tag ou si son entrée `windows-x86_64` est incomplète. `tauri-action` seul reste vert sans artefact d'updater
- [ ] **Smoke test d'installation** sur une machine ou une VM propre : l'installeur passe, l'application démarre, le sidecar répond et `F5`, `Ctrl+R`, `Ctrl+O`, `Ctrl+U` comme le clic droit restent sans effet (un rechargement relancerait un second sidecar)
- [ ] **Smoke test de mise à jour** : depuis une installation en version N-1, l'updater propose, télécharge, installe et relance **et le sidecar a bien changé de version** (cf. § Remplacement du sidecar à la mise à jour)
- [ ] Un run réel de bout en bout : playlist → arbitrage → écriture → rapport
- [ ] Resync `develop` (fait redescendre le bump de version et le CHANGELOG)

> **Garder l'installeur N-1 sous la main.** Le smoke test de mise à jour est le seul qui exerce la chaîne signature + `latest.json` + updater et il exige une installation en version antérieure. Sans installeur précédent conservé, ce test devient impossible à rejouer.

---

# 📱 Distribution Desktop

## Canaux

Aucun store. Windows seul ([ADR-015](adrs/015-cibles-distribution-windows.md)), distribué depuis un **dépôt public** ([ADR-021](adrs/021-visibilite-du-depot.md)).

| Cible | Canal | Test | Production |
|---|---|---|---|
| Windows x86_64 | GitHub Releases (dépôt public) | Aucun canal séparé : machine ou VM propre en local | Release publiée + `latest.json` |
| macOS / Linux | - | - | Non distribué ([ADR-015](adrs/015-cibles-distribution-windows.md)) |

**Endpoint updater** (`plugins.updater.endpoints`) : `https://github.com/thibaud57/techno-tagger/releases/latest/download/latest.json`. Aucun token n'est nécessaire côté client, c'est exactement la raison du dépôt public : des utilisateurs sans compte GitHub téléchargent et se mettent à jour sans rien manipuler.

> ⚠️ **L'updater ignore les releases en brouillon.** Une Release laissée en draft n'apparaît pas derrière `/releases/latest/` et l'application ne trouve alors aucune mise à jour, **sans erreur visible**.
>
> **La Release est créée en draft et publiée à la toute fin du build**, une fois `latest.json` réécrit et la garde verte : aucune fenêtre où `latest.json` rend 404, aucune Release incomplète publique. `force-tag-creation` pose le tag dès la création du draft, sans quoi release-please ne retrouverait pas la release précédente ([release-please#1650](https://github.com/googleapis/release-please/issues/1650)). Éprouvé à la `1.0.0` (2026-10-23).
>
> **Build en échec** : le draft reste avec son tag et release-please compte cette version comme sortie. Relancer par « Re-run failed jobs » du même run, le seul qui garde `release_created`. Si la cause est dans le code : hotfix et nouveau tag `PATCH`, puis supprimer le draft resté (`gh release delete <tag>`), jamais publié.

> **Canal beta** : pré-release sur un manifeste updater distinct, listé en Post-MVP. Rien à mettre en place tant que la distribution ne s'élargit pas.

## Code Signing

| Élément | Signé | Mécanisme | Conséquence |
|---|---|---|---|
| Bundle de mise à jour (`.sig`) | ✅ Oui, obligatoire | minisign, `TAURI_SIGNING_PRIVATE_KEY` (+ password) injectés au build de la CI. Le build local passe `--no-sign` | Sans signature valide, l'updater **refuse** la mise à jour |
| Installeur Windows | ❌ Non | - | SmartScreen avertit au premier lancement, contournable en deux clics dans la fenêtre. Smart App Control (Windows 11 neuf) peut en revanche le bloquer, mise à jour comprise ([plugins-workspace#3555](https://github.com/tauri-apps/plugins-workspace/issues/3555)) |
| Sidecar `tagger-*.exe` | ❌ Non | - | Faux positifs Defender possibles, que le mode PyInstaller retenu peut atténuer (cf. § Performance) |

**Installeur non signé** : signer ne lèverait pas l'avertissement SmartScreen et le budget écarte les certificats ([ADR-015](adrs/015-cibles-distribution-windows.md)). À rouvrir si les faux positifs antivirus deviennent bloquants chez les utilisateurs.

> 🔴 **La clé privée de signature est l'actif le plus critique du projet.** Sa perte n'est pas récupérable : « if you lose this key you will NOT be able to publish new updates to the users that have the app already installed » ([Tauri : Updater](https://v2.tauri.app/plugin/updater/)). Sauvegarde obligatoire hors GitHub (§ Backup & Recovery), transition sur fuite (§ Rotation).

## Remplacement du sidecar à la mise à jour

Le sidecar porte tout le métier, mais il voyage comme **binaire externe**, pas comme code de l'application. Deux comportements de la chaîne Tauri + NSIS s'y appliquent ([tauri#15134](https://github.com/tauri-apps/tauri/issues/15134), Tauri v2 sur Windows 11) :

| Comportement | Effet ici |
|---|---|
| Tauri copie le sidecar dans `target/release/` **sans invalider la copie** | Un build qui réutilise ce répertoire peut embarquer un **sidecar périmé** sous une interface à jour. Ne pas mettre `target/release/` en cache CI, ou le purger avant le build. `Swatinem/rust-cache` ne sauve de `target/release/` que `build/`, `deps/` et `.fingerprint/` : la copie du sidecar et `_internal/` n'entrent jamais dans le cache |
| En mode mise à jour, NSIS saute entièrement la section de désinstallation | Un `tagger.exe` encore vivant verrouille son propre fichier pendant que l'installeur tente de l'écraser. Le hook `NSIS_HOOK_PREINSTALL` (`src-tauri/installer-hooks.nsh`) le tue avant les copies de fichiers. Les fichiers retirés d'`_internal` entre deux versions restent en revanche orphelins, la désinstallation ne tournant pas |

> ⚠️ **`externalBin` résout relativement à `src-tauri/`, pas à `src-tauri/binaries/`.** Le binaire étant rangé dans `binaries/`, la valeur correcte est `"externalBin": ["binaries/tagger"]`, Tauri ajoutant lui-même le suffixe target-triple. Écrire `["tagger"]` le ferait chercher `src-tauri/tagger-x86_64-pc-windows-msvc.exe`. Le point n'est pas documenté côté Tauri.

> 🔴 **Filet contre le sidecar périmé** (ce piège ou une quarantaine antivirus) : l'interface interroge la version du sidecar au démarrage et refuse de lancer un run si elle diffère de la sienne ([ADR-018](adrs/018-versionnement-plan-de-run.md)).

## Build Numbers

**Schéma** : le SemVer seul (§ Versioning, § Propagation de la version), sans `versionCode` auto-incrémenté : aucun store n'impose de monotonie ici et l'updater compare le SemVer.

## Checklist Distribution

À dérouler à chaque release qui part chez un tiers (complète la Checklist Release ci-dessus) :

- [ ] Installeur téléchargé **depuis la Release publiée**, pas depuis l'artefact de CI
- [ ] Installation sur une machine ou VM propre, sans toolchain de développement
- [ ] Avertissement SmartScreen documenté dans le message envoyé aux utilisateurs (README § Installation)
- [ ] Aucun faux positif Defender bloquant sur le sidecar (sinon : marche à suivre d'exclusion + signalement du faux positif à Microsoft)
- [ ] Premier lancement sans clé API : l'écran des Réglages dit clairement quoi saisir (clé retirée du trousseau le temps du test)
- [ ] Sidecar absent ou mis en quarantaine : l'écran bloquant nomme le fichier attendu et son emplacement, pas une interface vide (`tagger.exe` renommé le temps du test)

---

# 🌍 Environnements

## Liste Environnements

Deux états de l'application, pas des branches ni des serveurs, plus la démo web publique. **Aucun hébergement pour l'application** : tout tourne sur la machine de l'utilisateur, la seule dépendance distante étant techno-scraper, hors périmètre de ce projet. Seule la **démo web** est hébergée : un container nginx statique sur le VPS déjà utilisé pour techno-scraper, déployé par Dokploy ([ADR-023](adrs/023-demo-web-par-rejeu.md)).

| Env | Accès | Branch | Sidecar | Auto-publication |
|-----|-------|--------|---------|------------------|
| Développement | `tauri dev` en local | `develop`, `<type>/<slug>` | Binaire de `just build-sidecar`, exigé dès la compilation | Non |
| Distribution | Installeur GitHub Releases | `main` (tags uniquement) | Binaire PyInstaller empaqueté, signature de l'updater en CI | Oui, au tag (cf. § Pipelines) |
| Démo web | `https://demo-techno-tagger.thibaud-geisler.com` | `main` (tags uniquement) | Aucun : image statique, le métier est rejoué depuis un scénario enregistré | Oui, au tag (§ Pipelines) |

Pas de staging : sans serveur ni base, il n'y a rien à déployer entre les deux. Son rôle est tenu par la **VM propre** du smoke test d'installation. La démo n'en a pas non plus : son image est sondée à chaque PR (§ Pipelines) et son retour arrière est un changement de variable (§ Rollback).

> ⚠️ **Deux pièges n'existent qu'en Distribution**, invisibles en `tauri dev` : le sidecar non remplacé à la mise à jour et le backend keyring introuvable. Seul un run complet rejoué **sur le bundle** les prouve.

## Variables d'Environnement

Les valeurs de build viennent de GitHub Actions, en local d'un `.env` jamais commité (clés listées dans `.env.example`). Sur la machine de l'utilisateur, **aucune variable de configuration**, hormis le self-test réservé au diagnostic.

### Variables Communes

```bash
# Variables Actions (non secrètes, Settings → Secrets and variables → Actions, onglet Variables)
RELEASE_APP_CLIENT_ID=<Client ID de la GitHub App de release>
# DSN vide = SDK inerte, seul moyen de désactiver la remontée en développement, des deux côtés
SENTRY_DSN_SIDECAR=<DSN du projet Sentry Python `techno-tagger-sidecar`, région EU ; gravé dans le binaire par `build.py`. Le sidecar lancé depuis les sources n'en lit aucun>
SENTRY_DSN_UI=<DSN du projet Sentry JavaScript `techno-tagger-ui`, région EU ; compilé dans le bundle Angular, lu aussi depuis `.env` en développement>

# Dokploy, onglet Environment du compose de la démo
DEMO_IMAGE=<image publiée à la release, ghcr.io/<owner>/techno-tagger-demo:latest ; X.Y.Z pour un retour arrière>

# Runtime, machine utilisateur, diagnostic uniquement (§ Observabilité > Vérifier la remontée depuis l'application installée)
TECHNO_TAGGER_SENTRY_SELFTEST=<seule variable de configuration lue à l'exécution ; 1 envoie un événement de test par côté (sidecar et webview), toute autre valeur rien>
```

### Variables Secrets

```bash
# Secrets GitHub Actions (même écran, onglet Secrets)
TAURI_SIGNING_PRIVATE_KEY=<clé privée minisign de l'updater, contenu ou chemin>
TAURI_SIGNING_PRIVATE_KEY_PASSWORD=<mot de passe de la clé ci-dessus>
PRIMENG_LICENSE_KEY=<clé Community License, providePrimeNG({ license }) ; aussi dans `.env` en local>
SENTRY_AUTH_TOKEN=<Organization Auth Token, scope org:ci non modifiable, upload des source maps de la webview et création de la release Sentry au tag>
GITHUB_TOKEN=<fourni par Actions, publication de la Release et de l'image de la démo sur GHCR>
RELEASE_APP_PRIVATE_KEY=<clé de la GitHub App de release, contenu intégral du fichier téléchargé ; frappe le token de release-please>
DOKPLOY_URL=<origine du tableau de bord Dokploy, sans slash final ; redéploiement de la démo>
DOKPLOY_TOKEN=<clé d'API Dokploy, actif à pouvoir de déploiement ; redéploiement de la démo>
DOKPLOY_COMPOSE_ID=<identifiant du compose de la démo dans Dokploy ; redéploiement de la démo>
```

La configuration de l'utilisateur vit à deux endroits, tous deux locaux :

| Réglage | Emplacement | Pourquoi |
|---|---|---|
| Clé API techno-scraper | Trousseau de l'OS via keyring (Credential Manager Windows) | Chiffré par l'OS ; saisie une fois dans les Réglages, jamais relue par la webview ([ADR-012](adrs/012-securite-cle-api-keyring.md)) |
| Mode copie / déplacement, signal sonore, langue, dernière destination, seuils de matching | Store Tauri (fichier local) | Réglages non sensibles. L'URL de l'API n'en est pas un : constante du sidecar |

Deux consignes de code bornent ces valeurs :

- **Aucun secret exploitable dans le binaire distribué** : ni clé API ([ADR-012](adrs/012-securite-cle-api-keyring.md)), ni token d'accès, un `strings` sur un exécutable PyInstaller suffisant à les extraire. Les DSN Sentry font exception : compilés par nécessité, ils n'autorisent que l'**envoi** d'événements. Leur fuite permet au pire de polluer le quota, d'où leur rotation.
- **La clé API transite une seule fois** de l'interface vers le sidecar (commande `set_api_key`), puis vit exclusivement côté Python. Elle n'est jamais relue vers la webview, même masquée : les Réglages affichent un état.

---

# 🔄 CI/CD

**GitHub Actions de bout en bout** : contrôle qualité, release-please, build des binaires, signature et publication. Pas de serveur pour l'application, donc pas de déploiement au sens habituel : l'équivalent est la **publication d'une Release** et le vrai « déploiement » se fait chez l'utilisateur, au démarrage suivant de son application. Seule exception, la démo web, redéployée par Dokploy au même tag.

## Pipelines

| Trigger | Étapes | Environnement Cible |
|---------|--------|---------------------|
| PR vers `main` ou `develop` (la PR `develop → main` teste l'état combiné de `develop`). Diff purement documentaire (markdown, `docs/`) : les vérifications lourdes sont sautées et le check `ci`, exigé par le ruleset, passe quand même | Lint, format, typage, tests et plancher de coverage (`sidecar/`, `src/`), lint des workflows, build Angular du desktop et de la démo, sidecar figé démarré (version égale à celle de `package.json`), Clippy et format (`src-tauri/`), image de la démo construite **sans la pousser** puis sondée sous les contraintes du compose (lecture seule, sans capability, `no-new-privileges`, limites de pids, de mémoire et de CPU) : `/healthz` à `200` ; sur `/`, `/settings`, `/demo/scenario.json` et une URL inexistante à extension, la CSP et `X-Robots-Tag` lus depuis `demo/headers.conf` ; `Cache-Control: no-cache` sur le scénario ; `<app-root` dans `/settings` ; process non root, audit non bloquant (§ Dépendances) | Gate qualité |
| PR de release (`release-please--*`) | Vérifications lourdes sautées (versions seulement) ; chaque fichier d'`extra-files` de `release-please-config.json` doit figurer dans la PR | Gate de la PR de release |
| Push `main` | Vérifications lourdes sautées (arbre déjà testé par sa PR), dépendances installées pour garnir les caches que les PR lisent | Caches |
| Push `main`, `workflow_dispatch` | release-please ouvre ou met à jour la PR de release (CHANGELOG + bump, cf. § Propagation de la version). **Aucun build.** | - |
| Merge de la PR de release | Tag `vX.Y.Z` puis, **dans le même workflow**, build Windows (sidecar figé et démarré, puis `tauri build` signé) → installeur et `latest.json` sur la Release, URL ramenées sous le tag → garde des artefacts → publication de la Release (créée en draft) | GitHub Releases |
| Merge de la PR de release, en parallèle du build | Release `techno-tagger@X.Y.Z` créée dans les deux projets Sentry, commits rattachés | Sentry |
| Merge de la PR de release, **après le build** | Image de la démo construite au tag et poussée sur GHCR (`latest` et `X.Y.Z`), puis **une seule requête** de redéploiement à l'API de Dokploy | GHCR, puis Dokploy |

> ℹ️ **Token de la GitHub App de release** pour release-please seul (secrets en § Gestion des Secrets) ; la publication et la démo gardent le `GITHUB_TOKEN`.
>
> 🔴 **Le build est chaîné en `needs:` dans le workflow release-please**, jamais sur `on: push: tags`.

> **Sentry en parallèle du build, volontairement** : coupler la distribution à l'observabilité ferait perdre l'installeur sur un incident Sentry. L'upload des source maps crée la release si elle manque.

> **Démo** : elle ne part qu'après l'installeur publié, un build en échec la saute. Pas de nouvelle tentative automatique sur la requête de redéploiement : une requête acceptée dont la réponse arrive trop tard, rejouée, en lancerait un second. Un échec se relance à la main (« Re-run job »), GitHub l'envoie par email, sans toucher à l'installeur. Un lot uniquement `chore:` ne crée pas de release, donc ne redéploie pas la démo. L'image de release se construit sans cache : un secret BuildKit n'entre pas dans la clé du cache de couche, donc réutiliser celui de la CI publierait la démo avec une clé PrimeNG vide.

> Pas de hooks pre-commit : la CI joue les mêmes vérifications sur chaque PR, un `.pre-commit-config.yaml` ferait doublon.

## Rollback

**Déclencheur** : release publiée qui ne s'installe pas, application qui ne démarre pas, régression fonctionnelle grave (écriture de tags fausse, corruption de fichiers).

Il n'y a **rien à faire redescendre côté application** : aucun serveur ne la sert. Le retour arrière est un roll-*forward*. La démo web fait exception (cf. la procédure dédiée plus bas).

**Build rouge** : la Release est restée en draft, jamais servie : § Canaux, « Build en échec ».

**Procédure**, pour une Release publiée :
1. **Dépublier la Release fautive** (la repasser en draft) pour que `latest.json` cesse d'être servi. Les installations non encore mises à jour arrêtent immédiatement de la voir ; celles qui l'ont déjà prise ne reviennent pas en arrière pour autant. Le tag Git, lui, reste : il ne disparaît pas quand la Release repasse en brouillon.
2. `hotfix/<slug>` depuis `main` (revert d'un changement livré compris : jamais de commit direct sur `main`) → PR titrée `fix:` → merge → PR release-please → **nouveau tag `PATCH`**. Jamais de suppression du tag fautif, qui fausserait le CHANGELOG sans rien corriger chez personne.
3. Vérifier la nouvelle Release : installeur + `latest.json` présents, smoke test d'installation et de mise à jour.
4. **Prévenir les utilisateurs à la main** si la version fautive a pu être installée : c'est le seul canal disponible (§ Flux Hotfix).

**Démo web** : un vrai retour arrière est possible, sans rebuild ni commit.
1. Dans Dokploy, onglet Environment du compose de la démo, poser `DEMO_IMAGE` sur la version précédente (`…-demo:X.Y.Z`, `ghcr.io/<owner>/techno-tagger-demo`).
2. **Rebuild** : immédiat, l'image `X.Y.Z` existe déjà sur GHCR.
3. Publier le correctif (`hotfix/<slug>`, nouveau tag `PATCH`), puis **remettre `DEMO_IMAGE` sur `latest`**.

> ⚠️ Tant que `DEMO_IMAGE` reste épinglée, la release suivante redéploie la vieille version, sans alerte. C'est pourquoi la Checklist Release vérifie qu'elle vaut `latest` avant le tag.

> ⚠️ **Une régression qui a déjà écrit des tags n'est pas rattrapée par un rollback applicatif.** Le retour arrière des données passe par le **dump des tags d'origine**, conservé 30 jours indépendamment du plan de run, via le bouton de rollback de l'application ([ADR-010](adrs/010-ecriture-batch-et-plan-de-run.md)). Le message aux utilisateurs doit le dire explicitement, sinon un rollback de version leur laisse croire que leurs fichiers sont revenus à l'état antérieur.

> **Cas particulier, le sidecar en quarantaine après mise à jour** : un binaire recompilé change d'empreinte et peut redevenir un faux positif alors que le précédent était exclu. Ce n'est pas une régression de code et un roll-forward n'y changerait rien, il faut refaire l'exclusion antivirus.

## Checklist Pré-MEP

Items à valider avant le tout premier merge sur `main` déclenchant la première publication.

### Bootstrap technique

- [x] **PyInstaller en `--onedir`** : exécutable dans `externalBin`, `_internal/` dans `bundle.resources`, aucun répertoire de travail à fixer (2026-10-22 ; mesure au § Benchmarks, [ADR-015](adrs/015-cibles-distribution-windows.md))
- [x] **Paire de clés updater générée** (`tauri signer generate -w ~/.tauri/techno-tagger.key`) : clé publique en contenu littéral dans `tauri.conf.json`, **pas un chemin**, clé privée et mot de passe dans les secrets GitHub **et** le gestionnaire de mots de passe (2026-10-20)
- [x] **Version de `tauri.conf.json` lue dans `package.json`** (2026-10-22, § Propagation de la version)
- [x] **Suffixe target-triple du sidecar** : `tagger-x86_64-pc-windows-msvc.exe`, avec `"externalBin": ["binaries/tagger"]` relatif à `src-tauri/` (2026-10-22)
- [x] **`target/release/` hors cache CI** : sidecar remplacé à la mise à jour 0.10.0 → 0.11.0 (2026-10-21), à revérifier si `Swatinem/rust-cache` change
- [x] **Contrôle de version UI ↔ sidecar au démarrage** : écran bloquant `versionMismatch` (2026-10-22)
- [x] **Sortie NDJSON vidée à chaque ligne** : `line_buffering` sur `stdout`, sans quoi l'interface paraît figée pendant tout le run (2026-10-22)
- [x] **Backend keyring forcé** (`WinVaultKeyring`) : clé relue après relance de l'application installée (2026-10-21)
- [x] **release-please sur le flux `develop → main`** : le squash-merge de la PR est un commit ordinaire de `main`, rien à régler (`v0.1.0`)
- [x] **`extra-files` bumpe les deux manifestes TOML** : les trois versions à 0.11.0 (2026-10-21)
- [x] **WebView2 sur le runner `windows-2025`** : l'application construite en CI s'ouvre (2026-10-21). Son absence casse `tauri build`, ou pire produit un installeur dont l'application ne s'ouvre pas
- [x] **Releases Sentry créées dans les deux projets**, 2 commits rattachés (2026-10-19, `v0.9.0`)
- [x] **Source maps de la webview uploadées puis purgées** : 0 restante au build `v0.11.0` (2026-10-21), purge **bloquante**, upload en échec non bloquant, une map oubliée mettant tout le TypeScript d'origine dans l'installeur. Upload confirmé le 2026-10-19 (`v0.9.0`)
- [x] **`pnpm-workspace.yaml` présent** même sans monorepo, pour `allowBuilds` (2026-10-22)
- [x] **Ruff interdit `asyncio.get_event_loop` et `sqlite3.version`** (2026-10-22)
- [x] **Actions CI pinnées** sur le SHA de leur tag, aucune sur un tag flottant (2026-10-22)
- [x] **Permissions minimales** : `shell` restreint au seul sidecar, aucune permission large, plugin `fs` retiré (2026-10-23)
- [x] **Instance unique** : deux fenêtres signifieraient deux sidecars écrivant le même plan de run (2026-10-22)
- [x] **Préfixe `\\?\` sur les accès aux fichiers musicaux** (tags, renommage, rollback) : limite de 260 caractères, `LongPathsEnabled` étant désactivée par défaut chez l'utilisateur (2026-10-22)
- [x] **Durcissement Sentry en place et testé**, **seule protection** ([ADR-014](adrs/014-observabilite-sentry-et-rgpd.md)) : confirmé sur l'application installée (2026-10-19, `v0.9.0`)
- [x] **Icônes et branding** : jeu `tauri icon`, éditeur « Empiric Mind » (2026-10-22). Le changement d'éditeur, clé de registre de l'installeur comprise, est à revérifier sur une mise à jour

### Revue globale de l'app

- [x] **Chaîne de revue sur l'application entière** : 2026-10-23, 136 fichiers de production. Passe qualité sous 4 angles : 25 findings appliqués, le reste écarté avec raison. Correctness et conformité : 5 bugs sidecar, 7 UI et 5 Tauri / CI, tous corrigés avec tests, gate vert
- [x] **Vérification de l'app lancée** : 2026-10-23, application installée 0.11.0 éprouvée sans clé API puis sidecar renommé ; recette de vérification jouée, clé API absente de ses sorties
- [x] **Revue de sécurité, seule et en dernier** : 2026-10-23, diff complet, aucune vulnérabilité à confiance élevée

### Cohérence documentaire

- [x] **BRAINSTORM.md** : audité contre les features livrées (2026-10-23)
- [x] **ARCHITECTURE.md** : audité, ADRs compris (2026-10-23, 4 ADRs annotés)
- [x] **DESIGN.md** : audité contre l'interface livrée (2026-10-22, delta barre de titre et modales le 2026-10-23)
- [x] **VERSIONS.md** : confronté aux versions installées (2026-10-23, incertitudes levées par les builds 0.9.0 à 0.11.0 ou marquées « Non vérifié »)
- [x] **PRODUCTION.md** : audité (2026-10-23, procédures hors dépôt laissées non vérifiées)
- [x] **README.md** : présentation, stack, getting started et liens docs (2026-10-23)

> **Pas de sous-section conformité légale / RGPD.** Outil personnel non commercialisé, sans compte, sans analytics et sans cookie ; le durcissement du SDK garantit qu'aucune donnée personnelle ne part vers Sentry, et c'est un **test** qui tient cette garantie, pas une page de mentions ([ADR-014](adrs/014-observabilite-sentry-et-rgpd.md)). Si la distribution s'élargissait au-delà du cercle amical, cette section serait à ouvrir, en commençant par informer que les plantages remontent.

### Validation technique finale

> Les recettes `just` se lancent depuis **Git Bash**, jamais PowerShell (`bash` y résout vers le lanceur WSL de `System32` et échoue en `execvpe(/bin/bash) failed`).

- [x] **`just lint`** : lint et format des trois zones, lint des workflows (2026-10-23)
- [x] **`just typecheck`** : webview et sidecar (2026-10-23)
- [x] **`just test`** : pytest et Vitest, plancher de couverture 80 % bloquant sur `sidecar/` et `src/`
- [x] **`just build`** : installeur NSIS produit localement (2026-10-23)
- [x] **Réglages du dépôt** : appliqués et relevés le 2026-11-17 (rulesets `main`, `develop` et tags, CodeQL, secret scanning, signalement privé, immutable releases, alertes et security updates Dependabot), aucun écart
- [x] **Smoke test du livrable** : installeur de la Release chez un utilisateur réel (2026-10-21)
- [x] **Test de sécurité** : clé API absente des logs, rapports, exports, sorties de vérification et payloads Sentry, ces derniers sans chemin ni titre de morceau (2026-10-23)

## Checklist Post-MEP

Items one-shot après la première Release publiée, nécessitant qu'elle soit accessible publiquement.

- [x] **`latest.json` accessible sans authentification** : `curl -L https://github.com/thibaud57/techno-tagger/releases/latest/download/latest.json` rend `version`, `platforms.windows-x86_64.url` et `.signature` (2026-10-21, `v0.11.0`)
- [x] **Chaîne de mise à jour en réel** : depuis N-1, détection, téléchargement, **vérification de la signature**, installation et relance, sur le poste de développement et chez un utilisateur réel (2026-10-21, 0.10.0 → 0.11.0)
- [x] **Installation depuis zéro sur une machine tierce** : celle d'un utilisateur réel, pas une VM, SmartScreen, antivirus et trousseau s'y comportant différemment (2026-10-21)
- [x] **Faux positif antivirus mesuré** : installeur et sidecar soumis à VirusTotal (2026-10-21, § Benchmarks)
- [x] **Chaîne d'alerte Sentry** : self-test des deux côtés, issue **et** email reçus, exception capturée comprise (2026-10-19, `v0.9.0`)
- [x] **Payload Sentry inspecté** : ni variable locale, ni nom de machine, ni chemin utilisateur, ni titre de morceau (2026-10-19, `v0.9.0`)
- [x] **Clé API invalide** : contre la vraie API, 3 × `403` puis `api_key_rejected`, aucun `run_finished` (2026-10-23)
- [x] **Release Sentry présente dès le tag** (2026-10-19, `v0.9.0`)
- [x] **Issue de retour en réel** : « Envoyer ce rapport » ouvre l'Issue Form `matching-report.yml` pré-rempli sans troncature et l'Explorateur sur l'export (2026-10-19, `v0.9.0`) ; envoyée d'un compte non collaborateur, elle porte le label `matching-report` (2026-10-23, issue #105)

---

# 🔧 Mises à jour

## Composants applicatifs

| Composant | Fréquence | Procédure |
|-----------|-----------|-----------|
| Dépendances Python (uv) | Mensuelle / sur CVE | PR Dependabot (écosystème `uv`, lit `pyproject.toml` et `uv.lock`) → CI verte → merge |
| Dépendances Node (pnpm) | Mensuelle / sur CVE | PR Dependabot (écosystème `npm`) → CI verte → merge |
| Crates Rust (cargo) | Mensuelle / sur CVE | PR Dependabot (écosystème `cargo`) → CI verte → merge |
| Actions GitHub | Mensuelle | PR Dependabot (écosystème `github-actions`) |
| Images de base de la démo (`node`, `nginx-unprivileged`) | Mensuelle | PR Dependabot (écosystème `docker`, dossier `/demo`) → CI verte, sonde de l'image comprise → merge. Une montée de Node se fait avec `devEngines.runtime` : `test_demo_image_coherence.py` échoue sinon |
| Tauri (majeure) | Sur release majeure | PR dédiée, guide de migration, **build + smoke test d'installation obligatoires** avant merge |
| Angular / PrimeNG (majeures) | Sur release majeure | PR dédiée, `ng update`, vérification visuelle des écrans |
| Runtime Python du sidecar | Sur fin de support | Bump dans `pyproject.toml` et `.python-version`, rebuild PyInstaller, **retester les faux positifs antivirus** |
| Runtime Node du build | Au passage LTS de la ligne suivante | Bump manuel de `devEngines.runtime` (Dependabot ne le monte pas, dependabot-core#13722) et du tag de `demo/Dockerfile`. Prochaine échéance : Node 28, calendrier nodejs/Release à revérifier |
| Outils (uv, pnpm) | Sur montée retenue dans VERSIONS.md | uv : bump de `required-version` et `uv_build` dans `sidecar/pyproject.toml`. pnpm : `devEngines.packageManager` dans `package.json` (puis `pnpm install` pour le lockfile) **et** `PNPM_VERSION` de `demo/Dockerfile`, `test_demo_image_coherence.py` échouant sinon |
| Licence PrimeNG Community | Annuelle | Renouvellement gratuit, mise à jour du secret `PRIMENG_LICENSE_KEY`. Clé valable 12 mois avec 30 jours de grâce, décidée par l'[ADR-003](adrs/003-primeng-community-license.md) (cf. [VERSIONS.md § PrimeNG et PrimeIcons](VERSIONS.md#primeng-et-primeicons)) : cette ligne et les entrées `PRIMENG_LICENSE_KEY` des tableaux de secrets tombent si la bibliothèque change |

**Dependabot** : hors de sa portée, `devEngines.runtime` (ligne ci-dessus), `PNPM_VERSION` de `demo/Dockerfile`, `rust-toolchain.toml`, `sidecar/.python-version`, les images de runner, le script actionlint de `ci.yml`, la version de zizmor et le `minimum-version` du Justfile. Les crates Tauri (`cargo`) et leurs paquets `@tauri-apps` (`npm`) montent par deux PR distinctes alors que la CI ne lance jamais `tauri build` : `test_the_tauri_crates_and_their_npm_packages_are_aligned` (`sidecar/tests/unit/test_main.py`) fait échouer la CI tant qu'un des deux côtés est en retard.

> ⚠️ **Une PR de mise à jour peut faire échouer `pnpm install --frozen-lockfile`** si le lockfile régénéré pointe une transitive publiée dans la fenêtre du `minimumReleaseAge` de `pnpm-workspace.yaml`, pnpm la rejetant (`ERR_PNPM_MINIMUM_RELEASE_AGE_VIOLATION`). Dependabot régénère le lockfile via la CLI pnpm elle-même, qui applique alors son propre `minimumReleaseAge` : rien à aligner côté configuration du bot. Aucun `minimumReleaseAgeExclude` n'est posé dans `pnpm-workspace.yaml` : c'est le recours pour un paquet qui se republie sans cesse.

> **Toute mise à jour touchant le packaging se valide par un build complet**, pas par une CI verte : c'est `tauri build` et l'installeur qui cassent, pas les tests unitaires.
>
> **Ne jamais bumper Tauri et le runtime Python dans la même PR** : les deux touchent l'empaquetage, un échec de build ne dirait plus lequel accuser.

## Plateforme d'hébergement

| Composant | Rôle pour le projet | Relever la version |
|-----------|---------------------|--------------------|
| Docker Engine | exécute le conteneur de la démo | SSH, `docker version --format '{{.Server.Version}}'` |
| Dokploy | tire l'image GHCR et redéploie le Compose `techno-tagger-demo` | UI Dokploy |
| Traefik (embarqué par Dokploy) | TLS et routage du domaine de la démo | SSH, `docker ps --filter name=traefik --format '{{.Image}}'` |

> ⚠️ **Relever la version réelle avant toute montée** : ce tableau n'en porte aucune.

---

# 🔐 Sécurité & Configuration

L'application n'a **aucun port en écoute, aucun compte, aucune donnée stockée à distance** : ses deux risques réels sont l'exfiltration de la clé API (trousseau de l'OS) et la corruption de fichiers musicaux (écriture différée avec dump préalable). En-têtes, CORS, rate limiting et isolation ci-dessous ne concernent que la **démo web**, un serveur statique exposé.

## Secrets & Configuration

### Gestion des Secrets

| Secret | Stockage | Accès | Conséquence en cas de perte |
|--------|----------|-------|------------------------------|
| `TAURI_SIGNING_PRIVATE_KEY` (+ password) | Secrets GitHub Actions **et** gestionnaire de mots de passe | Injecté au build, jamais logué | 🔴 **Plus aucune mise à jour possible sur les installations existantes** |
| `SENTRY_DSN_SIDECAR` / `SENTRY_DSN_UI` | Variables GitHub Actions (valeur publique, pas un secret) | Compilés au build, init des deux SDK (deux projets Sentry, cf. § Observabilité) | Régénérables depuis Sentry |
| `PRIMENG_LICENSE_KEY` | Secrets GitHub Actions | `providePrimeNG({ license })`, gravée dans le bundle par `--define` | Bandeau de licence chez les utilisateurs, renouvellement gratuit (échéance au § Rotation) |
| `SENTRY_AUTH_TOKEN` | Secrets GitHub Actions | Upload des source maps de la webview par `pnpm build` et création de la release Sentry au tag, **Organization Auth Token**, scope `org:ci` imposé et non modifiable, jamais le token du CLI local | Régénérable côté Sentry, sans impact sur les binaires déjà distribués |
| `DOKPLOY_URL` / `DOKPLOY_TOKEN` / `DOKPLOY_COMPOSE_ID` | Secrets GitHub Actions | Job `demo`, passés par `env:` au seul step de redéploiement. **La clé d'API est un actif à pouvoir de déploiement**, exposé à toute modification de workflow qui atteint `main`. La clé porte les droits du compte qui la crée (relevé le 2026-10-26) | Régénérable côté Dokploy. Sans elle, la démo cesse de se mettre à jour, l'installeur n'est pas touché |
| Clé API techno-scraper (utilisateur) | Trousseau de l'OS via keyring, machine de l'utilisateur | Header `X-API-Key` posé par le sidecar | L'utilisateur en ressaisit une, révocation individuelle côté API |
| Variables `API_KEYS__USER_N` (une par clé) | Variables d'environnement côté techno-scraper (Dokploy), nom de la personne en commentaire + gestionnaire de mots de passe | Garde fail-closed de l'API | La correspondance vers les personnes est perdue, plus moyen de savoir qui révoquer |
| `RELEASE_APP_CLIENT_ID` (Variable) + `RELEASE_APP_PRIVATE_KEY` (Secret) | Variable et secret du dépôt GitHub | `release-please.yml`. L'App porte Contents / Issues / Pull requests en read-write et Metadata en read. Le token d'installation est frappé à chaque run, valable 1 h, restreint aux trois droits que demande release-please | Plus de PR de release : le run échoue à la frappe du token. Clé régénérable depuis l'App |

La clé publique de l'updater est compilée dans `tauri.conf.json` et publiée avec le dépôt, c'est son rôle. La clé privée ne quitte jamais les secrets GitHub et la sauvegarde : ni dans le dépôt, ni dans un artefact de CI, ni dans un log de build.

### Gestion des clés utilisateurs

Une clé distincte par personne, jamais compilée dans le binaire ([ADR-012](adrs/012-securite-cle-api-keyring.md), [ADR-016](adrs/016-multi-cles-techno-scraper.md)).

| Opération | Procédure |
|---|---|
| **Générer** | `python -c "import secrets; print(secrets.token_urlsafe(32))"` : ASCII imprimable sans espace, contrainte imposée par le décodage latin-1 des en-têtes HTTP côté API |
| **Enregistrer** | Ajouter une variable `API_KEYS__USER_N=<clé>` côté techno-scraper, le nom de la personne en commentaire au-dessus, redéployer l'API. **Identifiant non nominatif** : il part dans les logs et en tag Sentry (`key_id`), un prénom y serait la seule donnée nominative de la chaîne |
| **Transmettre** | Canal privé direct (messagerie), jamais par email en clair, jamais dans une issue ou un commit |
| **Suivre** | Tenir la table `USER_N` → personne → clé dans le gestionnaire de mots de passe, seul endroit hors Dokploy où la correspondance existe. Sans elle, un `user_3` qui sature l'API reste anonyme |
| **Révoquer** | Supprimer la variable `API_KEYS__USER_N` de la personne, redéployer. L'utilisateur concerné reçoit alors des `403` et le run s'arrête après trois consécutifs, avec un message nommant la clé |

> **Format accepté par l'application** : ASCII imprimable sans espace, 1280 caractères au plus. Une clé non-ASCII ne matcherait jamais côté API. Le Credential Manager plafonne le secret à 2560 octets et l'écrit en UTF-16, au-delà `CredWrite` échoue (erreur 1783) : le sidecar refuse la commande avant l'écriture (`api_key_malformed`). Une erreur Win32 brute du Credential Manager sort en `keyring_unavailable` à la lecture, jamais prise pour une clé absente, en `api_key_not_stored` à l'écriture.

> Cinq runs simultanés au plus. Aucune automatisation ne se justifie à cette échelle, mais **la liste doit exister** : sans elle, une clé qui fuite ne peut être ni attribuée ni révoquée sans couper tout le monde.

### Rotation

| Secret | Fréquence | Procédure |
|--------|-----------|-----------|
| Clé API d'un utilisateur | Sur suspicion de fuite, ou au départ de la personne | Générer, remplacer la valeur de sa variable `API_KEYS__USER_N`, redéployer l'API, transmettre la nouvelle clé, la personne la ressaisit dans les Settings |
| `SENTRY_DSN_SIDECAR` / `SENTRY_DSN_UI` | Sur suspicion de fuite | Régénérer côté Sentry, mettre à jour la variable GitHub, **publier une nouvelle version** : le DSN est compilé, les installations existantes gardent l'ancien jusqu'à leur mise à jour |
| `PRIMENG_LICENSE_KEY` | Annuelle, **valide jusqu'au 2027-08-30** | Tier Community. Grâce de 30 jours au-delà, soit jusqu'au 2027-09-29. Renouvellement gratuit par reconfirmation d'éligibilité sur [primeui.dev/licenses/community](https://primeui.dev/licenses/community), puis mise à jour du secret. **Effectif à la prochaine release seulement** : une version déjà distribuée garde la clé expirée et affiche la notice |
| `SENTRY_AUTH_TOKEN` | Sur suspicion de fuite | Régénérer côté Sentry, mettre à jour le secret. Effet immédiat, ce token n'est jamais compilé dans un binaire |
| `DOKPLOY_TOKEN` (clé d'API Dokploy) | Au moins une fois par an (première échéance : 2027-10-26) ; à tout soupçon de fuite | **Révoquer côté Dokploy d'abord**, puis générer la nouvelle clé et remplacer le secret GitHub. Effet immédiat, la clé n'est jamais compilée dans un binaire |
| Clé de la GitHub App de release | **Aucune expiration, donc aucune échéance.** Rotation sur compromission uniquement | Settings → Developer settings → GitHub Apps → l'App de release → Credentials → Key pairs → New key, puis remplacer le secret `RELEASE_APP_PRIVATE_KEY` par le contenu intégral du fichier téléchargé (lignes `BEGIN` et `END` incluses). Supprimer l'ancienne clé dans l'App et le fichier du disque. L'App étant installée sur plusieurs dépôts, mettre à jour le même secret dans chacun |
| **Clé de signature updater** | ❌ **Non rotative en pratique** : sur fuite avérée seulement | Séquence de transition ci-dessous. Sans l'ancienne clé, aucune transition, seulement une réinstallation manuelle chez chaque utilisateur |

> ⚠️ **Une rotation de clé de signature se prépare, elle ne s'improvise pas** (cible, jamais exécutée) : générer la paire B, publier une version signée avec A portant la `pubkey` de B (la release qui introduit la nouvelle `pubkey` doit être **signée avec l'ancienne clé** pour que les installations existantes l'acceptent), attendre que **tout le monde** l'ait installée, puis seulement signer avec B. Tant qu'un utilisateur n'a pas pris la version de transition, il est définitivement bloqué sur A.

## Security Headers

**Posés par** : nginx de la démo, depuis `demo/headers.conf`, inclus avec `always` dans chaque `location` (un `add_header` de `location` efface ceux du serveur et sans `always` les 4xx n'en portent aucun)

**Vérification** : `curl -I https://demo-techno-tagger.thibaud-geisler.com/`. En ligne, une partie des en-têtes est remplacée par le point d'entrée du VPS (paragraphe « Point d'entrée du VPS » sous la politique)

| Header | Valeur | Rôle |
|---|---|---|
| `Content-Security-Policy` | Politique ci-dessous | Aucune origine tierce, aucun script inline |
| `X-Robots-Tag` | `noindex` | Démo hors des moteurs de recherche |
| `X-Frame-Options` | `DENY` | Clickjacking |
| `X-Content-Type-Options` | `nosniff` | Empêche le MIME sniffing |
| `Referrer-Policy` | `strict-origin-when-cross-origin` | Limite la fuite d'URL vers l'extérieur |
| `Permissions-Policy` | `camera=(), microphone=(), geolocation=()` | Désactive les APIs navigateur inutilisées |

```
default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline';
img-src 'self' data: blob:; font-src 'self' data:; connect-src 'self';
frame-ancestors 'none'; base-uri 'self'; form-action 'none'; object-src 'none'
```

> ℹ️ `style-src 'unsafe-inline'` est exigé par les styles que PrimeNG pose à l'exécution : le risque résiduel est une injection CSS, sans donnée à exfiltrer. `script-src 'self'` sans inline ferme le reste.

**Point d'entrée du VPS** : son middleware d'en-têtes, appliqué à tous les sites, ajoute HSTS et remplace par ses propres valeurs `X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy` et `Permissions-Policy`, équivalentes à celles de nginx sauf pour `Permissions-Policy` (relevé le 2026-12-23). La CSP et `X-Robots-Tag` restent celles de nginx seul. **Aucun middleware d'en-têtes** n'est attaché au domaine de la démo : il remplacerait ceux de nginx, sans que la vérification locale le voie. La CSP vue en ligne doit être celle de `headers.conf`.

## CORS

Sans objet, la démo ne sert aucune API (`connect-src 'self'`).

## Rate Limiting

Celui du point d'entrée du VPS, déjà appliqué à tout hôte, dont les valeurs vivent dans la configuration de l'hébergement, hors de ce dépôt. Le reposer sur ce domaine le compterait double.

## Isolation de la démo web

La démo ne contient aucune donnée réelle (bibliothèque fictive) et ne peut atteindre aucun service : le container est durci pour que cela reste vrai.

| Isolation | Réglage | Garde |
|---|---|---|
| Réseau | **Isolated Deployment** de Dokploy (déprécié depuis la 0.30.0) | Hors fichier : vérifié à la mise en place |
| Système de fichiers | `read_only: true`, `tmpfs` sur `/tmp` (16 Mo) | `read_only` : test de cohérence |
| Privilèges | `cap_drop: [ALL]`, `no-new-privileges:true`, utilisateur non-root de l'image (UID 101) | Test de cohérence ; la CI vérifie que l'UID n'est pas 0 |
| Ressources | `pids_limit: 64`, `mem_limit: 128m`, `cpus: "0.5"` | `pids_limit` : test de cohérence |
| Exposition | `expose: ["8080"]`, aucun `ports`, aucun `volumes`, aucun `privileged` | Test de cohérence |

Le redéploiement de la CI relance le compose cloné au dernier Deploy, sans relire `main` : une modification de `demo/compose.yaml` ne part qu'au Deploy manuel suivant. Une édition qui dédurcirait le compose partirait alors en production sans alerte : `test_demo_image_coherence.py` l'arrête dans la PR, pour les seuls réglages de la colonne Garde.

**Logs** : le format par défaut de l'image, sur la sortie standard. L'adresse consignée est celle du reverse proxy de Dokploy, pas celle du visiteur : **aucune donnée personnelle** dans ces logs. Rétention : § Logging > Rétention.

## Dépendances

| Outil | Scope | Fréquence | Config |
|-------|-------|-----------|--------|
| Dependabot | `npm`, `uv`, `cargo`, `github-actions`, `docker` | Mensuelle, sécurité à l'alerte | `.github/dependabot.yml` : PRs de version vers `develop`, de sécurité vers `main`, au même gate qualité que les PRs humaines |
| `just audit` | `pnpm audit --audit-level=high` (webview), `uv audit` (`sidecar/`) | À chaque PR de code et en local avant chaque release | **Non bloquant** en CI, une CVE publiée en amont ne doit pas figer une PR sans rapport ; la Checklist Release oblige à lire le résultat. `src-tauri/` non couvert, `cargo audit` exigerait une installation à part |

---

# 📊 Observabilité

## Stack Monitoring

Minimal et gratuit, pour un dev solo et quelques utilisateurs : **Sentry (plan Developer) + logs locaux + rapport de run**.

| Outil | Usage | Accès |
|-------|-------|-------|
| Sentry (`sentry-sdk` Python) | Crashs du sidecar, parsing cassé (contrat d'API rompu) | Dashboard Sentry, région EU, fixée à la création de l'organisation et jamais modifiable ensuite |
| Sentry (`@sentry/angular`) | Erreurs de la webview | Projet Sentry **distinct** de celui du sidecar |
| Fichier de log local | Débogage à distance chez un utilisateur | `appLocalDataDir()/logs`, fichier envoyé par l'utilisateur |
| Rapport de run (JSON + Markdown) | Qualité du matching, cas d'arbitrage, échecs | Dossier du run, relu par l'application (Réglages > Runs passés) |
| Sonde de disponibilité externe (même service que celle du portfolio) | Démo web : requête HTTP sur `/healthz` toutes les 5 minutes, alerte email au changement d'état | Active, posée le 2026-10-26 (cf. § Mise en place de la démo) |

**Deux projets Sentry**, un pour le sidecar Python, un pour la webview : mélangé au Python, un JavaScript bruyant noierait les crashs du sidecar, seuls à porter du métier. Le **quota se compte au niveau de l'organisation** : découper ne double pas les events du plan gratuit, cela ne fait que les rendre triables.

Les deux projets vivent dans l'organisation `<org>`, sous les slugs `techno-tagger-ui` et `techno-tagger-sidecar`, écrits en dur dans `release-please.yml`, celui de `techno-tagger-ui` aussi dans le script `sourcemaps` de `package.json` : ni l'un ni l'autre n'est un secret et une `var` GitHub les rendrait invisibles depuis le dépôt. Le slug `techno-tagger-ui` désigne aussi le package Angular, ce sont deux objets distincts.

**Release tracking** : `release="techno-tagger@X.Y.Z"` des deux côtés, la version étant gravée au build (`build.py` pour le sidecar), jamais saisie à la main. Le nom est **fixé en dur et identique** : le package Python s'appelle `tagger`, laisser le SDK dériver le nom donnerait deux chaînes incomparables. Le préfixe `nom@` conditionne le classement en versioning sémantique côté Sentry et avec lui la détection de régression et le tri `release:latest`. La détection automatique du SDK retomberait sur un SHA git absent du binaire distribué.

> ⚠️ **Tagger les events ne crée pas la release côté Sentry** : sans création au tag (§ Pipelines), elle n'apparaît qu'au premier crash. Le `SENTRY_AUTH_TOKEN` est un **Organization Auth Token**, jamais le token du CLI local, nominatif et à durée de vie courte.

> `project:releases` existe toujours, mais c'est un scope de **Personal Token** : il n'est pas proposé à la création d'un token d'organisation.

> **La sonde de la démo voit le process, pas l'app** : `/healthz` répond `200` sans fichier. Une seconde sonde sur `/` avec le mot-clé `app-root` peut s'ajouter si un incident le justifie. Elle voit aussi le VPS entier éteint, ce qu'aucun log local ne montre. Un redéploiement coupe la démo quelques secondes : un « DOWN » puis un « UP » autour d'une release est normal. Un onglet resté ouvert qui demande un bundle haché disparu reçoit une 404, jamais `index.html` : il recharge.

> **Ce que le monitoring ne voit pas et ne verra jamais** : combien d'utilisateurs tournent, sur quelle version et si la mise à jour est passée. Aucun événement métier n'est envoyé, aucun ping de version n'existe. C'est délibéré ([ADR-014](adrs/014-observabilite-sentry-et-rgpd.md)) et cela conditionne toute la gestion d'incident : le parc est invisible, la seule information disponible est un crash spontané ou un ami qui écrit.

### Vérifier la remontée depuis l'application installée

Le mode développement ne prouve rien sur la remontée (DSN vide, SDK inerte). `TECHNO_TAGGER_SENTRY_SELFTEST=1` envoie un événement de test par côté depuis l'application installée.

1. Fermer l'application : le plugin `single-instance` réveillerait la fenêtre ouverte, qui n'a pas la variable.
2. Dans Sentry (organisation `<org>`), résoudre les issues de self-test d'un rejeu précédent : `SentrySelfTestError` dans `techno-tagger-sidecar`, `Error` « sentry self test » dans `techno-tagger-ui`. Un rejeu retombe dans le même groupe : sans nouvelle issue, aucun email ne part.
3. Dans PowerShell : `$env:TECHNO_TAGGER_SENTRY_SELFTEST = "1"`, puis `& "$env:LOCALAPPDATA\techno-tagger\techno-tagger.exe"` (dossier par défaut d'une installation NSIS en `currentUser`, à confirmer par la cible du raccourci du menu Démarrer), puis `Remove-Item Env:TECHNO_TAGGER_SENTRY_SELFTEST` : sinon la variable reste posée dans la session et chaque lancement suivant enverrait ses événements.
4. Dans Sentry, Issues de chaque projet : une issue `SentrySelfTestError` dans `techno-tagger-sidecar`, une issue `Error` dans `techno-tagger-ui`, chacune avec son email à l'adresse d'alerte du propriétaire.
5. Ouvrir l'événement, puis la vue JSON (lien en tête de l'événement) et y rechercher `Nova`, `Mind`, le nom de compte Windows (`$env:USERNAME`), le nom de la machine (`$env:COMPUTERNAME`) et `vars` : aucune occurrence.
6. Payload attendu : `release` identique des deux côtés, `environment: production` des deux côtés, `server_name` égal au nom de l'application sur l'événement du sidecar seulement (le SDK navigateur n'en pose pas), aucune variable de frame, aucune breadcrumb, aucun nom de compte ni chemin, aucun fragment du faux morceau ; message du sidecar en `<message>`, chemin de la webview en `<path>`.

## Métriques Clés

| Métrique | Seuil Warning | Seuil Critical |
|----------|---------------|----------------|
| Quota Sentry consommé (plan Developer, 5 000 events/mois **partagés avec techno-scraper**, même organisation) | > 2 500 / mois | > 4 000 : marge avant le plafond de 5 000, au-delà duquel les events sont **jetés silencieusement** |
| Morceaux non résolus **faute de requête exploitable** (nettoyage vide, tags absents, nom de fichier réduit à du bruit) | - | Aucun : jamais une alerte, c'est la qualité de la bibliothèque source |
| Morceaux en échec **par erreur de source** (5xx épuisés, parsing, réponse hors schéma) | ≥ 3 sur un run | ≥ 10 % du run : la source a changé, pas la bibliothèque |
| `403` consécutifs sur techno-scraper | 1 | 3 : le run s'arrête de lui-même, clé invalide ou révoquée |
| `504` sur techno-scraper dans un run | quelques-uns | rafale : pool client désaligné des sémaphores de l'API ([ADR-017](adrs/017-taille-pool-concurrence.md)) |
| Échecs de démarrage du sidecar | Aucune remontée : le sidecar n'initialise pas Sentry, l'écran bloquant « moteur introuvable » de l'application est le seul signal | Un utilisateur qui écrit, plusieurs : faux positif antivirus généralisé sur le build courant |
| Taille du dossier de cache | > 400 Mo | > 500 Mo : l'éviction LRU ne tient pas sa promesse ([ADR-013](adrs/013-cache-disque-jetable.md)) |
| Taille du dossier de logs | - | > 20 Mo : la rotation ne fonctionne pas (5 Mo × 4 fichiers est le maximum théorique) |

> **Pas de seuil sur le total de morceaux non résolus, délibérément** : une bibliothèque mal nommée en produit beaucoup, une source cassée aussi et le même chiffre appellerait deux corrections opposées. Le seuil se pose **sur le motif**, que le rapport distingue. Le « ≥ 3 erreurs de source » est indicatif et se recalera aux premiers runs, les autres lignes sont adossées à des valeurs dures (quota Sentry, garde des trois `403`, plafonds de cache et de logs).

## Alertes

Canal unique : **email**, envoyé nativement par Sentry, par GitHub pour la CI et par la sonde externe pour la démo. Un projet à quelques utilisateurs n'a pas de volume justifiant une astreinte ni un routage plus fin.

| Alerte | Condition | Canal |
|--------|-----------|-------|
| Crash du sidecar | Issue de priorité haute (exception capturée ou non) | Email (Sentry) |
| API injoignable | Pas d'alerte : `SourceUnavailableError` n'est pas capturée par Sentry (`LoggingIntegration` fermée, une rafale de 504 viderait le quota). Elle sort en `WARNING` `source unavailable` dans le fichier de log et en `source_unavailable` dans le rapport de run | Aucun : fichier de log, rapport de run |
| Parsing cassé | Réponse de techno-scraper non conforme au schéma attendu | Email (Sentry) |
| Erreur de la webview | Issue de priorité haute (exception capturée ou non) | Email (Sentry) |
| Quota Sentry proche | Notification native du plan Developer | Email (Sentry) |
| Démo hors ligne | `/healthz` ne répond plus, y compris VPS éteint | Email (sonde externe) |
| Publication de la démo en échec | Image non publiée ou redéploiement refusé : la démo garde la version précédente, l'installeur est intact. Se relance par « Re-run job » | Email (GitHub) |

> **Le canal d'amélioration du matching n'est pas Sentry** mais un envoi de rapport par geste explicite de l'utilisateur, seul geste qui rend des titres de morceaux publics, sans consommer le quota d'erreurs ([ADR-014](adrs/014-observabilite-sentry-et-rgpd.md)). Les retours arrivent en issues du dépôt sous le label `matching-report`, posé par l'Issue Form `matching-report.yml`. Le label doit exister dans le dépôt, sinon le formulaire ne le pose pas, sans erreur.

> **Pas d'alerte sur un run raté.** Un run avec beaucoup de non-résolus est un cas fonctionnel, pas un incident technique : il se lit dans le rapport, pas dans Sentry. Y envoyer un event par échec brûlerait le quota gratuit et noierait les vrais crashs.

---

# 📝 Logging

## Format

### Structure

Fichier local unique, une ligne par événement, au format **logfmt** : un préfixe lisible (horodatage, niveau, logger, message) suivi des champs structurés en `clé=valeur`.

```
2026-10-13 21:14:03 INFO    tagger.run.tagging candidate retained run=a3f9c1 track=42 source=beatport score=91 status=resolved
2026-10-13 21:14:04 WARNING tagger.run.tagging tags unreadable, file name used run=a3f9c1 track=43 reason=file_locked
2026-10-13 21:14:09 ERROR   tagger.run.writing write failed run=a3f9c1 track=44 reason=file_locked
```

**logfmt et non JSON** : le fichier a un seul lecteur, l'auteur, quand un utilisateur le lui envoie. La ligne se lit d'un coup d'œil et `grep 'reason=file_locked' tagger.log` fonctionne sans outil. L'artefact machine est le rapport de run JSON.

**Clés** (jeu fixe, une clé inventée faussant un `grep` sans que rien ne casse) : `run`, `track`, `source`, `score`, `status`, `reason`, `request_id`, `errno`.

- `request_id` reprend l'en-tête `X-Request-ID` de techno-scraper, seul lien entre une ligne du sidecar et la ligne correspondante côté API.
- `track` est la position du morceau dans un run, le nom du fichier à l'extraction.
- `run` figure sur les lignes de résolution, d'arbitrage et d'écriture. Il manque à celles du client réseau, du cache, de l'extraction et de la clé API : un `grep run=<id>` ne les retrouve pas. La rotation se déclenchant sur la taille, un run peut être à cheval sur deux fichiers.

`stderr` reste relayé à la console de développement par Tauri, mais n'est **jamais la seule sortie** : une application empaquetée chez un tiers n'a pas de console.

Consignes d'écriture des logs :

- **Une ligne par décision de matching** (score, source, état retenu), pour comprendre après coup pourquoi un morceau est parti en arbitrage.
- **Distinguer les motifs d'échec** : « aucune source n'a répondu » et « on n'avait rien à demander après nettoyage » sont deux lignes différentes.
- **Erreur loguée une seule fois**, au point où elle est traitée : sinon un incident produit deux lignes et deux events Sentry.
- **Logs écrits dans `appLocalDataDir()` seulement** : ni à côté des fichiers musicaux, ni dans le dossier d'installation (droits insuffisants).

**Jamais dans un log** : la clé API, en clair ou tronquée (un test de sécurité le couvre), les réponses brutes complètes de techno-scraper. Le fichier local peut contenir des chemins complets, c'est ce qui rend un dépannage à distance possible. **Sentry non** : ni clé API, ni chemin, ni titre de morceau, tout chemin de lecteur ou UNC partant en `<path>` et tout message d'exception hors d'une liste fermée en `<message>` ([ADR-014](adrs/014-observabilite-sentry-et-rgpd.md)).

## Niveaux

| Level | Usage |
|-------|-------|
| `DEBUG` | Cible, non appliquée : niveau racine fixé à `INFO` (`setup_logging`), aucun appel `logger.debug` |
| `INFO` | Démarrage du sidecar (avec sa release) et arrêt (`reason=shutdown`, `eof` ou `crash`), décisions de matching et d'arbitrage, début et fin de la phase d'écriture et du rollback, fin d'extraction, vidage du cache |
| `WARNING` | Retry réseau, source ou pochette indisponible, fichier illisible ou verrouillé, écriture ou purge de cache en échec |
| `ERROR` | Échec d'écriture, rollback en échec, plan de run ou rapport non écrit, contrat d'API rompu, commande ou phase en échec (trace jointe, dont les `403` répétés et le trousseau illisible) |

## Rétention

| Env | Rétention | Gestion |
|-----|-----------|---------|
| Distribution (logs) | 20 Mo au maximum sur le disque | `RotatingFileHandler` sur `tagger.log` dans `appLocalDataDir()/logs` : rotation à 5 Mo, 3 sauvegardes, aucune purge à écrire |
| Distribution (erreurs) | 30 jours | Sentry, plan Developer gratuit |
| Distribution (rapports) | Permanente | Dossier du run (re-tagging) ou dossier destination (extraction), c'est un livrable |
| Démo web (logs du container) | 100 Mo au maximum sur le VPS | Logging `json-file` du compose : `max-size 20m`, `max-file 5`, sortie standard, sans adresse de visiteur (§ Isolation de la démo web) |
| Développement | Identique à la distribution | Même fichier, même rotation, même dossier (`appLocalDataDir()` partage l'identifiant du bundle), plus la console |

À quelques dizaines de kilooctets par run, ces 20 Mo couvrent plusieurs centaines de runs.

---

# 🚨 Incident Response

## Sévérités

| Sévérité | Définition | Response Time | Escalation |
|----------|------------|---------------|------------|
| 🔴 Critique | Chaîne de mise à jour cassée (`latest.json` absent ou invalide, signature refusée), application qui ne démarre pas, écriture de tags fausse ou destructrice | Dès constat | Dépublier la Release, roll-forward `PATCH`, prévenir les utilisateurs à la main |
| 🟡 Moyen | Un utilisateur bloqué (sidecar en quarantaine, clé révoquée), matching dégradé sur une source, techno-scraper indisponible | < 48 h | Marche à suivre antivirus, nouvelle clé, ou attendre le rétablissement de l'API |
| 🟢 Faible | Erreurs sporadiques, faux positifs de scoring, cache mal calibré, chemins tronqués | Best-effort | Correctif planifié dans le prochain lot |

> **La détection est le point faible assumé de ce dispositif.** Aucun healthcheck ne surveille une application installée chez quelqu'un d'autre : un incident 🔴 peut rester invisible tant que personne ne relance l'application ou n'écrit. Les crashs remontent seuls par Sentry, mais une mise à jour qui n'arrive jamais ne produit aucun crash, donc aucun signal. C'est le smoke test de mise à jour de la Checklist Release qui tient ce risque, pas le monitoring.

---

# 💾 Backup & Recovery

Aucune base de données, et le code est déjà sauvegardé par GitHub. Trois actifs **ne sont pas dans le dépôt** et disparaîtraient avec le poste de développement.

## Stratégie Backup

| Ressource | Fréquence | Rétention | Localisation |
|-----------|-----------|-----------|--------------|
| **Clé privée updater + son mot de passe** | À la génération, revérifié avant chaque release | Permanente | Gestionnaire de mots de passe (une entrée pour la clé, une pour son mot de passe) |
| **Variables `API_KEYS__USER_N` (`USER_N` → personne → clé)** | À chaque ajout ou révocation d'utilisateur | Permanente | Gestionnaire de mots de passe |
| Secrets GitHub Actions (licence PrimeNG) | Sur changement | Permanente | Gestionnaire de mots de passe, régénérables par ailleurs |
| Code, historique, CHANGELOG | Continu | Permanente | GitHub (dépôt public) |
| Installeurs publiés + `latest.json` | Au tag | Permanente | GitHub Releases |
| Image de la démo | Au tag | Une image `X.Y.Z` par release, `latest` écrasée | GHCR : **rien à sauvegarder**, l'image se reconstruit depuis le tag. La configuration de Dokploy se refait par la § Mise en place de la démo |
| Plan de run (machine utilisateur) | Au fil de l'eau pendant le run | 30 jours si interrompu, purgé si terminé | `appLocalDataDir()`, **aucune sauvegarde** et c'est voulu |
| Cache des réponses et pochettes (machine utilisateur) | Au fil de l'eau pendant le run | 30 jours, 500 Mo au plus (éviction LRU) | `appLocalDataDir()`, **aucune sauvegarde** et c'est voulu |
| Dump des tags d'origine (machine utilisateur) | Avant l'écriture d'un run | 30 jours, même pour un run terminé | `appLocalDataDir()/dumps`, aucune sauvegarde |
| Export de feedback (machine utilisateur) | À chaque envoi de rapport | 30 jours, purgé au démarrage | `appLocalDataDir()/feedback`, aucune sauvegarde |
| Registre des rapports `reports.json` (machine utilisateur) | À chaque run écrit | Permanente | `appLocalDataDir()`, aucune sauvegarde : perdu, il laisse les rapports dans leurs dossiers mais les runs passés ne sont plus listés |

> **Les secrets GitHub ne se relisent pas** : perdre la copie du gestionnaire de mots de passe laisse la clé dans un secret illisible, donc sans rotation ni récupération possible si ce secret disparaît. Une fuite de la clé donnerait la capacité de **signer une fausse mise à jour** que les installations existantes accepteraient et installeraient automatiquement.

> **Rien à sauvegarder côté utilisateur, délibérément** : le cache est jetable par définition ([ADR-013](adrs/013-cache-disque-jetable.md)), le plan de run est un état de session reconstructible en relançant ; le dump des tags d'origine vit 30 jours pour qu'un run raté reste annulable d'un lancement à l'autre ([ADR-010](adrs/010-ecriture-batch-et-plan-de-run.md)) ; les rapports sont des livrables posés dans les dossiers de l'utilisateur, le registre n'en est que l'index.

## Recovery

| Scénario | RTO | RPO | Procédure |
|----------|-----|-----|-----------|
| Poste de développement perdu | ~2 h | 0 | Cloner le dépôt, récupérer les entrées du gestionnaire de mots de passe, réinstaller les toolchains (pnpm, uv, Rust), reconstituer les secrets GitHub |
| **Clé de signature perdue** | ♾️ **irrécupérable** | - | Aucune procédure de retour. Générer une nouvelle paire, publier un installeur avec la nouvelle `pubkey` et **le faire installer à la main par chaque utilisateur** : les installations existantes n'accepteront plus jamais aucune mise à jour automatique |
| Clé de signature compromise (fuite, pas perte) | ~1 release | - | Séquence de transition de la § Rotation : version signée avec l'ancienne clé portant la nouvelle `pubkey`, attendre que tout le monde l'ait prise, puis basculer |
| Release cassée en ligne | ~30 min | - | Dépublier, roll-forward `PATCH` (cf. § Rollback) |
| Variables `API_KEYS__*` perdues | ~1 h | - | Regénérer une clé par utilisateur connu, redéployer l'API, retransmettre. Coût réel : recontacter tout le monde |
| Run interrompu (côté utilisateur) | Immédiat | 0 fichier touché | Reprise depuis le plan de run persisté au fil de l'eau, aucun fichier musical n'ayant été modifié avant confirmation globale |
| Tags écrits par erreur (côté utilisateur) | Quelques minutes | 0 | Rollback par run ou par morceau depuis le dump des tags d'origine, tant que son dump n'a pas été purgé (30 jours) |

> ⚠️ **La ligne « clé de signature perdue » est la seule de ce document sans procédure de retour.** C'est ce qui justifie que sa sauvegarde soit vérifiée avant chaque release, pas seulement le jour de sa génération.

### Mise en place de la démo

Configuration posée le 2026-10-26 avec la release 1.1.0. Procédure d'origine pas à pas : [spec 04 de la démo](superpowers/specs/demo-web-publique/04-image-et-deploiement-design.md). État à reconstituer si Dokploy est à refaire :

- **DNS** : un enregistrement `demo-techno-tagger` de même cible que l'apex du domaine
- **Dokploy** : projet `Techno Tagger`, environment par défaut `production`, service Compose `techno-tagger-demo` depuis GitHub (branche `main`, fichier `demo/compose.yaml`). **Isolated Deployment** activé, **déploiement automatique coupé** (la CI déclenche), `DEMO_IMAGE` sur `latest` (onglet Environment), domaine `demo-techno-tagger.thibaud-geisler.com` vers le service `demo` sur le port `8080` en HTTPS Let's Encrypt, **aucun middleware d'en-têtes** attaché
- **Premier déploiement par le bouton Deploy**, une fois l'image publiée
- **GHCR** : le paquet de la démo doit être **public** pour que Dokploy le tire sans identifiants (relevé public à l'issue du premier run, 2026-10-26). S'il naît privé, le passer en public puis relancer la publication de la démo (« Re-run job »)
- **Sonde de disponibilité externe** (le service déjà utilisé pour le portfolio) : requête HTTP sur `https://demo-techno-tagger.thibaud-geisler.com/healthz` toutes les 5 minutes, alerte email au changement d'état. Elle ne surveille pas l'échéance du certificat, option payante du service (relevé le 2026-10-26). Pour éprouver la chaîne d'alerte, pointer la sonde sur `/nope.js` (404) : une route sans extension ne convient pas, la démo y répond `index.html` en `200`
- **Cookies du portfolio** : ils restent **sans attribut `Domain=`**, un cookie posé sur le domaine parent serait lisible par le sous-domaine de la démo

---

# ⚡ Performance

Pas de test de non-régression de performance : le facteur limitant est la latence de techno-scraper, pas la machine locale et mesurer ça en CI ne testerait rien du code de ce projet. Les repères ci-dessous sont des **baselines opérationnelles**, mesurées ou marquées « à mesurer ».

## Benchmarks

| Repère | Cible | Mesuré |
|--------|-------|--------|
| Démarrage du sidecar, `--onefile` | - | **2282 ms** (médiane, 5 runs) |
| Démarrage du sidecar, `--onedir` | - | **335 ms** (médiane, 5 runs) |
| Taille produite, `--onefile` | - | **16 Mo**, 1 fichier |
| Taille produite, `--onedir` | - | **32 Mo**, 65 fichiers (exe : 6,9 Mo) |
| Détections antivirus, `--onefile` vs `--onedir` | Comparaison sur Defender | `--onedir` (2026-10-21) : aucun blocage chez un utilisateur réel ; VirusTotal : installeur v0.11.0 à **0/68**, `tagger.exe` à **4/71** (Microsoft `Trojan:Win32/Wacatac.B!ml`, Bkav Pro, SecureAge, Skyhigh), faux positif déclaré à Microsoft ; rescan du 2026-10-22 à **3/70** sans Microsoft (Bkav Pro, SecureAge, Zillya), retrait valable pour ce build seul ([installeur](https://www.virustotal.com/gui/file/af9bfceee0d56fe364cb530f400528a8835699bab258cb09bc189018664a1616/detection), [sidecar](https://www.virustotal.com/gui/file/c09fdaa70eb3e8034b49f9e6275c35b1f9d3554da6b88198e518e82398253711/detection)) |
| Run de 100 morceaux, cache froid | À établir, borné par le pool de concurrence (3 Beatport, 2 Bandcamp, cf. [ADR-017](adrs/017-taille-pool-concurrence.md)) | à mesurer |
| Run de 100 morceaux, cache chaud | Réseau quasi nul, seul le local compte | à mesurer |
| Phase d'écriture, 100 morceaux | Quelques secondes, pochettes déjà en cache | à mesurer |
| Taille de l'installeur | Baseline pour détecter une inflation ultérieure | **24,3 Mo** (v0.11.0, 2026-10-21) |

> **Protocole de la mesure de démarrage** (2026-08-27) : prototype embarquant les dépendances réelles du sidecar (mutagen, rapidfuzz, httpx2, keyring, sentry-sdk), lancé par un process parent **via un pipe**, comme Tauri. Le chiffre est le délai entre le lancement et l'arrivée de la première ligne NDJSON, médiane sur 5 exécutions. Un hello-world aurait mesuré zéro : le coût d'extraction de `--onefile` est proportionnel au poids des dépendances embarquées.

> ⚠️ **La mesure est antérieure à l'entrée de `pydantic`** dans les dépendances du sidecar (cf. [VERSIONS.md § Pydantic](VERSIONS.md#pydantic)). `pydantic-core` étant une extension native, c'est du poids embarqué en plus : les deux chiffres de démarrage et les deux tailles produites sont à refaire au premier build réel avant de servir de baseline. Le verdict `--onedir` n'est pas en jeu, l'écart entre les deux modes étant d'un ordre de grandeur.

> ⚠️ **Les détections antivirus ne se mesurent pas sur le poste de développement.** Si celui-ci tourne sous un antivirus tiers, c'est cet antivirus qui est testé, pas **Defender**, celui que rencontreront des utilisateurs Windows ordinaires. Un build qui passe en local ne prouve donc rien sur le mode de panne le plus probable du projet. Cette validation appartient à la Checklist Post-MEP, sur une machine tierce.

## Optimisations

- [x] Mode PyInstaller choisi sur mesure, pas sur intuition : `--onedir` (cf. § Benchmarks)
- [x] Pool de concurrence aligné sur les sémaphores de l'API (3 Beatport, 2 Bandcamp, 5 SoundCloud), tout dépassement se transformant en `504` ([ADR-017](adrs/017-taille-pool-concurrence.md)) (2026-10-13)
- [x] Timeout de lecture du client à 100 s, au-dessus du budget de 90 s de l'API, sinon un `504` structuré passe pour une panne réseau locale (2026-10-13)
- [ ] Cache vérifié sur un re-run réel : le second passage sur le même dossier doit être quasi instantané côté réseau
- [x] Éviction LRU sous le plafond de 500 Mo, tenue par les tests du sidecar (2026-09-25)

---

# 🔗 Ressources

## Documentation Officielle
- [Tauri v2 : Updater](https://v2.tauri.app/plugin/updater/) : génération des clés, `pubkey`, format de `latest.json`
- [Tauri v2 : Sidecar](https://v2.tauri.app/develop/sidecar/) : `externalBin`, suffixe target-triple
- [Tauri v2 : Distribution GitHub](https://v2.tauri.app/distribute/pipelines/github/)
- [tauri-action](https://github.com/tauri-apps/tauri-action) : `releaseId`, `uploadUpdaterJson`
- [release-please : customizing](https://github.com/googleapis/release-please/blob/main/docs/customizing.md) : `extra-files`, updaters TOML et JSON génériques
- [GitHub Actions : déclencheurs](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/trigger-a-workflow) : un tag créé par `GITHUB_TOKEN` ne déclenche aucun workflow
- [Sentry : Options Python](https://docs.sentry.io/platforms/python/configuration/options/) : `data_collection`, `server_name`, `before_send`
- [PyInstaller](https://pyinstaller.org) : modes `--onefile` et `--onedir`
- [Dependabot : options de configuration](https://docs.github.com/en/code-security/reference/supply-chain-security/dependabot-options-reference) : `package-ecosystem`, `directory`, `groups`
- [pnpm : intégration continue](https://pnpm.io/continuous-integration) : `pnpm/setup` et pourquoi Corepack n'est plus recommandé

## Ressources Complémentaires
- [ARCHITECTURE.md](ARCHITECTURE.md) : infrastructure, sécurité et observabilité à haut niveau, modes de panne
- [VERSIONS.md](VERSIONS.md) : versions retenues, contraintes croisées et montées bloquées, dont le mode de panne de Dependabot sur un lockfile pnpm multi-document
- [PythonGUIs : antivirus et PyInstaller](https://www.pythonguis.com/faq/problems-with-antivirus-software-and-pyinstaller/) : pourquoi `--onefile` déclenche les heuristiques