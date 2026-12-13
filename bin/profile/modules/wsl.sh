#!/bin/bash
# Modulo wsl: .wslconfig lato Windows e /etc/wsl.conf (solo se si gira in WSL).
mod_wsl_desc() { echo "WSL: ~/.wslconfig su Windows (sparseVhd, autoMemoryReclaim) e /etc/wsl.conf (systemd)"; }
mod_wsl_restore() {
    if ! is_wsl; then plog "non è WSL: modulo non applicabile, salto"; return 0; fi
    local wh; wh="$(windows_home)"
    if [ -n "$wh" ] && [ -d "$wh" ]; then
        INSTALL_FILE_BACKUP=1 install_file "$PROFILE_DIR/files/wslconfig" "$wh/.wslconfig" 644
    else
        pwarn "home Windows non trovata: crea a mano C:\\Users\\<utente>\\.wslconfig con il contenuto di files/wslconfig"
    fi
    if [ ! -f /etc/wsl.conf ]; then
        run $SUDO install -m 644 "$PROFILE_DIR/files/wsl.conf" /etc/wsl.conf
    else
        plog "/etc/wsl.conf già presente: non lo tocco"
    fi
    plog "ESEGUI TU da PowerShell dopo il restore:  wsl --shutdown ; wsl --manage <distro> --set-sparse true"
}
