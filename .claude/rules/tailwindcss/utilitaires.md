---
paths:
  - "src/app/**/*.html"
  - "src/app/**/*.ts"
---

# Tailwind CSS : utilitaires dans les templates

## À faire
- Écrire le layout en classes Tailwind dans le template
- Référencer toute couleur par un token ou une classe de `tailwindcss-primeui` (`bg-primary`, `text-muted-color`, `border-surface`, `bg-surface-*`), jamais un hexadécimal ni une couleur Tailwind brute (`bg-emerald-500`) : un changement de preset reste un changement de preset
- Conditionner une classe par `[class.x]` ou `[ngClass]`
- Placer un style que Tailwind ne couvre pas dans `src/styles.css`, seul fichier de styles : aucune feuille de style par composant
- Laisser `prettier-plugin-tailwindcss` ordonner les classes au format : aucune convention manuelle à retenir, rien à relire en review sur ce point
- Accompagner chaque état d'une icône et d'un libellé traduit : la couleur ne porte jamais seule l'information
- Réserver l'accent `primary` aux actions et à la sélection et `danger` au seul bouton d'acceptation du rollback (l'écriture et sa relance acceptent en `primary`), les déclencheurs restant `primary` (cf. [DESIGN.md § Palette de Couleurs](../../../docs/DESIGN.md#palette-de-couleurs))

## À éviter
- Un style sous un variant `light:` : le mode clair n'existe pas, aucune valeur n'est doublée
- `!important` : c'est l'ordre des couches qu'il faut corriger, dans `cssLayer`. Seule exception, la coupure des animations sous `prefers-reduced-motion`
- Un `[style]` inline hors valeur calculée à l'exécution (largeur d'une barre, position d'un élément virtualisé)
- Un déplacement ou un `scale` au survol d'une zone cliquable : les lignes de la liste ne bougent pas sous le curseur
- Animer le chemin de décision : rien ne s'anime entre l'arrivée d'un `arbitration_required` et l'affichage des candidats

## Gotchas
- Un bouton désactivé garde son libellé et n'est jamais masqué : opacité du token `--p-disabled-opacity`, curseur flèche comme `p-button`, jamais `cursor: not-allowed`
- Un `p-skeleton` aux dimensions de la ligne finale évite le saut de layout à l'arrivée des événements
- Écrire telles quelles les classes complètes de `tailwindcss-primeui` (`text-color`, `text-muted-color`, `border-surface`, `bg-emphasis`, `bg-highlight`) : seuls les tokens (`primary`, `surface-{0..950}`) se combinent avec un préfixe Tailwind

## Exemples
```html
<!-- ✅ tokens du preset, classes triées par Prettier -->
<div class="bg-surface-900 border-surface rounded-lg flex items-center justify-between gap-4 px-4 py-2 text-sm">
  <span class="text-muted-color">{{ 'run.subtitle' | translate }}</span>
</div>

<!-- ❌ couleur brute, largeur fixe sur du texte traduit -->
<div class="w-32 bg-emerald-500">{{ 'run.subtitle' | translate }}</div>
```
