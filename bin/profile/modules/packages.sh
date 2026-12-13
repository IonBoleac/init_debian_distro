#!/bin/bash
# Modulo packages: pacchetti apt di base da files/packages.apt.
mod_packages_desc() { echo "Pacchetti apt di base (files/packages.apt): zsh, jq, tmux, cron, pipx, ..."; }
mod_packages_restore() {
    command -v apt-get >/dev/null 2>&1 || { pwarn "apt-get assente: salto"; return 0; }
    local pkgs=() p
    while IFS= read -r p; do
        p="${p%%#*}"; p="${p//[[:space:]]/}"
        [ -n "$p" ] && pkgs+=("$p")
    done < "$PROFILE_DIR/files/packages.apt"
    local missing=()
    for p in "${pkgs[@]}"; do dpkg -s "$p" >/dev/null 2>&1 || missing+=("$p"); done
    if [ ${#missing[@]} -eq 0 ]; then plog "tutti i pacchetti sono già installati"; return 0; fi
    plog "da installare: ${missing[*]}"
    run $SUDO apt-get update -qq
    run env DEBIAN_FRONTEND=noninteractive $SUDO apt-get install -y "${missing[@]}"
}
