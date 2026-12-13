#!/bin/bash
# Install glab (GitLab CLI) da apt
install_glab() {
    log_message "INFO" "Installing glab in progress..."
    is_installed "glab" && return

    if [ "$DRY_RUN" -eq 1 ]; then
        log_message "INFO" "[DRY-RUN] Would install package: glab"
        return
    fi

    apt_get_install glab
    if [ $? -ne 0 ] || ! command -v glab &> /dev/null; then
        log_message "ERROR" "Failed to install glab via apt. Manual install: https://gitlab.com/gitlab-org/cli#installation"
        FAILED_INSTALLATIONS+=("glab"); return
    fi
    log_message "INFO" "glab successfully installed (run 'glab auth login' yourself)"
}
