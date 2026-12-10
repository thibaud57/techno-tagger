---
title: "Tauri v2 — Coquille desktop et pont vers le sidecar"
version: "2.13.0"
description: "Référence technique pour Tauri v2 : sidecar, capabilities et permissions, plugins officiels, asset protocol, updater et configuration de fenêtre."
date: "2026-12-10"
keywords: ["tauri", "desktop", "sidecar", "capabilities", "permissions", "updater", "asset-protocol"]
scope: ["docs"]
technologies: ["Rust", "Angular", "PyInstaller", "Python"]
---

# Description

Framework desktop qui empaquette une webview système et un binaire Rust. Ici, Tauri est une **coquille** : il affiche l'interface Angular, ouvre les dialogues natifs, persiste les préférences et surtout lance le sidecar Python avec lequel il échange en NDJSON (cf. [ADR-001](../adrs/001-coquille-desktop-tauri.md) et [ADR-005](../adrs/005-sidecar-python-protocole-ndjson.md)).

Aucune logique métier ne vit côté Rust : le calcul des scores, la construction des requêtes et l'écriture des tags sont dans le sidecar.

Versions du projet au 2026-12-10 (cf. [VERSIONS.md](../VERSIONS.md)) : crate `tauri` 2.13.0, `tauri-build` 2.8.0, `@tauri-apps/cli` 2.13.0, `@tauri-apps/api` 2.13.0. **Les patchs sont libres, pas la mineure** : `tauri build` refuse un paquet npm et une crate de mineures différentes, `@tauri-apps/api` face à `tauri` comme chaque plugin face au sien. Depuis la 2.13, `tauri` et `tauri-build` exigent Rust 1.92 et `tauri-plugin-dialog` 2.9.0 Rust 1.94, le plus haut étant porté par le `rust-version` de `src-tauri/Cargo.toml`.

---

# Concepts Clés

## Sidecar : déclaration et nommage

### Description

Un sidecar est un binaire externe embarqué dans le bundle. Il se déclare dans `bundle.externalBin` et le fichier sur disque doit porter le **target triple** en suffixe, que Tauri retire à l'exécution.

### Exemple

```json
// src-tauri/tauri.conf.json
{
  "bundle": {
    "externalBin": ["binaries/tagger"]
  }
}
```

```
# Le fichier réellement produit par PyInstaller doit s'appeler :
src-tauri/binaries/tagger-x86_64-pc-windows-msvc.exe

# Obtenir le triple de la machine :
rustc --print host-tuple
```

### Points Importants

- **Le chemin de `externalBin` est relatif à `src-tauri/tauri.conf.json`**, pas à la racine du projet
- **Le suffixe target triple est obligatoire sur le fichier, et absent de l'appel** : `sidecar("tagger")` côté code, `tagger-x86_64-pc-windows-msvc.exe` sur disque. Un binaire nommé sans suffixe est introuvable au lancement, avec une erreur peu explicite
- `app.shell().sidecar("tagger")` attend **le nom déclaré, jamais un chemin complet**
- Le script de build du sidecar doit donc renommer la sortie PyInstaller avec le triple avant que `tauri build` ne passe

---

## `spawn()` et non `execute()`

### Description

Deux façons de lancer un sidecar. `execute()` est bloquant et rend la sortie complète une fois le process terminé. `spawn()` est asynchrone, rend un `Receiver<CommandEvent>` plus un `Child`, et permet de lire `stdout` ligne par ligne tout en écrivant sur `stdin`.

Le protocole du projet étant un flux continu sur un process long, **seul `spawn()` convient**.

### Exemple

```rust
let sidecar = app.shell().sidecar("tagger")?;
let (mut rx, mut child) = sidecar.spawn()?;

while let Some(event) = rx.recv().await {
    if let CommandEvent::Stdout(line_bytes) = event {
        let line = String::from_utf8_lossy(&line_bytes);
        // 1 ligne = 1 événement NDJSON à réémettre vers la webview
    }
}

// Commande de l'UI vers le sidecar
child.write(b"{\"type\":\"start_tagging\"}\n")?;
```

