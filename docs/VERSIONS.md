---
title: "VERSIONS - Matrice de compatibilité (Fullstack)"
description: "Versions des dépendances du sidecar Python, de la webview Angular et de la coquille Tauri, compatibilité croisée, configuration et migration."
date: "2026-12-10"
keywords: ["versions", "dependencies", "compatibility", "setup", "migration", "fullstack", "tauri", "angular", "python"]
scope: ["docs", "config", "setup"]
technologies: ["Python", "Angular", "Tauri", "Rust"]
---

> **Périmètre : ce que le dépôt déclare.** Les versions installées sont lues dans les **lockfiles** (`sidecar/uv.lock`, `pnpm-lock.yaml`, `src-tauri/Cargo.lock`), jamais dans les plages des manifestes, et dans les fichiers qui épinglent des outils et des images : `rust-toolchain.toml`, `Justfile`, `.github/workflows/`, `.github/actions/`, `demo/Dockerfile`. Relevé le **2026-12-10**, date aussi des versions « Disponible » de [Montées Bloquées](#montées-bloquées-état-au-2026-12-10) (registre npm). Les technos Post-MVP (PydanticAI, WebdriverIO + `tauri-driver`) sont hors périmètre : elles seront documentées le jour où elles entrent dans un fichier de dépendances.

> **La plateforme d'hébergement est hors périmètre.** Le VPS, Docker Engine et Dokploy, qui hébergent la démo web, ne sont déclarés par aucun fichier versionné : voir [PRODUCTION.md § Plateforme d'hébergement](PRODUCTION.md#plateforme-dhébergement), [§ Liste Environnements](PRODUCTION.md#liste-environnements) et [§ Mise en place de la démo](PRODUCTION.md#mise-en-place-de-la-démo).

> **Trois écosystèmes, trois gestionnaires de paquets.** `sidecar/` en uv, `src/` en pnpm, `src-tauri/` en cargo, sans workspace transverse (cf. [ARCHITECTURE.md § Package Manager](ARCHITECTURE.md#package-manager)). « Partagé / Infrastructure » couvre la coquille Tauri et la chaîne CI/CD.

> **Politique de version : la dernière stable, toujours.** Une version antérieure ne se retient que sur une incompatibilité dure, documentée dans [Conflits Potentiels](#conflits-potentiels) ou [Montées Bloquées](#montées-bloquées-état-au-2026-12-10), qu'aucune ligne de configuration ne contourne. Une rupture qui se règle par une règle de lint, un réglage ou une tournure à éviter se mécanise et on avance. Deux écarts par choix : **TypeScript**, bloqué en 6.0.x par Angular 22, et **Python**, tenu en 3.14.x malgré la 3.15 (décision du projet). Node suit la ligne LTS.

---

# Vue d'ensemble

## Backend

Zone `sidecar/`, gestionnaire **uv**, fichiers `sidecar/pyproject.toml` + `sidecar/uv.lock`.

| Technologie | Version Recommandée | Statut Production | Notes Critiques |
|-------------|-------------------|-----------------|----------------|
| Python | `3.14.10` | ✅ | Épinglée par `sidecar/.python-version`. Support jusqu'en 2030-10 |
| uv | `0.13.9` | ✅ | Minor figé par `required-version`, patch flottant |
| Pydantic | `2.14.4` | ✅ | Modèles du protocole NDJSON. `pydantic-core` est une extension native |
| mutagen | `1.48.1` | ⚠️ | Projet peu actif. Piège `EasyID3` + `v2_version=3` |
| RapidFuzz | `3.14.7` | ⚠️ | **Aucun hook PyInstaller ne le couvre** |
| httpx2 | `2.17.1` | ⚠️ | Fork de `httpx`, import `httpx2`. **Aucun mock (`respx`, `pytest-httpx`) ne le supporte** |
| keyring | `25.7.0` | ⚠️ | Backends par entry points : casse sous PyInstaller sans forçage du backend |
| sentry-sdk | `3.0.2` | ✅ | Majeure 3 : hook PyInstaller incomplet, cf. § sentry-sdk |
| PyInstaller | `6.22.3` | ✅ | Ne cross-compile pas, runner Windows obligatoire |
| pyinstaller-hooks-contrib | `2026.10` | ✅ | Hooks `sentry_sdk` et `pydantic` |
| pytest | `9.2.0` | ✅ | `filterwarnings = error` dès `pytest_configure` : `asyncio_default_fixture_loop_scope` posé explicitement |
| pytest-asyncio | `1.5.0` | ✅ | Fixture `event_loop` supprimée en 1.0 |
| pytest-cov | `7.1.0` | ✅ | Corrige un total faussant `--cov-fail-under` |
| pytest-xdist | `3.8.0` | ⚠️ | `--dist loadgroup` n'applique plus `xdist_group` sous pytest 9.2, sans erreur (pytest-xdist#1386, #1388, corrigé sur `master`, absent de la 3.8.0) : `test-sidecar` groupe par fichier (`--dist loadfile`) |
| Ruff | `0.17.6` | ⚠️ | Jeu par défaut passé de 59 à 413 règles en 0.16.0 : voir § Ruff et Mypy |
| Mypy | `2.4.1` | ✅ | Aucun paquet `types-*` requis : toutes les dépendances livrent un `py.typed` |

## Frontend

Zone `src/`, gestionnaire **pnpm**, fichiers `package.json` + `pnpm-lock.yaml`.

| Technologie | Version Recommandée | Statut Production | Notes Critiques |
|-------------|-------------------|-----------------|----------------|
| Angular | `22.3.2` | ✅ | `@angular/cli` et `@angular/build` en `22.3.0` : cadence de patch propre |
| TypeScript | `6.0.3` | ✅ | Contrainte dure d'Angular 22 : `>=6.0.0 <6.1.0`. **TS 7 casse `compiler-cli` et `typescript-eslint`** |
| Node.js | `26.14.0` | ✅ | Ligne LTS, épinglé par `devEngines.runtime`. Montée manuelle |
| pnpm | `12.15.0` | ✅ | Épinglé par `devEngines.packageManager`, lockfile à deux documents (cf. § Dependabot) |
| PrimeNG | `22.1.6` | ❌ | Licence PrimeUI avec clé obligatoire même en Community. Voir [Conflits Potentiels](#conflits-potentiels) |
| @primeuix/themes | `3.1.1` | ⚠️ | **Pas une transitive de PrimeNG**, à déclarer. Base rem de 16px |
| PrimeIcons | `@primeicons/angular 8.1.0` | ❌ | Dépendance directe de PrimeNG 22, **à déclarer quand même** (pnpm isole). Le paquet CSS `primeicons` MIT s'arrête à 7.0.0 |
| Angular CDK | `@angular/cdk 22.3.2` | ✅ | **peerDependency de PrimeNG 22**, jamais installée seule |
| Tailwind CSS | `4.3.5` | ✅ | Config CSS-first, ne compile ni SCSS ni LESS. `@tailwindcss/postcss` aligné |
| tailwindcss-primeui | `0.6.1` | ⚠️ | Aucune publication depuis mars 2025 |
| @fontsource-variable/inter | `5.3.0` | ✅ | Aucun CDN, importé en tête de `src/styles.css` |
| @ngx-translate/core, http-loader | `18.1.0` | ✅ | API v18 seule : voir § ngx-translate |
| @tauri-apps/api | `2.13.0` | ✅ | Même mineure que la crate `tauri` |
| @sentry/angular | `11.23.0` | ⚠️ | `dataCollection` absent collecte tout : chaque catégorie est fermée |
| @sentry/cli | `3.8.2` | ✅ | Script `sourcemaps` : upload des source maps `hidden` puis suppression de `dist/`. Majeure 4 : cf. § Montées Bloquées |
| rxjs | `7.8.2` | ✅ | Réservé aux flux dans le temps, exposés en signals par `toSignal()` |
| tslib | `2.9.1` | ✅ | Peer `^2.3.0` d'`@angular/build` |
| jsdom | `30.1.3` | ✅ | Majeure 31 bloquée : cf. § Montées Bloquées |
| Vitest | `5.1.2` | ✅ | Runner par défaut du CLI Angular 22. `clearMocks` à `true` par défaut |
| @vitest/coverage-v8 | `5.1.2` | ✅ | Même version que Vitest (peer exacte) |
| angular-eslint | `22.8.0` | ✅ | Flat config uniquement. Règles d'accessibilité hors du preset `recommended`. `@eslint/js` `10.0.1` requis par `ng add angular-eslint` |
| Prettier | `3.10.2` | ✅ | Embarque son propre parser Angular (`@angular/compiler` 22.2.5, contre 22.3.2 au build) |
| prettier-plugin-tailwindcss | `0.8.1` | ✅ | Exige l'option `tailwindStylesheet` en Tailwind v4 |
| playwright-core | `1.65.2` | ✅ | Pilote le Chrome du poste (`channel: "chrome"`), sans télécharger de navigateur. Hors Vitest et hors image de démo |

## Partagé / Infrastructure

Zone `src-tauri/` (cargo) et `.github/` (CI/CD).

| Technologie | Version Recommandée | Statut Production | Notes Critiques |
|-------------|-------------------|-----------------|----------------|
| tauri (crate) | `2.13.0` | ✅ | MSRV 1.92 (1.94 pour `tauri-plugin-dialog` 2.9.0). Même mineure que `@tauri-apps/api` |
| tauri-build (crate) | `2.8.0` | ✅ | MSRV 1.92 |
| @tauri-apps/cli | `2.13.0` | ✅ | Refuse au build un paquet npm et une crate de mineures différentes |
| Plugins Tauri v2 | voir [§ Plugins](#2-plugins-officiels-tauri-v2) | ✅ | Versions crate et npm alignées plugin par plugin, gardées en CI |
| Rust | `1.99.1` | ✅ | Épinglé par `rust-toolchain.toml`, édition 2024 |
| just | `1.58.0` (plancher) | ✅ | Plancher `minimum-version` du `Justfile`, que `setup-just` installe |
| GitHub Actions | voir [§ GitHub Actions](#4-github-actions) | ✅ | Images figées `windows-2025` et `ubuntu-24.04`, jamais `-latest` |
| release-please-action | `5.0.0` | ⚠️ | Le tag créé avec `GITHUB_TOKEN` ne déclenche aucun workflow : chaînage `needs:` |
| Dependabot | app GitHub intégrée | ✅ | Alertes de sécurité npm non fiables sur le lockfile à deux documents (cf. § Dependabot) |
| pnpm/setup (action) | `3.2.0` | ✅ | Installe pnpm **et** Node, exige pnpm 11+ |
| nginx/nginx-unprivileged (image) | `1.31.9-alpine` | ✅ | Image de service de la démo (`demo/Dockerfile`), non-root, port 8080 |
| node (image) | `26.14.0-slim` | ✅ | Étape de build de la démo, égale à `devEngines.runtime` |

---

# Détails par Technologie

Seules les technologies avec un piège, un arbitrage ou une montée à surveiller ont une section : les autres tiennent dans leur ligne de tableau.

## Backend

### 1. Python
**Version actuelle** : `3.14.10`
**Stabilité** : ✅

**Breaking Changes Majeurs** (bannis par le lint, `TID251`, y compris pour du code copié de la CLI d'origine) :
- `asyncio.get_event_loop()` lève `RuntimeError` hors loop : `asyncio.run(main())` en point d'entrée, `asyncio.get_running_loop()` sinon
- `sqlite3.version` et `sqlite3.version_info` supprimés : `sqlite3.sqlite_version` pour journaliser le moteur (diagnostic d'un dump VLC, [ADR-019](adrs/019-resilience-schema-vlc-media-db.md))
- Placeholders nommés avec une séquence de paramètres : `ProgrammingError`. `?` avec un tuple, ou `:nom` avec un dict, jamais mêlés

**Pièges** : uv fait de la 3.15 son défaut sans pin, neutralisé par `sidecar/.python-version` et `requires-python`.

**Recommandation** : ✅ Rester en 3.14.x : le support jusqu'en 2030-10 recule d'un an la procédure lourde de bump du runtime (rebuild PyInstaller et retest des faux positifs antivirus, [PRODUCTION.md § Composants applicatifs](PRODUCTION.md#composants-applicatifs)). La 3.15 attend la maturité de l'écosystème, cf. [Montées Bloquées](#montées-bloquées-état-au-2026-12-10).

### 2. uv
**Version actuelle** : `0.13.9`. Le dépôt ne fige que le minor, le patch flotte
**Stabilité** : ✅

**Breaking Changes Majeurs** :
- **0.12.16** : le backend `uv_build` embarqué ne sert que si sa version satisfait les pins actifs. Un uv plus ancien que le plancher de `[build-system]` retélécharge le backend à chaque build
- **0.13.0** : Python 3.15 devient le défaut sans configuration (cf. § Python)

**Compatibilité Écosystème** : le minor porte les breaking changes et le format `uv.lock` fait partie de l'API publique, donc figer le minor suffit. PyInstaller + interpréteur géré par uv : aucune source officielle ne documente ce couple, validé par le build CI après `uv sync --locked` ([PRODUCTION.md § Checklist Distribution](PRODUCTION.md#checklist-distribution)).

**Recommandation** : ✅ `sidecar/pyproject.toml` est la seule source de la version d'uv (`setup-uv` sans `version`, `version-file: sidecar/pyproject.toml`). Au minor suivant, monter `required-version` et `uv_build` ensemble : `test_main.py` garde leur alignement.

### 3. Pydantic
**Version actuelle** : `2.14.4`, `pydantic-core 2.50.5`
**Stabilité** : ✅

**Pièges** : `pydantic-core` est la seconde extension native après rapidfuzz, donc à vérifier au build PyInstaller. Le hook `pydantic` de `pyinstaller-hooks-contrib` existe (PR #611), mais le couple avec l'interpréteur géré par uv n'est documenté nulle part. Un échec serait un `ImportError` au démarrage.

**Recommandation** : ✅ borné `>=2.14.4,<3` (cf. [ADR-022](adrs/022-modeles-pydantic-du-protocole.md)). PydanticAI (Post-MVP, [ADR-008](adrs/008-matching-rapidfuzz-et-agent-ia.md)) repose sur la même définition de modèles.

### 4. mutagen
**Version actuelle** : `1.48.1`
**Stabilité** : ⚠️

**Pièges** :
- Pur Python, sans hook PyInstaller ni besoin d'en avoir : c'est l'argument de l'[ADR-011](adrs/011-politique-ecriture-tags.md) contre pytaglib
- **WAV** : seul le chunk ID3v2 est supporté, écrit en minuscules (`id3 `). Rekordbox l'ignore quelle que soit sa casse et ne lit que le RIFF INFO, que mutagen n'écrit pas ([knowledges/rekordbox.md](knowledges/rekordbox.md)) : ce volet est à la charge du projet (Post-MVP « Compatibilité des tags avec les logiciels DJ » du BRAINSTORM)
- **ID3v2.3** : `save(v2_version=3)` ne convertit ni `TDRC` ni `TDOR` : sans `update_to_v23()` préalable ils restent sur le disque sous un en-tête v2.3. Le projet écrit une seule chaîne par champ (`v23_sep` inutile) et aucun `TDOR` : seul un `TDOR` déjà présent est converti en `TORY`
- `EasyID3` combiné à `v2_version=3` a produit une frame `TDRC` v2.4 vide en plus du `TYER` v2.3 attendu (issue #188, fermée sans correctif vérifiable) : asserter sur le contenu réel du fichier, pas sur le retour de l'API ([ARCHITECTURE.md § Stratégie de Tests](ARCHITECTURE.md#stratégie-de-tests))

### 5. RapidFuzz
**Version actuelle** : `3.14.7`
**Stabilité** : ✅

**Pièges** : **aucun hook PyInstaller ne couvre rapidfuzz**, contrairement à ce que laisse croire son entry point `pyinstaller40` : celui-ci s'appelle `tests` et fournit des tests à PyInstaller, pas un hook. Les cibles SIMD (`avx2`/`sse2`, issue #391) se chargent dynamiquement : le `.spec` déclare `collect_submodules("rapidfuzz")` et le scoring se teste sur le binaire figé.

**Recommandation** : ✅ `WRatio` reste le défaut tout-usage, mais `token_set_ratio` tolère mieux les mots surnuméraires (`Live`, `Remastered`, `feat.`) courants sur Beatport. `score_cutoff` court-circuite le calcul : y passer le plancher du projet.

### 6. httpx2
**Version actuelle** : `2.17.1`
**Stabilité** : ⚠️

Fork de `httpx` piloté par **Pydantic Services Inc.** ([ADR-007](adrs/007-client-http-httpx2.md)). `httpx` d'origine n'a plus publié depuis `0.28.1`, son mainteneur a fermé issues et discussions.

**Breaking Changes Majeurs** (par rapport à `httpx`) :
- **Import renommé** : `import httpx2`, pas un drop-in silencieux malgré une API identique
- **SSL** : `truststore` (trust store natif de l'OS) par défaut au lieu de `certifi`

**Pièges** :
- `Limits(max_connections=...)` et `Timeout(..., connect=...)` ont la signature de `httpx` : le pool borné et le timeout client de l'[ADR-017](adrs/017-taille-pool-concurrence.md), fixé **au-dessus** du budget de 90 secondes de l'API pour recevoir son `504` structuré, se transposent tels quels. Deux sources aux sémaphores distincts imposent **deux instances de client**
- **PyInstaller** : `truststore` évite de bundler `certifi/cacert.pem` mais introduit des appels `ctypes` vers l'API Windows dans un binaire figé : à tester sur l'installeur, TLS compris
- **Mocking** : voir [Conflits Potentiels](#conflits-potentiels)

### 7. keyring
**Version actuelle** : `25.7.0`
**Stabilité** : ⚠️

**Pièges** :
- Les backends sont découverts exclusivement par entry points depuis la 12.0.0, cause racine des problèmes d'empaquetage : voir [Conflits Potentiels](#conflits-potentiels)
- `WinVaultKeyring` reste le backend Windows par défaut. La dépendance est **`pywin32-ctypes>=0.2.0`**, pas `pywin32` : pur Python via `ctypes`, un avantage net pour PyInstaller
- `CRED_MAX_CREDENTIAL_BLOB_SIZE` vaut 2560 octets : un `X-API-Key` de `secrets.token_urlsafe(32)` en est très loin, mais dépasser produit l'erreur cryptique `CredWrite ... (1783, "The stub received bad data")`

**Recommandation** : ⚠️ Le risque est l'empaquetage, pas la version. Le test de sécurité (« la clé API n'apparaît ni dans les logs, ni dans les rapports, ni dans les payloads Sentry ») est doublé d'un **test de fumée sur le binaire figé** (clé relue après relance de l'application installée).

### 8. sentry-sdk
**Version actuelle** : `3.0.2`
**Stabilité** : ✅

**Breaking Changes Majeurs** (v2 → v3) :
- `send_default_pii`, `include_local_variables`, `event_scrubber` et l'extra `fastapi` sont retirés : `data_collection` devient la seule option de collecte, et une catégorie omise est collectée. La catégorie `mcp`, apparue en 3.0, est fermée dans `init_sentry` (garde-fou : `test_sentry_payload.py`)
- Le SDK n'a plus d'`EventScrubber` : le denylist (`api_key`, `secret`, `token`, `password`...) ne s'applique à aucun champ libre. Aucune donnée sensible dans `set_extra`, `set_context` ni `set_tag`, et pas de rappel manuel de `EventScrubber` dans `_scrub`
- `LoggingIntegration(level, event_level, breadcrumb_level)` : `level` règle désormais les logs Sentry et `breadcrumb_level` (défaut INFO) les breadcrumbs. `breadcrumb_level=None` explicite, sans quoi les breadcrumbs restent ouverts ; `sentry_logs_level` est retiré
- `UnraisablehookIntegration` entre dans les intégrations par défaut, absente de la liste figée de `hook-sentry_sdk.py` (`pyinstaller-hooks-contrib` 2026.10) : le binaire figé échoue en `ModuleNotFoundError` dans `sentry_sdk.init()`, qu'`init_sentry` avale (journal `sentry initialization failed`). `sidecar/tagger.spec` la déclare en `hiddenimports`. `just smoke-sidecar` ne l'exerce pas (DSN vide) : tester le binaire figé avec `TECHNO_TAGGER_SENTRY_SELFTEST=1` et un DSN non vide à chaque montée du SDK

**Pièges** (réglages de durcissement d'[ARCHITECTURE.md § Monitoring](ARCHITECTURE.md#monitoring)) :
- `data_collection` posée, toute catégorie omise vaut collecte, `stack_frame_variables` compris
- `server_name` : `None`, **mais** repli automatique sur le hostname
- `LoggingIntegration` est active par défaut sur ses trois canaux : tout log INFO devient un breadcrumb attaché au prochain événement, chemin complet ou titre de morceau compris. Les trois niveaux à `None` les coupent
- `ArgvIntegration` (défaut hors web) capture `sys.argv` et est à désactiver. `AsyncioIntegration` n'est **pas** dans les défauts
- Si `before_send` lève, l'événement est jeté : le `_scrub` du sidecar reste un filet fermé

**Recommandation** : ✅ Tester sur l'enveloppe réellement construite : variables de frame absentes, `server_name` fixe, `data_collection` résolu entièrement fermé (`sidecar/tests/unit/core/test_sentry_payload.py`).

### 9. PyInstaller
**Version actuelle** : `6.22.3`
**Stabilité** : ✅

**Pièges** :
- « It is not a cross-compiler; to make a Windows app you run PyInstaller on Windows »
- **Hooks livrés par `pyinstaller-hooks-contrib`** : `hook-sentry_sdk.py`, `pydantic` (PR #611), `hook-certifi.py`. Aucun hook pour mutagen ou httpx ; keyring est couvert par `hook-keyring.py` de PyInstaller ; RapidFuzz ne l'est par aucun
- **Licence** : GPL 2.0+ avec exception explicite sur le bootloader : le binaire distribué peut rester sous la licence du projet
- **`--onedir` plutôt que `--onefile`** ([ARCHITECTURE.md](ARCHITECTURE.md#arborescence)) : démarre plus vite et évite le dossier `_MEI_xxxxxx_`, non supprimé si le programme plante. `--contents-directory '.'` donne un layout plat si `_internal/` gêne
- **Faux positifs antivirus** : pas de signature de code ([PRODUCTION.md § Code Signing](PRODUCTION.md#code-signing)). `--onedir` atténue (pas d'extraction en dossier temporaire). Un build qui passe en local ne prouve rien : mesure dans [PRODUCTION.md § Checklist Post-MEP](PRODUCTION.md#checklist-post-mep)

### 10. Ruff et Mypy
**Version actuelle** : `ruff 0.17.6`, `mypy 2.4.1`
**Stabilité** : ⚠️ pour Ruff (changement de défauts), ✅ pour Mypy

**Breaking Changes Majeurs** :
- **Ruff 0.16.0** : le jeu de règles par défaut passe de 59 à 413. `ruff format` formate aussi les blocs Python des fichiers Markdown (d'où `extend-exclude = ["*.md"]`)
- **Mypy 2.4** : le parser natif devient le défaut ; `native_parser = false` rétablit l'ancien, dont le retrait est annoncé début 2027. Un commentaire `# type:` sur un `for` ou un `with` est ignoré sans erreur

**Pièges** :
- Le formateur ne trie pas les imports : `ruff check --select I --fix` puis `ruff format`, dans cet ordre
- Les règles incompatibles avec `ruff format` sont dans `ignore` (`sidecar/pyproject.toml`)
- Mypy `strict = true` n'active pas `warn_unreachable`

**Recommandation** : ⚠️ Figer un `select` explicite plutôt que d'hériter du défaut, une montée pouvant sinon ajouter une règle en silence, et ne pas déclarer `target-version`. Mypy reste le gate bloquant : `ty` (Astral) annonce des changements de diagnostics entre deux versions quelconques, `pyrefly` (Meta) manque de recul d'usage vérifiable. Après un premier passage, un run avec `--warn-unused-ignores` repère les `# type: ignore[code]` obsolètes.

## Frontend

### 1. Angular
**Version actuelle** : runtime `@angular/*` et `@angular/cdk` en `22.3.2`, `@angular/cli` et `@angular/build` en `22.3.0`
**Stabilité** : ✅

Les deux numéros viennent de dépôts distincts et n'ont pas à converger : `@angular/build` déclare `@angular/core` en `^22.0.0`, les aligner bloquerait les correctifs du builder.

**Pièges** :
- `ng build` produit `dist/<app>/browser`, à pointer directement en `frontendDist` dans `tauri.conf.json`
- Angular 22 verrouille TypeScript sur la ligne 6.0 (cf. § TypeScript)
- Option `strictUnclaimedEventNames` (22.2, opt-in, activée ici) : erreur de compilation sur un `(output)` qu'aucune directive ne déclare

### 2. TypeScript
**Version actuelle** : `6.0.3` (retenue) / `7.0.2` (dernière stable, **inutilisable ici**)
**Stabilité** : ✅ sur 6.0.x

**Breaking Changes Majeurs** : **7.0 (compilateur natif Go)** : l'API programmatique du compilateur n'existe pas dans `tsgo`, annoncée pour 7.1.

**Compatibilité Écosystème** :
- **Angular 22 exige `>=6.0.0 <6.1.0`**. La demande d'élargissement à TS 7 est fermée en `not planned` (angular/angular#69704) : « Supporting TS 7.0, requires a major refactoring of our compiler ». Angular 23 est attendu vers juin 2027
- **Aucune TS 6.1 ne sortira** (blog TypeScript, décembre 2025). La 7.1 doit rendre une API programmatique (microsoft/TypeScript#63703)
- `typescript-eslint` 8.74.0 déclare `typescript: <6.1.0` et son parseur crashe sous TS 7. Le support de TS 7.1 se prépare dans typescript-eslint#10940 (PR #12803), sans version annoncée
- `tsconfig.json` : `lib: ["es2024", "dom"]`, que le schematic `ng new` ne pose pas : la cible est la WebView2 évergreen

**Recommandation** : ✅ Rester sur **6.0.x** : TS 7 casse à la fois `@angular/compiler-cli` et `typescript-eslint`, soit le build et le lint, un blocage et non un arbitrage. Réévaluable quand TS 7.1 sera stable et qu'`@angular/compiler-cli` puis `typescript-eslint` l'accepteront dans leurs `peerDependencies`.

### 3. Node.js
**Version actuelle** : `26.14.0` (Lithium, Active LTS jusqu'au 2027-10-20, EOL 2029-04-30 ; source : `https://nodejs.org/dist/index.json`, champ `lts`)
**Stabilité** : ✅

**Breaking Changes Majeurs** : **Corepack retiré de la distribution** à partir de la 25.x. Le projet ne l'utilise pas : `pnpm/setup` installe pnpm, `corepack enable` n'est appelé nulle part.

**Recommandation** : ✅ **Ligne LTS.** Node est un outil de build, jamais embarqué dans le binaire distribué. `devEngines.runtime` et `demo/Dockerfile` (`node:26.14.0-slim`) montent ensemble, `test_demo_image_coherence.py` garde leur égalité. Dependabot ne montant pas `devEngines.runtime` (dependabot-core#13722), la montée est manuelle. Prochaine bascule : Node 28 (calendrier nodejs/Release). Ne jamais s'en remettre au Node préinstallé sur l'image du runner.

### 4. pnpm
**Version actuelle** : `12.15.0`, épinglée par `devEngines.packageManager`. Dernière 11.x : `11.28.8`, maintenue jusqu'au 2027-04-30 (`SECURITY.md` de pnpm)
**Stabilité** : ✅

**Breaking Changes Majeurs** (v10 → v11) : `onlyBuiltDependencies` remplacé par `allowBuilds`. `.npmrc` restreint à l'auth et au registry, le reste migre vers `pnpm-workspace.yaml`. `minimumReleaseAge` passe à 1440 minutes et `blockExoticSubdeps` à `true`.

**Le lockfile multi-document est conditionnel.** Doc officielle : « `pnpm-lock.yaml` is a YAML file, but it is not always a **single** YAML document ». Déclencheurs : `configDependencies` (absent ici), le champ legacy `packageManager` (absent), et `devEngines.packageManager` (**présent**). Le second document (`packageManagerDependencies`) porte la résolution de pnpm lui-même. Conséquences : voir § Dependabot.

**Compatibilité Écosystème** : `pnpm/action-setup` v6 annonce pnpm 12 depuis la v6.1.0 mais `pnpm.cmd` n'est pas reconnu sous PowerShell Windows (action-setup#291, ouverte) : le projet reste sur `pnpm/setup`, qui exige pnpm 11+ et télécharge le binaire natif.

**Recommandation** : ✅ `package.json` est la seule source de la version : `devEngines.packageManager` avec `onFail: download` fait télécharger la bonne version sur chaque poste, et `pnpm/setup` la lit en CI. Même schéma que uv.

> ⚠️ **Piège de CI.** `minimumReleaseAge` combiné à `pnpm install --frozen-lockfile` fait échouer la CI (`ERR_PNPM_MINIMUM_RELEASE_AGE_VIOLATION`) quand un bot vient de regénérer un lockfile pointant une transitive publiée dans sa fenêtre (cas documenté sur Angular avec `caniuse-lite`). `--frozen-lockfile` ne fait que vérifier, sans repli, et Dependabot appelle la CLI pnpm qui applique son propre `minimumReleaseAge` : rien à aligner côté bot. Seule parade : `minimumReleaseAgeExclude` pour les paquets qui se republient trop souvent (ne pas désactiver le réglage, protection supply-chain réelle).

### 5. PrimeNG et PrimeIcons
**Version actuelle** : `primeng 22.1.6`, `@primeicons/angular 8.1.0`, `primeicons 7.0.0` (dernière MIT)
**Stabilité** : ❌ (sur le modèle de licence, pas sur la qualité technique)

**Statut du dépôt** : `primefaces/primeng` est public mais ne porte plus que la lignée MIT 21.x (« This repository is no longer under active development and receives security fixes only »). Le code des 22.x vit dans `primefaces/primeng-nextchapter`, privé. `primefaces/primeicons` est archivé.

**Breaking Changes Majeurs** (v21 → v22) :
- Suppression des API dépréciées en v20 et v21, de la directive `pTemplate` (`ng-template` + variable de référence), de `styleClass` sur les composants host-enabled (utiliser `class`) et des sélecteurs camelCase (kebab-case obligatoire). Base rem de 14px à 16px (variant `-compat` par preset maintenu jusqu'en juin 2027)
- `primeng/icons` retiré au profit de `@primeicons/angular ^8.0.0` (composants standalone SVG, aucune police à copier dans `angular.json`). Le paquet CSS `primeicons` s'arrête à 7.0.0 pour le MIT : la 8.0.0 passe sous « PrimeUI License » (« A valid license key is required to use this software »)

**Compatibilité Écosystème** :
- `peerDependencies` : `@angular/*` et `cdk` en `^22.1.0`, **pas `22.x`** : Angular 22.0.0 déclencherait un avertissement. `@angular/cdk` n'étant tiré par aucun autre paquet, il est à déclarer explicitement
- `@primeicons/angular` est une dépendance directe de PrimeNG 22 mais pnpm isole : à déclarer quand même. S'en tenir aux composants SVG et ne pas ajouter le paquet CSS, pour éviter une seconde dépendance sous licence
- Les logos Beatport, Bandcamp, SoundCloud et VLC sont absents des SVG du paquet : les quatre SVG Simple Icons (CC0-1.0) de `src/assets/icons/` restent nécessaires
- **La clé de licence ne couvre que les versions publiées avant son expiration.** `providePrimeNG` compare la date de sortie gravée dans la version (`RELEASE_DATE`) à l'échéance de la clé, et affiche le bandeau « Invalid PrimeUI License » au-delà comme en l'absence de clé : un build local sans `PRIMENG_LICENSE_KEY` l'affiche aussi. Community License : « valid for 12 months from the date of issue », renouvelable gratuitement, « A 30-day grace period is provided after expiration » (primeui.dev)
- **Scroll virtuel de `p-table`** : `virtualScrollItemSize` ne mesure aucune ligne et `#expandedrow` n'est pas supporté avec `[virtualScroll]`. Le détail déplié sous une ligne de la liste du run repose sur une marge non documentée du scroller : avec `virtualScrollOptions.numToleratedItems`, il rend toujours au moins cette valeur moins un de lignes au-dessus de la première visible (`primeng-scroller.mjs`). À revérifier à chaque montée, cf. [knowledges/primeng.md § Détail déplié sous une ligne virtualisée](knowledges/primeng.md#détail-déplié-sous-une-ligne-virtualisée)
- **`p-tablist` et jsdom** : l'effet de `p-tablist` instancie `ResizeObserver` dans un `setTimeout`, que jsdom n'a pas (jsdom/jsdom#3368) : le stub de `app.component.spec.ts` doit rester en place, faute de quoi Vitest remonte une erreur hors test et `just test-ui` échoue, tous les tests verts
- **Tabs et router** : plusieurs issues ouvertes (#17563, #17505, #11999) décrivent l'état actif d'onglet non synchronisé avec `routerLink`. La dérivation depuis l'URL prévue par [ARCHITECTURE.md § Navigation](ARCHITECTURE.md#navigation) reste la bonne approche
- **Thème `@primeuix/themes`** : prendre `aura` (16px) et **jamais** `-compat` ([ARCHITECTURE.md](ARCHITECTURE.md#styling--ui) et [DESIGN.md](DESIGN.md) sont écrits sur cette base)

**Recommandation** : ⚠️ **Retenu, l'[ADR-003](adrs/003-primeng-community-license.md) ayant déjà instruit la sortie du code du dépôt public et la Community License.** Le paquet d'icônes bascule sous la même licence, consigné dans les Négatives de l'ADR (cf. [Conflits Potentiels](#conflits-potentiels)).

### 6. Tailwind CSS et tailwindcss-primeui
**Version actuelle** : `tailwindcss 4.3.5`, `tailwindcss-primeui 0.6.1`
**Stabilité** : ✅ pour Tailwind, ⚠️ pour le plugin

**Pièges** :
- **Aucun préprocesseur** : « Tailwind CSS v4.0 is not designed to be used with CSS preprocessors like Sass, Less, or Stylus » (d'où le CSS pur du projet)
- `@tailwindcss/postcss` via `.postcssrc.json` est la voie recommandée par les docs Angular et Tailwind, pas de bascule vers le plugin Vite
- **`tailwindcss-primeui` n'aligne pas le `dark:` sur PrimeNG** (il ne lit pas la config PrimeNG) : `@custom-variant dark (&:where(.app-dark, .app-dark *));` avec le même sélecteur que le `darkModeSelector` de `providePrimeNG()`
- `tailwindcss-primeui` : aucune publication depuis mars 2025, avant PrimeNG 22 et Tailwind 4.2/4.3. Il ne consomme que des variables CSS générées par PrimeNG, d'où une rupture peu probable, mais rien ne l'atteste. Repli sans coût : consommer directement les variables de PrimeNG dans `@theme`

### 7. ngx-translate
**Version actuelle** : `@ngx-translate/core` et `http-loader` en `18.1.0`
**Stabilité** : ✅

**Breaking Changes Majeurs** (v17 → v18, le projet écrit directement l'API v18, jamais d'exemple à base de `TranslateModule.forRoot()`) :
- **`TranslateModule` supprimé**, remplacé par `provideTranslateService()` et `provideChildTranslateService()`. Sens de la correspondance : « Do not invert the mapping: `{ extend: true }` maps to `provideChildTranslateService()`. `{ isolate: true }` maps to `provideTranslateService()` »
- **`defaultLang` renommé `fallbackLang`** partout (`setDefaultLang()` devient `setFallbackLang()`). `currentLang` est un `Signal<Language | null>`
- `http-loader` : `provideTranslateHttpLoader({ prefix, suffix })` remplace `useFactory` + `HttpLoaderFactory`

**Pièges** :
- **Chemin** : « In newer versions of Angular, the assets folder is no longer used. Instead, translations are stored in the public folder ». Vérifier le `prefix` contre `angular.json`
- **Tauri** : la webview sert le `frontendDist` en same-origin (`tauri://localhost`), donc un `HttpClient.get()` relatif fonctionne sans passer par `asset:`

### 8. @tauri-apps/api et plugins JS
**Version actuelle** : `@tauri-apps/api 2.13.0`. Versions des plugins : [§ Plugins officiels Tauri v2](#2-plugins-officiels-tauri-v2)
**Stabilité** : ✅

**Breaking Changes Majeurs** : `@tauri-apps/api/shell` (idem `dialog`, `os`, `updater`) supprimé au profit de `@tauri-apps/plugin-*`. Updater : « The built-in dialog with an automatic update check was removed », la vérification et l'interface sont à écrire.

**Pièges** :
- **`tauri build` refuse un écart de mineure entre un paquet npm et sa crate**, et la CI des PR ne lance jamais `tauri build` : un groupe Dependabot npm qui montait les plugins sans le groupe cargo a cassé le build de release. `test_the_tauri_crates_and_their_npm_packages_are_aligned` (`sidecar/tests/unit/test_main.py`) garde en CI l'égalité crate ↔ paquet npm de chaque plugin, et la mineure de `tauri` égale à celle de `@tauri-apps/api` et de `@tauri-apps/cli`
- **`single-instance` n'a aucune API JS** : rien à installer côté pnpm
- `Command.sidecar(program, args?, options?)` : **`spawn()` et non `execute()`**, qui attend la fin du process, incompatible avec un sidecar long (cohérent avec `shell:allow-spawn`, [ARCHITECTURE.md § Capacités Natives](ARCHITECTURE.md#capacités-natives))
- `plugin-shell` 2.4.1 corrige un `close` (`Terminated`) émis avant la fin de `stdout` quand le process sort vite, ce qui concerne la lecture du flux NDJSON du sidecar

**Issues à connaître** :
- `plugins-workspace#2418` : « program not allowed on the configured shell scope » malgré une capability correcte, dû à un décalage entre le `name` déclaré et celui utilisé côté JS
- `plugins-workspace#687` : les arguments passés dynamiquement depuis le JS peuvent être ignorés au profit de ceux figés dans la configuration. Statut de correction non vérifié

### 9. @sentry/angular
**Version actuelle** : `11.23.0`
**Stabilité** : ✅ (⚠️ en tableau : les défauts v11 collectent tout)

**Breaking Changes Majeurs** :
- **v11** : `sendDefaultPii` remplacé par `dataCollection`, **dont l'absence collecte tout** : `userInfo` (IP inférée par `infer_ip: auto`), cookies, en-têtes, corps HTTP, paramètres d'URL. Les breadcrumbs de console passent par une intégration `Console` distincte de `Breadcrumbs`
- **11.9.0** : nouvelle catégorie `mcp` (`inputs`, `outputs`) dans `dataCollection`. Le typage `satisfies ClosedDataCollection` casse le build tant qu'elle n'est pas fermée

**Pièges** :
- `browserTracing` et `replay` sont **opt-in** : ne pas les ajouter suffit à ce qu'aucun tracing ni replay ne parte
- `httpContextIntegration` envoie toujours l'URL complète de la requête, ici `tauri://localhost/...` : la route interne est exposée, `beforeSend` la retire si besoin
- **Zoneless** : aucune déclaration officielle de Sentry. L'`ErrorHandler` ne dépend pas de Zone.js. L'issue `sentry-javascript#8983` (le `finalTimeout` du tracing bloque la stabilisation de `NgZone`) ne s'applique qu'avec `browserTracingIntegration`, non utilisée

**Recommandation** : ⚠️ Ne pas activer `browserTracing`, fermer explicitement chaque catégorie de `dataCollection` et retirer `Breadcrumbs`, `Console`, `Replay` et `CultureContext`. La config vit dans `core/observability/sentry-options.ts`, dont le test lit l'événement réellement envoyé.

## Partagé / Infrastructure

### 1. Tauri v2
**Version actuelle** : crate `tauri 2.13.0`, `tauri-build 2.8.0`, `@tauri-apps/cli 2.13.0`
**Stabilité** : ✅

**La mineure se partage** entre `tauri` et `@tauri-apps/api`, comme entre chaque plugin et son paquet npm (garde : cf. § @tauri-apps/api et plugins JS).

**Pièges** :
- **MSRV** : 1.92 pour `tauri` et `tauri-build`, 1.94 pour `tauri-plugin-dialog` 2.9.0, 1.90 pour les autres plugins installés. Sous un `rust-version` plus bas, cargo résout en silence les dernières versions compatibles et garde Tauri en 2.12
- **Windows** : WebView2 préinstallé depuis Windows 10 build 1803 ; Build Tools C++ (workload « Desktop development with C++ ») et toolchain MSVC requis
- **Sidecar** : le suffixe target-triple s'obtient par `rustc --print host-tuple` (Rust ≥ 1.84.0). **`externalBin` ne gère qu'un exécutable** : le dossier `_internal/` d'un build `--onedir` passe par `bundle.resources`, **en forme objet** (`{ "binaries/_internal": "_internal" }`), seule forme qui le pose à côté de l'exécutable. `resolveResource()` n'y sert à rien : le bootloader `--onedir` cherche son dossier de contenu relativement à l'exe
- **`assetProtocol`** : `{ "enable": true, "scope": ["$APPLOCALDATA/cache/artworks/**"] }`, plus une CSP dont `img-src` inclut `'self' asset: http://asset.localhost blob: data:`. Côté webview, `convertFileSrc(filePath)` produit l'URL du `src`
- **Updater** : la signature vient de `TAURI_SIGNING_PRIVATE_KEY` (chemin ou contenu, **jamais un `.env`**) et la `pubkey` de `tauri.conf.json` doit être le contenu de la clé publique, pas un chemin. Le `latest.json` minimal ne requiert que `version`, `platforms.[target].url` et `.signature`

**Recommandation** : ✅ Retenir **NSIS** (« MSI and NSIS installers receive signatures and can be used with the updater »). La cross-compilation n'a pas d'usage immédiat (Windows seul au MVP, cf. [ADR-015](adrs/015-cibles-distribution-windows.md)) mais le mode `downloadBootstrapper` pour WebView2 est un filet de sécurité gratuit chez un utilisateur dont l'installation Windows serait incomplète, là où le MSI (WiX) « can only be created on Windows ».

### 2. Plugins officiels Tauri v2
**Version actuelle** : une par crate `tauri-plugin-*` dans `src-tauri/Cargo.lock` (le paquet npm de même nom court porte le même numéro, sauf `single-instance`)
**Stabilité** : ✅

Toutes exigent `tauri` en `^2.12`, `dialog` en `^2.13`.

**Breaking Changes Majeurs** : **`updater` 2.11.0** : `downloadAndInstall` gagne `restartAfterInstall`, vraie par défaut : l'installeur relance l'application, sans plugin `process`.

**Pièges** :
- `tauri-plugin-fs` et `@tauri-apps/plugin-fs` ne sont plus déclarés (la webview n'importe aucun des deux) ; la crate reste dans `Cargo.lock` comme transitive de `tauri-plugin-dialog`. `single-instance` et `prevent-default` (sans paquet npm) sont exclus du test d'alignement crate ↔ npm
- **`single-instance` doit être enregistré en premier** : « The Single Instance plugin must be the first one to be registered to work well. This assures that it runs before other plugins can interfere ». Le `lib.rs` doit respecter cet ordre
- **`updater` sur Windows** : signatures obligatoires et non désactivables, l'application se ferme automatiquement à l'installation (hook `on_before_exit` pour nettoyer avant)
- **`tauri-plugin-prevent-default`** (plugin tiers) : ni paquet npm ni permission. Seuls `Flags::RELOAD | Flags::CONTEXT_MENU | Flags::OPEN | Flags::SOURCE` en release (`src-tauri/src/lib.rs`) : le jeu par défaut coupe aussi `FOCUS_MOVE` (`Shift+Tab`), et l'option Windows `browser_accelerator_keys(false)` coupe aussi le zoom clavier

**Recommandation** : ✅ Zone grise non bloquante : le format retourné par `locale()` du plugin `os` n'est documenté que par renvoi vers la référence JavaScript. Le format BCP-47 attendu par [ARCHITECTURE.md § i18n](ARCHITECTURE.md#i18n) n'est attesté ni par le dépôt ni par PRODUCTION.md, la règle « commence par `fr` » (`src/app/core/i18n/language.ts`) étant de toute façon tolérante.

### 3. Rust
**Version actuelle** : `1.99.1`, canal stable
**Stabilité** : ✅

**Breaking Changes Majeurs** : **1.99.1** corrige une miscompilation des valeurs `bool` de retour FFI sur x86_64 : raison de ne pas rester épinglé sur la version précédente.

**Pièges** : Clippy déplace régulièrement des lints entre catégories : **le même code peut passer ou échouer selon la toolchain du runner**, d'où `rust-toolchain.toml`, seule source de la toolchain en local comme en CI. La montée de `rust-toolchain.toml` se fait dans une PR dédiée.

### 4. GitHub Actions
**Version actuelle** : voir le tableau (versions lues dans les workflows et les actions composites ; `pnpm/setup` et `release-please-action` : cf. tableau de vue d'ensemble)
**Stabilité** : ✅

| Action | Version | Notes |
|---|---|---|
| `actions/checkout` | `v7.0.1` | |
| `astral-sh/setup-uv` | `v10.4.0` | Runtime `node24` |
| `dorny/paths-filter` | `v4.0.3` | Job `changes` : saute les trois zones sur une PR de markdown seul |
| `tauri-apps/tauri-action` | `v1.0.0` | Écrit dans `latest.json` l'URL d'API de l'asset (tauri-action#1315), limitée à 60 appels par heure et par IP sans token : le workflow la remplace par le lien sous le tag |
| `actions/create-github-app-token` | `v3.4.0` | Job `release-please` : frappe le token d'installation de l'App de release (PRODUCTION.md § Pipelines) |
| `extractions/setup-just` | `v4.0.0` | Lit la version dans `minimum-version` du `Justfile` |
| `getsentry/action-release` | `v3.9.1` | `set_commits: auto` d'où le `fetch-depth: 0` |
| `Swatinem/rust-cache` | `v2.9.3` | |
| `docker/*` (démo) | `setup-buildx-action` `v4.4.1`, `build-push-action` `v7.4.0`, `login-action` `v4.8.0`, `metadata-action` `v6.2.0` | Jobs `demo-image` et `demo` |
| `rhysd/actionlint` | `1.7.12` | Script et binaire épinglés dans le job `ui` |
| zizmor | `1.32.0` | Pas une action : `uvx` dans `just lint-workflows`, version en tête du Justfile, montée à la main |

**Breaking Changes Majeurs** : **`windows-latest` ne pointe plus sur Windows Server 2022** mais sur Windows Server 2025 avec Visual Studio 2026 : c'est ce genre de bascule silencieuse que l'épinglage `windows-2025` / `ubuntu-24.04` évite. Dependabot ne suit pas les images, leur montée est manuelle.

**Pièges** : la présence de WebView2 sur l'image du runner n'est pas confirmée par la documentation ; l'application construite en CI s'ouvre.

**Recommandation** : ✅ Pinner chaque action sur le SHA de son tag : Dependabot propose chaque montée par une PR. Une version d'outil partagée entre jobs vit dans une action composite locale (`.github/actions/setup-uv`, `setup-pnpm`, `setup-just`), jamais recopiée.

### 5. release-please
**Version actuelle** : action `5.0.0` (Node 24)
**Stabilité** : ⚠️

**Build chaîné en `needs:`** dans le workflow release-please, sur les outputs `release_created` et `tag_name` (PRODUCTION.md § Pipelines).

**Propagation d'une version dans trois langages** : [PRODUCTION.md § Propagation de la version](PRODUCTION.md#propagation-de-la-version).

**Lockfiles** : `uv.lock` et `Cargo.lock` portent la version du paquet local, suivis par `extra-files` ; `uv sync --locked` refuserait un lock désaccordé au build de release.

**Recommandation** : ✅ Le flux `develop` → `main` **n'est documenté nulle part** (release-please raisonne sur une branche de vérité unique, pilotée par `target-branch`). Il marche pourtant sans réglage : le squash-merge de la PR `develop → main` est un commit ordinaire de `main`.

### 6. Dependabot
**Version actuelle** : app GitHub intégrée, aucune version épinglée par le dépôt : la CLI qui régénère chaque lockfile est celle installée par le job (pnpm, uv, cargo)
**Stabilité** : ✅

**Pièges** :
- **Lockfile pnpm à deux documents** : le graphe de dépendances GitHub ne lit que le premier, et les alertes de sécurité npm sont non fiables (dependabot-core#15904, ouverte) : `just audit-ui` en CI prend le relais ([PRODUCTION.md § Dépendances](PRODUCTION.md#dépendances)). Les PR de mise à jour fonctionnent
- Ne monte ni `devEngines.runtime` (dependabot-core#13722) ni les images de runner : montées manuelles
- Appelle la CLI du gestionnaire (`pnpm install`, `uv lock`, `cargo update`) : le `minimumReleaseAge` de `pnpm-workspace.yaml` s'applique à une PR comme à une installation locale

### 7. Images Docker de la démo
**Version actuelle** : `nginx/nginx-unprivileged:1.31.9-alpine` et `node:26.14.0-slim` (`demo/Dockerfile`)
**Stabilité** : ✅

**Pièges** :
- **`nginx-unprivileged`** : UID 101, port 8080, PID dans `/tmp/nginx.pid`, `/usr/bin/wget` (busybox) présent pour le healthcheck. `nginxinc/nginx-unprivileged`, l'ancien nom, n'est plus maintenu
- **`node:26.14.0-slim`** : Debian, `bash` présent. L'alpine n'en a pas, or `scriptShell: bash` de `pnpm-workspace.yaml` l'exige pour `pnpm build:demo`

Le tag de Node suit `devEngines.runtime` : la montée de l'un sans l'autre fait échouer le test de cohérence. Dependabot (écosystème `docker` sur `/demo`) propose chaque montée.

---

# Matrice de Compatibilité Croisée

Les couples ⚠️ et ❌ sont détaillés dans [Conflits Potentiels](#conflits-potentiels) ou dans la section de la technologie.

| Dépendance A | Dépendance B | Compatibilité | Notes |
|--------------|--------------|---------------|-------|
| Angular 22.3.2 | TypeScript 6.0.x | ✅ | Contrainte dure `>=6.0.0 <6.1.0` |
| Angular 22.3.2 | TypeScript 7.0.x | ❌ | `compiler-cli` ne compile pas (cf. [Montées Bloquées](#montées-bloquées-état-au-2026-12-10)) |
| Angular 22.3.2 | PrimeNG 22.1.6 | ✅ | `peerDependency` en `^22.1.0`, pas `22.x` |
| PrimeNG 22.1.6 | Tailwind 4.3.5 | ✅ | Layer `primeng` à placer après `theme` et `base`, avant `utilities` |
| Tailwind 4.3.5 | prettier-plugin-tailwindcss 0.8.1 | ✅ | Option `tailwindStylesheet` obligatoire |
| tauri 2.13.0 | plugins v2, `@tauri-apps/api` 2.13.0 | ✅ | Mineure partagée, patchs libres |
| PrimeNG 22.1.6 | @primeicons/angular 8.1.0, tailwindcss-primeui 0.6.1 | ⚠️ | Licence PrimeUI ; plugin figé depuis mars 2025 |
| httpx2 2.17.1 | respx / pytest-httpx | ❌ | Dépendent de `httpx` |
| keyring, rapidfuzz | PyInstaller 6.22.3 | ⚠️ | Backends par entry points / aucun hook |
| release-please + `GITHUB_TOKEN` | `on: push: tags` | ❌ | Aucun workflow déclenché |
| pnpm 12.15.0 | Dependabot | ⚠️ | Lockfile à deux documents (cf. § Dependabot) |

---

# Conflits Potentiels

| Conflit | Risque | Solution |
|---------|--------|---------|
| **La bascule sous licence PrimeUI s'étend au paquet d'icônes**, que l'[ADR-003](adrs/003-primeng-community-license.md) n'avait pas couvert : PrimeNG 22 tire `@primeicons/angular ^8.0.0`, la dernière version MIT étant `primeicons` 7.0.0 | 🟡 | Consigné dans les Négatives de l'ADR-003 (porte de sortie Optimus UI côté icônes comprise). **La décision tient** |
| **Aucun mock HTTP ne supporte `httpx2`.** `respx` dépend de `httpx>=0.25.0`, `pytest-httpx` de `httpx==0.28.*`. Les PR de support (respx#317, pytest-httpx#239) sont ouvertes | 🟢 | Le « client techno-scraper mocké » d'[ARCHITECTURE.md § Stratégie de Tests](ARCHITECTURE.md#stratégie-de-tests) repose sur le `MockTransport` natif d'`httpx2`, injecté par le paramètre `transport` (fixtures : `sidecar/tests/conftest.py`, `sidecar/tests/helpers/scraper_responses.py`) |
| **`keyring` ne trouve pas son backend dans le binaire PyInstaller** : `RuntimeError: No recommended backend was available` au runtime, l'analyse statique ne voyant pas les entry points | 🔴 | Forcer `PYTHON_KEYRING_BACKEND=keyring.backends.Windows.WinVaultKeyring` ou `keyring.set_keyring(WinVaultKeyring())`, plus `--collect-metadata keyring` et `--hidden-import win32ctypes.pywin32.win32cred,win32ctypes.pywin32.pywintypes`. **Tester sur le binaire figé, jamais seulement sur les sources** |
| **`sentry_sdk.init()` peut planter dans le binaire figé** : les intégrations sont importées par `importlib.import_module` et le code n'intercepte que `DidNotEnable` et `SyntaxError`, pas `ImportError` | 🟡 | `hook-sentry_sdk.py` couvre le cas nominal (lacune de la majeure 3 : § sentry-sdk). `init_sentry` (`sidecar/src/tagger/core/observability.py`) protège l'import et l'appel : une remontée d'erreurs cassée ne doit jamais empêcher l'application de démarrer |
| **`externalBin` ne prend qu'un exécutable**, or PyInstaller `--onedir` produit un exe plus un dossier `_internal/` | 🟡 | Exe suffixé en `bundle.externalBin`, dossier en `bundle.resources` **sous forme objet**. La forme tableau le range sous `binaries/_internal/` et le sidecar meurt sur `Failed to load Python DLL`, invisible en `tauri dev`. Vérifié sur artefact, pas seulement au build |
| **`tauri-action` n'offre aucun hook pour construire un sidecar** avant `tauri build` | 🟢 | Construire le binaire PyInstaller et le copier dans `src-tauri/binaries/` dans une étape antérieure du même job |

---

# Configuration Recommandée

Les versions vivent dans les tableaux ci-dessus et dans les lockfiles : cette section ne garde que ce que les fichiers ne disent pas.

## Backend

### sidecar/pyproject.toml

- **Python** : la borne haute de `requires-python` (`<3.15`) existe pour que PyInstaller empaquette exactement l'interpréteur testé, pas pour exclure 3.15. `.python-version` fige la version qu'`uv` installe et que la CI reprend : c'est le fichier que vise la procédure de bump de [PRODUCTION.md § Composants applicatifs](PRODUCTION.md#composants-applicatifs)
- **uv** : `[build-system] requires` (`uv_build`) et `[tool.uv] required-version` restent sur le même minor, `test_uv_build_follows_the_required_uv_minor` les garde
- **`[tool.mypy]`** : `untyped_calls_exclude = ["mutagen"]` (son `py.typed` n'annote ni ses frames ni les méthodes de ses tags). Override ciblé sur `tagger._build_info` (`ignore_missing_imports = true`) : module gravé par `build.py` au packaging, absent d'un arbre propre ; ciblé plutôt que global, pour que la disparition des types d'une vraie dépendance reste une erreur. `explicit_package_bases = true` et un `mypy_path` ancré sur `$MYPY_CONFIG_FILE_DIR` : les tests ne sont pas des packages (pytest en `importlib`), et sans bases explicites deux `conftest.py` donnent le même module `conftest`, ce qui arrête Mypy
- **`[tool.pytest.ini_options]`** : la mesure (`--cov`), le seuil (`--cov-fail-under`) et les workers (`-n`) vivent dans la recette `just test-sidecar` et non dans `addopts` : la couverture est globale, donc dans `addopts` elle ferait échouer toute exécution ciblée sur un seul fichier, et un run de trois tests paierait le démarrage des workers. `source` est posé sous `[tool.coverage.run]` pour que `--cov` sans argument mesure `tagger`

### sidecar/build.py

`--onedir` avec le forçage du backend keyring (cf. [Conflits Potentiels](#conflits-potentiels)), sortie nommée selon le target-triple attendu par Tauri.

## Frontend

### package.json, pnpm-workspace.yaml

- **`devEngines.runtime`** : seule source de Node, lue par pnpm en local et par `pnpm/setup` en CI (`test_the_ci_reads_node_from_dev_engines` interdit un `runtime:` en dur dans `setup-pnpm`). Pas d'`engines.node` : l'app n'est pas publiée
- **`devEngines.packageManager`** : seule source de pnpm, `onFail: download`. Pas de champ `packageManager` (legacy, Corepack). Le lockfile à deux documents est assumé, cf. § Dependabot
- **`pnpm-workspace.yaml`** à créer même sans monorepo, pour `allowBuilds` et les réglages que le `.npmrc` n'accepte plus depuis pnpm 11. Aucun `overrides`
- **Plages** : `typescript` en `~6.0.3` (tilde, pour rester sous 6.1), `eslint` en `^10.16.0` (la ligne 9 est dépréciée sur npm ; `angular-eslint` accepte `^9.0.0 || ^10.0.0`)

### angular.json, vitest-base.config.mts

- **`test.options.runnerConfig: true`** : le builder `@angular/build:unit-test` ne porte ni `restoreMocks`, ni `unstubGlobals`, ni `maxWorkers`, qui vivent dans `vitest-base.config.mts` à la racine. `maxWorkers` est appliqué par le builder : sur 12 specs d'1,5 s, la durée passe de 22 s (1 worker) à 11,6 s (2) puis 8,7 s (4)
- **Pas d'`isolate: true`** : le défaut du builder est `isolate: false`, validé sur 1105 tests par un run en ordre fixe et quatre runs en `sequence.shuffle: true`, après correction de `preferences.service.spec.ts` (son `vi.mock` ne s'appliquait pas quand un fichier passé avant dans le worker avait déjà chargé le vrai plugin). `vitest doctor` n'est pas utilisable ici : hors du builder, les specs Angular ne se compilent pas

### src/styles.css, .prettierrc, eslint.config.js

- **`src/styles.css`** : `@import "tailwindcss";`, puis `@plugin "tailwindcss-primeui";`, puis le `@custom-variant dark` aligné sur PrimeNG, puis `@theme` pour la `font-family` Inter. Le layer `primeng` se place après `theme` et `base`, avant `utilities`. Police `@fontsource-variable/inter` importée en tête (aucune entrée `angular.json`)
- **`.prettierrc`** : `tailwindStylesheet` sur `./src/styles.css`, résolu **relativement au fichier de config Prettier** (« When using Tailwind CSS v4 you must specify your CSS file entry point »)
- **`eslint.config.js`** : flat config uniquement. Étendre `angular.configs.tsRecommended`, `templateRecommended` **et** `templateAccessibility` (les règles d'accessibilité ne sont pas dans `recommended`), puis `eslint-config-prettier` en dernier (angular-eslint ne désactive pas ses règles stylistiques)

## Partagé / Infrastructure

### src-tauri

- **`Cargo.toml`** : `rust-version` à la plus haute MSRV des crates Tauri installées (cf. § Tauri v2) : en dessous, cargo écarte en silence les versions récentes. `serde_json` en `1.0.154` : `tauri::generate_context!` le référence dès que `tauri.conf.json` porte une section `plugins`
- **`tauri.conf.json`** : `bundle.externalBin` et `bundle.resources` pour `_internal/` (cf. § Tauri v2), `plugins.updater.pubkey` avec le **contenu** de la clé publique
- **`capabilities/default.json`** : `shell:allow-spawn` restreinte au sidecar (`"sidecar": true`), aucune permission `fs`, aucune pour `single-instance`

## Post-Install / Setup

```bash
# 1. Prérequis Windows (une fois) : Visual Studio Build Tools, workload "Desktop development with C++"
rustup default stable-msvc

# 2. Sidecar Python
cd sidecar && uv python install 3.14 && uv sync && uv run pytest

# 3. Webview Angular (pas de corepack : il disparaît sur Node 25+)
cd ..
npx get-pnpm              # devEngines télécharge ensuite la version épinglée
cmd //c "pnpm --version"  # Tauri passe par cmd.exe : pnpm.cmd doit s'y résoudre
pnpm install && pnpm exec ng build

# 4. Coquille Tauri (dev, sidecar déjà construit par just build-sidecar)
pnpm exec tauri dev

# 5. Build complet local, sans signature de l'updater
#    (la clé privée ne vit que dans les secrets GitHub, cf. .claude/rules/tauri/updater-bundle.md)
just build
```

## Checklist Validation Compatibilité

**À chaque montée** :

- [ ] `just install`, le gate complet et `just build` passent
- [ ] Binaire figé : clé keyring relue, `sentry_sdk.init()` sans `ImportError` (`TECHNO_TAGGER_SENTRY_SELFTEST=1` avec un DSN non vide), Pydantic valide une commande NDJSON, `httpx2` établit une connexion TLS
- [ ] `devEngines.runtime`, `demo/Dockerfile` et `devEngines.packageManager` cohérents, aucun `corepack enable` ni `actions/setup-node` dans les workflows
- [ ] Une montée de PrimeNG garde un détail déplié visible dans la liste du run en défilant dans les deux sens (cf. § PrimeNG et PrimeIcons, scroll virtuel de `p-table`)

**Encore à vérifier** :

- [ ] Une pochette du dossier de cache s'affiche dans la webview via `convertFileSrc()`
- [ ] L'installeur NSIS se désinstalle proprement
- [ ] Le cache pnpm fonctionne sur le runner Windows
- [ ] `pnpm install --frozen-lockfile` passe sur une PR Dependabot fraîche, sans `ERR_PNPM_MINIMUM_RELEASE_AGE_VIOLATION`
- [ ] Le graphe de dépendances GitHub liste les dépendances d'`uv`, de `cargo`, de `npm` et de `github-actions`
- [ ] `tailwindcss-primeui` expose les tokens attendus sur `@primeuix/themes`
- [ ] La table à scroll virtuel tient 100 lignes sans dégradation à 1024×700

Les faux positifs antivirus **ne se vérifient pas ici** : mesure dans la Checklist Post-MEP de [PRODUCTION.md](PRODUCTION.md#checklist-post-mep), sur une machine tierce.

## Montées Bloquées (état au 2026-12-10)

Mises à jour majeures écartées par une incompatibilité prouvée, ou identifiées et non tentées.

| Paquet | Actuel | Disponible | Blocage | Levée attendue |
|---|---|---|---|---|
| TypeScript | `6.0.3` | `7.0.2` | `@angular/compiler-cli` 22.3.2 et `typescript-eslint` 8.74.0 déclarent `typescript: <6.1`, et TS 7.0 n'a pas d'API programmatique (angular/angular#69704 fermée `not planned`) | TS 7.1 stable avec son API, puis Angular et typescript-eslint déclarant TS 7 dans leurs `peerDependencies` ; retirer alors l'`ignore` de `dependabot.yml` |
| Python | `3.14.10` | `3.15` | Aucun blocage technique identifié : décision du projet de rester en 3.14 tant que l'écosystème 3.15 n'est pas mûr | Écosystème 3.15 mûr, vers la 3.15.2 |
| jsdom | `30.1.3` | `31.1.0` | Trois tests de focus initial des dialogues (`update-dialog`, `resume-dialog`) échouent sous `31.0.0` et `31.0.1` (`document.activeElement` reste hors du dialogue) et passent sous `30.1.3`. La 31 réécrit le moteur CSS et déplace le focus d'un élément devenu non focusable (notes de version 31.0.0). Cause exacte non isolée, `31.1.0` non essayée (sous le délai d'adoption de `pnpm-workspace.yaml`) | Correctif jsdom ou adaptation des specs de focus ; retirer alors l'`ignore` de `dependabot.yml` |
| @sentry/cli | `3.8.2` | `4.8.0` | Aucun blocage technique identifié : non tentée, la 4.x est sous le délai d'adoption de `pnpm-workspace.yaml`. Le paquet portait la dépréciation « Use the sentry package instead » en 3.8.2 et 4.0.0, absente de la 4.8.0 | Délai écoulé : lire le changelog 4.0.0 puis monter |

---

# Recommandation Finale

**Verdict : la stack est cohérente et production-ready**, les points durs ont chacun une issue dans [Conflits Potentiels](#conflits-potentiels). Points critiques : PrimeNG entièrement sous licence PrimeUI, icônes comprises ([ADR-003](adrs/003-primeng-community-license.md)) ; `keyring` et `sentry-sdk` sous PyInstaller, points de rupture les plus probables du build ; TypeScript verrouillé sur 6.0 par Angular 22 jusqu'à TS 7.1.

---

# 🔗 Ressources

## Documentation Officielle

- [Angular : Releases et versions supportées](https://angular.dev/reference/versions)
- [Python : Calendrier des versions](https://devguide.python.org/versions/)
- [Tauri v2](https://v2.tauri.app/)
- [PrimeNG : Guide de migration v22](https://primeng.dev/migration/v22)
- [Node.js : Versions précédentes et calendrier LTS](https://nodejs.org/en/about/previous-releases)
- [uv : Politique de versionnement](https://docs.astral.sh/uv/reference/policies/versioning/)

## Ressources Complémentaires

- [Tauri v2 : Sidecar](https://v2.tauri.app/develop/sidecar/), [Capabilities](https://v2.tauri.app/security/capabilities/), [Plugin updater](https://v2.tauri.app/plugin/updater/)
- [ngx-translate : Guide de migration](https://ngx-translate.org/getting-started/migration-guide/)
- [Sentry : Données collectées par le SDK Python](https://docs.sentry.io/platforms/python/data-collected/)
- [GitHub Actions : limite du GITHUB_TOKEN](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/trigger-a-workflow)
- [release-please : Configuration du manifeste](https://github.com/googleapis/release-please/blob/main/docs/manifest-releaser.md)
- [pnpm : Format du fichier de lock](https://pnpm.io/lockfile)
- [httpx2 : Documentation](https://httpx2.pydantic.dev/)
