#!/bin/bash
# Modulo cron: righe gestite nel crontab utente (blocco delimitato, idempotente).
mod_cron_desc() { echo "Crontab: pulizia cache kube oraria + report settimanale spazio disco"; }
mod_cron_restore() {
    if ! command -v crontab >/dev/null 2>&1; then
        pwarn "crontab non installato (installa il pacchetto 'cron', fa parte del modulo packages): salto"
        return 0
    fi
    local cur marker="init_debian_distro cron"
    cur="$(crontab -l 2>/dev/null || true)"
    if grep -qF "# >>> $marker >>>" <<<"$cur"; then plog "blocco cron già presente"; return 0; fi
    if [ "$DRY_RUN" -eq 1 ]; then plog "[DRY-RUN] aggiungerei al crontab:"; sed 's/^/    /' "$PROFILE_DIR/files/cron/crontab.txt"; return 0; fi
    { [ -n "$cur" ] && printf '%s\n' "$cur"; printf '# >>> %s >>>\n' "$marker"; cat "$PROFILE_DIR/files/cron/crontab.txt"; printf '# <<< %s <<<\n' "$marker"; } | crontab -
    plog "crontab aggiornato"
}
