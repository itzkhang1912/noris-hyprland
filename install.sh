#!/usr/bin/env bash
#
# Own dotfiles installer
#
# Copies home/ into $HOME (optionally installing selected packages first).
# Arch-focused: only deps/arch.txt ships in this repo.
#
set -euo pipefail
export USER_HOME="${USER_HOME:-$HOME}"
export USER_NAME="${USER_NAME:-${USER:-$(id -un)}}"

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

DRY=0
NO_PKGS=0
NO_CONFIGS=0
DIFF=0
DEFAULTS=0
KEEP_EXISTING=0
LIST_COMPS=0
FORCED_DISTRO=""
FORCED_MODE=""      # full | custom | configs | packages
COMPONENTS_ARG=""   # --components=waybar,mako

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

  --dry-run            show what would happen, change nothing
  --components=A,B     only these components (implies the custom mode)
                       --components=help lists them
  --no-packages        only copy configs, skip the package menus
  --no-configs         only install packages, copy no files
  --keep-existing      keep existing config files, only add missing ones
  --defaults           non-interactive: full setup, default apps/extras
  --distro=NAME        force a distro: arch, debian, fedora, void
  -h, --help           this help
  --diff            show exactly what would change before installing

Without flags you get an interactive menu: full setup, custom components,
configs only or packages only. Components live in deps/components.txt.
EOF
}

for arg in "$@"; do
    case "$arg" in
        --dry-run)         DRY=1 ;;
        --diff)       DIFF=1 ;;
        --no-packages)     NO_PKGS=1 ;;
        --no-configs)      NO_CONFIGS=1 ;;
        --components=help) LIST_COMPS=1 ;;
        --components=*)    COMPONENTS_ARG="${arg#*=}"; FORCED_MODE=custom ;;
        --components)      echo "use --components=NAME,NAME" >&2; exit 1 ;;
        --keep-existing)   KEEP_EXISTING=1 ;;
        --defaults)        DEFAULTS=1 ;;
        --distro=*)        FORCED_DISTRO="${arg#*=}" ;;
        --distro)          echo "use --distro=NAME" >&2; exit 1 ;;
        -h|--help)         usage; exit 0 ;;
        *)                 echo "unknown option: $arg" >&2; usage >&2; exit 1 ;;
    esac
done

log() { printf '%s\n' "$*"; }

# Pretty output only when we are on a terminal: piped logs stay plain.
if [[ -t 1 ]]; then
    C_BOLD=$'\033[1m'; C_DIM=$'\033[2m'; C_RST=$'\033[0m'
    C_RED=$'\033[31m'; C_GRN=$'\033[32m'; C_YEL=$'\033[33m'; C_CYN=$'\033[36m'
else
    C_BOLD=""; C_DIM=""; C_RST=""; C_RED=""; C_GRN=""; C_YEL=""; C_CYN=""
fi

banner() { printf '\n%s── %s ──%s\n' "$C_BOLD" "$1" "$C_RST"; }
warn()   { printf '%s  ! %s%s\n' "$C_YEL" "$*" "$C_RST" >&2; }
ok()     { printf '%s✓%s %s\n' "$C_GRN" "$C_RST" "$*"; }
err()    { printf '%s✗%s %s\n' "$C_RED" "$C_RST" "$*" >&2; }

