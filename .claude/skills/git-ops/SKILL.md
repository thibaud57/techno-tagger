---
name: git-ops
description: Applique les conventions git de techno-tagger (branches, messages de commit, versionnement). À utiliser pour créer une branche ou écrire un message de commit.
disable-model-invocation: true
allowed-tools: Bash(git *), Bash(gh *)
---

# git-ops - Conventions git

Ta mission est de respecter le flux de branches et le format de commits dont dépend toute la chaîne de release.

## Flux

Types de commit et nommage des branches : convention Git commune (CLAUDE.md user § Git & intégration).

Flux normal : `<type>/<slug>` → `develop` → `main` → tag `vX.Y.Z` → build → Release. Hotfix : `hotfix/<slug>` → `main`.
Avant et après un tag : `docs/PRODUCTION.md` § Checklist Release.

## Opérations

### Messages de commit

Format `<type>(<scope>): <description>`. Scopes : `docs/PRODUCTION.md` § Convention Commits.

`feat!` est réservé à un schéma de rapport ou de plan de run incompatible (cf. `docs/PRODUCTION.md` § Versioning).

## Règles

- **Ne jamais bumper une version à la main** dans `package.json`, `Cargo.toml` ou `pyproject.toml` : le manifest de release-please reprend la main au run suivant.
