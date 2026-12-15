import { defineConfig } from "vitest/config"

// Absents du builder : sans isolation, chaque test repart de ses spies et globals ; workers :
// TEST_WORKERS, passé par la recette faute d'option du builder (sans lui, défaut de Vitest)
export default defineConfig({
  test: {
    restoreMocks: true,
    unstubGlobals: true,
    maxWorkers: process.env["TEST_WORKERS"] ? Number(process.env["TEST_WORKERS"]) : undefined,
  },
})
