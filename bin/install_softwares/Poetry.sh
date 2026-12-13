#!/bin/bash
# Install Poetry tramite pipx
install_Poetry() {
    log_message "INFO" "Installing Poetry in progress..."
    is_installed "poetry" && return
    [ -x "$HOME/.local/bin/poetry" ] && { log_message "INFO" "poetry already installed in ~/.local/bin"; return; }

    if [ "$DRY_RUN" -eq 1 ]; then
        log_message "INFO" "[DRY-RUN] Would install pipx (apt) and run: pipx install poetry"
        return
    fi

    apt_get_install pipx python3-venv
    if [ $? -ne 0 ]; then
        log_message "ERROR" "Failed to install pipx."
        FAILED_INSTALLATIONS+=("Poetry"); return
    fi
    verify_command "pipx install poetry"
    if [ $? -ne 0 ]; then
        log_message "ERROR" "pipx install poetry failed. Try manually: pipx install poetry"
        FAILED_INSTALLATIONS+=("Poetry"); return
    fi
    log_message "INFO" "Poetry successfully installed (in ~/.local/bin, già nel PATH via ~/.zshrc.d)"
}
