import { Component } from "@angular/core"

/**
 * Rangee d'une section des Reglages, sur les colonnes de `settings-rows` (subgrid) : libelle, controle,
 * action. Les boutons d'une section partagent la largeur de la colonne d'actions.
 */
@Component({
  selector: "app-settings-row",
  templateUrl: "./settings-row.component.html",
  host: {
    class: "col-span-full grid grid-cols-subgrid items-center border-b border-surface-800 py-3",
  },
})
export class SettingsRowComponent {}
