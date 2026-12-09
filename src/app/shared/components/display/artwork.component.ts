import { Component, computed, input } from "@angular/core"
import { Skeleton } from "primeng/skeleton"

import { FADE_IN } from "../../utils/motion"

import { IconComponent } from "./icon.component"

/** Pochette en trois etats, jamais deux : image, squelette, cadre neutre (DESIGN.md § Mapping Composants). */
@Component({
  selector: "app-artwork",
  imports: [Skeleton, IconComponent],
  templateUrl: "./artwork.component.html",
  host: { class: "flex shrink-0" },
})
export class ArtworkComponent {
  protected readonly FADE_IN = FADE_IN

  readonly url = input.required<string | null>()
  /** Le morceau attend son tour : sa pochette peut encore arriver. */
  readonly pending = input.required<boolean>()
  /** Pochette du detail (168px, la largeur de « Restaurer ce morceau » sous elle) plutot que vignette de la liste (32px). */
  readonly large = input(false)

  protected readonly px = computed(() => (this.large() ? 168 : 32))
}
