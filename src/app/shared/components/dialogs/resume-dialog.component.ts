import { Component, type ElementRef, computed, inject, viewChild } from "@angular/core"
import { Router } from "@angular/router"
import { TranslatePipe, TranslateService } from "@ngx-translate/core"
import { ButtonDirective } from "primeng/button"
import { Dialog } from "primeng/dialog"

import type { InterruptedRun } from "../../../core/sidecar/protocol"
import { SidecarService } from "../../../core/sidecar/sidecar.service"
import { FADE_IN } from "../../utils/motion"
import { runDate } from "../../utils/run-date"

import { TruncatedTextComponent } from "../display/truncated-text.component"

/**
 * Invite non fermable : le run interrompu attend un choix. « Plus tard » n'existe que pour un
 * dossier introuvable, qu'un disque rebranche rendra reprenable au lancement suivant. Aucun
 * bouton focalise a l'ouverture : le premier est « Repartir de zero » et Entree supprimerait le plan.
 * Le focus va au corps de la modale, sans quoi il reste derriere le masque et Tab parcourt la page.
 */
@Component({
  selector: "app-resume-dialog",
  imports: [Dialog, ButtonDirective, TranslatePipe, TruncatedTextComponent],
  templateUrl: "./resume-dialog.component.html",
})
export class ResumeDialogComponent {
  private readonly sidecar = inject(SidecarService)
  private readonly router = inject(Router)
  private readonly translate = inject(TranslateService)

  protected readonly run = this.sidecar.interruptedRun
  protected readonly fadeIn = FADE_IN
  private readonly body = viewChild<ElementRef<HTMLElement>>("body")
  protected readonly summary = computed(() => {
    const run = this.run()

    return run?.kind === "interrupted"
      ? {
          date: runDate(run.started_at, this.translate.currentLang()),
          processed: run.processed,
          total: run.total,
        }
      : null
  })

  protected focusBody(): void {
    this.body()?.nativeElement.focus()
  }

  protected async resume(run: InterruptedRun): Promise<void> {
    if (await this.sidecar.resume(run)) {
      void this.router.navigate(["tagging"])
    }
  }

  protected discard(runId: string): void {
    void this.sidecar.discard(runId)
  }

  protected later(): void {
    this.sidecar.dismissInterruptedRun()
  }
}