### Points Importants

- **`execute()` ne conviendrait pas** : il attend la fin du process, donc aucune barre de progression et aucun arbitrage en cours de run
- `CommandEvent` distingue `Stdout`, `Stderr`, `Terminated` et `Error` : le sidecar écrit ses événements sur `stdout` et ses logs sur `stderr`, ce qui rend le tri trivial
- **Une ligne `stdout` = un événement NDJSON.** Le découpage en lignes est fait par Tauri, pas à refaire
- Le mode `--onefile` de PyInstaller a une limite documentée : `Process.kill()` ne cible que le PID du bootloader, pas le process Python réel (cf. [pyinstaller.md](pyinstaller.md))

---

## Capabilities et permissions

### Description

Contrairement à Tauri v1 où toutes les commandes IPC étaient accessibles, **v2 exige un octroi explicite des commandes de plugin** par fichier de capability. Les commandes d'application, elles, restent autorisées tant qu'aucun manifeste d'app (`permissions/*.toml`) ne les déclare. Tous les fichiers de `src-tauri/capabilities/` sont actifs par défaut.

### Exemple

```json
// src-tauri/capabilities/default.json
{
  "identifier": "default",
  "windows": ["main"],
  "permissions": [
    "core:default",
    {
      "identifier": "shell:allow-spawn",
      "allow": [{ "name": "binaries/tagger", "sidecar": true }]
    },
    "dialog:allow-open",
    "store:default",
    "os:allow-locale",
    "opener:allow-open-path",
    "updater:default"
  ]
}
```

### Points Importants

- **`shell:allow-spawn` et non `shell:allow-execute`** : la permission suit la méthode réellement appelée. Accorder `allow-execute` sans l'utiliser élargit la surface pour rien
- **`"sidecar": true` restreint au binaire déclaré** : aucune commande arbitraire n'est autorisée, même avec le plugin `shell` actif
- Le champ `windows` restreint la capability à une fenêtre nommée, `platforms` à un OS
- **Un appel sans permission déclarée échoue côté frontend**, souvent sans message clair : c'est la première piste quand une API Tauri « ne fait rien »
- Un tableau `args` avec validateurs regex permet de whitelister les arguments passés au sidecar

---

## Plugins retenus par le projet

### Description

