---
paths:
  - "src/app/**/*.ts"
  - "src/testing/**/*.ts"
  - "src/main*.ts"
---

# TypeScript : typage

## À faire
- Utiliser `as const satisfies` pour valider la forme d'une table littérale (seuils, configuration) sans élargir ses types : `satisfies` seul laisse `70` en `number`
- Exporter une fonction de framework en `export const nom: TypeDuContrat = (args) => ...` (`CanDeactivateFn`, `ResolveFn`…) : la compilation casse quand la signature du framework change