check_requirements() {
    banner "Pre-flight checks"
    local missing=0

    # git
    if command -v git >/dev/null 2>&1; then
        ok "git $(git --version | awk '{print $3}')"
    else
        err "git is not installed (needed for cloning/updating this repo)"
        missing=1
    fi

    # sudo (only relevant when we may install packages or touch /etc)
    if command -v sudo >/dev/null 2>&1; then
        ok "sudo available"
    else
        if ((NO_PKGS)); then
            warn "sudo not found (package install is disabled, continuing)"
        else
            err "sudo is not installed (needed for package installation)"
            missing=1
        fi
    fi

    # internet connectivity (best-effort; only matters when installing packages)
    if ((NO_PKGS)); then
        log "net      skipped (no packages requested)"
    else
        if command -v curl >/dev/null 2>&1; then
            if curl -fsS --max-time 5 -o /dev/null https://archlinux.org >/dev/null 2>&1; then
                ok "internet reachable"
            else
                warn "could not reach archlinux.org - package installs may fail"
            fi
        elif command -v ping >/dev/null 2>&1; then
            if ping -c1 -W3 1.1.1.1 >/dev/null 2>&1; then
                ok "internet reachable"
            else
                warn "no internet connectivity detected - package installs may fail"
            fi
        else
            warn "cannot check internet (no curl/ping); continuing"
        fi
    fi

    # running inside the repo
    if [[ -d "$DOTFILES/home" && -f "$DOTFILES/deps/components.txt" ]]; then
        ok "dotfiles repo found at $DOTFILES"
    else
        err "dotfiles repo looks incomplete: $DOTFILES"
        missing=1
    fi

    if ((missing)); then
        err "Pre-flight checks failed. Fix the issues above and try again."
        exit 1
    fi
}

strip_ansi() { printf '%s' "$1" | sed $'s/\x1b\\[[0-9;]*m//g'; }

# ------------------------------------------------------------------- logo
# "ANSI Shadow" NORIS with a horizontal Catppuccin Mocha gradient.
# Pure bash + ANSI escapes: no figlet/toilet/python needed.
declare -a C_ACCENTS=("203;166;247" "116;199;236" "148;226;213" "166;227;161" "249;226;175")
declare -a NORIS_GRAD=()
NORIS_COLOR=0
NORIS_W=47

_noris_gradient() {   # interpolate the 5 accents across $1 columns
    local c p seg nxt frac r1 g1 b1 r2 g2 b2 rr gg bb
    NORIS_GRAD=()
    for ((c = 0; c < $1; c++)); do
        p=$((c * 400 / ($1 - 1)))      # 0..400
        seg=$((p / 100))
        frac=$((p % 100))
        ((seg > 4)) && seg=4
        if ((seg < 4)); then nxt=$((seg + 1)); else nxt=4; fi
        IFS=';' read -r r1 g1 b1 <<< "${C_ACCENTS[seg]}"
        IFS=';' read -r r2 g2 b2 <<< "${C_ACCENTS[nxt]}"
        rr=$((r1 + (r2 - r1) * frac / 100))
        gg=$((g1 + (g2 - g1) * frac / 100))
        bb=$((b1 + (b2 - b1) * frac / 100))
        NORIS_GRAD+=($'\033'"[38;2;${rr};${gg};${bb}m")
    done
}

