#!/usr/bin/env bash
# disk-cleanup.sh — pulizia TRASPARENTE di WSL + Windows (C:)
#
#   ./disk-cleanup.sh                 DRY-RUN: mostra cosa verrebbe eliminato e quanto spazio libera. Non tocca nulla.
#   ./disk-cleanup.sh --apply         Chiede conferma (s/N) voce per voce, mostrando comando e dimensione.
#   ./disk-cleanup.sh --apply --yes   Senza domande, ma SOLO voci di livello 1 (cache che si rigenerano da sole).
#   ./disk-cleanup.sh --apply --yes --all   Come sopra + livello 2 (richiedono re-init/re-download, vedi descrizione).
#
# Cose che lo script NON cancella MAI (le elenca soltanto): Downloads, Desktop, node_modules, ISO, progetti,
# file di sistema Windows (hiberfil, pagefile, $Windows.~WS, Installer...). Per quelle vedi la sezione "DA VALUTARE".
set -u
APPLY=0; YES=0; ALL=0
for a in "$@"; do case "$a" in
  --apply) APPLY=1;; --yes) YES=1;; --all) ALL=1;;
  -h|--help) sed -n '2,12p' "$0"; exit 0;;
  *) echo "Opzione sconosciuta: $a"; exit 1;; esac; done

H() { numfmt --to=iec --suffix=B "${1:-0}" 2>/dev/null || echo "${1:-0}B"; }
WINPROFILE="$(cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')"
WINU="$(wslpath "$WINPROFILE" 2>/dev/null)"
[ -d "$WINU" ] || WINU=""

sz_path() { [ -e "$1" ] && du -sb "$1" 2>/dev/null | cut -f1 || echo 0; }
sz_old()  { [ -d "$1" ] && find "$1" -type f -mtime +"$2" -printf '%s\n' 2>/dev/null | awk '{s+=$1}END{print s+0}' || echo 0; }
tf_dirs() { find "$HOME" -xdev \( -name node_modules -o -name .cache \) -prune -o -type d -name .terraform -print -prune 2>/dev/null; }
sz_tf()   { tf_dirs | while read -r d; do du -sb "$d" 2>/dev/null | cut -f1; done | awk '{s+=$1}END{print s+0}'; }
sz_snap() { snap list --all 2>/dev/null | awk '/disabled/{print $1"_"$3".snap"}' | while read -r f; do stat -c %s "/var/lib/snapd/snaps/$f" 2>/dev/null; done | awk '{s+=$1}END{print s+0}'; }
sz_dock() { docker system df --format '{{.Type}}|{{.Reclaimable}}' 2>/dev/null | awk -F'|' -v t="$1" '$1==t{split($2,a," "); v=a[1]; gsub("B","",v); print v}' | numfmt --from=iec 2>/dev/null || echo 0; }

# ---------- registro voci: id | livello | descrizione | comando di pulizia | funzione-dimensione ----------
IDS=(); declare -A LVL DESC CMD SIZEF NOTE
add() { IDS+=("$1"); LVL[$1]=$2; DESC[$1]=$3; CMD[$1]=$4; SIZEF[$1]=$5; NOTE[$1]=$6; }

add gcloud-logs 1 "gcloud: log CLI più vecchi di 7 giorni (~/.config/gcloud/logs)" \
  'find ~/.config/gcloud/logs -type f -mtime +7 -delete; find ~/.config/gcloud/logs -mindepth 1 -type d -empty -delete' \
  'sz_old ~/.config/gcloud/logs 7' "Sono solo log di debug dei comandi gcloud. Non contengono credenziali."
add npm-cache 1 "npm: cache dei pacchetti scaricati (~/.npm/_cacache)" \
  'npm cache clean --force 2>/dev/null || rm -rf ~/.npm/_cacache' \
  'sz_path ~/.npm/_cacache' "Si ripopola da sola al prossimo npm install (un po' più lento la prima volta)."
add pip-cache 1 "pip: cache (~/.cache/pip)" 'rm -rf ~/.cache/pip/*' 'sz_path ~/.cache/pip' "Si ripopola da sola."
add poetry-cache 1 "poetry: cache pacchetti (~/.cache/pypoetry/cache, NON i virtualenvs)" \
  'rm -rf ~/.cache/pypoetry/cache/*' 'sz_path ~/.cache/pypoetry/cache' "Si ripopola da sola."
