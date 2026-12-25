---
title: "DESIGN - techno-tagger"
description: "Design system : fondations, librairies UI et rôle des composants."
date: "2026-10-29"
keywords: ["design", "ui", "design-system", "typography", "colors", "animations", "layout", "dark-mode", "icons", "desktop", "components", "spacing", "primeng", "tailwind"]
scope: ["docs", "frontend"]
technologies: ["Angular", "PrimeNG", "Tailwind CSS", "tailwindcss-primeui", "PrimeIcons", "Simple Icons", "Inter", "Tauri"]
---

# 🎨 Identité Visuelle

## Typographie

### Police Principale

**Famille** : `Inter Variable`

**Source** : locale, `@fontsource-variable/inter`, poids 100 à 900, embarquée sans CDN

**Usage** : toute l'interface

**Tokens** : `--font-sans`, exposé en classe `font-sans`

### Scale Typographique

> Une seule taille signifie aucun palier responsive. Un palier s'indique à la suite de la taille. `rem` racine à 16px.

| Usage | Taille | Poids | Classe / Style |
|-------|--------|-------|----------------|
| H1 (titre d'écran, sans icône) | 1.5rem (24px) | 600 (SemiBold) | `text-2xl font-semibold` |
| H2 (titre de section ou de modale) | 1.125rem (18px) | 600 (SemiBold) | `text-lg font-semibold`, titre d'Aura sur une confirmation |
| Titre de bloc vide | 1rem (16px) | 400 (Regular) | `text-base` |
| Body (table, liste, formulaire) | 0.875rem (14px) | 400 (Regular) | `text-sm`, texte des composants PrimeNG |
| Emphase (nom de l'application, invite dans une cellule) | 0.875rem (14px) | 600 (SemiBold) | `text-sm font-semibold` |
| Small / Caption (score, compteur, aide, infobulle) | 0.75rem (12px) | 400 (Regular) | `text-xs`, infobulle d'Aura |
| Contrôle (bouton, champ de la librairie) | 0.75rem (12px) | 500 bouton, 400 champ | `size="small"` d'Aura |
| Marqueur (tag, badge) | 0.75rem (12px) | 700 (Bold) | Aura, taille du badge relevée par le preset |
| Onglet, en-tête de colonne | 0.875rem (14px) | 600 (SemiBold) | Aura |
| Message, notification | 0.875rem (14px), 0.75rem (12px) en `small` | 500 (Medium) | Aura |
| Label (libellé de champ) | 0.875rem (14px) | 400 (Regular) | `label pLabel`, réglé dans le preset |

**Interlignes** : défaut Tailwind de chaque taille, 1.5 dans les composants PrimeNG

## Palette de Couleurs

### Tokens / Variables

| Token | Dark | Usage |
|-------|------|-------|
| `--p-primary-color`, `primary` | `{primary.400}`, rampe `emerald` | Interactif : action, sélection, focus, contrôle actif, progression. Aussi le logo |
| `--p-primary-contrast-color` | `{surface.900}` | Texte sur `primary` |
| `--p-surface-950`, `surface-950` | `{zinc.950}` | Fond de l'application et d'un détail déplié |
| `--p-surface-900`, `surface-900` | `{zinc.900}` | Fond d'un panneau et d'un bandeau |
| `--p-surface-800`, `surface-800` | `{zinc.800}` | Filet entre les lignes d'une liste, cadre d'une image absente |
| `--p-form-field-border-color` | `{surface.600}` | Bordure des champs |
| `--p-text-color`, `text-color` | `{surface.0}` | Texte principal |
| `--p-text-muted-color`, `text-muted-color` | `{surface.400}` | Texte atténué, placeholders, aides, chemins |
| `--p-content-border-color`, `border-surface` | `{surface.700}` | Bordure d'un panneau et filet de structure |
| `--p-highlight-background`, `bg-highlight` | `color-mix(in srgb, {primary.400}, transparent 84%)` | Sélection |
| `--p-content-hover-background`, `bg-emphasis` | `{surface.800}` | Survol neutre |
| `bg-primary/8` | `color-mix(in oklab, {primary.400} 8%, transparent)` | Survol d'une ligne actionnable, plus clair que la sélection |
| `--p-datatable-row-background` | `{content.background}` | Fond étiré sur toute la hauteur d'une table |
| `--p-datatable-body-cell-border-color` | `{surface.800}` | Filet des lignes d'une table et de leurs squelettes |
| `--p-disabled-opacity` | `0.6` | Boutons et curseurs désactivés |
| `--p-focus-ring-*` | 1px solid `{primary.color}`, offset 2px | Anneau de focus clavier |
| `--p-red-600` | `{red.600}` | Survol du bouton qui ferme la fenêtre |

### Couleurs Sémantiques

| Token | Dark | Usage |
|-------|------|-------|
| `secondary` | rampe `surface` | Neutre : en attente, non traité, restauré ou déjà présent |
| `info` | rampe `sky` | Décision attendue, une étape normale et non une anomalie ; travail en attente |
| `success` | rampe `green` | Issue positive quelle que soit la voie, que le libellé nomme. Jamais sur un contrôle |
| `warn` | rampe `yellow` | Avertissement, jamais un état de morceau |
| `danger`, `error` sur `p-message` | rampe `red` | Échec sur un tag ou un message, geste destructif sur un bouton |

> Aucune couleur propre au projet : primitives d'Aura, par token ou classe de `tailwindcss-primeui`, ni hex ni couleur Tailwind brute. La couleur ne porte jamais seule l'information : icône et libellé traduit toujours. Deux échecs aux corrections différentes partagent le rouge, jamais l'icône.

## Formes

### Border Radius

| Token | Valeur | Usage |
|-------|--------|-------|
| `--p-border-radius-xs` | `2px` | Réservé |
| `--p-border-radius-sm` | `4px` | Marqueur (tag, badge, vignette) et entrée de liste ou de menu |
| `--p-border-radius-md` | `6px` | Contrôle, contenu, infobulle |
| `--p-border-radius-lg` | `8px` | Posé dans la page : panneau, carte |
| `--p-border-radius-xl` | `12px` | Au-dessus de la page : modale |

### Bordures

| Rôle | Couleur | Classe / Style |
|------|---------|----------------|
| Champ et `p-selectbutton` | `{surface.600}` | 1px, par le preset |
| Panneau et filet de structure | `{surface.700}` | `border border-surface` |
| Filet entre les lignes d'une liste | `{surface.800}` | `border-b border-surface-800`, par le preset dans une table |

### Ombres / Élévation

| Token | Valeur | Usage |
|-------|--------|-------|
| `overlay.modal.shadow` | défaut Aura | Modale |
| `overlay.popover.shadow` | défaut Aura | Infobulle, notification |
| `overlay.select.shadow` | défaut Aura | Liste déroulante |
| `form.field.shadow` | défaut Aura | Champ, quasi invisible en dark |
| `card.shadow` | `none` | Carte : le preset la retire |

> Le projet n'ajoute aucune ombre : la hiérarchie passe par les bordures et les crans de `surface`.

## Dark / Light Mode

**Stratégie** : `CSS classes`, classe `.app-dark` posée en dur sur `<html>`, jamais retirée

**Par défaut** : thème sombre sans bascule, un thème qui suivrait l'heure système gênerait un usage de nuit

---

# 📦 Librairies UI

## Stack UI

| Librairie | Rôle | Périmètre |
|-----------|------|-----------|
| PrimeNG, preset Aura | Composants d'interface | Tout le fonctionnel, avant tout composant maison ([ADR-003](adrs/003-primeng-community-license.md)) |
| Tailwind CSS | Styling utilitaire | Layout, espacement, typographie, états des éléments du projet |
| `tailwindcss-primeui` | Pont entre les deux | Tokens du preset en classes et utilitaires d'animation |
| `@primeicons/angular` | Icônes d'interface | Toute icône hors logos de marque |
| Simple Icons | Logos de marque | Beatport, Bandcamp, SoundCloud, VLC media player |

### Convention de structure

| Lib | Sous-dossier | Note |
|-----|--------------|------|
| Composants partagés | `src/app/shared/components/` | Par rôle : `dialogs`, `display`, `feedback`, `inputs`, `window` |
| Utilitaires d'affichage partagés | `src/app/shared/utils/` | Infobulles, fondu, table pleine hauteur |
| Composants d'une feature repris ailleurs | `src/app/features/<feature>/` | Restent dans leur feature |
| Composants de l'édition démo | `src/app/demo/` | Absents de l'application de bureau |
| Preset PrimeNG | `src/app/core/platform/theme.ts` | Écarts à Aura qui valent partout |

## Composants

> Une ligne par composant de librairie employé ou par composant partagé du projet, rangée par famille d'usage.

### Navigation

| Usage | Composant | Source | Quand le prendre |
|-------|-----------|--------|------------------|
| Navigation principale et barre de titre | `p-tabs` | PrimeNG | Icône 16px devant chaque libellé, entrée secondaire en icône seule, actif lié au Router |
| Sections d'une même page | `p-menu` | PrimeNG | Une section affichée à la fois, icône 16px devant chaque libellé |
| Gestes de fenêtre | `WindowControlsComponent` | partagé | Au bout de la barre de titre, absent en édition démo |
| Bandeau d'environnement | `DemoBannerComponent` | partagé | Édition démo seule, sous la navigation principale |

### Actions

| Usage | Composant | Source | Quand le prendre |
|-------|-----------|--------|------------------|
| Action principale | `pButton` `primary` | PrimeNG | Le plein est réservé à ce qui lance ou valide |
| Geste positif en retrait | `pButton` `primary` outlined | PrimeNG | Étape suivante, restauration, choix d'un chemin |
| Action secondaire | `pButton` `secondary` outlined | PrimeNG | Annulation, refus, administration |
| Action discrète | `pButton` `secondary` `text` | PrimeNG | Retour, report ou abandon, à côté d'une action plus forte |
| Lien d'interface | `pButton` `link` | PrimeNG | Ne grandit pas sa ligne, icône `external-link` quand il ouvre une page web |
| Geste destructif | `pButton` `danger` | PrimeNG | La seule acceptation d'une restauration, toujours libellée et confirmée |
| Sortie de données de la machine | `pButton` `secondary` outlined | PrimeNG | Infobulle qui dit ce qui part, avant le clic |
| Bouton à icône seule | `pButton` `iconOnly` | PrimeNG | Nommé par `aria-label` et `title` |
| Choix d'un dossier ou d'un fichier | `PathPickerComponent` | partagé | Bouton et chemin posés en cellules dans la grille de l'appelant |

### Formulaires

| Usage | Composant | Source | Quand le prendre |
|-------|-----------|--------|------------------|
| Libellé de champ | `pLabel` | PrimeNG | Sur un champ ou une liste fermée ; tout autre contrôle prend un `span` au même rendu |
| Champ de texte | `pInputText` | PrimeNG | En `pSize="small"` |
| Champ secret | `pInputPassword` | PrimeNG | Jamais prérempli ni relu, œil affiché pendant la saisie seulement |
| Icône ou bouton dans un champ | `p-iconfield`, `p-inputicon` | PrimeNG | Recherche, bascule de l'œil |
| Liste fermée | `p-select` | PrimeNG | Squelette à sa hauteur tant que les options sont attendues |
| Choix exclusif entre options visibles | `p-selectbutton` | PrimeNG | Quelques options, jamais aucune, `fluid` pour remplir sa colonne |
| Réglage appliqué à l'instant | `p-toggleswitch` | PrimeNG | |
| Nombre borné | `p-slider`, `p-inputnumber` | PrimeNG | Curseur pour le geste grossier, champ pour la valeur exacte |
| Lien à coller pour un morceau | `UrlLinkFormComponent`, `UrlLinkActionsComponent` | partagé | Champ dans le corps d'une modale, ses boutons au pied |

### Tables et listes

| Usage | Composant | Source | Quand le prendre |
|-------|-----------|--------|------------------|
| Liste longue | `p-table` | PrimeNG | Défilement virtuel et lignes à hauteur fixe |
| Morceaux d'un run | `RunListComponent` | partagé | Run en cours comme run relu, ce dernier en lecture seule |
| Choix dans une courte liste | `p-listbox` | PrimeNG | Hauteur fixe, sélection au clic ou aux flèches, jamais au survol |

### Badges

| Usage | Composant | Source | Quand le prendre |
|-------|-----------|--------|------------------|
| État d'un morceau | `StateTagComponent` | partagé | Seule traduction d'un état en famille, icône et libellé |
| Autre catégorie d'une ligne | `p-tag` | PrimeNG | Famille de § Couleurs Sémantiques, avec icône et libellé |
| Travail en attente, cliquable | `p-tag` `info` dans un bouton | PrimeNG | Dans la barre de titre, rouvre ce qu'il signale, masqué quand rien n'attend |
| Position dans une série | `p-badge` `secondary` | PrimeNG | À la hauteur des boutons voisins, neutre : un compteur n'est pas une action |

### Feedback et chargement

| Usage | Composant | Source | Quand le prendre |
|-------|-----------|--------|------------------|
| Annonce de fin d'une opération | `p-toast` | PrimeNG | En bas à droite, 4 s, `warn` avec le nombre d'échecs |
| Message en place | `MessageComponent` | partagé | Seule voie vers `p-message`, sans animation dans une cellule réservée |
| Erreur du moteur | `ErrorMessageComponent` | partagé | Sur place et jamais en toast, même écart au-dessus et en dessous |
| Fichiers qu'une restauration a laissés | `RollbackFailuresComponent` | partagé | Une phrase par fichier |
| Panne qui bloque toute l'application | `p-card` | PrimeNG | Neutre et centrée : un fond d'alerte couvrirait la phrase qui dit quoi faire |
| Progression d'une phase | `PhaseProgressComponent` | partagé | Seule voie vers `p-progressbar`, indéterminée tant que le total manque |
| Attente d'un élément | `p-skeleton` | PrimeNG | Aux dimensions de l'élément final |
| Attente d'une table vide | `SkeletonRowsComponent` | partagé | Lignes à la hauteur et au filet des vraies |
| Bloc vide | `EmptyStateComponent` | partagé | Dit le geste qui débloque, `framed` hors d'une table |

### Overlays

| Usage | Composant | Source | Quand le prendre |
|-------|-----------|--------|------------------|
| Modale | `p-dialog` | PrimeNG | Titre dans `#header`, corps en `text-muted-color`, valeur citée en `text-color` |
| En-tête d'une modale sur un élément | `DialogHeaderComponent` | partagé | Titre tronqué, nom de fichier et logo de la source |
| Confirmation d'un geste sur les fichiers | `DangerConfirmComponent` | partagé | Écriture, relance et restauration, focus sur le refus |
| Confirmation de sortie | `CloseConfirmationComponent` | partagé | La sortie ne touche aucun fichier : ni `p-confirmdialog` ni `danger` |
| Reprise d'un travail interrompu | `ResumeDialogComponent` | partagé | Non fermable et sans bouton focalisé : Entrée ne supprime rien |
| Proposition de mise à jour | `UpdateDialogComponent` | partagé | Fermable sauf pendant le téléchargement |
| Infobulle d'un contenu coupé | `pTooltip` | PrimeNG | Révèle sans porter : jamais un libellé, une aide ni une erreur |
| Raison, détail ou motif au survol | `pTooltip` | PrimeNG | Action désactivée, avertissement d'envoi ou ligne annoncée par `info-circle` |

### Contenu et texte

| Usage | Composant | Source | Quand le prendre |
|-------|-----------|--------|------------------|
| Texte qui peut être coupé | `TruncatedTextComponent` | partagé | Infobulle seulement s'il est coupé, `rtl` pour garder la fin d'un chemin |
| Valeur absente | `NoValueComponent` | partagé | Toute cellule sans donnée : cadratin gris, ni trait d'union ni vide |
| Icône d'interface | `IconComponent` | partagé | Toute icône, hors logos de source et glyphes de fenêtre |

### Identité

| Usage | Composant | Source | Quand le prendre |
|-------|-----------|--------|------------------|
| Pochette d'un morceau | `ArtworkComponent` | partagé | Image, squelette ou cadre neutre, jamais une cellule vide |
| Logo d'une source | `SourceLogoComponent` | partagé | En `currentColor`, un libellé voisin nomme l'élément |
| Source d'une donnée | `SourceLabelComponent` | partagé | Logo puis nom de marque |

## États des Composants

> Les composants de librairie ont leurs états intégrés. Les lignes ci-dessous valent pour les composants créés par le projet.

| État | Style / Comportement | Type de surface |
|------|---------------------|-----------------|
| Hover | `bg-primary/8`, `200ms ease-out`, sans déplacement ni `scale` | Ligne actionnable d'une table |
| Hover | `bg-emphasis` et `text-color`, `200ms ease-out` | Bouton de fenêtre |
| Hover | Fond `--p-red-600`, texte `surface-0` | Bouton qui ferme la fenêtre |
| Hover | Aucun | Surface inerte, ou compteur cliquable dont le tag porte déjà un fond |
| Sélection | `bg-highlight`, gardé au survol | Ligne ouverte, entrée active d'un menu |
| Focus clavier | Anneau du preset tourné vers l'intérieur, pour que le défilement ne le rogne pas | Surface cliquable composée par le projet |
| Focus clavier | Bordure `primary`, sans anneau | Champ, liste de choix |
| Désactivé | Libellé gardé, flèche de la souris, raison en infobulle quand l'écran ne la dit pas déjà | Tout contrôle |
| Loading | `p-skeleton` aux dimensions finales, icône `spinner` dans le bouton d'un geste en attente | Contenu et action en attente |
| Curseur | Main sur le cliquable actif, `text` sur les champs de saisie, flèche ailleurs | Toute la fenêtre |

---

# 🖼️ Icônes

**Librairie UI** : `@primeicons/angular`, SVG inline rendus par `IconComponent`, sans police ni classes `pi`

**Librairie logos** : `Simple Icons` dans `SourceLogoComponent` ; logo de l'application : `public/logo.png`, le dessin de l'installeur

**Style** : fill, en `currentColor`

**Tailles** : `16px` inline, contrôles et message `small` ; `20px` message et en-tête de modale ; `24px` standalone

**Exception** : glyphes de 10px des boutons de fenêtre, tracés en trait dans `WindowControlsComponent`

---

# ✨ Animations & Motion

## Principes Directeurs

- **Intensité** : `subtile`, pour un outil de production
- **Durée standard** : `200ms` pour les fondus d'entrée, la barre de progression et les transitions de couleur ; PrimeNG garde ses durées
- **Easing** : `ease-out`
- **Intention** : rendre lisible un changement d'état, jamais décorer ; rien ne s'anime sur le chemin de décision, ses modales comprises
- **Accessibilité** : `prefers-reduced-motion` coupe fondus, entrées et sorties ; transitions de couleur et boucles de chargement restent

---

# 📐 Layout & Espacement

## Structure de Page

| Élément | Valeur | Usage |
|---------|--------|-------|
| Fenêtre | `1280 × 800` à l'ouverture, plancher `1024 × 700`, sans décorations | La table la plus large tient au plancher avec toutes ses colonnes |
| Container | pleine largeur, `px-16 py-8`, posé par le shell | La page pose son seul contenu et ne défile pas, le scroll vit dans un panneau ou une table |
| Densité | `text-sm` dans les tables et les listes, contrôles `small` | Une ligne de plus visible par cran |
| Padding vertical de page | `py-8` | Toutes les pages |
| Espacement entre sections | `gap-6` | Blocs d'une page : titre, actions, progression, bloc principal |
| Rythme interne d'une section | `gap-2` ce qui forme un tout, `gap-4` ce qui reste distinct | Toutes les sections |
| Écarts hors échelle | 12px (`gap-3`, `py-3`), 2px (`gap-0.5`, `py-0.5`) et 14px du padding de cellule d'Aura (`px-3.5`) | Tolérés avec leur raison écrite à côté du code |
| Padding d'une surface | `p-6` panneau, `p-4` détail déplié, `p-2` menu, 18px modale et carte | Plus la surface est grande, plus le padding l'est |
| Hauteur de contrôle | `28px` (`size="small"`), carré à icône seule | Tout bouton hors `link` et tout champ |
| Barre de titre | `40px` plus son filet, boutons de fenêtre de `46px` | Largeur des boutons de Windows 11 |
| Modale | `720px` de travail, `480px` de texte, `512px` si le titre l'exige | Hauteur figée quand le contenu change d'un élément à l'autre |
| Colonne de table | largeur fluide ou figée | Figée, elle se mesure sur son plus long contenu en FR et EN |
| Grid principal | Flexbox et CSS Grid natifs | Aucune librairie de grid |

## Responsive

> Approche : `desktop-only`. Application de bureau Windows ; sur écran tactile en portrait, la démo web plafonne sa hauteur à 800px.

| Breakpoint | Notation | Largeur | Règle de mise en page |
|------------|----------|---------|-----------------------|
| Base | (défaut) | ≥ 1024px | Colonnes toutes visibles, les fluides absorbent le redimensionnement, le reste passe à la ligne |

---

# 🔧 Conventions de Code

## Composition de Styles

**Utilitaire** : classes Tailwind dans le template, conditionnées par `[class.x]`

**Rôles partagés** :

| Rôle | Nom | Quand l'employer |
|------|-----|------------------|
| Hôte d'une page | `page-host` | Toute page routée |
| Bloc principal | `panel` | Même cadre vide ou rempli |
| Aide sous un champ ou une liste | `hint` | Texte d'aide permanent |
| Texte du corps d'une modale | `dialog-text` | Corps d'une modale ou d'une confirmation |
| Anneau de focus intérieur | `focus-ring-inset` | Surface cliquable composée par le projet |
| Rangées d'une section de réglages | `settings-rows` | Libellé, contrôle et colonne d'actions |
| Table pleine hauteur | `fullHeightTable` | Toute `p-table` |
| Valeur qui se compare | `tabular-nums` | Score, compteur, progression |
| Jeu d'infobulle | `TOOLTIP`, `WIDE_TOOLTIP` | Tout `pTooltip` : sous l'élément après 400 ms, large pour un texte long |
| Entrée d'un élément | `FADE_IN` avec `animate.enter` | Page ou bloc qui apparaît |

---

# 🔗 Ressources

## Maquette et design system externes

- **Design system** : [Techno Tagger Design System](https://claude.ai/artifact/S9PoPCEm7Kv6SzyKhjGpP3) : miroirs JSX, typages et fiches des composants, tokens et guidelines. Bâti depuis ce document : il montre l'apparence, les règles vivent ici
- **Maquette** : le même projet, dossier `ui_kits/techno-tagger/` : un fichier par écran (Playlist, Tagging, Réglages), la modale d'arbitrage et le shell, fait foi sur l'apparence des écrans
- **Lecture locale** : export dans `.design-sync/design-system/`, ignoré par git, procédure dans `.design-sync/NOTES.md`. À refaire quand la maquette évolue

### Arbitrages

Écarts à la maquette ou au design system tranchés par le propriétaire. Ils priment sur eux pour tous les écrans. Un écart réaligné dans la source sort de cette liste : sa règle vit dans sa section.

- **Icônes** : SVG inline par `IconComponent` et `SourceLogoComponent`, là où le design system rend les glyphes par la police PrimeIcons. Écart définitif : React n'importe pas un composant Angular
- **Marque de la barre d'onglets** : logo de l'application en `size-5`, là où `AppShell` pose le glyphe `tag` sur une tuile `bg-highlight`. Décidé le 2026-10-22
- **Bandeau de démo** : bande neutre `h-8` sous la barre d'onglets (édition démo), là où le design system n'a aucun bandeau : il parle de l'environnement, pas de l'application et ne se confond avec aucun `Message`. Décidé le 2026-10-25
- **Barre de titre** : barre d'onglets fusionnée avec la barre de titre de Windows, en 40px avec les boutons de fenêtre à droite, là où `AppShell` garde la barre système au-dessus des onglets. Décidé le 2026-10-22

## Documentation Officielle
- [PrimeNG : Theming](https://primeng.dev/theming)
- [PrimeNG : PassThrough](https://primeng.dev/passthrough)
- [PrimeNG : Tooltip](https://primeng.dev/tooltip)
- [PrimeIcons](https://primeicons.dev)
- [Angular : Enter and Leave animations](https://angular.dev/guide/animations)
- [Simple Icons](https://simpleicons.org)
- [Fontsource : polices variables](https://fontsource.org/docs/getting-started/variable)

## Ressources Complémentaires
- [Fiche PrimeNG](knowledges/primeng.md) : configuration, table et dark mode
- [Fiche Tailwind CSS](knowledges/tailwindcss.md) : configuration et incompatibilité SCSS
- [ADR-003](adrs/003-primeng-community-license.md) : licence PrimeUI de PrimeNG et de ses icônes
