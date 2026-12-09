import { defineConfig } from "vitest/config"

// Absents du builder : sans isolation, chaque test repart de ses spies et globals ; 2 workers
// explicites, le défaut de Vitest n'en donnant qu'un sur 2 vCPU
export default defineConfig({
  test: { restoreMocks: true, unstubGlobals: true, maxWorkers: 2 },
})
