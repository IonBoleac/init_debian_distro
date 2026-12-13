#!/bin/bash
# Install Azure CLI con lo script ufficiale Microsoft (scaricato su file, non in pipe a sudo)
install_AzureCLI() {
    log_message "INFO" "Installing Azure CLI in progress..."
    is_installed "az" && return

    if [ "$DRY_RUN" -eq 1 ]; then
        log_message "INFO" "[DRY-RUN] Would download https://aka.ms/InstallAzureCLIDeb and run it"
        return
    fi

    local script; script="$(mktemp)"
    verify_command "curl -fsSL https://aka.ms/InstallAzureCLIDeb -o $script"
    if [ $? -ne 0 ]; then
        log_message "ERROR" "Failed to download Azure CLI installer. Check internet connection."
        FAILED_INSTALLATIONS+=("AzureCLI"); rm -f "$script"; return
    fi
    verify_command "sudo bash $script"
    local rc=$?
    rm -f "$script"
    if [ $rc -ne 0 ] || ! command -v az &> /dev/null; then
        log_message "ERROR" "Azure CLI installation failed. See logs; manual guide: https://learn.microsoft.com/cli/azure/install-azure-cli-linux"
        FAILED_INSTALLATIONS+=("AzureCLI"); return
    fi
    log_message "INFO" "Azure CLI successfully installed (run 'az login' yourself)"
}
