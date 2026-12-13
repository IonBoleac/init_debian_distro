#!/bin/bash
# Install Terraform + Vault dal repo apt HashiCorp (solo installazione: init/plan/apply li lancia l'utente)
install_HashiCorp() {
    log_message "INFO" "Installing HashiCorp tools (terraform, vault) in progress..."
    if is_installed "terraform" && is_installed "vault"; then return; fi

    if [ "$DRY_RUN" -eq 1 ]; then
        log_message "INFO" "[DRY-RUN] Would add HashiCorp apt repo and install terraform and vault"
        return
    fi

    apt_get_install gnupg curl lsb-release ca-certificates
    verify_command "curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor --yes -o /usr/share/keyrings/hashicorp-archive-keyring.gpg"
    if [ $? -ne 0 ]; then
        log_message "ERROR" "Failed to download HashiCorp GPG key. Check internet connection."
        FAILED_INSTALLATIONS+=("HashiCorp"); return
    fi
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
        | sudo tee /etc/apt/sources.list.d/hashicorp.list > /dev/null
    sudo apt-get update > /dev/null 2>> "$LOG_FILE"
    apt_get_install terraform vault
    if [ $? -ne 0 ]; then
        log_message "ERROR" "Failed to install terraform/vault. Check that HashiCorp supports your distro codename: $(lsb_release -cs)"
        FAILED_INSTALLATIONS+=("HashiCorp"); return
    fi
    log_message "INFO" "HashiCorp tools successfully installed"
}
