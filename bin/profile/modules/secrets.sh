#!/bin/bash
# Modulo secrets (PRIVATO): token, chiavi ssh, kube config. Vive solo nel bundle cifrato.
PRIVATE_PATHS_secrets=(.ssh .terraformrc .kube/config .gitconfig .config/gcloud/configurations .config/gcloud/active_config .config/glab-cli)
mod_secrets_desc() { echo "[privato] token da ~/.zshrc, chiavi ssh, kube config, .terraformrc, .gitconfig, config gcloud"; }
mod_secrets_capture() {   # $1 = stage dir
    local stage="$1" n=0
    mkdir -p "$stage/.zshrc.d"
    if [ -f "$HOME/.zshrc" ]; then
        grep -E "^[[:space:]]*export[[:space:]]+[A-Za-z0-9_]*(TOKEN|KEY|SECRET|PASSWORD|PASSWD)[A-Za-z0-9_]*=" "$HOME/.zshrc" > "$stage/.zshrc.d/90-secrets.zsh" || true
        n=$(wc -l < "$stage/.zshrc.d/90-secrets.zsh")
    fi
    [ -f "$HOME/.zshrc.d/90-secrets.zsh" ] && cat "$HOME/.zshrc.d/90-secrets.zsh" >> "$stage/.zshrc.d/90-secrets.zsh"
    chmod 600 "$stage/.zshrc.d/90-secrets.zsh"
    plog "estratte $n variabili segrete da ~/.zshrc (solo nel bundle; ~/.zshrc NON viene modificato)"
    stage_copy "$stage" "${PRIVATE_PATHS_secrets[@]}"
}
mod_secrets_restore() {   # usa $STAGE (bundle decifrato)
    if [ -z "${STAGE:-}" ] || [ ! -d "$STAGE" ]; then
        pwarn "nessun bundle: installo i TEMPLATE con valori CHANGE_ME (compilali a mano)"
        INSTALL_FILE_BACKUP=0 install_placeholder "$PROFILE_DIR/files/secrets.zsh.example" "$HOME/.zshrc.d/90-secrets.zsh"
        INSTALL_FILE_BACKUP=0 install_placeholder "$PROFILE_DIR/files/terraformrc.example" "$HOME/.terraformrc"
        return 0
    fi
    unstage_copy "$STAGE" .zshrc.d/90-secrets.zsh "${PRIVATE_PATHS_secrets[@]}"
    [ "$DRY_RUN" -eq 0 ] && [ -d "$HOME/.ssh" ] && { chmod 700 "$HOME/.ssh"; find "$HOME/.ssh" -type f ! -name '*.pub' -exec chmod 600 {} +; }
    [ "$DRY_RUN" -eq 0 ] && [ -f "$HOME/.zshrc.d/90-secrets.zsh" ] && chmod 600 "$HOME/.zshrc.d/90-secrets.zsh"
    [ "$DRY_RUN" -eq 0 ] && [ -f "$HOME/.terraformrc" ] && chmod 600 "$HOME/.terraformrc"
    return 0
}
