import { defineConfig } from "vitest/config"

// Réglages que le builder `@angular/build:unit-test` ne porte pas : sans isolation par fichier, chaque test repart de
// ses spies et globals d'origine, et le nombre de workers est explicite (le défaut de Vitest, le parallélisme
// disponible moins un, donne 1 sur un runner à 2 vCPU)
export default defineConfig({
  test: { restoreMocks: true, unstubGlobals: true, maxWorkers: 2 },
})