add go-build 1 "Go: build cache e node-gyp (~/.cache/go-build, node-gyp)" \
  'rm -rf ~/.cache/go-build/* ~/.cache/node-gyp/*' 'echo $(( $(sz_path ~/.cache/go-build) + $(sz_path ~/.cache/node-gyp) ))' "Si ricostruisce alla prossima compilazione."
add tmp-claude 1 "/tmp/claude-*: file temporanei di Claude Code più vecchi di 2 giorni" \
  'find /tmp/claude-* -type f -mtime +2 -delete 2>/dev/null' 'sz_old /tmp/claude-1000 2' "Solo file non toccati da 2+ giorni (la sessione attiva non viene toccata)."
add win-usertemp 1 "Windows: %LOCALAPPDATA%\\Temp, file più vecchi di 3 giorni (incl. wsl-crashes, DiagOutputDir)" \
  'find "$WINU/AppData/Local/Temp" -type f -mtime +3 -delete 2>/dev/null; find "$WINU/AppData/Local/Temp" -mindepth 1 -type d -empty -delete 2>/dev/null' \
  'sz_old "$WINU/AppData/Local/Temp" 3' "Cartella Temp standard. I file in uso da altri programmi vengono saltati."
add win-systemp 1 "Windows: C:\\Windows\\Temp e C:\\Temp, file più vecchi di 7 giorni" \
  'find /mnt/c/Windows/Temp /mnt/c/Temp -type f -mtime +7 -delete 2>/dev/null' \
  'echo $(( $(sz_old /mnt/c/Windows/Temp 7) + $(sz_old /mnt/c/Temp 7) ))' "Poco spazio, ma sicuro. Potrebbe richiedere WSL/PowerShell come amministratore."
add apt-cache 1 "apt: pacchetti .deb scaricati (/var/cache/apt, richiede sudo)" 'sudo apt-get clean' 'sz_path /var/cache/apt/archives' "Si riscaricano solo se reinstalli."
add snap-old 1 "snap: vecchie revisioni disabilitate (richiede sudo)" \
  "snap list --all | awk '/disabled/{print \$1, \$3}' | while read -r n r; do sudo snap remove \"\$n\" --revision=\"\$r\"; done" \
  'sz_snap' "Sono versioni già sostituite; snap tiene l'ultima attiva."
add browsers 2 "Playwright + Selenium: browser scaricati (~/.cache/ms-playwright, selenium)" \
  'rm -rf ~/.cache/ms-playwright ~/.cache/selenium' 'echo $(( $(sz_path ~/.cache/ms-playwright) + $(sz_path ~/.cache/selenium) ))' \
  "LIVELLO 2: al prossimo test e2e vengono riscaricati (~1 GB)."
add terraform-dirs 2 "Terraform: cartelle .terraform nei tuoi progetti (provider scaricati da 'init')" \
  'tf_dirs | while read -r d; do rm -rf "$d"; done' 'sz_tf' \
  "LIVELLO 2: NON tocca .terraform.lock.hcl né i .tf né lo state remoto. Per lavorare di nuovo su quel progetto devi rifare 'terraform init' TU. Consiglio: export TF_PLUGIN_CACHE_DIR=\$HOME/.terraform.d/plugin-cache (mkdir -p prima) così i provider sono condivisi tra progetti e non duplicati."
add docker-build 2 "Docker: build cache (docker builder prune)" 'docker builder prune -af' 'sz_dock "Build Cache"' \
  "LIVELLO 2: le prossime build ripartono da zero (più lente)."
add docker-images 2 "Docker: immagini inutilizzate da alcun container (docker image prune -a)" 'docker image prune -af' 'sz_dock Images' \
  "LIVELLO 2: verranno riscaricate se servono. Non tocca container né volumi."

# ---------- report ----------
echo "=============================================================="
[ $APPLY -eq 1 ] && echo " MODALITÀ: APPLICA ELIMINAZIONI" || echo " MODALITÀ: DRY-RUN (non viene cancellato nulla)"
echo " $(date '+%F %T')   |   profilo Windows: ${WINU:-non trovato}"
echo "=============================================================="
printf "\nDisco C:   "; df -h /mnt/c | awk 'NR==2{print $3" usati su "$2" ("$5"), liberi "$4}'
echo
printf "%-16s %-4s %10s  %s\n" VOCE LIV LIBERA DESCRIZIONE
printf "%-16s %-4s %10s  %s\n" ---------------- ---- ---------- -----------
TOTAL=0; declare -A SZ
for id in "${IDS[@]}"; do
  s=$(eval "${SIZEF[$id]}" 2>/dev/null); s=${s:-0}; SZ[$id]=$s; TOTAL=$((TOTAL+s))
  printf "%-16s %-4s %10s  %s\n" "$id" "L${LVL[$id]}" "$(H "$s")" "${DESC[$id]}"