Huit plugins officiels couvrent les besoins natifs. Chacun a sa crate Rust et son paquet npm, **strictement alignés en version plugin par plugin** (cf. [VERSIONS.md](../VERSIONS.md#2-plugins-officiels-tauri-v2)).

### Exemple

| Plugin | Usage dans le projet |
|---|---|
| `shell` | Lancement du sidecar via `spawn()`, permission restreinte au binaire |
| `dialog` | Sélection des dossiers source et destination, et du fichier de playlist |
| `fs` | Accès aux chemins choisis, périmètre restreint |
| `store` | Préférences : langue, seuils, mode copie/déplacement, signal sonore |
| `os` | Lecture de la locale système au premier lancement (`locale()`, BCP-47) |
| `opener` | Ouverture du dossier de logs, liens vers la fiche source |
| `single-instance` | Un second lancement donne le focus à la fenêtre existante |
| `updater` | Vérification du manifeste au démarrage, installation signée |
| `prevent-default` | Plugin tiers (6.x, exige `tauri` 2.12) : coupe le rechargement et le menu contextuel en release |

### Points Importants

- **`single-instance` doit être le premier plugin enregistré** dans le builder, avant tout autre `.plugin()`. Enregistré plus loin, il ne fonctionne pas de façon fiable
- **Ouvrir un chemin ou une URL relève de `opener`, plus de `shell`** en v2. La permission `shell` du projet étant `allow-spawn` restreinte au sidecar, elle ne couvre ni l'un ni l'autre
- **Le `store` n'est pas lisible depuis Python** : une préférence que le sidecar doit connaître lui est transmise par une commande NDJSON, jamais lue dans le fichier. L'URL de l'API, elle, est une constante du sidecar (ADR-012, note du 2026-09-19)
- **Un rechargement de la webview relance le sidecar sans arrêter le précédent** : l'initializer rejoue `Command.sidecar().spawn()` et l'ancien process vit jusqu'à la fermeture de l'application. `tauri-plugin-prevent-default` coupe `Flags::RELOAD | Flags::CONTEXT_MENU` en release, jamais son jeu par défaut qui coupe aussi `Shift+Tab`
- Le plugin `os` rend un tag BCP-47 complet (`fr-FR`) : extraire les deux premières lettres pour choisir la langue

---

## Asset protocol : afficher les pochettes du cache

### Description

La webview ne peut pas lire un fichier du disque par un chemin nu. L'asset protocol expose un périmètre choisi derrière un schéma `asset:`, et `convertFileSrc()` traduit un chemin absolu en URL consommable.

C'est ce qui évite de transporter les pochettes en base64 dans le flux NDJSON.

### Exemple

```json
// src-tauri/tauri.conf.json
{
  "app": {
    "security": {
      "assetProtocol": {
        "enable": true,
        "scope": ["$APPLOCALDATA/cache/artworks/**"]
      },
      "csp": "default-src 'self'; connect-src 'self' ipc: http://ipc.localhost https://*.ingest.de.sentry.io; img-src 'self' asset: http://asset.localhost blob: data:; style-src 'self' 'unsafe-inline'"
    }
  }
}
```

```typescript
import { convertFileSrc } from '@tauri-apps/api/core';

const artworkUrl = convertFileSrc(event.artwork_path); // asset://localhost/...
```

### Points Importants

- **La CSP doit autoriser `asset:` et `http://asset.localhost`**, sinon la webview refuse l'image sans erreur réseau visible
- **Poser une CSP oblige à déclarer `connect-src`** : l'IPC v2 passe par un `fetch()` sur `http://ipc.localhost` (`scripts/ipc-protocol.js`), que `default-src 'self'` refuse. Sans lui, `invoke()` est bloqué, pas seulement les appels réseau
- **Y ajouter l'hôte d'ingestion Sentry** (`https://*.ingest.de.sentry.io`), sinon aucun crash de la webview ne part
- **`style-src 'self' 'unsafe-inline'` est nécessaire dès qu'un composant injecte son style à l'exécution** (le thème PrimeNG le fait) : Tauri n'ajoute de nonce qu'aux balises portant ses jetons `__TAURI_STYLE_NONCE__`, absents d'un build Angular, et ne hashe que les fichiers `.js` / `.mjs`
- Un gestionnaire d'événement en attribut (`onload="…"`) n'est débloquable par aucune directive quand un hash est présent sur `script-src` : il faut le supprimer côté frontend
- **`deny` prime sur `allow`** dans le scope : un chemin listé des deux côtés est refusé
- Restreindre le scope au dossier de cache, jamais à l'ensemble du disque : c'est ce qui empêche la webview de lire la bibliothèque musicale de l'utilisateur
- Le cache étant jetable (cf. [ADR-013](../adrs/013-cache-disque-jetable.md)), une pochette peut disparaître entre l'événement et l'affichage : prévoir un fallback visuel

---

## Updater et artefacts signés

### Description

L'updater vérifie un manifeste au démarrage, télécharge et installe une mise à jour **signée**. La signature n'est pas désactivable.

### Exemple

```json
{
  "bundle": { "createUpdaterArtifacts": true },
  "plugins": {
    "updater": {
      "pubkey": "<clé publique en clair>",
      "endpoints": ["https://<host>/{{target}}/{{arch}}/{{current_version}}"],
      "requireSignedVersion": true,
      "windows": { "installMode": "passive" }
    }
  }
}
```

```bash
# Génération de la paire de clés, une fois pour toutes
tauri signer generate -w ~/.tauri/techno-tagger.key
```

### Points Importants

- **La clé privée ne va jamais dans le dépôt** : variable d'environnement au moment du build en CI
- **Build local en `--no-sign`** (CLI 2.9+) : avec `createUpdaterArtifacts: true` et une `pubkey`, `tauri build` exige la clé privée. `just build` saute la signature de l'updater, la CI signe avec les secrets
- Le manifeste requiert `version`, `platforms.<target>.url` et `platforms.<target>.signature` ; `notes` et `pub_date` sont optionnels
- **Sous Windows, l'application se ferme automatiquement avant l'installation** : un run en cours serait interrompu, d'où l'installation réservée au moteur au repos
- `installMode: "passive"`, le défaut, évite l'assistant d'installation à chaque mise à jour
- **`requireSignedVersion: true`** (plugin 2.12) : la réponse de l'endpoint n'est pas signée, ce flag rejette celle dont la version diffère de celle inscrite dans la signature, et ferme ainsi le downgrade vers une ancienne release authentique. `check()` n'accepte plus `allowDowngrades` depuis le webview, le réglage vit dans `plugins.updater`
- **`bundle.windows.allowDowngrades` (défaut `true`) est un second verrou, distinct du précédent** : il pilote l'installeur et non l'updater. À `false`, l'installeur NSIS refuse d'écraser une version plus récente en mode silencieux, passif et update, donc dans le mode `passive` de l'updater. Les 2.12.3 (2026-10-10) et 2.12.5 (2026-10-21) ont corrigé ce blocage, d'abord inopérant en silencieux puis face à une installation faite par MSI ([notes 2.12.3](https://github.com/tauri-apps/tauri/releases/tag/tauri-v2.12.3), [2.12.5](https://github.com/tauri-apps/tauri/releases/tag/tauri-v2.12.5)). Non posé dans ce projet au 2026-10-27

---

## Configuration de la fenêtre

### Description

Le dimensionnement vit dans `tauri.conf.json` et s'applique à chaque démarrage. Le plancher vient du jeu de colonnes de la liste d'un run (cf. [DESIGN.md § Layout](../DESIGN.md#-layout--espacement)).

### Exemple

```json
{
  "app": {
    "windows": [{
      "title": "techno-tagger",
      "width": 1280, "height": 800,
      "minWidth": 1024, "minHeight": 700,
      "resizable": true,
      "decorations": false
    }]
  }
}
```

```html
<!-- Barre de titre maison : chaque element qui doit deplacer la fenetre porte l'attribut -->
<div class="titlebar" data-tauri-drag-region>
  <span data-tauri-drag-region>App</span>
  <button (click)="appWindow.minimize()">–</button>
</div>
```

### Points Importants

- **La taille n'est pas mémorisée entre deux lancements** : un agrandissement est perdu à la fermeture. Le plugin `window-state` corrigerait ça, il n'est pas retenu au MVP
- `resizable: true` sans plafond : l'agrandissement est libre, seul le plancher est contraint
- Le mode sombre est posé côté webview (classe sur `<html>` plus `darkModeSelector` PrimeNG), pas par Tauri
- **`decorations: false`** (choix du 2026-10-22) : la barre d'onglets tient lieu de barre de titre. Sous Windows, le redimensionnement par les bords et l'ombre restent ; le menu d'agencement au survol d'« agrandir » disparaît
- `data-tauri-drag-region` ne vaut que pour l'élément qui le porte, pas pour ses enfants : le poser sur chaque zone vide, jamais sur un contrôle
- Le déplacement exige `core:window:allow-start-dragging`, le double-clic qui agrandit `core:window:allow-internal-toggle-maximize`, les boutons `allow-minimize`, `allow-toggle-maximize` et `allow-close`. `close()` passe par `onCloseRequested`, donc par la garde de sortie, à l'inverse de `destroy()`

---

# Commandes Clés

## Développement et build

### Description

Le cycle courant. `beforeDevCommand` et `beforeBuildCommand` déclenchent le build Angular, mais **jamais celui du sidecar** : il faut l'avoir produit avant.

### Syntaxe

```bash
pnpm tauri dev                  # build front + app en hot-reload Rust
pnpm tauri build --no-sign      # build front + release + installeurs, sans signer l'updater (cf. just build)
pnpm tauri build --debug --no-sign  # même chose, symboles conservés
pnpm tauri bundle               # installeurs seuls, sans recompiler
pnpm tauri info                 # versions crates/plugins, diagnostic de mismatch
```

### Points Importants

- **`tauri build` échoue si le sidecar n'est pas présent au bon nom** : le construire d'abord (`uv run python build.py`)
- **Aucune cross-compilation** : les artefacts Windows exigent un runner Windows
- `tauri info` est le premier réflexe quand une crate et son paquet npm divergent

## Signature et permissions

### Description

Génération des clés de l'updater et manipulation des fichiers de capabilities.

### Syntaxe

```bash
tauri signer generate -w <chemin-cle>   # paire de clés updater
tauri signer sign <fichier> -k <cle>    # signature manuelle d'un artefact
tauri permission ls                     # permissions disponibles
tauri permission add <identifiant>      # ajout dans une capability
```

### Points Importants

- **`tauri signer generate` n'écrase une clé existante qu'avec `--force`** (garde ajoutée en 2.12) : une clé perdue rend toutes les installations déjà distribuées non-updatables
- Depuis 2.12, `tauri build` inscrit la version de l'app dans la signature ; une signature manuelle la passe par `tauri signer sign --app-version`
- `tauri permission ls` évite d'inventer un identifiant de permission, source d'échec silencieux

---

# Bonnes Pratiques

## ✅ Recommandations

- **Enregistrer `single-instance` en premier** dans le builder, avant tout autre plugin
- **Restreindre chaque permission au strict nécessaire** : `shell:allow-spawn` ciblé sur le sidecar, `fs` limité aux chemins choisis, `assetProtocol` limité au cache
- **Traiter `stdout` comme le canal de protocole et `stderr` comme le canal de logs**, sans jamais mélanger les deux
- **Nommer le sidecar avec son target triple dans le script de build**, pas à la main
- **Vérifier les mises à jour au démarrage ou à la demande depuis les Réglages, n'installer que moteur au repos**, jamais pendant un run : l'installation ferme l'application
- **Garder la CSP explicite** et y ajouter `asset:` en même temps que l'activation de l'asset protocol, les deux réglages n'ayant de sens qu'ensemble

## ❌ Anti-Patterns

- **`execute()` pour le sidecar** : bloque jusqu'à la fin du process, ce qui supprime progression et arbitrage
- **`shell:allow-execute` « au cas où »** : ouvre l'exécution de commandes arbitraires sans bénéfice
- **Un scope `assetProtocol` large** (`$HOME/**`) : la webview accéderait à toute la bibliothèque musicale
- **Transporter les pochettes en base64 dans le NDJSON** : le flux gonfle pour rien, l'asset protocol existe pour ça
- **Mettre de la logique métier dans les commandes Rust** : la frontière du projet est le protocole, pas un appel de fonction
- **Compter sur un `Process.kill()` pour arrêter un sidecar PyInstaller onefile** : il ne cible que le bootloader
- **Oublier le suffixe target triple** : le binaire est introuvable et le message d'erreur n'oriente pas vers cette cause

---

# 🔗 Ressources

## Documentation Officielle

- [Tauri v2](https://v2.tauri.app/)
- [Embedding External Binaries (sidecar)](https://v2.tauri.app/develop/sidecar/)
- [Capabilities](https://v2.tauri.app/security/capabilities/)
- [Asset Protocol](https://v2.tauri.app/security/asset-protocol/)
- [Updater Plugin](https://v2.tauri.app/plugin/updater/)
- [Configuration Reference](https://v2.tauri.app/reference/config/)
- [CLI Reference](https://v2.tauri.app/reference/cli/)

## Ressources Complémentaires

- [ADR-001 : Coquille desktop Tauri](../adrs/001-coquille-desktop-tauri.md)
- [ADR-005 : Sidecar Python et protocole NDJSON](../adrs/005-sidecar-python-protocole-ndjson.md)
- [ADR-015 : Cibles de distribution Windows](../adrs/015-cibles-distribution-windows.md)
- [pyinstaller.md](pyinstaller.md) : empaquetage du sidecar
