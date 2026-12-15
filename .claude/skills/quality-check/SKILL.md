---
name: quality-check
description: Lance les gates qualité de techno-tagger (lint, typage, tests, build) sur les trois zones du dépôt. À utiliser avant un commit, avant une PR, ou quand l'utilisateur demande de vérifier que tout passe.
allowed-tools: Bash(just build*), Bash(just lint*), Bash(just format*), Bash(just typecheck*), Bash(just test*), Bash(just audit*), Bash(just pytest*), Bash(just ui*), Bash(just smoke-sidecar)
---

# quality-check - Gates qualité

Ta mission est de faire tourner les mêmes gates que la CI, et de rapporter ce qui casse sans le minimiser.

## Recettes

| Zone | Lint | Format | Typage | Tests | Audit |
|------|------|--------|--------|-------|-------|
| `src/` (Angular) | `just lint-ui` | `just format-ui` | `just typecheck-ui` | `just test-ui` | `just audit-ui` |
| `sidecar/` (Python) | `just lint-sidecar` | `just format-sidecar` | `just typecheck-sidecar` | `just test-sidecar` | `just audit-sidecar` |
| `src-tauri/` (Rust) | `just lint-tauri` | `just format-tauri` | inclus dans le lint | aucun test | aucun (`cargo audit` exige une installation à part) |

Agrégats : `just lint`, `just format`, `just typecheck`, `just test`, `just audit`, tous en `[parallel]`. Tests ciblés, sans couverture ni workers, hors de l'agrégat `test` : `just pytest <fichier, dossier ou -k motif>` (sidecar, chemins relatifs à `sidecar/`) et `just ui --include <chemin ou glob>` (webview, chemins relatifs à la racine). Build : `just build-ui`, `just build-demo`, `just build-sidecar`, `just build`. `just smoke-sidecar` se lance après `just build-sidecar`. `just lint-workflows` fait partie de l'agrégat `lint`, sans zone de code propre.

## Niveaux de vérification

Niveaux définis dans le CLAUDE.md user § Tests. Recettes de ce projet :

| Niveau | Recettes |
|--------|----------|
| Ciblé | `just pytest <chemins>` (sidecar), `just ui --include <chemins>` (webview) |
| Léger | Lint et typage des zones touchées (`just lint-<zone>`, `just typecheck-<zone>`), puis `just pytest` et `just ui` sur les domaines modifiés ; `just lint-workflows` si `.github/` change ; `just build-ui` si la webview change ; `just build-demo` si `src/demo/` ou le code de la démo change ; `just build-sidecar` puis `just smoke-sidecar` si le sidecar change ses dépendances, son `.spec` ou un import dynamique ; `just pytest tests/integration/test_demo_scenario.py` si une réponse du sidecar change |
| Complet | `just build-sidecar` d'abord (cf. § Règles), puis `just lint`, `just typecheck`, `just test`, `just build-ui`, `just build-demo`, `just smoke-sidecar`. L'image de démo reste à la CI |

## Surfaces partagées

- `sidecar/src/tagger/protocol.py` et `src/app/core/sidecar/protocol.ts` : contrat NDJSON entre sidecar et webview, miroir gardé à la main
- `sidecar/src/tagger/core/` : code commun importé par chaque domaine du sidecar
- `sidecar/tests/helpers/`, `sidecar/tests/conftest.py`, `sidecar/tests/fixtures/` : doubles, builders et fixtures des tests du sidecar
- `src/testing/` : doubles et fixtures des specs de la webview
- `src/demo/` : scénario et pochettes générés par `just record-demo`, rejoués par la démo web
- `Justfile`, `.github/` : recettes et CI
- `sidecar/pyproject.toml`, `sidecar/uv.lock`, `package.json`, `pnpm-lock.yaml`, `src-tauri/Cargo.toml`, `src-tauri/Cargo.lock` : dépendances et configuration des outils
- `sidecar/tagger.spec`, `sidecar/build.py`, `angular.json`, `vitest-base.config.mts`, `tsconfig*.json`, `src-tauri/tauri.conf.json`, `src-tauri/capabilities/` : build, tests et packaging des trois zones

## Workflow

1. **Cibler la zone touchée** plutôt que tout lancer : un changement Python n'a pas besoin du lint Angular.
2. **Lint, puis typage, puis tests**, dans cet ordre : une erreur de typage rend souvent l'échec de test illisible.
3. **Rapporter chaque échec avec sa sortie**, jamais un résumé rassurant : ne jamais annoncer que tout passe sans avoir lu la sortie de chaque commande.

## Règles

- **`just build-sidecar` reconstruit le binaire du sidecar**, artefact jamais commité : à relancer après chaque clone et chaque changement du code Python ou de ses dépendances. `just lint-tauri` et `just build` l'exigent, Tauri validant `externalBin` dès la compilation.
- **Le seuil de couverture de 80 % vit dans `just test-sidecar`**, pas dans `addopts`. Lancer `just pytest tests/unit/test_x.py` pendant le développement n'applique pas le seuil, et c'est voulu.
- **Les agrégats entrelacent la sortie des trois zones**, ligne à ligne. La ligne `error: recipe X failed` de fin nomme la zone fautive et son code de retour est celui de `just`. Pour une sortie lisible, lancer la recette ciblée.
- **`lint` vérifie, `format` réécrit** : un échec de lint sur le formatage se corrige par `just format`, jamais en éditant à la main ce que le formateur produit.
- **`audit` ne fait pas partie de l'enchaînement par défaut** : à lancer sur demande, non bloquant en CI (cf. `docs/PRODUCTION.md` § Dépendances).
- **`test_re_recording_yields_the_committed_demo_folder` rouge** : un changement du sidecar, ou une montée d'une de ses dépendances, a modifié une réponse enregistrée, que le message nomme. Lancer `just record-demo` (Windows seulement), relire le diff de `src/demo/`, puis le commiter avec le changement, dans la PR Dependabot elle-même le cas échéant (cf. `docs/adrs/023-demo-web-par-rejeu.md`). Jamais éditer `src/demo/` à la main.
- **Ne jamais corriger un échec de lint par une désactivation de règle** sans avoir compris ce qu'elle signale. `S607`, `TC002` et consorts pointent des choses réelles.
- La CI rejoue ces recettes par zone. Seule l'image de démo (job `demo-image`) lui est propre : un build Docker sans recette locale.
