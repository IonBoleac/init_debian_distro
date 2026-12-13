# Profilo macchina (cambio PC "pari pari")

```bash
cd bin
./profile.sh list                                   # moduli disponibili
./profile.sh restore --dry-run                      # anteprima: non modifica nulla
./profile.sh restore --bundle ~/profile-private-AAAAMMGG.tar.gz.gpg
./profile.sh capture                                # sul VECCHIO pc: crea il bundle cifrato (segreti, ssh, kube, Claude)
./test_in_container.sh [--full]                     # test end-to-end in container Docker effimero
```

| Modulo | Dove vive | Cosa fa |
|---|---|---|
| packages, zsh, tools, cron, wsl | git (`files/`) | pacchetti apt, `~/.zshrc.d`, cache provider Terraform + `disk-cleanup`, crontab, `.wslconfig` |
| secrets, claude | **solo bundle cifrato** (gpg AES256) | token da `~/.zshrc`, `~/.ssh`, `.kube/config`, `.terraformrc`, `.gitconfig`, `~/.claude` (CLAUDE.md, settings, agents, memoria) |

Senza bundle, `secrets` installa i template `files/*.example` con valori `CHANGE_ME` (non sovrascrive mai file esistenti).
Software da installare sul nuovo PC: `./install_softwares.sh -a` (include GCloud, AzureCLI, HashiCorp, OpenTofu, ClaudeCode, Poetry, glab).

Flusso completo su nuovo PC: `run_app.sh` → opzione 4 (terminale), 1 (software), 6 (profile restore).
Non automatizzabile: login (`gcloud auth login`, `az login`, `claude`), `wsl --manage <distro> --set-sparse true`.
