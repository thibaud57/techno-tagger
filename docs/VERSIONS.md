---
title: "VERSIONS - Matrice de compatibilité (Fullstack)"
description: "Versions des dépendances du sidecar Python, de la webview Angular et de la coquille Tauri, contraintes croisées et montées bloquées."
date: "2026-12-25"
keywords: ["versions", "dependencies", "compatibility", "fullstack", "tauri", "angular", "python"]
scope: ["docs", "config"]
technologies: ["Python", "Angular", "Tauri", "Rust"]
---

> **Source** : les lockfiles (`sidecar/uv.lock`, `pnpm-lock.yaml`, `src-tauri/Cargo.lock`) plutôt que les plages des manifestes. S'y ajoutent les fichiers qui épinglent outils et images (`sidecar/.python-version`, `sidecar/pyproject.toml`, `package.json`, `rust-toolchain.toml`, `Justfile`, `.github/`, `demo/Dockerfile`). Relevé le **2026-12-25**. Plateforme d'hébergement : [PRODUCTION.md § Plateforme d'hébergement](PRODUCTION.md#plateforme-dhébergement).

> **Politique de version** : la dernière stable, Node sur la ligne LTS. Une version antérieure ne se retient que sur une incompatibilité dure qu'aucune ligne de configuration ne contourne ou sur décision du projet (§ Montées Bloquées). Une rupture qui se règle par une règle de lint, un réglage ou une tournure à éviter se mécanise et on avance.

> **Trois écosystèmes** : `sidecar/` en uv, `src/` en pnpm, `src-tauri/` en cargo, sans workspace transverse ([ARCHITECTURE.md § Package Manager](ARCHITECTURE.md#package-manager)). « Partagé / Infrastructure » couvre la coquille Tauri et la chaîne CI/CD. Les technos Post-MVP (PydanticAI, WebdriverIO + `tauri-driver`) sont hors périmètre jusqu'à leur entrée dans un fichier de dépendances.

# Vue d'ensemble

## Backend

| Technologie | Version | Note |
|-------------|---------|------|
| Python | `3.14.10` | § Python |
| uv | `0.13.9` | Minor figé, patch flottant (§ uv) |
| Pydantic | `2.14.4` | § Pydantic |
| mutagen | `1.48.1` | Projet peu actif |
| RapidFuzz | `3.14.7` | Aucun hook PyInstaller ne le couvre : `collect_submodules` dans `sidecar/tagger.spec` |
| httpx2 | `2.17.1` | Fork de `httpx` ([ADR-007](adrs/007-client-http-httpx2.md)) : `httpx` n'a plus publié depuis `0.28.1`, son mainteneur a fermé issues et discussions |
| keyring | `25.7.0` | § Contraintes croisées |
| sentry-sdk | `3.0.2` | § sentry-sdk |
| PyInstaller | `6.22.3` | § PyInstaller |
| pyinstaller-hooks-contrib | `2026.10` | Porte les hooks `sentry_sdk` et `pydantic` |
| pytest | `9.2.0` | |
| pytest-asyncio | `1.5.0` | |
| pytest-cov | `7.1.0` | Corrige un total qui faussait `--cov-fail-under` |
| pytest-xdist | `3.8.0` | § pytest-xdist |
| Ruff | `0.17.6` | § Ruff |
| Mypy | `2.4.1` | Aucun paquet `types-*` installé (§ Mypy) |

## Frontend

| Technologie | Version | Note |
|-------------|---------|------|
| Angular | `22.3.2` | `@angular/cli` et `@angular/build` en `22.3.0` (§ Angular) |
| TypeScript | `6.0.3` | § TypeScript |
| Node.js | `26.14.0` | § Node.js |
| pnpm | `12.15.0` | § pnpm |
| PrimeNG | `22.1.6` | Licence PrimeUI, clé obligatoire même en Community (§ PrimeNG et PrimeIcons) |
| @primeuix/themes | `3.1.1` | Pas une transitive de PrimeNG, à déclarer |
| PrimeIcons (`@primeicons/angular`) | `8.1.0` | § Contraintes croisées |
| Angular CDK | `22.3.2` | § Contraintes croisées |
| Tailwind CSS | `4.3.5` | `@tailwindcss/postcss` à la même version |
| tailwindcss-primeui | `0.6.1` | Aucune publication depuis mars 2025 ; repli : les variables de PrimeNG dans `@theme`. Non vérifié : tous les tokens attendus sont exposés sur `@primeuix/themes` |
| @fontsource-variable/inter | `5.3.0` | |
| @ngx-translate/core, http-loader | `18.1.0` | API v18 seule. La webview Tauri est en same-origin : les JSON se chargent sans `asset:` |
| @tauri-apps/api | `2.13.0` | § Contraintes croisées |
| @sentry/angular | `11.23.0` | § @sentry/angular |
| @sentry/cli | `3.8.2` | § Montées Bloquées |
| rxjs | `7.8.2` | |
| tslib | `2.9.1` | Peer `^2.3.0` d'`@angular/build` |
| jsdom | `30.1.3` | § Montées Bloquées |
| Vitest | `5.1.2` | § Vitest |
| @vitest/coverage-v8 | `5.1.2` | Même version que Vitest (peer exacte) |
| angular-eslint | `22.8.0` | Avec `eslint` `10.16.0` (la ligne 9 est dépréciée sur npm, angular-eslint accepte `^9.0.0 \|\| ^10.0.0`) |
| Prettier | `3.10.2` | Embarque son parser Angular (`@angular/compiler` 22.2.5, contre 22.3.2 au build) |
| prettier-plugin-tailwindcss | `0.8.1` | Exige `tailwindStylesheet` en Tailwind v4 (`.prettierrc`) |
| playwright-core | `1.65.2` | Pilote le Chrome du poste, sans navigateur téléchargé |

## Partagé / Infrastructure

| Technologie | Version | Note |
|-------------|---------|------|
| tauri (crate) | `2.13.0` | § Tauri v2 |
| tauri-build (crate) | `2.8.0` | § Tauri v2 |
| @tauri-apps/cli | `2.13.0` | § Contraintes croisées |
| Plugins Tauri v2 | `single-instance` `2.5.5`, `shell` `2.6.0`, `dialog` `2.9.0`, `store` `2.5.1`, `os` `2.4.0`, `opener` `2.7.3`, `updater` `2.14.1`, `prevent-default` `6.0.1` | § Plugins officiels Tauri v2 |
| Rust | `1.99.1` | Édition 2024 (§ Rust) |
| just | `1.58.0` | Plancher `minimum-version` du `Justfile`, montée à la main |
| Runners et actions GitHub | `windows-2025`, `ubuntu-24.04` | § GitHub Actions |
| actionlint | `1.7.12` | Épinglé dans le script d'installation de `ci.yml`, monté à la main |
| zizmor | `1.32.0` | Lancé par `uvx`, version en tête du `Justfile`, monté à la main |
| release-please-action | `5.0.0` | § release-please |
| Dependabot | app GitHub intégrée | § Dependabot |
| pnpm/setup (action) | `3.2.0` | Installe pnpm **et** Node, exige pnpm 11+ |
| nginx/nginx-unprivileged (image) | `1.31.9-alpine` | § Images Docker de la démo |
| node (image) | `26.14.0-slim` | § Node.js |

# Détails par Technologie

## Backend

### Python

**Pourquoi cette version** : ligne 3.14, supportée jusqu'en 2030-10, ce qui recule d'un an la procédure lourde de bump du runtime ([PRODUCTION.md § Composants applicatifs](PRODUCTION.md#composants-applicatifs)). `.python-version` fige l'interpréteur qu'uv installe et que la CI reprend. La borne haute de `requires-python` (`<3.15`) garantit que PyInstaller empaquette exactement l'interpréteur testé.

**Breaking changes** (3.14) :
- Placeholders SQLite nommés avec une séquence de paramètres : `ProgrammingError`. `?` avec un tuple ou `:nom` avec un dict, jamais mêlés.
- Les autres ruptures qui touchent le projet sont bannies par `TID251` (`sidecar/pyproject.toml`), y compris pour du code copié de la CLI d'origine.

### uv

**Pourquoi cette version** : chez uv le minor porte les breaking changes et le format `uv.lock` fait partie de l'API publique, donc figer le minor suffit.

**Breaking changes** (0.13.0) : Python 3.15 devient le défaut sans pin, écarté par `.python-version` et `requires-python`.

**Pour monter** : `required-version` et `uv_build` montent ensemble dans `sidecar/pyproject.toml`, seule source lue aussi par `setup-uv` (`test_uv_build_follows_the_required_uv_minor`). Depuis 0.12.16, le backend `uv_build` embarqué ne sert que si sa version satisfait cette plage : sinon il se retélécharge à chaque build.

### Pydantic

**Pourquoi cette version** : borné `<3`, il porte les modèles du protocole NDJSON ([ADR-022](adrs/022-modeles-pydantic-du-protocole.md)).

**Pour monter** : `pydantic-core` (`2.50.5`) est une extension native, à valider sur le binaire figé par une commande NDJSON. Le hook `pydantic` de `pyinstaller-hooks-contrib` la couvre (PR #611) ; un échec serait un `ImportError` au démarrage.

### sentry-sdk

**Breaking changes** (v2 → v3) :
- `send_default_pii`, `include_local_variables`, `event_scrubber` et l'extra `fastapi` sont retirés : `data_collection` est la seule option de collecte et une catégorie omise est collectée. La catégorie `mcp` apparaît en 3.0.
- Plus d'`EventScrubber` : aucun denylist ne s'applique aux champs libres.
- `LoggingIntegration` : `level` règle désormais les logs Sentry et `breadcrumb_level` les breadcrumbs. `sentry_logs_level` est retiré.
- `UnraisablehookIntegration` entre dans les intégrations par défaut, absente du hook de `pyinstaller-hooks-contrib` 2026.10 : `sidecar/tagger.spec` la déclare.

**Pour monter** : lancer le binaire figé avec `TECHNO_TAGGER_SENTRY_SELFTEST=1` et un DSN non vide, sans `sentry initialization failed` au log (`just smoke-sidecar`, à DSN vide, ne l'exerce pas). `test_sentry_payload.py` signale une nouvelle catégorie de collecte. `AsyncioIntegration` n'est pas dans les défauts. Si `before_send` lève, l'événement est jeté : `_scrub` reste un filet fermé.

### PyInstaller

**Pourquoi cette version** : licence GPL 2.0+ avec exception sur le bootloader, le binaire distribué peut rester sous la licence du projet.

**Pour monter** (PyInstaller, `pyinstaller-hooks-contrib` ou une dépendance chargée dynamiquement) : valider sur le binaire figé la clé keyring relue, `sentry_sdk.init()` (§ sentry-sdk), le scoring RapidFuzz, une commande NDJSON et une connexion TLS de `httpx2` (`truststore` remplace `certifi` et appelle l'API Windows par `ctypes`). Si le dossier `_internal/` gêne, `--contents-directory '.'` donne un layout plat.

### pytest-xdist

**Breaking changes** : sous pytest 9.2, `--dist loadgroup` n'applique plus `xdist_group`, sans erreur ([pytest-xdist#1386](https://github.com/pytest-dev/pytest-xdist/issues/1386), #1388, corrigé sur `master`, absent de la 3.8.0).

**Pour monter** : `test-sidecar` groupe par fichier (`--dist loadfile`, `Justfile`). Revenir à `loadgroup` est possible avec une version qui porte le correctif.

### Ruff

**Pour monter** : garder un `select` explicite (`sidecar/pyproject.toml`), une montée pouvant sinon ajouter une règle en silence (le jeu par défaut est passé de 59 à 413 règles en 0.16.0). `target-version` reste non déclaré.

### Mypy

**Pourquoi cette version** : Mypy reste le gate bloquant. `ty` (Astral) annonce des changements de diagnostics entre deux versions quelconques, `pyrefly` (Meta) manque de recul d'usage vérifiable.

## Frontend

### Angular

**Pourquoi cette version** : runtime et CDK d'un côté, `@angular/cli` et `@angular/build` de l'autre viennent de dépôts distincts. Les numéros n'ont pas à converger : `@angular/build` déclare `@angular/core` en `^22.0.0`, les aligner bloquerait les correctifs du builder. L'option `strictUnclaimedEventNames` de `tsconfig.json` existe depuis la 22.2.

### TypeScript

**Pourquoi cette version** : ligne 6.0, bornée par Angular 22 (§ Contraintes croisées), TS 7 écarté (§ Montées Bloquées). `lib: ["es2024", "dom"]` dans `tsconfig.json`, que `ng new` ne pose pas : la cible est la WebView2 évergreen.

### Node.js

**Pourquoi cette version** : LTS active jusqu'au 2027-10-20, fin de vie le 2029-04-30 ([calendrier Node.js](https://nodejs.org/en/about/previous-releases)). Node est un outil de build, jamais embarqué dans le binaire distribué.

**Pour monter** : `devEngines.runtime` et le tag `node` de `demo/Dockerfile` montent ensemble (`test_demo_image_coherence.py`). Dependabot ne monte pas `devEngines.runtime` (dependabot-core#13722) : montée à la main. Prochaine bascule : Node 28 (calendrier nodejs/Release).

### pnpm

**Pourquoi cette version** : dernière majeure. La dernière 11.x, `11.28.8`, est maintenue jusqu'au 2027-04-30 (`SECURITY.md` de pnpm). La CI reste sur `pnpm/setup` : `pnpm/action-setup` annonce pnpm 12 depuis la v6.1.0 mais `pnpm.cmd` n'y est pas reconnu sous PowerShell Windows (action-setup#291, ouverte).

**Pour monter** : `devEngines.packageManager` (puis `pnpm install` pour le lockfile) et `PNPM_VERSION` de `demo/Dockerfile` montent ensemble (`test_demo_image_coherence.py`). Non vérifié : le cache pnpm fonctionne sur le runner Windows.

### PrimeNG et PrimeIcons

**Pourquoi cette version** : ligne 22 sous Community License, paquet d'icônes compris ([ADR-003](adrs/003-primeng-community-license.md)). Le dépôt public `primefaces/primeng` ne porte plus que la lignée MIT 21.x, le code des 22.x vit dans `primefaces/primeng-nextchapter`, privé. `primefaces/primeicons` est archivé. Le paquet CSS `primeicons` (MIT jusqu'à la 7.0.0) n'est pas ajouté : les composants SVG suffisent.

**Breaking changes** (bugs ouverts) : l'état actif d'un onglet ne se synchronise pas avec `routerLink` (#17563, #17505, #11999). L'onglet se dérive de l'URL ([ARCHITECTURE.md § Navigation](ARCHITECTURE.md#navigation)).

**Pour monter** :
- La clé de licence ne couvre que les versions publiées avant son expiration : `providePrimeNG` compare la date de sortie gravée dans la version (`RELEASE_DATE`) à l'échéance de la clé. Au-delà comme sans clé (build local sans `PRIMENG_LICENSE_KEY`), le bandeau « Invalid PrimeUI License » s'affiche. La [Community License](https://primeui.dev/licenses/community) vaut 12 mois, renouvelable gratuitement, avec 30 jours de grâce.
- Vérifier qu'un détail déplié reste visible dans la liste du run en défilant dans les deux sens : il repose sur un comportement non documenté du scroller ([knowledges/primeng.md § Détail déplié sous une ligne virtualisée](knowledges/primeng.md#détail-déplié-sous-une-ligne-virtualisée)).
- L'effet de `p-tablist` instancie `ResizeObserver` dans un `setTimeout`, absent de jsdom (jsdom/jsdom#3368). Le stub de `app.component.spec.ts` reste en place, sinon `just test-ui` échoue sur une erreur hors test, tous les tests verts.
- Non vérifié : la table à scroll virtuel tient 100 lignes sans dégradation à 1024×700.

### @sentry/angular

**Breaking changes** :
- v11 : `dataCollection` remplace `sendDefaultPii` et son absence collecte tout.
- 11.9.0 : catégorie `mcp` ajoutée. Le type `satisfies ClosedDataCollection` casse le build tant qu'une nouvelle catégorie n'est pas fermée.

**Pour monter** : `browserTracing` et `replay` sont opt-in, ne pas les ajouter. Sentry ne déclare rien sur le zoneless : l'`ErrorHandler` ne dépend pas de Zone.js, `sentry-javascript#8983` (stabilisation de `NgZone` bloquée) ne vaut qu'avec `browserTracingIntegration`. `httpContextIntegration` envoie l'URL complète, donc la route interne (`tauri://localhost/...`) : `beforeSend` la retire si besoin.

### Vitest

**Pourquoi cette version** : runner par défaut du CLI Angular 22.

**Breaking changes** (v5) : `clearMocks` vaut `true` par défaut.

**Pour monter** :
- `maxWorkers` (`vitest-base.config.mts`) est bien appliqué par le builder : sur 12 specs d'1,5 s, 22 s avec 1 worker, 11,6 s avec 2, 8,7 s avec 4.
- `isolate: false`, défaut du builder, est validé sur 1105 tests par un run en ordre fixe et quatre runs en `sequence.shuffle: true`, après correction de `preferences.service.spec.ts` ([rules/angular/tests.md](../.claude/rules/angular/tests.md)).
- `vitest doctor` n'est pas utilisable : hors du builder, les specs Angular ne se compilent pas.

## Partagé / Infrastructure

### Tauri v2

**Pour monter** :
- MSRV : 1.92 pour `tauri` et `tauri-build`, 1.94 pour `tauri-plugin-dialog` 2.9.0, 1.90 pour les autres plugins installés. `rust-version` de `src-tauri/Cargo.toml` suit la plus haute : en dessous, cargo garde en silence des versions plus anciennes (Tauri reste en 2.12).
- Non vérifié : une pochette du dossier de cache s'affiche dans la webview via `convertFileSrc()`, l'installeur NSIS se désinstalle proprement.

### Plugins officiels Tauri v2

**Pourquoi cette version** : tous exigent `tauri` en `^2.12`, `dialog` en `^2.13`. `tauri-plugin-fs` n'est pas déclaré : il reste dans `Cargo.lock` comme transitive de `tauri-plugin-dialog`.

**Breaking changes** :
- `updater` 2.11.0 : `downloadAndInstall` gagne `restartAfterInstall`, vraie par défaut. L'installeur relance l'application, sans plugin `process`.
- `shell`, à connaître : [plugins-workspace#2418](https://github.com/tauri-apps/plugins-workspace/issues/2418) (« program not allowed on the configured shell scope » malgré une capability correcte, `name` déclaré différent de celui du JS), [plugins-workspace#687](https://github.com/tauri-apps/plugins-workspace/issues/687) (arguments dynamiques du JS ignorés au profit de ceux de la configuration, correction non vérifiée).

**Pour monter** : `tauri-plugin-prevent-default` (tiers, sans paquet npm) garde les flags de `src-tauri/src/lib.rs`. Son jeu par défaut coupe `Shift+Tab` et `browser_accelerator_keys(false)` coupe le zoom clavier.

### Rust

**Pourquoi cette version** : la 1.99.1 corrige une miscompilation des `bool` de retour FFI sur x86_64.

**Pour monter** : dans une PR dédiée, par `rust-toolchain.toml`.

### GitHub Actions

**Pourquoi cette version** : images de runner figées, jamais `-latest` : `windows-latest` est passé de Windows Server 2022 à Windows Server 2025 avec Visual Studio 2026. Chaque action est épinglée sur le SHA de son tag, qui porte le numéro en commentaire (`.github/`).

**Pour monter** : la documentation ne confirme pas la présence de WebView2 sur l'image `windows-2025` (l'application construite en CI s'ouvre).

### release-please

**Pour monter** : le flux `develop` → `main` n'est documenté nulle part côté release-please, qui raisonne sur une seule branche (`target-branch`). Il marche sans réglage, le squash-merge de la PR étant un commit ordinaire de `main`. Chaînage du build : [PRODUCTION.md § Pipelines](PRODUCTION.md#pipelines).

### Dependabot

**Breaking changes** (bugs ouverts) : avec `devEngines.packageManager`, `pnpm-lock.yaml` compte [deux documents YAML](https://pnpm.io/lockfile), le premier portant la résolution de pnpm (`packageManagerDependencies`). Le graphe de dépendances GitHub ne lit que le premier : les alertes de sécurité npm sont non fiables (dependabot-core#15904, ouverte), `just audit-ui` en CI prend le relais ([PRODUCTION.md § Dépendances](PRODUCTION.md#dépendances)). Les PR de mise à jour fonctionnent.

**Pour monter** : ce que le bot ne monte pas et le piège `minimumReleaseAge` sur une PR fraîche sont dans [PRODUCTION.md § Composants applicatifs](PRODUCTION.md#composants-applicatifs). Non vérifié : `pnpm install --frozen-lockfile` passe sur une PR Dependabot fraîche, le graphe de dépendances liste les dépendances d'`uv`, de `cargo`, de `npm` et de `github-actions`.

### Images Docker de la démo

**Pourquoi cette version** : `nginx-unprivileged` tourne en UID 101 et porte `wget` (busybox), qu'emploie le healthcheck de `demo/compose.yaml`. L'ancien nom `nginxinc/nginx-unprivileged` n'est plus maintenu.

# Contraintes croisées

| Entre | Contrainte | Conduite à tenir |
|-------|------------|------------------|
| Angular et TypeScript | Angular 22 exige `>=6.0.0 <6.1.0`. `typescript-eslint` `8.74.0` déclare `<6.1.0` | `typescript` en `~6.0.3` |
| Angular et PrimeNG | Peers `@angular/*` et `cdk` en `^22.1.0`, pas `22.x` | Ne pas redescendre sous 22.1. Déclarer `@angular/cdk`, qu'aucun autre paquet ne tire |
| PrimeNG et PrimeIcons | `@primeicons/angular` est une dépendance directe de PrimeNG mais pnpm isole | La déclarer quand même |
| `tauri` et `@tauri-apps/api`, `@tauri-apps/cli`, plugins | `tauri build` refuse un paquet npm et une crate de mineures différentes. La CI des PR ne le lance jamais, Dependabot monte les deux côtés par deux PR | Mineure partagée, plugins au numéro près : `test_the_tauri_crates_and_their_npm_packages_are_aligned` |
| Tauri et PyInstaller | `externalBin` ne prend qu'un exécutable, `--onedir` produit aussi `_internal/` | `bundle.resources` en forme objet ([rules/tauri/sidecar.md](../.claude/rules/tauri/sidecar.md)). `resolveResource()` n'y sert à rien, le bootloader cherche à côté de l'exécutable |
| keyring et PyInstaller | Backends découverts par entry points : `No recommended backend was available` sur le seul binaire figé | `keyring.set_keyring(WinVaultKeyring())`, jamais `PYTHON_KEYRING_BACKEND`, métadonnées et hidden imports dans `sidecar/tagger.spec` |
| sentry-sdk et PyInstaller | Intégrations importées par `importlib`, `init()` n'intercepte pas `ImportError` | Hook de `pyinstaller-hooks-contrib`, `init()` protégé (`core/observability.py`), lacune de la 3.0 en § sentry-sdk |
| httpx2 et `respx`, `pytest-httpx` | Aucun mock ne supporte `httpx2` (`respx` exige `httpx>=0.25.0`, `pytest-httpx` `httpx==0.28.*`, respx#317 et pytest-httpx#239 ouvertes) | `MockTransport` natif injecté par `transport` |
| uv et PyInstaller | Aucune source officielle ne documente PyInstaller avec un interpréteur géré par uv, hook `pydantic` compris | Validé par le build CI après `uv sync --locked` et sur le binaire figé ([PRODUCTION.md § Checklist Distribution](PRODUCTION.md#checklist-distribution)) |

# Montées Bloquées (état au 2026-12-10)

| Paquet | Actuel | Disponible | Blocage | Levée attendue |
|---|---|---|---|---|
| TypeScript | `6.0.3` | `7.0.2` | `@angular/compiler-cli` 22.3.2 et `typescript-eslint` 8.74.0 déclarent `typescript: <6.1`. TS 7.0 (compilateur natif) n'a pas d'API programmatique, annoncée pour 7.1 (microsoft/TypeScript#63703) : build et lint cassent. Élargissement fermé `not planned` (angular/angular#69704 : « Supporting TS 7.0, requires a major refactoring of our compiler »). Aucune TS 6.1 ne sortira (blog TypeScript, décembre 2025) | TS 7.1 stable avec son API, puis Angular et typescript-eslint (typescript-eslint#10940, PR #12803, sans version annoncée) déclarant TS 7 en `peerDependencies`. Angular 23 attendu vers juin 2027. Retirer alors l'`ignore` de `dependabot.yml` |
| Python | `3.14.10` | `3.15` | Aucun blocage technique identifié : décision du projet tant que l'écosystème 3.15 n'est pas mûr | Écosystème 3.15 mûr, vers la 3.15.2 |
| jsdom | `30.1.3` | `31.1.0` | Trois tests de focus initial des dialogues (`update-dialog`, `resume-dialog`) échouent sous `31.0.0` et `31.0.1` (`document.activeElement` reste hors du dialogue) et passent sous `30.1.3`. La 31 réécrit le moteur CSS et déplace le focus d'un élément devenu non focusable (notes de version 31.0.0). Cause exacte non isolée, `31.1.0` non essayée (sous le délai d'adoption de `pnpm-workspace.yaml`) | Correctif jsdom ou adaptation des specs de focus. Retirer alors l'`ignore` de `dependabot.yml` |
| @sentry/cli | `3.8.2` | `4.8.0` | Aucun blocage technique identifié : non tentée, la 4.x est sous le délai d'adoption de `pnpm-workspace.yaml`. Le paquet portait la dépréciation « Use the sentry package instead » en 3.8.2 et 4.0.0, absente de la 4.8.0 | Délai écoulé : lire le changelog 4.0.0 puis monter |
