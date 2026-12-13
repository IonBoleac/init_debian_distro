#!/bin/bash
# Install OpenTofu con lo script ufficiale (metodo deb), scaricato su file prima dell'esecuzione
install_OpenTofu() {
    log_message "INFO" "Installing OpenTofu in progress..."
    is_installed "tofu" && return

    if [ "$DRY_RUN" -eq 1 ]; then
        log_message "INFO" "[DRY-RUN] Would download install-opentofu.sh and run it with --install-method deb"
        return
    fi

    local script; script="$(mktemp)"
    verify_command "curl -fsSL https://get.opentofu.org/install-opentofu.sh -o $script"
    if [ $? -ne 0 ]; then
        log_message "ERROR" "Failed to download OpenTofu installer. Check internet connection."
        FAILED_INSTALLATIONS+=("OpenTofu"); rm -f "$script"; return
    fi
    chmod +x "$script"
    verify_command "sudo $script --install-method deb"
    local rc=$?
    rm -f "$script"
    if [ $rc -ne 0 ] || ! command -v tofu &> /dev/null; then
        log_message "ERROR" "OpenTofu installation failed. See logs; manual guide: https://opentofu.org/docs/intro/install/"
        FAILED_INSTALLATIONS+=("OpenTofu"); return
    fi
    log_message "INFO" "OpenTofu successfully installed"
}
