import { Component, input } from "@angular/core"
import { ArrowRight } from "@primeicons/angular/arrow-right"
import { ChevronDown } from "@primeicons/angular/chevron-down"
import { ChevronLeft } from "@primeicons/angular/chevron-left"
import { ChevronRight } from "@primeicons/angular/chevron-right"
import { Check } from "@primeicons/angular/check"
import { CheckCircle } from "@primeicons/angular/check-circle"
import { Clock } from "@primeicons/angular/clock"
import { Cog } from "@primeicons/angular/cog"
import { Desktop } from "@primeicons/angular/desktop"
import { Download } from "@primeicons/angular/download"
import { ExclamationTriangle } from "@primeicons/angular/exclamation-triangle"
import { ExternalLink } from "@primeicons/angular/external-link"
import { Eye } from "@primeicons/angular/eye"
import { EyeSlash } from "@primeicons/angular/eye-slash"
import { File as FileIcon } from "@primeicons/angular/file"
import { Folder } from "@primeicons/angular/folder"
import { Image as ImageIcon } from "@primeicons/angular/image"
import { InfoCircle } from "@primeicons/angular/info-circle"
import { Key } from "@primeicons/angular/key"
import { List } from "@primeicons/angular/list"
import { MinusCircle } from "@primeicons/angular/minus-circle"
import { Play } from "@primeicons/angular/play"
import { Refresh } from "@primeicons/angular/refresh"
import { Search } from "@primeicons/angular/search"
import { SlidersH } from "@primeicons/angular/sliders-h"
import { Spinner } from "@primeicons/angular/spinner"
import { Stop } from "@primeicons/angular/stop"
import { Tag as TagIcon } from "@primeicons/angular/tag"
import { Times } from "@primeicons/angular/times"
import { TimesCircle } from "@primeicons/angular/times-circle"
import { Trash } from "@primeicons/angular/trash"
import { Undo } from "@primeicons/angular/undo"
import { Wrench } from "@primeicons/angular/wrench"

/**
 * Les icones reellement utilisees (et non `string`) : un nom ouvert imposerait un
 * registre de toutes les icones du paquet, qui annulerait le tree-shaking. Une nouvelle
 * icone = un nom ici, un import (et son entree `imports`), un `@case`. Le tableau existe pour
 * que le test parcoure la liste : Angular ne verifie pas l'exhaustivite d'un `@switch`.
 */
export const ICON_NAMES = [
  "chevron-down",
  "chevron-left",
  "chevron-right",
  "file",
  "folder",
  "image",
  "check",
  "check-circle",
  "clock",
  "minus-circle",
  "play",
  "stop",
  "arrow-right",
  "times",
  "times-circle",
  "exclamation-triangle",
  "info-circle",
  "eye",
  "eye-slash",
  "spinner",
  "refresh",
  "undo",
  "search",
  "external-link",
  "trash",
  "download",
  "cog",
  "tag",
  "desktop",
  "key",
  "list",
  "sliders-h",
  "wrench",
] as const
export type IconName = (typeof ICON_NAMES)[number]

/** Les tailles de DESIGN.md : `CoreIcon` accepterait n'importe quel nombre. */
export type IconSize = 16 | 20 | 24

/**
 * SVG inline : la taille se pose en width/height, jamais en font-size. `data-icon` est l'accroche
 * des specs, plus stable que le `data-p-icon` interne de PrimeNG.
 */
@Component({
  selector: "app-icon",
  host: { "[attr.data-icon]": "name()" },
  imports: [
    ArrowRight,
    Check,
    CheckCircle,
    ChevronDown,
    ChevronLeft,
    ChevronRight,
    Clock,
    ExclamationTriangle,
    Play,
    Refresh,
    Stop,
    Spinner,
    Eye,
    EyeSlash,
    FileIcon,
    Folder,
    ImageIcon,
    InfoCircle,
    MinusCircle,
    Times,
    TimesCircle,
    Undo,
    ExternalLink,
    Search,
    Trash,
    Download,
    Cog,
    TagIcon,
    Desktop,
    Key,
    List,
    SlidersH,
    Wrench,
  ],
  templateUrl: "./icon.component.html",
})
export class IconComponent {
  readonly name = input.required<IconName>()
  readonly size = input<IconSize>(16)
}
