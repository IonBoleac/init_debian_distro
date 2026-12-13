# Variabili d'ambiente NON sensibili. I token vanno in 90-secrets.zsh (bundle cifrato, mai in git).
export NODE_OPTIONS="--no-network-family-autoselection"

# Terraform/OpenTofu: provider condivisi tra progetti (la cartella viene creata dal modulo "tools").
export TF_PLUGIN_CACHE_DIR="$HOME/.terraform.d/plugin-cache"
