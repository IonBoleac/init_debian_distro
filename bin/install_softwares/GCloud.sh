#!/bin/bash
# Install Google Cloud CLI (+ gke-gcloud-auth-plugin) dal repo apt ufficiale
install_GCloud() {
    log_message "INFO" "Installing Google Cloud CLI in progress..."
    is_installed "gcloud" && return

    if [ "$DRY_RUN" -eq 1 ]; then
        log_message "INFO" "[DRY-RUN] Would add Google Cloud apt repo and install google-cloud-cli + gke-gcloud-auth-plugin"
        return
    fi

    apt_get_install apt-transport-https ca-certificates gnupg curl
    verify_command "curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo gpg --dearmor --yes -o /usr/share/keyrings/cloud.google.gpg"
    if [ $? -ne 0 ]; then
        log_message "ERROR" "Failed to download Google Cloud GPG key. Check internet connection."
        FAILED_INSTALLATIONS+=("GCloud"); return
    fi
    echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" \
        | sudo tee /etc/apt/sources.list.d/google-cloud-sdk.list > /dev/null
    sudo apt-get update > /dev/null 2>> "$LOG_FILE"
    apt_get_install google-cloud-cli google-cloud-cli-gke-gcloud-auth-plugin
    if [ $? -ne 0 ]; then
        log_message "ERROR" "Failed to install google-cloud-cli. Run 'sudo apt-get update' and check the repository configuration."
        FAILED_INSTALLATIONS+=("GCloud"); return
    fi
    log_message "INFO" "Google Cloud CLI successfully installed (run 'gcloud auth login' yourself)"
}
