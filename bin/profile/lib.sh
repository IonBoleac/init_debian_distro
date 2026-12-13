#!/bin/bash
# lib.sh — helper condivisi dai moduli del profilo (capture/restore).
# Nessun segreto passa di qui: i moduli "private" lavorano solo dentro il bundle cifrato.

: "${DRY_RUN:=0}"
: "${FORCE:=0}"

_c() { printf '\033[%sm' "$1"; }
plog()  { printf '%s[%s]%s %s\n' "$(_c '1;32')" "${PROFILE_MODULE:-profile}" "$(_c 0)" "$*"; }
pwarn() { printf '%s[%s] WARN%s %s\n' "$(_c '1;33')" "${PROFILE_MODULE:-profile}" "$(_c 0)" "$*" >&2; }
perr()  { printf '%s[%s] ERROR%s %s\n' "$(_c '1;31')" "${PROFILE_MODULE:-profile}" "$(_c 0)" "$*" >&2; }

# run <comando...>: in dry-run stampa soltanto cosa farebbe.
run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        plog "[DRY-RUN] $*"
        return 0
    fi
    "$@"
}

# install_file <src> <dst> [mode]: copia idempotente con backup del file diverso preesistente.
install_file() {
    local src="$1" dst="$2" mode="${3:-644}"
    if [ ! -f "$src" ]; then perr "sorgente mancante: $src"; return 1; fi
    if [ -f "$dst" ] && cmp -s "$src" "$dst"; then
        plog "invariato: $dst"
        return 0
    fi
    if [ -e "$dst" ] && [ "$FORCE" -ne 1 ] && [ "${INSTALL_FILE_BACKUP:-1}" -eq 1 ]; then
        run cp -a "$dst" "${dst}.bak.$(date +%Y%m%d%H%M%S)"
    fi
    run mkdir -p "$(dirname "$dst")"
    run install -m "$mode" "$src" "$dst"
    if [ "$DRY_RUN" -eq 1 ]; then plog "[DRY-RUN] installerei: $dst"; else plog "installato: $dst"; fi
}

# ensure_block <file> <marker> <contenuto>: aggiunge un blocco delimitato, una sola volta.
ensure_block() {
    local file="$1" marker="$2" content="$3"
    if [ -f "$file" ] && grep -qF "# >>> $marker >>>" "$file"; then
        plog "blocco '$marker' già presente in $file"
        return 0
    fi
    if [ "$DRY_RUN" -eq 1 ]; then plog "[DRY-RUN] aggiungerei il blocco '$marker' a $file"; return 0; fi
    mkdir -p "$(dirname "$file")"
    printf '\n# >>> %s >>>\n%s\n# <<< %s <<<\n' "$marker" "$content" "$marker" >> "$file"
    plog "blocco '$marker' aggiunto a $file"
}

is_wsl() { grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; }

# Home Windows (solo WSL) come path Linux; vuoto se non disponibile.
windows_home() {
    is_wsl || return 0
    command -v cmd.exe >/dev/null 2>&1 || return 0
    local p
    p="$(cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')"
    [ -n "$p" ] && command -v wslpath >/dev/null 2>&1 && wslpath "$p" 2>/dev/null
}

# Sudo solo se serve (container come root non lo hanno).
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"

# install_placeholder <template> <dst>: copia il template (600) SOLO se dst non esiste: non sovrascrive mai segreti veri.
install_placeholder() {
    local src="$1" dst="$2"
    if [ -e "$dst" ]; then plog "già presente, non tocco: $dst"; return 0; fi
    run mkdir -p "$(dirname "$dst")"
    run install -m 600 "$src" "$dst"
    if [ "$DRY_RUN" -eq 1 ]; then plog "[DRY-RUN] creerei il template: $dst"; else plog "creato template (da compilare): $dst"; fi
}

# stage_copy <stage> <path relativi a $HOME...>: copia nello stage conservando i percorsi (path mancanti ignorati).
stage_copy() {
    local stage="$1" p; shift
    for p in "$@"; do
        [ -e "$HOME/$p" ] || continue
        (cd "$HOME" && cp -a --parents "$p" "$stage/")
    done
}

# unstage_copy <stage> <path relativi...>: ripristina da stage in $HOME (con backup se differisce).
unstage_copy() {
    local stage="$1" p f rel; shift
    for p in "$@"; do
        [ -e "$stage/$p" ] || continue
        while IFS= read -r -d '' f; do
            rel="${f#"$stage"/}"
            INSTALL_FILE_BACKUP=1 install_file "$f" "$HOME/$rel" "$(stat -c %a "$f")"
        done < <(find "$stage/$p" -type f -print0)
    done
}
