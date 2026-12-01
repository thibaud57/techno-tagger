import { Component, inject, input, output } from "@angular/core"
import { ButtonDirective } from "primeng/button"
import { Label } from "primeng/label"
import { UseId } from "primeng/useid"

import { TruncatedTextComponent } from "../display/truncated-text.component"

/**
 * Libelle facultatif, bouton et chemin se posent en cellules dans la grille de l'appelant, le
 * composant n'ayant pas de boite (`contents`). L'icone du bouton se projette avec l'attribut
 * `icon`.
 */
@Component({
  selector: "app-path-picker",
  imports: [ButtonDirective, Label, TruncatedTextComponent],
  templateUrl: "./path-picker.component.html",
  host: { class: "contents" },
})
export class PathPickerComponent {
  protected readonly id = inject(UseId).next("path-picker-")

  /**
   * `null` quand le bouton se suffit : la cellule disparait de la grille de l'appelant. Requis
   * pour qu'un oubli ne decale pas les colonnes en silence.
   */
  readonly label = input.required<string | null>()
  readonly buttonLabel = input.required<string>()
  readonly path = input<string | null>(null)
  /** Omis, la cellule reste vide : a reserver a un ecran dont le bloc vide dit deja quoi faire. */
  readonly placeholder = input("")
  /** `start` colle le chemin a son bouton, quand aucune colonne de chemins n'est a aligner. */
  readonly pathAlign = input<"start" | "end">("end")

  readonly pick = output()
}
