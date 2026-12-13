#!/bin/bash
# Modulo tools: cache provider Terraform + script di pulizia disco in ~/.local/bin.
mod_tools_desc() { echo "Cartella cache provider Terraform e comando 'disk-cleanup' in ~/.local/bin"; }
mod_tools_restore() {
    run mkdir -p "$HOME/.terraform.d/plugin-cache"
    plog "cache provider: $HOME/.terraform.d/plugin-cache"
    install_file "$PROFILE_DIR/files/disk-cleanup.sh" "$HOME/.local/bin/disk-cleanup" 755
}
