set minimum-version := "1.58.0"
set dotenv-load
set default-list
# Sans lui, un commentaire en corps de recette part au shell et s'affiche : check ne serait plus muet
set ignore-comments
# bash sur tous les OS (Git Bash sous Windows) : set windows-shell est deprecie depuis just 1.56
set shell := ["bash", "-cu"]
set script-interpreter := ["bash", "-eu"]

# Defaut aligne sur devUrl de tauri.conf.json : `just dev` ne lit pas UI_PORT, c'est tauri dev qui lance son propre serveur
UI_PORT := env("UI_PORT", "4200")
DEMO_PORT := env("DEMO_PORT", "4200")
DEV_DIR := env("TMPDIR", "/tmp") / "just-dev" / file_name(justfile_directory()) + "-" + sha256(justfile_directory())
ZIZMOR_VERSION := "1.32.0"
# Moitié des cœurs, au moins 2 : au-delà, les workers se gênent
TEST_WORKERS := env("TEST_WORKERS", shell('n=$1; echo $(( n > 4 ? n / 2 : (n < 2 ? 1 : 2) ))', num_cpus()))

# ── Dev ───────────────────────────────────────────────────────────────────────

# Lancer l'application complete (Angular + fenetre Tauri), au premier plan
[group('dev')]
dev:
    pnpm exec tauri dev

# Demarrer la webview Angular seule en fond : rend la main quand elle repond
[group('dev')]
dev-ui: stop-ui
    just _start ui {{ UI_PORT }} . pnpm start --port {{ UI_PORT }}

# Demarrer la demo web en fond, sans Tauri ni sidecar : rend la main quand elle repond
[group('dev')]
dev-demo: stop-demo
    just _start demo {{ DEMO_PORT }} . pnpm start:demo --port {{ DEMO_PORT }}

# Lancer le sidecar en CLI, pour tester le protocole sans interface
[group('dev')]
[working-directory('sidecar')]
dev-sidecar:
    uv run python -m tagger

# Construire la bibliotheque de demonstration, hors du depot, pour piloter l'app a la main
[group('dev')]
[working-directory('sidecar')]
[positional-arguments]
demo *ARGS:
    uv run python demo.py "$@"

# Reenregistrer le scenario et les pochettes de la demo web dans src/demo/ (Windows seulement)
[group('dev')]
[working-directory('sidecar')]
record-demo:
    uv run python record_demo.py

# Arreter la webview Angular lancee par dev-ui
[group('dev')]
stop-ui: (_stop "ui" UI_PORT)

# Arreter la demo web lancee par dev-demo
[group('dev')]
stop-demo: (_stop "demo" DEMO_PORT)

# Arreter la fenetre Tauri et le sidecar qu'elle a spawn
[group('dev')]
stop-app:
    -taskkill //IM techno-tagger.exe //T //F
    -taskkill //IM tagger.exe //T //F

# Tout arreter
[group('dev')]
stop: stop-ui stop-demo stop-app

