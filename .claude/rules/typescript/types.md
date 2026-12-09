---
paths:
  - "src/app/**/*.ts"
---

# TypeScript : typage

## À faire
- Utiliser `satisfies` pour valider la forme d'un littéral sans élargir ses types (tables de seuils, de configuration)
- Exporter une fonction de framework en `export const nom: TypeDuContrat = (args) => ...` (`CanDeactivateFn`, `ResolveFn`…) : la compilation casse quand la signature du framework change