done
echo "                                ----------"
printf "%-26s %10s\n" "TOTALE recuperabile" "$(H $TOTAL)"
echo "   (L1 = si rigenera da solo, rischio nullo | L2 = costo di re-download/re-init, richiede --all)"

# ---------- cose da valutare a mano (mai cancellate dallo script) ----------
echo; echo "================ DA VALUTARE A MANO (lo script NON le tocca) ================"
echo "--- Dischi virtuali WSL/Docker su C: (file reale vs dati dentro) ---"
for v in "$WINU"/AppData/Local/Packages/*Ubuntu*/LocalState/ext4.vhdx "$WINU"/AppData/Local/Docker/wsl/disk/docker_data.vhdx; do
  [ -f "$v" ] && printf "  %8s  %s\n" "$(H "$(stat -c %s "$v")")" "${v#"$WINU"/}"; done
printf "  Dentro Ubuntu sono realmente usati: %s  (il .vhdx cresce ma NON si rimpicciolisce da solo)\n" "$(df -h --output=used / | tail -1 | tr -d ' ')"
echo "  -> Compattazione: vedi README-cleanup in fondo allo script / risposta di Claude."
echo "--- File grandi in Downloads (>200MB, ordine per dimensione) ---"
[ -n "$WINU" ] && find "$WINU/Downloads" -maxdepth 2 -type f -size +200M -printf '%s\t%TY-%Tm-%Td\t%p\n' 2>/dev/null | sort -rn | head -25 | \
  while IFS=$'\t' read -r b d p; do printf "  %8s  %s  %s\n" "$(H "$b")" "$d" "${p#"$WINU"/}"; done
echo "--- Cartelle node_modules più grandi (si ricreano con npm install) ---"
find "$HOME" -xdev -type d -name node_modules -prune 2>/dev/null | while read -r d; do echo "$(sz_path "$d") $d"; done | sort -rn | head -6 | \
  while read -r b p; do printf "  %8s  %s\n" "$(H "$b")" "$p"; done
echo "--- Windows: pagefile / hiberfil (file di sistema, gestione via impostazioni) ---"
for f in pagefile.sys hiberfil.sys; do
  s=$(powershell.exe -NoProfile -Command '(Get-ChildItem C:\ -Force -File | ? Name -eq "'"$f"'").Length' 2>/dev/null | tr -d '\r'); [ -n "$s" ] && printf "  %8s  C:\\%s\n" "$(H "$s")" "$f"; done
echo "--- Windows: cartelle di sistema grandi (usare 'Pulizia disco' > 'Pulisci file di sistema', non rm) ---"
for d in '$Windows.~WS' '$WinREAgent' SWSetup; do [ -e "/mnt/c/$d" ] && printf "  %8s  C:\\%s\n" "$(H "$(sz_path "/mnt/c/$d")")" "$d"; done

# ---------- applicazione ----------
if [ $APPLY -eq 0 ]; then
  echo; echo "DRY-RUN terminato: nessun file modificato. Per eliminare davvero: $0 --apply"; exit 0; fi
echo; echo "================ ELIMINAZIONE ================"
FREED=0
for id in "${IDS[@]}"; do
  [ "${SZ[$id]}" -le 0 ] && continue
  if [ $YES -eq 1 ]; then
    [ "${LVL[$id]}" = 2 ] && [ $ALL -eq 0 ] && { echo "[salto L2] $id (usa --all)"; continue; }
  else
    echo; echo "[$id] ${DESC[$id]}"; echo "   spazio: $(H "${SZ[$id]}")"; echo "   nota:   ${NOTE[$id]}"; echo "   comando: ${CMD[$id]}"
    read -r -p "   Eseguire? [s/N] " r; [[ "$r" =~ ^[sSyY]$ ]] || { echo "   saltato"; continue; }
  fi
  echo ">> $id: ${CMD[$id]}"; eval "${CMD[$id]}" && FREED=$((FREED+${SZ[$id]}))
done
echo; echo "Stimato liberato: $(H $FREED)"; df -h /mnt/c | awk 'NR==2{print "Disco C: liberi "$4" ("$5" usato)"}'
echo "NB: lo spazio dentro Ubuntu/Docker torna a C: solo dopo la compattazione dei .vhdx."
