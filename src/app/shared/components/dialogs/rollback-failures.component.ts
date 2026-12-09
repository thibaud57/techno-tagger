import { AsyncPipe } from "@angular/common"
import { Component, computed, input } from "@angular/core"
import { TranslatePipe } from "@ngx-translate/core"

import type { RollbackFailure } from "../../../core/sidecar/protocol"

import { ReasonTextPipe, rollbackReasonKeys } from "../../utils/reason"

import { MessageComponent, type MessageSize } from "../feedback/message.component"

/** Fichiers qu'un rollback a laisses en l'etat, avec la phrase de leur motif. */
@Component({
  selector: "app-rollback-failures",
  imports: [AsyncPipe, MessageComponent, ReasonTextPipe, TranslatePipe],
  templateUrl: "./rollback-failures.component.html",
  // Hote vide dans une colonne : ni place ni gap.
  host: { class: "contents" },
})
export class RollbackFailuresComponent {
  readonly failures = input.required<readonly RollbackFailure[]>()
  readonly size = input<MessageSize>()

  protected readonly rows = computed(() =>
    this.failures().map((failure) => ({
      trackId: failure.track_id,
      fileName: failure.file_name,
      reason: rollbackReasonKeys(failure.reason),
    })),
  )
}
