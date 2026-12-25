---
title: "angular-eslint — Lint du frontend"
version: "22.8.0"
description: "Référence technique pour angular-eslint : flat config obligatoire, blocs TS et HTML, typed linting par projectService, règles Angular notables et cohabitation avec Prettier."
date: "2026-12-10"
keywords: ["angular-eslint", "eslint", "flat-config", "typed-linting", "a11y", "prettier"]
scope: ["docs"]
technologies: ["Angular", "TypeScript", "Prettier"]
---

# Description

Lint du frontend Angular : règles de la plateforme, règles de template et accessibilité. Sa version majeure suit celle d'Angular, la 22.1.0 accompagnant Angular 22.

Deux points structurent la configuration : **le projet lint en ESLint 10, en flat config** (`eslint.config.js`) et **les templates HTML se lintent dans un bloc séparé** de celui des fichiers TypeScript.

---

# Concepts Clés

## Flat config à deux blocs

### Description

Un bloc pour les fichiers TypeScript, un bloc pour les templates HTML. Le processeur `processInlineTemplates` fait passer les templates inline des composants dans les règles de template.

### Exemple

```javascript
// eslint.config.js
const eslint = require('@eslint/js');
const { defineConfig } = require('eslint/config');
const tseslint = require('typescript-eslint');
const angular = require('angular-eslint');

module.exports = defineConfig([
  {
    files: ['**/*.ts'],
    languageOptions: {
      parserOptions: { projectService: true, tsconfigRootDir: __dirname },
    },
    extends: [
      eslint.configs.recommended,
      tseslint.configs.strictTypeChecked,
      tseslint.configs.stylisticTypeChecked,
      angular.configs.tsRecommended,
    ],
    processor: angular.processInlineTemplates,
    rules: {
      '@angular-eslint/component-selector': ['error', { type: 'element', prefix: 'app', style: 'kebab-case' }],
      '@angular-eslint/directive-selector': ['error', { type: 'attribute', prefix: 'app', style: 'camelCase' }],
    },
  },
  {
    files: ['**/*.html'],
    extends: [angular.configs.templateRecommended, angular.configs.templateAccessibility],
  },
]);
```

### Points Importants

- L'ordre compte : le bloc HTML après le bloc TypeScript
- Le scaffold généré par `ng add angular-eslint` peut être en ESM (`import` / `export default`) là où la documentation montre du CommonJS : les deux fonctionnent, ne pas mélanger dans un même fichier

---

## Typed linting par `projectService`

### Description

Certaines règles ont besoin des types. `projectService` réutilise les tsconfig du projet, sans en créer un dédié au lint.

### Exemple

```javascript
languageOptions: {
  parserOptions: {
    projectService: true,
    tsconfigRootDir: __dirname,
  },
},
```

### Points Importants

- **`projectService` remplace `project: true`** depuis typescript-eslint v8
- Le typed linting est plus lent : c'est le coût de règles qui raisonnent sur les types plutôt que sur la syntaxe
- Un fichier hors du périmètre des tsconfig produit une erreur de parsing, pas une violation de règle : le distinguer au diagnostic

---

## Règles Angular notables

### Description

Trois règles portent des décisions du projet, au-delà du style.

### Exemple

```typescript
@Component({
  selector: 'app-run-report',
  changeDetection: ChangeDetectionStrategy.Default,   // signalé par prefer-on-push-component-change-detection en v22
  standalone: false,                                  // signalé par prefer-standalone
})
export class RunReportComponent {}
```

### Points Importants

- **`prefer-standalone`** : rejette `standalone: false`, cohérent avec une base entièrement standalone. Depuis 22.6.0, l'option `allowExplicitStandalone` (défaut `true`) tolère `standalone: true` explicite ; à `false`, la règle le signale comme redondant, avec correctif automatique (lu dans le plugin 22.6.0 installé, 2026-10-27)
- **`prefer-on-push-component-change-detection` a changé de sens en v22** : Angular 22 faisant d'OnPush le défaut implicite, la règle ne réclame plus une déclaration explicite mais **cible les opt-out** (`Default` / `Eager`). Une règle ou une documentation interne écrite avant Angular 22 dit l'inverse
- **`component-selector` et `directive-selector`** fixent le préfixe : `app` par défaut, aligné sur le CLI
- Le jeu `templateAccessibility` couvre `alt-text`, `click-events-have-key-events`, `interactive-supports-focus`, `label-has-associated-control`, `role-has-required-aria` et d'autres : utile sur une interface pilotée majoritairement à la souris, où l'accessibilité clavier se perd facilement

---

## Cohabitation avec Prettier

### Description

Prettier formate, ESLint vérifie. `eslint-config-prettier` désactive les règles stylistiques qui se contrediraient.

### Exemple

```javascript
const eslintConfigPrettier = require('eslint-config-prettier/flat');

module.exports = defineConfig([
  // ...blocs TS et HTML
  eslintConfigPrettier,
]);
```

### Points Importants

- `npx eslint-config-prettier <fichier>` diagnostique les règles encore en conflit, sans rien écrire

---

# Commandes Clés

## Lint

### Description

En local et en CI. Le `--fix` reste local.

### Syntaxe

```bash
pnpm exec ng lint                                   # via le builder Angular
pnpm exec eslint . --fix                            # correction locale
pnpm exec ng lint --max-warnings 0                  # forme de la CI, via just lint-ui
pnpm exec eslint . --cache --cache-strategy content # relint des seuls fichiers modifiés
```

### Points Importants

- **Codes de sortie** : 0 succès, 1 violations ou dépassement du seuil de warnings, 2 problème de configuration. `--exit-on-fatal-error` force le 2 sur une erreur de parsing, ce qui distingue une config cassée d'un code fautif
- `ng lint` passe par le builder, sur les `lintFilePatterns` d'`angular.json` : c'est la forme que la CI exécute

---

# Bonnes Pratiques

## ✅ Recommandations

- **Garder le jeu `templateAccessibility`** : l'interface se pilote surtout à la souris, c'est justement là que le clavier se perd
- **Relire les règles de détection de changement à la lumière d'Angular 22** avant de reprendre une configuration antérieure

## ❌ Anti-Patterns

- **Désactiver une règle d'accessibilité** faute de savoir la satisfaire : la corriger coûte généralement une ligne
- **Reprendre une configuration `prefer-on-push-component-change-detection`** écrite avant Angular 22 : la règle vise désormais l'inverse

---

# 🔗 Ressources

## Documentation Officielle

- [angular-eslint](https://github.com/angular-eslint/angular-eslint)
- [Configurer ESLint](https://github.com/angular-eslint/angular-eslint/blob/main/docs/CONFIGURING_ESLINT.md)
- [Support des versions Angular](https://github.com/angular-eslint/angular-eslint/blob/main/docs/ANGULAR_VERSION_SUPPORT.md)
- [Règles de template](https://github.com/angular-eslint/angular-eslint/tree/main/packages/eslint-plugin-template/docs/rules)

## Ressources Complémentaires

- [typescript-eslint : projectService](https://typescript-eslint.io/blog/project-service/)
- [eslint-config-prettier](https://github.com/prettier/eslint-config-prettier)
- [typescript.md](typescript.md) : contrainte de version