_noris_row() {        # _noris_row <row> [dim]
    local row="$1" dim="${2:-0}" c ch last="" prefix=""
    ((dim)) && prefix="$C_DIM"
    printf '  %s' "$prefix"
    if ((NORIS_COLOR && !dim)); then
        for ((c = 0; c < ${#row}; c++)); do
            ch="${row:c:1}"
            if [[ "$ch" == " " ]]; then
                printf ' '
                last=""
                continue
            fi
            if [[ "$last" != "${NORIS_GRAD[c]}" ]]; then
                printf '%s' "${NORIS_GRAD[c]}"
                last="${NORIS_GRAD[c]}"
            fi
            printf '%s' "$ch"
        done
    else
        printf '%s' "$row"
    fi
    printf '%s\n' "$C_RST"
}

show_logo() {
    local -a N O R I S rows
    N=(" ███╗   ██╗" " ████╗  ██║" " ██╔██╗ ██║" " ██║╚██╗██║" " ██║ ╚████║" " ╚═╝  ╚═══╝")
    O=(" ██████╗ " "██╔═══██╗" "██║   ██║" "██║   ██║" "╚██████╔╝" " ╚═════╝ ")
    R=(" ██████╗ " "██╔══██╗ " "██████╔╝ " "██╔══██╗ " "██║  ██║ " "╚═╝  ╚═╝ ")
    I=(" ██╗ " " ██║ " " ██║ " " ██║ " " ██║ " " ╚═╝ ")
    S=(" ███████╗" "██╔════╝ " "███████╗ " "╚════██║ " "███████║ " "╚══════╝ ")
    NORIS_W=47

    local i row probe='█'
    for ((i = 0; i < 6; i++)); do
        printf -v row '%-47s' "${N[i]} ${O[i]} ${R[i]} ${I[i]} ${S[i]}"
        rows+=("$row")
    done

    # Per-character colouring needs a UTF-8-aware locale, otherwise ${row:c:1}
    # splits multibyte glyphs; fall back to plain monochrome in that case.
    NORIS_COLOR=0
    if [[ -t 1 && ${#probe} -eq 1 ]]; then
        NORIS_COLOR=1
        _noris_gradient "$NORIS_W"
    fi

    if ((NORIS_COLOR && !DEFAULTS)); then
        # quick boot: dim silhouette, then light it up one row at a time
        for row in "${rows[@]}"; do _noris_row "$row" 1; done
        printf '\033[6A'
        for row in "${rows[@]}"; do
            _noris_row "$row"
            sleep 0.035
        done
    else
        for row in "${rows[@]}"; do _noris_row "$row"; done
    fi

    printf -v row '%*s' "$NORIS_W" ''
    _noris_row "${row// /━}"

    local swatches="" col
    if ((NORIS_COLOR)); then
        for col in "${C_ACCENTS[@]}"; do
            swatches+=$'\033'"[38;2;${col}m● "
        done
        swatches+="$C_RST"
    else
        swatches='● ● ● ● ●'
    fi
    printf '  %s  %snoris-hyprland%s · Hyprland setup\n' \
        "$swatches" "$C_BOLD" "$C_RST"
    printf '  %s%s · %s@%s · %s%s\n' "$C_DIM" "$DISTRO" \
        "${USER:-user}" "${HOSTNAME:-$(uname -n 2>/dev/null || echo unknown)}" \
        "$(date +%Y-%m-%d)" "$C_RST"
}

# ---------------------------------------------------------------- distro

detect_distro() {
    if [[ -n "$FORCED_DISTRO" ]]; then
        printf '%s' "$FORCED_DISTRO"
        return
    fi
    if [[ -r /etc/os-release ]]; then
        # Parse instead of sourcing: /etc/os-release sets ID, NAME, VERSION...
        local ids
        ids="$(awk -F= '$1=="ID" || $1=="ID_LIKE" {gsub(/"/, "", $2); printf "%s ", $2}' /etc/os-release)"
        case "$ids" in
            *arch*)             printf 'arch' ;;
            *debian*|*ubuntu*)  printf 'debian' ;;
            *fedora*)           printf 'fedora' ;;
            *void*)             printf 'void' ;;
            *)                  printf 'unknown' ;;
        esac
    else
        printf 'unknown'
    fi
}

DISTRO="$(detect_distro)"
DEPS_FILE="$DOTFILES/deps/$DISTRO.txt"

show_logo

# ---------------------------------------------------------------- components
# deps/components.txt: key|label|paths|base-packages
# SELECTED holds the keys to install; when a manifest is present every file
# and every base package is checked against it.

declare -a COMP_KEYS=() SELECTED=()
declare -A COMP_LABEL=() COMP_PATHS=() COMP_PKGS=() PKG_OWNER=()
FILTER=0

