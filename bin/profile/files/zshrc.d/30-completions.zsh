# Completamenti caricati solo se il comando esiste
command -v kubectl-lineage >/dev/null 2>&1 && source <(kubectl lineage completion zsh)
