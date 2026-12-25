---
title: "TypeScript 6 — Typage du frontend"
version: "6.0.x"
description: "Référence technique pour TypeScript 6 : contrainte de version dure imposée par Angular 22, options supprimées, unions discriminées et type guards pour le contrat NDJSON."
date: "2026-10-09"
keywords: ["typescript", "angular", "unions-discriminees", "type-guards", "satisfies", "tsgo"]
scope: ["docs"]
technologies: ["Angular", "Vitest", "angular-eslint"]
---

# Description

Langage du frontend, contraint par Angular 22 à la plage **`>=6.0.0 <6.1.0`**. Ce n'est pas une préférence : c'est une borne dure imposée par `@angular/compiler-cli` (cf. [VERSIONS.md](../VERSIONS.md#2-typescript)).

Son rôle principal dans ce projet est de **typer les modèles miroir du contrat NDJSON**. Ces messages franchissent une frontière de sérialisation depuis un process externe : le typage seul ne les valide pas, il documente ce qu'on attend.

TypeScript 6 est la dernière version bâtie sur le code JavaScript historique, marche-pied vers la réécriture Go de la version 7.

---

# Concepts Clés

## Pourquoi la borne supérieure est dure

### Description

`@angular/compiler-cli` et `typescript-eslint` consomment tous deux l'API de compilation programmatique de TypeScript, pour transformer des AST. Cette API n'existe pas encore de façon stable sur le nouveau cœur natif Go (`tsgo`) de TypeScript 7.

### Exemple

```json
// package.json (racine du frontend)
{
  "devDependencies": {
    "typescript": "~6.0.0"   // patches uniquement, jamais 6.1.x tant qu'Angular ne suit pas
  }
}
```

### Points Importants

- **TypeScript 7 casse le compilateur Angular et `typescript-eslint`** : la borne reste sous `6.1.0`
- Suivi de la levée de la borne : [VERSIONS.md § TypeScript](../VERSIONS.md#2-typescript)

---

## Options supprimées par TypeScript 6

### Description

TypeScript 6 supprime ou déprécie des options et des syntaxes de la ligne 5.x.

### Exemple

```typescript
// Refusé en TypeScript 6 : module Billing { ... }
namespace Billing {
  export const rate = 1;
}

// La déclaration ambiante d'un module reste acceptée
declare module 'some-module' {
  export function doSomething(): void;
}
```

### Points Importants

- **`alwaysStrict: false` n'est plus autorisé** : le mode strict est obligatoire
- `--target es5`, `--module amd/umd/systemjs`, `--moduleResolution classic/node10`, `--outFile` et `--downlevelIteration` ont été supprimés ou dépréciés
- `esModuleInterop: false` et `allowSyntheticDefaultImports: false` ne sont plus acceptés
- Le mot-clé d'import assertions `assert` est remplacé par `with`
- Les namespaces en syntaxe `module Foo {}` ne sont plus supportés

---

## Unions discriminées pour le contrat NDJSON

### Description

Chaque message du sidecar porte un champ littéral qui l'identifie. C'est ce qui permet à TypeScript de restreindre le type dans chaque branche.

### Exemple

```typescript
export type SidecarEvent =
  | { type: 'progress'; current: number; total: number }
  | { type: 'track_resolved'; trackId: string; source: 'beatport' | 'bandcamp' }
  | { type: 'arbitration_required'; trackId: string; candidates: Candidate[] }
  | { type: 'error'; code: string; message: string };

function handle(event: SidecarEvent): void {
  switch (event.type) {
    case 'progress':
      return this.progress.set(event.current / event.total);
    case 'track_resolved':
      return this.markResolved(event.trackId, event.source);
    case 'arbitration_required':
      return this.queue.push(event);
    case 'error':
      return this.reportError(event.code);
    default: {
      const exhaustive: never = event;
      throw new Error(`Événement non géré : ${JSON.stringify(exhaustive)}`);
    }
  }
}
```

### Points Importants

- **La branche `default` avec `const exhaustive: never`** transforme l'ajout d'un événement côté sidecar en erreur de compilation côté webview : c'est le principal intérêt du modèle miroir
- Le discriminant doit être un **type littéral**, pas `string` : sinon aucun narrowing
- Les modèles miroir vivent dans `core/`, à côté du service sidecar, et n'ont pas de logique

---

## Type guards à la frontière

### Description

Une ligne NDJSON vient d'un process externe. `JSON.parse` rend `any` : la déclarer conforme au type ne la valide pas.

### Exemple

```typescript
function isSidecarEvent(value: unknown): value is SidecarEvent {
  return typeof value === 'object' && value !== null
    && 'type' in value && typeof (value as { type: unknown }).type === 'string';
}

export function parseLine(line: string): SidecarEvent {
  const parsed: unknown = JSON.parse(line);
  if (!isSidecarEvent(parsed)) {
    throw new Error(`Ligne NDJSON invalide : ${line}`);
  }
  return parsed;
}
```

### Points Importants

- **Typer le résultat de `JSON.parse` en `unknown`, jamais en `SidecarEvent` directement** : une assertion de type n'est pas une validation
- Le guard vérifie la forme minimale ; la validation de fond reste côté sidecar, qui valide toute commande contre son modèle avant exécution
- **Une ligne invalide doit être visible**, pas absorbée : c'est le symptôme d'un contrat désynchronisé entre les deux côtés

---

## `satisfies`

### Description

Valide la forme d'un littéral sans lui imposer le type vérifié, là où une annotation l'élargirait. Avec `as const`, les types littéraux sont conservés.

### Exemple

```typescript
const thresholds = {
  floor: 70,
  ceiling: 90,
} as const satisfies Record<string, number>;

// thresholds.floor est de type 70 ; sans as const, il serait number
```

### Points Importants

- **`satisfies` seul ne conserve pas les littéraux** d'un objet vérifié contre `Record<string, number>` : écrire `as const satisfies`, la forme du projet pour les tables
- Utile pour les tables de configuration dont on veut garder les clés exactes
- Ne remplace pas une validation à l'exécution : c'est du typage statique

---

# Commandes Clés

## Type-checking

### Description

Le type-check est distinct du build Angular : il tourne aussi en CI, séparément.

### Syntaxe

```bash
pnpm exec tsc --noEmit -p tsconfig.app.json           # application
pnpm exec tsc --noEmit -p tsconfig.spec.json          # tests
pnpm exec tsc --noEmit -p tsconfig.app.json --watch   # revérifie en continu
```

### Points Importants

- **`tsconfig.json` ne porte que des `references` (`files: []`)** : sans `-p` vers l'une des deux configs, `tsc --noEmit` ne vérifie aucun fichier de `src/`

---

# Bonnes Pratiques

## ✅ Recommandations

- **Épingler TypeScript dans la plage exigée par Angular** ; la majeure est ignorée dans `dependabot.yml` tant que la borne tient
- **Modéliser tout le contrat NDJSON en unions discriminées** avec une branche `never` d'exhaustivité
- **Typer les entrées externes en `unknown`** puis les faire passer par un type guard

## ❌ Anti-Patterns

- **Asserter le retour de `JSON.parse` en type métier** : c'est du typage, pas de la validation
- **Utiliser `string` comme discriminant** : sans type littéral, aucun narrowing
- **Copier un `tsconfig.json` d'un projet en TypeScript 5** : plusieurs options qu'il contient n'existent plus

---

# 🔗 Ressources

## Documentation Officielle

- [Annonce TypeScript 6.0](https://devblogs.microsoft.com/typescript/announcing-typescript-6-0/)
- [Notes de version 6.0](https://www.typescriptlang.org/docs/handbook/release-notes/typescript-6-0.html)
- [Narrowing](https://www.typescriptlang.org/docs/handbook/2/narrowing.html)
- [Référence tsconfig](https://www.typescriptlang.org/tsconfig/)

## Ressources Complémentaires

- [VERSIONS.md](../VERSIONS.md) : contrainte de version et conflits potentiels
- [angular-eslint.md](angular-eslint.md) : typed linting et `projectService`