# Dernieres lignes des logs de la webview et de la demo (`-f` pour suivre)
[group('dev')]
[positional-arguments]
logs *ARGS:
    tail -n 200 "$@" "{{ DEV_DIR }}"/*.log

# Lance une commande détachée et rend la main quand son port répond (`-` : process sans port, prêt s'il tient 3 s)
[positional-arguments]
[private]
[script]
_start name port dir +command:
    name=$1 port=$2
    log="{{ DEV_DIR }}/$name.log"
    launcher="{{ DEV_DIR }}/$name.sh"
    listening() { (exec 3<>"/dev/tcp/localhost/$port") 2>/dev/null; }
    if [ "$port" != - ]; then
        for _ in 1 2 3 4 5; do listening || break; sleep 1; done
        if listening; then echo "port $port tenu par un autre process" >&2; exit 1; fi
    fi
    mkdir -p "{{ DEV_DIR }}"
    { printf 'cd %q\nexec > %q 2>&1 < /dev/null\nexec' "$PWD/$3" "$log"; printf ' %q' "${@:4}"; echo; } > "$launcher"
    # Pid et date de démarrage, que `_stop` compare pour ne jamais tuer un pid réattribué
    if [ "{{ os_family() }}" = windows ]; then
        # Start-Process : lancé par bash, le process garderait ouverte la sortie de `just` et bloquerait l'appelant qui la lit
        identity=$(powershell -NoProfile -Command "\$p = Start-Process -WindowStyle Hidden -PassThru -FilePath '$(cygpath -w "$BASH")' -ArgumentList '\"$(cygpath -m "$launcher")\"'; \"\$(\$p.Id) \$(\$p.StartTime.Ticks)\"")
        identity=${identity%$'\r'}
        pid=${identity% *}
        alive() { tasklist //FI "PID eq $pid" //NH | grep -q "$pid"; }
        log=$(cygpath -m "$log")
    else
        setsid bash "$launcher" > /dev/null 2>&1 < /dev/null &
        pid=$!
        identity="$pid $(sed 's/.*) //' "/proc/$pid/stat" | cut -d' ' -f20)"
        alive() { kill -0 "$pid" 2>/dev/null; }
    fi
    echo "$identity" > "{{ DEV_DIR }}/$name.pid"
    for _ in $(seq 1 120); do
        if [ "$port" = - ]; then sleep 3; fi
        if ! alive; then echo "$name arrêté au démarrage :" >&2; tail -n 20 "$log" >&2; exit 1; fi
        if [ "$port" = - ]; then echo "$name démarré, log : $log"; exit 0; fi
        if listening; then echo "$name prêt sur le port $port, log : $log"; exit 0; fi
        sleep 1
    done
    echo "$name muet après 120 s :" >&2
    tail -n 20 "$log" >&2
    just _stop "$name" "$port"
    exit 1

# Arrête le serveur qui tient le port, ou le process sans port lancé par `_start`
[private]
[script]
[windows]
_stop name port:
    # `//` : depuis Git Bash, MSYS convertirait `/PID` en chemin Windows
    if [ "{{ port }}" != - ]; then
        netstat -ano | awk '/:{{ port }} .*LISTENING/ {print $NF}' | sort -u | xargs -r -I{} taskkill //PID {} //T //F || true
        exit 0
    fi
    file="{{ DEV_DIR }}/{{ name }}.pid"
    [ -f "$file" ] || exit 0
    read -r pid started < "$file"
    rm -f "$file"
    powershell -NoProfile -Command "\$p = Get-Process -Id $pid -ErrorAction SilentlyContinue; if (\$p -and \$p.StartTime.Ticks -eq $started) { taskkill /PID $pid /T /F | Out-Null }; exit 0"

# Arrête le groupe de process lancé par `_start`, jamais celui d'un autre projet
[linux]
[private]
[script]
_stop name port:
    file="{{ DEV_DIR }}/{{ name }}.pid"
    [ -f "$file" ] || exit 0
    read -r pid started < "$file"
    rm -f "$file"
    [ -r "/proc/$pid/stat" ] || exit 0
    [ "$(sed 's/.*) //' "/proc/$pid/stat" | cut -d' ' -f20)" = "$started" ] || exit 0
    kill -- "-$pid" 2>/dev/null || exit 0
    for _ in $(seq 1 50); do kill -0 -- "-$pid" 2>/dev/null || exit 0; sleep 0.2; done
    kill -9 -- "-$pid"

# ── Quality ───────────────────────────────────────────────────────────────────

# Empaqueter le sidecar Python et l'installer dans src-tauri/binaries/
[group('quality')]
[working-directory('sidecar')]
build-sidecar:
    uv run --group build python build.py

# Lancer le binaire fige et exiger sa reponse a `get_version`
[group('quality')]
[script]
smoke-sidecar:
    # Seul test d'un import dynamique absent du .spec, que `tauri dev` (sources Python) ne voit jamais
    set -o pipefail
    expected=$(node -p "require('./package.json').version")
    # LOCALAPPDATA jetable : le binaire y ecrit ses logs et y purge ses plans
    export LOCALAPPDATA=$(mktemp -d)
    answer=$(printf '{"command":"get_version"}\n' | "src-tauri/binaries/tagger-$(rustc --print host-tuple).exe")
    first=${answer%%$'\n'*}
    grep -qF "\"event\":\"version\",\"version\":\"$expected\"" <<< "$first" || { echo "smoke-sidecar: reponse inattendue : $first" >&2; exit 1; }
    echo "smoke-sidecar: version $expected"

# Compiler la webview Angular
[group('quality')]
build-ui:
    # Le detail vit dans les scripts npm : `pnpm build` seul rend un dist livrable
    pnpm build

# Compiler la demo web (bundle separe du desktop)
[group('quality')]
build-demo:
    pnpm build:demo

# Produire l'installeur Windows
[group('quality')]
build: build-sidecar
    # Sans le binaire du sidecar (dependance), tauri build echoue sur externalBin.
    # --no-sign : la cle de l'updater ne vit que dans les secrets GitHub (signature en CI)
    pnpm exec tauri build --no-sign

# Lint de la webview
[group('quality')]
lint-ui:
    pnpm exec ng lint --max-warnings 0
    pnpm exec prettier --check .

# Lint du sidecar
[group('quality')]
[working-directory('sidecar')]
lint-sidecar:
    uv run ruff check .
    uv run ruff format --check .

# Lint de la coquille Tauri
[group('quality')]
[working-directory('src-tauri')]
lint-tauri:
    cargo clippy --locked -- -D warnings
    cargo fmt --check

# Lint des workflows GitHub Actions
[group('quality')]
lint-workflows:
    actionlint
    GH_TOKEN="${GH_TOKEN:-$(gh auth token)}" uvx zizmor@{{ ZIZMOR_VERSION }} .

# Lint des trois zones et des workflows
[group('quality')]
[parallel]
lint: lint-ui lint-sidecar lint-tauri lint-workflows

# Reformater la webview
[group('quality')]
format-ui:
    pnpm exec prettier --write .

# Reformater le sidecar et appliquer les fixes ruff auto-corrigeables
[group('quality')]
[working-directory('sidecar')]
format-sidecar:
    uv run ruff check --fix .
    uv run ruff format .

# Reformater la coquille Tauri
[group('quality')]
[working-directory('src-tauri')]
format-tauri:
    cargo fmt

# Reformater les trois zones
[group('quality')]
[parallel]
format: format-ui format-sidecar format-tauri

# Vulnerabilites des dependances de la webview (meme seuil que la CI)
[group('quality')]
audit-ui:
    pnpm audit --audit-level=high

# Vulnerabilites des dependances du sidecar
[group('quality')]
[working-directory('sidecar')]
audit-sidecar:
    uv audit --frozen --preview-features audit-command

# Vulnerabilites des deux zones auditables sans outil a installer (cargo audit exige cargo install)
[group('quality')]
[parallel]
audit: audit-ui audit-sidecar

# Typage de la webview, application et tests
[group('quality')]
typecheck-ui:
    pnpm exec tsc --noEmit -p tsconfig.app.json
    # tsconfig.app.json exclut les .spec.ts, que Vitest transpile sans tsc
    pnpm exec tsc --noEmit -p tsconfig.spec.json

# Typage du sidecar
[group('quality')]
[working-directory('sidecar')]
typecheck-sidecar:
    uv run mypy src tests

# Typage des deux zones typees
[group('quality')]
[parallel]
typecheck: typecheck-ui typecheck-sidecar

# Tests du sidecar, seuil de couverture compris
[group('quality')]
[working-directory('sidecar')]
test-sidecar:
    # loadfile : l'enregistrement de 40 s de test_demo_scenario.py reste sur un worker
    # (loadgroup, plus fin, est inopérant avec xdist 3.8 : pytest-xdist#1386)
    uv run pytest --cov --cov-fail-under=80 -n {{ TEST_WORKERS }} --dist loadfile

# Tests de la webview, sans watch, plancher de couverture compris
[group('quality')]
test-ui:
    # Le builder active watch sur un TTY : `just test` (parallel) resterait bloque
    # Seuil dans la configuration `coverage` d'angular.json et non dans les options par defaut :
    # sur un run cible (`ng test`), la couverture globale serait mecaniquement basse
    # Le builder n'a pas d'option de workers : vitest-base.config.mts lit TEST_WORKERS dans l'environnement
    TEST_WORKERS={{ TEST_WORKERS }} pnpm exec ng test --watch=false --configuration=coverage

# Tous les tests
[group('quality')]
[parallel]
test: test-sidecar test-ui

# Tests du sidecar cibles (ex : just pytest tests/unit/test_main.py -k version), sans couverture ni workers
[group('quality')]
[working-directory('sidecar')]
[positional-arguments]
pytest *ARGS:
    uv run pytest "$@"

# Tests de la webview cibles (ex : just ui --include src/app/core), sans couverture
[group('quality')]
[positional-arguments]
ui *ARGS:
    pnpm exec ng test --watch=false "$@"

# Un scenario de la recette /verify, sans appel a l'API de production (les window* lisent le manifeste de mise a jour sur GitHub), ex : just verify extraction
[group('quality')]
[positional-arguments]
verify parcours *ARGS:
    node .claude/skills/verify/scripts/{{ parcours }}.mjs "${@:2}"

# Tous les scenarios de /verify a la suite : sidecar, fenetre, demo (aucun appel a l'API de production, la liste est dans run_all.mjs)
[group('quality')]
[positional-arguments]
verify-all *ARGS:
    node .claude/skills/verify/scripts/run_all.mjs "$@"

# ── Setup ─────────────────────────────────────────────────────────────────────

# Installer les dependances de la webview
[group('setup')]
install-ui:
    pnpm install

# Installer les dependances du sidecar, groupes dev et build compris
[group('setup')]
[working-directory('sidecar')]
install-sidecar:
    uv sync --locked --all-groups

# Recuperer les crates de la coquille Tauri
[group('setup')]
[working-directory('src-tauri')]
install-tauri:
    cargo fetch

# Installer les dependances des trois zones
[group('setup')]
[parallel]
install: install-ui install-sidecar install-tauri

# Setup complet : dependances puis binaire du sidecar, requis par toute commande Tauri (ordre impose, sans [parallel])
[group('setup')]
setup: install build-sidecar

# Verifier que l'environnement local est pret : sortie vide = rien a signaler
[group('setup')]
check:
    @command -v node > /dev/null 2>&1 || echo "⚠️ Node requis (voir devEngines de package.json)"
    @command -v pnpm > /dev/null 2>&1 || echo "⚠️ pnpm requis (version dans devEngines de package.json)"
    @command -v uv > /dev/null 2>&1 || echo "⚠️ uv requis (version dans required-version de sidecar/pyproject.toml)"
    @command -v rustc > /dev/null 2>&1 || echo "⚠️ Rust requis (version dans rust-toolchain.toml)"
    @command -v actionlint > /dev/null 2>&1 || echo "⚠️ actionlint requis pour just lint-workflows (winget install rhysd.actionlint)"
    @test -d node_modules || echo "⚠️ Dependances webview absentes, lancer just install-ui"
    @test -d sidecar/.venv || echo "⚠️ Environnement du sidecar absent, lancer just install-sidecar"
    @test -f src-tauri/binaries/tagger-$(rustc --print host-tuple).exe || echo "⚠️ Binaire du sidecar absent, lancer just build-sidecar (sans lui toute commande Tauri echoue)"
    @test ! -f sidecar/src/tagger/_build_info.py || echo "⚠️ _build_info.py present : build interrompu, le DSN de production est reste dans les sources. Le supprimer, sinon les runs de dev remontent vers Sentry en production"
