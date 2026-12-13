#!/bin/bash
# Modulo claude (PRIVATO): istruzioni globali, settings, agenti e memoria di Claude Code.
# NON include skills/plugin (si reinstallano), né credenziali (.credentials.json: rifai il login).
PRIVATE_PATHS_claude=(.claude/CLAUDE.md .claude/settings.json .claude/settings.local.json .claude/statusline-command.sh .claude/agents)
mod_claude_desc() { echo "[privato] ~/.claude: CLAUDE.md, settings, agents, statusline e memoria dei progetti"; }
mod_claude_capture() {
    local stage="$1" d
    stage_copy "$stage" "${PRIVATE_PATHS_claude[@]}"
    for d in "$HOME"/.claude/projects/*/memory; do
        [ -d "$d" ] && stage_copy "$stage" "${d#"$HOME"/}"
    done
}
mod_claude_restore() {
    [ -n "${STAGE:-}" ] && [ -d "$STAGE" ] || { pwarn "nessun bundle: salto"; return 0; }
    local d
    unstage_copy "$STAGE" "${PRIVATE_PATHS_claude[@]}"
    for d in "$STAGE"/.claude/projects/*/memory; do
        [ -d "$d" ] && unstage_copy "$STAGE" "${d#"$STAGE"/}"
    done
    plog "Claude Code: rifai il login (claude → /login); plugin e skills si reinstallano da Claude Code."
    return 0
}