load_components() {
    local f="$DOTFILES/deps/components.txt"
    [[ -r "$f" ]] || return 0
    local key label paths pkgs p
    while IFS='|' read -r key label paths pkgs; do
        [[ -z "${key:-}" || "$key" == \#* ]] && continue
        COMP_KEYS+=("$key")
        COMP_LABEL["$key"]="$label"
        COMP_PATHS["$key"]="$paths"
        COMP_PKGS["$key"]="$pkgs"
        for p in $pkgs; do
            PKG_OWNER["$p"]="$key"
        done
    done < "$f"
    ((${#COMP_KEYS[@]})) && FILTER=1
}
load_components

if ((LIST_COMPS)); then
    printf 'Available components (deps/components.txt):\n'
    awk -F'|' '!/^#/ && NF >= 2 { printf "  %-12s %s\n", $1, $2 }' "$DOTFILES/deps/components.txt"
    exit 0
fi

has_comp() {   # has_comp waybar - is that component selected?
    ((FILTER)) || return 0
    local k
    for k in "${SELECTED[@]}"; do
        [[ "$k" == "$1" ]] && return 0
    done
    return 1
}

in_selected() {   # in_selected .config/waybar/config.jsonc - path in scope?
    ((FILTER)) || return 0
    local rel="$1" k p
    for k in "${SELECTED[@]}"; do
        for p in ${COMP_PATHS[$k]:-}; do
            case "$rel" in
                "$p"|"$p"/*) return 0 ;;
            esac
        done
    done
    return 1
}

owner_ok() {   # owner_ok waybar - package allowed for the selection?
    ((FILTER)) || return 0
    local owner="${PKG_OWNER[$1]:-}"
    [[ -z "$owner" ]] && return 0     # global package (audio, fonts, ...)
    has_comp "$owner"
}

# ---------------------------------------------------------------- packages
# (moved to lib/packages.sh)
# shellcheck source=lib/packages.sh
source "$DOTFILES/lib/packages.sh"

# ----------------------------------------------------------- mode & scope

box_bar() {   # box_bar <max> <left corner> <right corner>
    local bar
    printf -v bar '%*s' "$(($1 + 2))" ''
    printf '%s%s%s%s%s\n' "$C_CYN" "$2" "${bar// /─}" "$3" "$C_RST"
}

box_line() {  # box_line <max> <text, may contain colour codes>
    local max="$1" l="$2" plain pad
    plain="$(strip_ansi "$l")"
    pad=$((max - ${#plain}))
    ((pad < 0)) && pad=0
    printf '%s│%s %s%*s %s│%s\n' "$C_CYN" "$C_RST" "$l" "$pad" "" "$C_CYN" "$C_RST"
}

choose_mode() {
    local wide=1
    [[ -n "${COLUMNS:-}" && "$COLUMNS" =~ ^[0-9]+$ && "$COLUMNS" -lt 84 ]] && wide=0
    local -a items
    if ((wide)); then
        items=(
            "${C_GRN}1)${C_RST} Full setup      every component and the base package list (default)"
            "${C_CYN}2)${C_RST} Custom          pick the components and the packages you want"
            "3) Configs only    copy the configs, install no packages"
            "4) Packages only   install packages, copy no files"
            "${C_DIM}0)${C_RST} Cancel"
        )
    else
        items=(
            "${C_GRN}1)${C_RST} Full setup"
            "${C_CYN}2)${C_RST} Custom"
            "3) Configs only"
            "4) Packages only"
            "${C_DIM}0)${C_RST} Cancel"
        )
    fi
    local title="${C_BOLD}How should we install?${C_RST}"
    local max=0 l m
    for l in "$title" "${items[@]}"; do
        l="$(strip_ansi "$l")"
        ((${#l} > max)) && max=${#l}
    done

    box_bar  "$max" '╭' '╮'
    box_line "$max" "$title"
    box_bar  "$max" '├' '┤'
    for l in "${items[@]}"; do
        box_line "$max" "$l"
    done
    box_bar  "$max" '╰' '╯'

    if ((DEFAULTS)); then
        m=1
        printf '  Choose [1]: 1\n'
    else
        read -rp '  Choose [1]: ' m || m=1
    fi
    case "${m:-1}" in
        2) FORCED_MODE=custom ;;
        3) FORCED_MODE=configs ;;
        4) FORCED_MODE=packages ;;
        0) log "Cancelled."; exit 0 ;;
        *) FORCED_MODE=full ;;
    esac
}

add_selection() {   # add_selection <number|key> -> appends to SELECTED
    local t="$1" k
    if [[ "$t" =~ ^[0-9]+$ ]] && ((t >= 1 && t <= ${#COMP_KEYS[@]})); then
        SELECTED+=("${COMP_KEYS[$((t - 1))]}")
        return 0
    fi
    for k in "${COMP_KEYS[@]}"; do
        if [[ "$k" == "$t" ]]; then
            SELECTED+=("$k")
            return 0
        fi
    done
    warn "unknown component: $t"
    return 1
}

pick_components() {
    banner "Components"
    local i=1 k ans t
    for k in "${COMP_KEYS[@]}"; do
        printf '  %2d) %-11s %s\n' "$i" "$k" "${COMP_LABEL[$k]}"
        i=$((i + 1))
    done
    printf '   a) all      n) none\n'

    read -rp '  Pick [a]: ' ans || ans=a
    ans="${ans:-a}"
    SELECTED=()
    if [[ "$ans" == a || "$ans" == all ]]; then
        SELECTED=("${COMP_KEYS[@]}")
        return 0
    fi
    if [[ "$ans" == n || "$ans" == none ]]; then
        return 0
    fi
    for t in ${ans//,/ }; do
        add_selection "$t" || true
    done
}

select_components() {
    if ((FILTER == 0)); then
        warn "no deps/components.txt - installing everything"
        return 0
    fi

    if [[ -n "$COMPONENTS_ARG" ]]; then
        local t
        SELECTED=()
        IFS=',' read -ra _comps <<< "$COMPONENTS_ARG"
        for t in "${_comps[@]}"; do
            t="${t// /}"
            [[ -n "$t" ]] && add_selection "$t" || true
        done
    else
        pick_components
    fi

    if ((${#SELECTED[@]} == 0)); then
        log "No component selected - nothing to do."
        exit 1
    fi

    warn "Cherry-picking components: they are tuned to work as one setup."
    warn "Mixing them into an existing setup can break keybinds and theming -"
    warn "fork this repo and turn it into your own dotfiles instead."
}

# Resolve the mode from flags before asking anything.
if [[ -z "$FORCED_MODE" ]]; then
    if ((NO_CONFIGS)); then      FORCED_MODE=packages
    elif ((NO_PKGS)); then       FORCED_MODE=configs
    elif ((DEFAULTS)); then      FORCED_MODE=full
    else                         choose_mode
    fi
fi
case "$FORCED_MODE" in
    configs)  NO_PKGS=1 ;;
    packages) NO_CONFIGS=1 ;;
esac

if ((NO_PKGS && NO_CONFIGS)); then
    log "--no-packages and --no-configs together: there is nothing to do."
    exit 1
fi

check_requirements

if ((NO_CONFIGS)); then
    # Packages still belong to components: --components narrows the base list,
    # while plain packages-only offers the whole default package set.
    if [[ -n "$COMPONENTS_ARG" ]]; then
        select_components
    else
        SELECTED=("${COMP_KEYS[@]}")
    fi
elif [[ "$FORCED_MODE" == custom ]]; then
    select_components
else
    SELECTED=("${COMP_KEYS[@]}")
fi

if ((FILTER)); then
    log "Scope: ${SELECTED[*]}"
fi

# ---------------------------------------------------------------- selection

if ((!NO_PKGS)); then
    if [[ "$DISTRO" == "unknown" ]]; then
        log "Unknown distro - skipping package selection (configs still install)."
    elif [[ ! -r "$DEPS_FILE" ]]; then
        log "No deps file for '$DISTRO' - skipping package selection."
    else
        log "Package selection for: $DISTRO  ($DEPS_FILE)"
        log "Enter keeps the default; 0 keeps what you already have."
        choose_one browser       "Browser"
        choose_one terminal      "Terminal"
        choose_one filemanager   "File manager"
        choose_one editor        "Text editor"
        choose_one taskmanager   "Task manager"
        choose_extra archive     "Archive tools (recommended)" y
        choose_extra base        "Base desktop packages" n
    fi
fi

if ((${#PKGS[@]})); then
    if ((DRY)); then
        log ""
        log "Would install: ${PKGS[*]}"
    else
        log ""
        install_packages || warn "package installation had errors - see above"
    fi
fi

# ---------------------------------------------------------------- configs

MODE=backup
has_existing() {
    local f rel
    while IFS= read -r -d '' f; do
        rel="${f#"$DOTFILES/home/"}"
        in_selected "$rel" || continue
        [[ -e "$HOME/$rel" ]] && return 0
    done < <(find "$DOTFILES/home" -type f -print0)
    return 1
}

if ((NO_CONFIGS)); then
    MODE=keep            # packages-only mode: nothing is copied
elif ((KEEP_EXISTING)); then
    MODE=keep
elif has_existing; then
    if ((DEFAULTS)); then
        MODE=backup
    else
        printf '\nExisting config files found.\n'
        printf '  1) Backup and replace (default)\n'
        printf '  2) Keep mine, only add missing\n'
        printf '  3) Replace without backup\n'
        printf '  4) Ask for each file\n'
        read -rp 'Choose [1]: ' m || m=1
        case "${m:-1}" in
            2) MODE=keep ;;
            3) MODE=replace ;;
            4) MODE=ask ;;
            *) MODE=backup ;;
        esac
    fi
fi

# Escape a string used on the right-hand side of a sed s/// replacement, so a
# $HOME containing &, \ or the | delimiter cannot corrupt the rewrite.
sed_repl_escape() {
    printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'
}

# Print a source file as it would be installed: text files get placeholders
# rewritten for this machine ({{USER_HOME}} -> $HOME, {{USER_NAME}} -> user),
# everything else is copied byte for byte.
render_src() {
    if grep -Iq '^' "$1" && grep -qE '\{\{USER_HOME\}\}|\{\{USER_NAME\}\}' "$1"; then
        sed \
            -e "s|{{USER_HOME}}|$(sed_repl_escape "$USER_HOME")|g" \
            -e "s|{{USER_NAME}}|$(sed_repl_escape "$USER_NAME")|g" \
            "$1"
    else
        cat "$1"
    fi
}

# A staged file left behind by an interrupted run is cleaned up on exit.
STAGED=""
cleanup_staged() {
    if [[ -n "$STAGED" && -e "$STAGED" ]]; then
        rm -f "$STAGED"
    fi
}
trap cleanup_staged EXIT

# Per-run counters, reported in the final summary.
N_SAME=0 N_INSTALL=0 N_BACKUP=0 N_KEEP=0 N_WOULD=0 N_SCOPE=0

show_diff() {
    local src="$1" dst="$2" rel="$3"
    # Show the rendered source vs the installed file.
    if diff --color=auto -u --label "installed: $rel" --label "repo: $rel" "$dst" <(render_src "$src") 2>/dev/null; then
        log "${C_DIM}diff${C_RST}     $rel (no textual diff)"
    else
        true  # diff exits 1 when files differ - that's expected
    fi
}

copy_one() {
    local src="$1"
    local rel="${src#"$DOTFILES/home/"}"
    local dst="$HOME/$rel"

    # Compare against the content we would actually write, so the path
    # rewrite does not make the same file look changed on every re-run.
    if [[ -e "$dst" ]] && cmp -s <(render_src "$src") "$dst"; then
        N_SAME=$((N_SAME + 1))
        log "${C_DIM}same${C_RST}     $rel"
        return 0
    fi

    # --diff mode: show what would change for existing files.
    if ((DIFF)) && [[ -e "$dst" ]]; then
        show_diff "$src" "$dst" "$rel"
    fi

    local action=""
    if [[ -e "$dst" ]]; then
        case "$MODE" in
            keep)
                N_KEEP=$((N_KEEP + 1))
                log "${C_DIM}keep${C_RST}     $rel"
                return 0
                ;;
            replace) action=replace ;;
            ask)
                local a=""
                if ((DRY)); then
                    # A dry run must not block on a question about a change
                    # it is not going to make - report and use the default.
                    log "${C_CYN}would ask${C_RST} $rel (default: backup+replace)"
                    a="b"
                else
                    while true; do
                        read -rp "  $rel exists - [k]eep / [b]ackup+replace / [r]eplace / [d]iff? " a || a=b
                        case "${a:-b}" in
                            d|D)
                                show_diff "$src" "$dst" "$rel"
                                ;;
                            *) break ;;
                        esac
                    done
                fi
                case "${a:-b}" in
                    k|K)
                        N_KEEP=$((N_KEEP + 1))
                        log "${C_DIM}keep${C_RST}     $rel"
                        return 0
                        ;;
                    r|R) action=replace ;;
                    *)   action=backup ;;
                esac
                ;;
            *)       action=backup ;;
        esac

        if [[ "$action" == backup ]]; then
            if ((DRY)); then
                # counted by the "would" line below, not here
                log "${C_CYN}would backup${C_RST} $rel"
            else
                mkdir -p "$BACKUP/$(dirname "$rel")"
                cp -a "$dst" "$BACKUP/$rel"
                N_BACKUP=$((N_BACKUP + 1))
                log "${C_YEL}backup${C_RST}   $rel"
            fi
        fi
    fi

    if ((DRY)); then
        N_WOULD=$((N_WOULD + 1))
        log "${C_CYN}would${C_RST}    $rel"
        return 0
    fi

    mkdir -p "$(dirname "$dst")"

    # Stage next to the target and move it into place: a crash mid-write must
    # never leave a truncated config, and chmod --reference keeps the
    # executable bit (a bare `sed > dst` recreates every script as 0644,
    # which broke ~/.local/bin and the rofi/cmd-polkit scripts on fresh
    # installs).
    STAGED="${dst}.tmp.$$"
    if ! render_src "$src" > "$STAGED"; then
        log "${C_RED}error${C_RST}    $rel (could not be written)"
        return 1
    fi
    chmod --reference="$src" "$STAGED"
    mv -f "$STAGED" "$dst"
    STAGED=""
    N_INSTALL=$((N_INSTALL + 1))
    log "${C_GRN}install${C_RST}  $rel"
}

if ((NO_CONFIGS)); then
    :   # packages only - no files are copied
else
    while IFS= read -r -d '' file; do
        rel="${file#"$DOTFILES/home/"}"
        if ! in_selected "$rel"; then
            N_SCOPE=$((N_SCOPE + 1))
            continue
        fi
        copy_one "$file"
    done < <(find "$DOTFILES/home" -type f -print0 | sort -z)
fi

# Write the chosen apps to ~/.config/hypr/apps.conf: one small file that is
# shell-sourceable (rofi misc menu, cheatsheet) and is read by
# modules/vars.lua, so every consumer sees the same choices. Keys nobody
# picked this run keep the value already in the file.
patch_apps() {
    ((DRY)) && return 0
    if ((NO_CONFIGS)); then return 0; fi
    has_comp hypr || return 0       # don't touch ~/.config/hypr in custom scopes
    local f="$HOME/.config/hypr/apps.conf"
    [[ -d "$(dirname "$f")" ]] || return 0
    local -a order=(terminal browser fileManager editor taskManager)
    local -A cur=()
    local line k v

    if [[ -r "$f" ]]; then
        while IFS= read -r line; do
            [[ "$line" =~ ^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]] || continue
            k="${BASH_REMATCH[1]}"
            v="${BASH_REMATCH[2]}"
            v="${v#\"}"; v="${v%\"}"
            v="${v#\'}"; v="${v%\'}"
            cur["$k"]="$v"
        done < "$f"
    fi

    for k in "${order[@]}"; do
        if [[ -n "${APPS[$k]:-}" ]]; then
            cur["$k"]="${APPS[$k]}"
        fi
    done

    ((${#cur[@]})) || return 0

    {
        printf '# App choices - written by install.sh, safe to edit by hand.\n'
        printf '# Read by modules/vars.lua (Hyprland) and by the shell scripts.\n'
        for k in "${order[@]}"; do
            if [[ -n "${cur[$k]:-}" ]]; then
                printf '%s="%s"\n' "$k" "${cur[$k]}"
            fi
        done
    } > "$f"
    log "apps     $f"
}
patch_apps

if ((DRY == 0 && NO_CONFIGS == 0)); then
    # copy_one already preserves exec bits via chmod --reference; no blanket
    # chmod that would alter user-owned scripts in those directories.
    if has_comp wallpapers; then
        # Default wallpaper set (shipped in home/wallpaper): w1 is the default.
        if [[ ! -f "$HOME/wallpaper.jpg" && -f "$HOME/wallpaper/w1.jpg" ]]; then
            cp "$HOME/wallpaper/w1.jpg" "$HOME/wallpaper.jpg"
            log "created  wallpaper.jpg (default: wallpaper/w1.jpg)"
        fi
        if [[ -f "$HOME/wallpaper.jpg" && ! -f "$HOME/wallpaper-lock.jpg" ]]; then
            cp "$HOME/wallpaper.jpg" "$HOME/wallpaper-lock.jpg"
            log "created  wallpaper-lock.jpg"
        fi
    fi

    if has_comp gtklock && [[ -f "$HOME/wallpaper-lock.jpg" ]] && command -v ffmpeg >/dev/null 2>&1; then
        ffmpeg -y -loglevel error -i "$HOME/wallpaper-lock.jpg" \
            -vf "gblur=sigma=30,eq=brightness=-0.12:saturation=0.85" \
            -q:v 3 "$HOME/.config/gtklock/background-blur.jpg" || true
        log "created  .config/gtklock/background-blur.jpg"
    fi

    if has_comp theming && [[ -f "$HOME/.local/share/fonts/DancingScript.otf" ]] && command -v fc-cache >/dev/null 2>&1; then
        fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true
        log "fonts    refreshed ~/.local/share/fonts"
    fi

    if has_comp greeter && [[ -x "$DOTFILES/system/install-hyprlogin.sh" && -d /etc/greetd ]]; then
        if ((DEFAULTS)); then
            log "greeter  run sudo system/install-hyprlogin.sh to set up hyprlogin (or ~/.config/greetd/install.sh for ReGreet)"
        else
            greet_ans=""
            read -rp 'Apply the hyprlogin greeter config/theme to /etc/greetd now (needs sudo)? [y/N] ' greet_ans || greet_ans=""
            if [[ "$greet_ans" =~ ^[Yy] ]]; then
                sudo "$DOTFILES/system/install-hyprlogin.sh"
            else
                log "greeter  skipped - run sudo system/install-hyprlogin.sh later"
            fi
        fi
    fi
fi

if ((DRY)); then
    printf '\n%sDry run - nothing was changed.%s\n' "$C_BOLD" "$C_RST"
else
    printf '\n%sDone.%s\n' "$C_BOLD" "$C_RST"
fi

# (moved to lib/system_tweaks.sh)
# shellcheck source=lib/system_tweaks.sh
source "$DOTFILES/lib/system_tweaks.sh"

system_tweaks_menu
if ((NO_CONFIGS)); then
    printf '  %-9s packages only\n' "scope"
else
    if ((FILTER)); then
        printf '  %-9s %s\n' "scope" "${SELECTED[*]}"
    else
        printf '  %-9s everything\n' "scope"
    fi
    printf '  %-9s %d same · %d installed · %d backed up · %d kept\n' \
        "files" "$N_SAME" "$N_INSTALL" "$N_BACKUP" "$N_KEEP"
    if ((DRY)); then
        printf '  %-9s %d file(s) would change\n' "dry-run" "$N_WOULD"
    fi
    if ((N_SCOPE)); then
        printf '  %-9s %d file(s) outside the selected components\n' "skipped" "$N_SCOPE"
    fi
fi
if ((${#PKGS[@]})); then
    printf '  %-9s %d queued: %s\n' "packages" "${#PKGS[@]}" "${PKGS[*]}"
fi
if ((N_BACKUP)); then
    printf '  %-9s %s\n' "backups" "$BACKUP"
fi
if ((DRY == 0 && NO_CONFIGS == 0)); then
    cat <<EOF
  wallpaper put one at ~/wallpaper.jpg (or use w1-w5 in ~/wallpaper)
  greeter   sudo system/install-hyprlogin.sh (or ~/.config/greetd/install.sh for ReGreet)
  lid       see system/logind-lid.conf (optional)
EOF
fi
