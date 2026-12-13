#!/bin/bash
# Install Claude Code (installer nativo ufficiale -> ~/.local/bin/claude)
install_ClaudeCode() {
    log_message "INFO" "Installing Claude Code in progress..."
    is_installed "claude" && return
    [ -x "$HOME/.local/bin/claude" ] && { log_message "INFO" "claude already installed in ~/.local/bin"; return; }

    if [ "$DRY_RUN" -eq 1 ]; then
        log_message "INFO" "[DRY-RUN] Would download https://claude.ai/install.sh and run it"
        return
    fi

    local script; script="$(mktemp)"
    verify_command "curl -fsSL https://claude.ai/install.sh -o $script"
    if [ $? -ne 0 ]; then
        log_message "ERROR" "Failed to download the Claude Code installer. Check internet connection."
        FAILED_INSTALLATIONS+=("ClaudeCode"); rm -f "$script"; return
    fi
    verify_command "bash $script"
    local rc=$?
    rm -f "$script"
    if [ $rc -ne 0 ] || { ! command -v claude &> /dev/null && [ ! -x "$HOME/.local/bin/claude" ]; }; then
        log_message "ERROR" "Claude Code installation failed. See logs; docs: https://docs.claude.com/claude-code"
        FAILED_INSTALLATIONS+=("ClaudeCode"); return
    fi
    log_message "INFO" "Claude Code successfully installed (run 'claude' and log in)"
}
