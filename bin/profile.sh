#!/bin/bash
# profile.sh — cattura e ripristina il profilo della macchina (dotfiles, tool, cron, WSL, segreti, Claude).
#
#   ./profile.sh list                                  elenca i moduli
#   ./profile.sh restore [--dry-run] [--only a,b] [--bundle f.gpg] [--force]
#   ./profile.sh capture [--out f.gpg] [--only a,b]    crea il bundle CIFRATO con i moduli privati
#
# Moduli pubblici (versionati in git, nessun segreto): packages zsh tools cron wsl
# Moduli privati (SOLO nel bundle cifrato, mai in git):   secrets claude
# Passphrase non interattiva: PROFILE_PASSPHRASE_FILE=/percorso/file  (altrimenti la chiede gpg).
set -u
PROFILE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/profile"
export PROFILE_DIR
# shellcheck source=profile/lib.sh
source "$PROFILE_DIR/lib.sh"

ALL_MODULES=(packages zsh tools cron wsl secrets claude)
PRIVATE_MODULES=(secrets claude)
for m in "${ALL_MODULES[@]}"; do source "$PROFILE_DIR/modules/$m.sh"; done

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }
in_list() { local x="$1"; shift; for i in "$@"; do [ "$i" = "$x" ] && return 0; done; return 1; }

gpg_pass_args() {
    if [ -n "${PROFILE_PASSPHRASE_FILE:-}" ]; then
        echo --batch --pinentry-mode loopback --passphrase-file "$PROFILE_PASSPHRASE_FILE"
    fi
}

cmd_list() {
    printf '%-10s %s\n' MODULO DESCRIZIONE
    for m in "${ALL_MODULES[@]}"; do printf '%-10s %s\n' "$m" "$("mod_${m}_desc")"; done
}

parse_common() {   # imposta ONLY, BUNDLE, OUT
    ONLY=(); BUNDLE=""; OUT=""
    while [ $# -gt 0 ]; do
        case "$1" in
            --dry-run|-d) DRY_RUN=1;;
            --force) FORCE=1;;
            --only) IFS=',' read -r -a ONLY <<<"${2:-}"; shift;;
            --bundle) BUNDLE="${2:-}"; shift;;
            --out) OUT="${2:-}"; shift;;
            -h|--help) usage; exit 0;;
            *) perr "opzione sconosciuta: $1"; usage; exit 2;;
        esac; shift
    done
    export DRY_RUN FORCE
    for m in "${ONLY[@]}"; do in_list "$m" "${ALL_MODULES[@]}" || { perr "modulo sconosciuto: $m"; exit 2; }; done
}

cmd_restore() {
    parse_common "$@"
    local mods=("${ALL_MODULES[@]}")
    [ ${#ONLY[@]} -gt 0 ] && mods=("${ONLY[@]}")
    STAGE=""
    if [ -n "$BUNDLE" ]; then
        [ -f "$BUNDLE" ] || { perr "bundle non trovato: $BUNDLE"; exit 1; }
        if [ "$DRY_RUN" -eq 1 ]; then
            plog "[DRY-RUN] decifrerei $BUNDLE in una cartella temporanea e ne elencherei il contenuto"
        else
            STAGE="$(mktemp -d)"; chmod 700 "$STAGE"
            trap 'rm -rf "$STAGE"' EXIT
            # shellcheck disable=SC2046
            gpg --quiet $(gpg_pass_args) -d "$BUNDLE" | tar -xz -C "$STAGE" || { perr "decifratura fallita (passphrase errata?)"; exit 1; }
        fi
    fi
    export STAGE
    local failed=()
    for m in "${mods[@]}"; do
        echo; PROFILE_MODULE="$m"; export PROFILE_MODULE
        plog "== $("mod_${m}_desc")"
        "mod_${m}_restore" || failed+=("$m")
    done
    echo
    if [ ${#failed[@]} -gt 0 ]; then perr "moduli falliti: ${failed[*]}"; exit 1; fi
    PROFILE_MODULE=profile; plog "Restore completato$([ "$DRY_RUN" -eq 1 ] && echo ' (DRY-RUN: nulla è stato modificato)')."
}

cmd_capture() {
    parse_common "$@"
    local mods=("${PRIVATE_MODULES[@]}")
    [ ${#ONLY[@]} -gt 0 ] && mods=("${ONLY[@]}")
    for m in "${mods[@]}"; do in_list "$m" "${PRIVATE_MODULES[@]}" || { perr "'$m' è pubblico: non ha nulla da catturare (è già in git)"; exit 2; }; done
    OUT="${OUT:-$HOME/profile-private-$(date +%Y%m%d).tar.gz.gpg}"
    local stage; stage="$(mktemp -d)"; chmod 700 "$stage"; trap 'rm -rf "$stage"' EXIT
    for m in "${mods[@]}"; do PROFILE_MODULE="$m"; export PROFILE_MODULE; "mod_${m}_capture" "$stage"; done
    PROFILE_MODULE=profile
    plog "contenuto del bundle (solo nomi dei file):"; (cd "$stage" && find . -type f | sort | sed 's/^/    /')
    if [ "$DRY_RUN" -eq 1 ]; then plog "[DRY-RUN] non scrivo $OUT"; return 0; fi
    # shellcheck disable=SC2046
    tar -C "$stage" -cz . | gpg --quiet $(gpg_pass_args) --symmetric --cipher-algo AES256 -o "$OUT" \
        || { perr "cifratura fallita"; exit 1; }
    chmod 600 "$OUT"
    plog "bundle cifrato creato: $OUT"
    plog "NON metterlo in git. Copialo su chiavetta/cloud privato e ricorda la passphrase."
}

case "${1:-}" in
    list) cmd_list;;
    restore) shift; cmd_restore "$@";;
    capture) shift; cmd_capture "$@";;
    -h|--help|"") usage;;
    *) perr "comando sconosciuto: $1"; usage; exit 2;;
esac
