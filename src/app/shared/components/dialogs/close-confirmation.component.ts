import { Component, ElementRef, afterRenderEffect, inject, viewChild } from "@angular/core"
import { TranslatePipe } from "@ngx-translate/core"
import { ButtonDirective } from "primeng/button"
import { Dialog } from "primeng/dialog"

import { CloseGuard } from "../../../core/platform/close-guard.service"

/**
 * `p-dialog` et non `p-confirmdialog`, reserve aux actions qui touchent aux fichiers musicaux.
 * Sans « Quitter quand meme » pendant une ecriture ou un rollback (`CloseGuard.blocked`).
 */
@Component({
  selector: "app-close-confirmation",
  imports: [Dialog, ButtonDirective, TranslatePipe],
  templateUrl: "./close-confirmation.component.html",
})
export class CloseConfirmationComponent {
  private readonly guard = inject(CloseGuard)

  protected readonly request = this.guard.request
  protected readonly blocked = this.guard.blocked

  private readonly stayButton = viewChild("stay", { read: ElementRef })

  constructor() {
    // Focus pose par code : `autofocus` est interdit par `templateAccessibility` et le
    // `focusOnShow` du dialog le donnerait au premier bouton, « Quitter quand meme ».
    afterRenderEffect({
      write: () => {
        const button: unknown = this.stayButton()?.nativeElement
        if (this.request() !== null && button instanceof HTMLElement) {
          button.focus()
        }
      },
    })
  }

  protected onVisibleChange(visible: boolean): void {
    if (!visible) {
      this.stayOpen()
    }
  }

  protected stayOpen(): void {
    this.guard.stay()
  }

  protected leave(): void {
    void this.guard.leave()
  }
}
