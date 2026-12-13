#!/bin/bash
# Modulo zsh: frammenti ~/.zshrc.d/*.zsh + loader idempotente in ~/.zshrc.
mod_zsh_desc() { echo "Frammenti zsh (PATH, env, completamenti) in ~/.zshrc.d + loader in ~/.zshrc"; }
mod_zsh_restore() {
    local f
    for f in "$PROFILE_DIR"/files/zshrc.d/*.zsh; do
        install_file "$f" "$HOME/.zshrc.d/$(basename "$f")" 644
    done
    ensure_block "$HOME/.zshrc" "init_debian_distro zshrc.d" \
'for _f in "$HOME"/.zshrc.d/*.zsh(N); do source "$_f"; done; unset _f'
}
