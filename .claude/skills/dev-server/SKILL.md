---
name: dev-server
description: Démarre et arrête l'environnement de développement de techno-tagger (fenêtre Tauri, webview Angular seule, ou sidecar en CLI). À utiliser quand l'utilisateur demande de lancer, redémarrer ou arrêter l'application.
allowed-tools: Bash(just dev), Bash(just dev-ui), Bash(just dev-demo), Bash(just dev-sidecar), Bash(just demo*), Bash(just logs*), Bash(just stop), Bash(just stop-ui), Bash(just stop-demo), Bash(just stop-app)
---

# dev-server - Démarrage local

Ta mission est de démarrer ou d'arrêter l'environnement de développement, en choisissant la bonne recette selon ce que l'utilisateur veut réellement observer.

## Recettes

| Recette | Ce qu'elle lance | Quand la choisir |
|---------|------------------|------------------|
| `just dev` | Angular + fenêtre Tauri | Vérifier l'application complète, y compris ce qui passe par les plugins Tauri |
| `just dev-ui` | Webview Angular seule, dans le navigateur (port `UI_PORT` du Justfile) | Travailler sur l'interface pure. Aucune API Tauri n'est disponible : dialogues, store et sidecar échouent |
| `just dev-demo` | Démo web dans le navigateur (build `demo`, port `DEMO_PORT`), sans Tauri ni sidecar | Travailler sur le shell de démo et le rejeu du scénario enregistré |
| `just dev-sidecar` | Sidecar Python en CLI | Tester le protocole NDJSON en injectant des commandes sur stdin, sans lancer d'interface |
| `just demo` | Bibliothèque de démonstration construite hors du dépôt (arguments transmis à `demo.py`) | Piloter l'application à la main sur des données fictives |
| `just logs` | Log de `dev-ui` et de `dev-demo` | Lire la sortie du serveur détaché (`-f` pour suivre) |
| `just stop` | Arrête tout | Libérer le port et tuer les process restants |
| `just stop-ui` / `just stop-demo` / `just stop-app` | Arrêt ciblé | Ne tuer qu'une partie. `stop-app` n'existe que sous Windows (`taskkill`) : sous Linux, `just stop` ne ferme pas la fenêtre Tauri |

## Workflow

1. **Lancer** : `just dev-ui` et `just dev-demo` au premier plan, avec un timeout de 3 min (la recette attend jusqu'à 120 s que le port réponde, puis rend la main). `just dev` (app desktop) garde la main tant que la fenêtre vit : `run_in_background: true`.
2. **Vérifier le démarrage** : la recette échoue avec la fin du log si le serveur ne démarre pas. `just logs` lit le log.
3. **Rendre l'URL ou l'état** à l'utilisateur, sans commenter davantage.

## Règles

- **`just dev` exige le binaire du sidecar** dans `src-tauri/binaries/`. Sans lui, Tauri échoue sur `externalBin` avant même de compiler. `just check` le signale.
- **Ne jamais enchaîner un `just stop` juste après un `just dev`** pour « vérifier » : le démarrage prend plusieurs secondes et l'arrêt tuerait le process en cours de compilation.
- **Un seul `just dev` à la fois** : l'application est en instance unique, un second lancement redonne le focus au premier au lieu d'ouvrir une fenêtre.
- Le mode développement ne prouve rien sur deux pièges qui n'existent qu'en distribution, cf. `CLAUDE.md` § Gotchas.
