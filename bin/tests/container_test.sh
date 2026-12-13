#!/bin/bash
# Test end-to-end DENTRO un container effimero (lanciato da bin/test_in_container.sh).
# Gira come utente non-root "tester" con sudo senza password. Usa SOLO segreti finti.
set -u
REPO="$HOME/repo"; FULL="${FULL:-0}"
PASS=0; FAIL=0
ok()   { echo "  ✅ $*"; PASS=$((PASS+1)); }
ko()   { echo "  ❌ $*"; FAIL=$((FAIL+1)); }
check(){ local d="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$d"; else ko "$d"; fi; }
section(){ echo; echo "=== $* ==="; }
cd "$REPO/bin" || exit 1

section "1. Sintassi e costanti"
check "run_syntax_check" ../bin/run_syntax_check.sh
check "verify_constants" ./verify_constants.sh

section "2. profile.sh list / dry-run (non deve toccare nulla)"
check "list" ./profile.sh list
./profile.sh restore --dry-run >/tmp/dry.log 2>&1; check "restore --dry-run exit 0" test $? -eq 0
check "dry-run non crea ~/.zshrc.d" test ! -e "$HOME/.zshrc.d"
check "dry-run non crea ~/.local/bin/disk-cleanup" test ! -e "$HOME/.local/bin/disk-cleanup"

section "3. Restore reale moduli pubblici (senza bundle)"
./profile.sh restore --only packages,zsh,tools,cron,secrets >/tmp/real.log 2>&1; check "restore exit 0" test $? -eq 0
check "pacchetto zsh installato" dpkg -s zsh
check "frammenti zsh presenti" test -f "$HOME/.zshrc.d/20-env.zsh"
check "cache provider creata" test -d "$HOME/.terraform.d/plugin-cache"
check "disk-cleanup eseguibile" test -x "$HOME/.local/bin/disk-cleanup"
check "crontab contiene il blocco" bash -c 'crontab -l | grep -q "init_debian_distro cron"'
check "template segreti con CHANGE_ME, perm 600" bash -c 'grep -q CHANGE_ME ~/.zshrc.d/90-secrets.zsh && [ "$(stat -c %a ~/.zshrc.d/90-secrets.zsh)" = 600 ]'
check "zsh vede TF_PLUGIN_CACHE_DIR" bash -c '[ "$(zsh -c "source ~/.zshrc 2>/dev/null; echo \$TF_PLUGIN_CACHE_DIR")" = "$HOME/.terraform.d/plugin-cache" ]'

section "4. Idempotenza (secondo restore identico)"
before="$(md5sum ~/.zshrc | cut -d' ' -f1)$(crontab -l | md5sum)"
./profile.sh restore --only zsh,tools,cron,secrets >/tmp/real2.log 2>&1; check "secondo restore exit 0" test $? -eq 0
after="$(md5sum ~/.zshrc | cut -d' ' -f1)$(crontab -l | md5sum)"
check ".zshrc e crontab invariati" test "$before" = "$after"
check "blocco zshrc.d una sola volta" test "$(grep -c '>>> init_debian_distro zshrc.d' ~/.zshrc)" = 1

section "5. Capture -> restore cifrato con segreti FINTI"
FAKE="$(mktemp -d)"; export REAL_HOME="$HOME"
mkdir -p "$FAKE/.ssh" "$FAKE/.claude/agents" "$FAKE/.claude/projects/-home-x/memory" "$FAKE/.kube"
echo "export GITLAB_TOKEN='glpat-FAKE-1234'" > "$FAKE/.zshrc"
echo "export NOTHING_SECRET_HERE=1" | sed 's/NOTHING_SECRET_HERE/PLAIN_VAR/' >> "$FAKE/.zshrc"
echo "FAKE-PRIVATE-KEY" > "$FAKE/.ssh/id_test"; chmod 644 "$FAKE/.ssh/id_test"
echo "# istruzioni finte" > "$FAKE/.claude/CLAUDE.md"
echo "memoria finta" > "$FAKE/.claude/projects/-home-x/memory/MEMORY.md"
echo "kube-fake" > "$FAKE/.kube/config"
echo "testpass" > /tmp/pp; chmod 600 /tmp/pp
HOME="$FAKE" PROFILE_PASSPHRASE_FILE=/tmp/pp ./profile.sh capture --out /tmp/bundle.gpg >/tmp/cap.log 2>&1; check "capture exit 0" test $? -eq 0
check "bundle esiste" test -s /tmp/bundle.gpg
check "bundle NON contiene testo in chiaro" bash -c '! grep -aq "glpat-FAKE" /tmp/bundle.gpg'
check "ssh 644 nel bundle non si perde" bash -c 'gpg --batch --pinentry-mode loopback --passphrase-file /tmp/pp -d /tmp/bundle.gpg 2>/dev/null | tar -tz | grep -q ".ssh/id_test"'
check "variabile non segreta NON nel bundle" bash -c '! gpg --batch --pinentry-mode loopback --passphrase-file /tmp/pp -d /tmp/bundle.gpg 2>/dev/null | tar -xzO 2>/dev/null | grep -q PLAIN_VAR'
check "passphrase errata fallisce" bash -c 'echo wrong > /tmp/pp2; ! HOME="$(mktemp -d)" PROFILE_PASSPHRASE_FILE=/tmp/pp2 ./profile.sh restore --only secrets --bundle /tmp/bundle.gpg'
NEW="$(mktemp -d)"
HOME="$NEW" PROFILE_PASSPHRASE_FILE=/tmp/pp ./profile.sh restore --only secrets,claude --bundle /tmp/bundle.gpg >/tmp/rest.log 2>&1; check "restore bundle exit 0" test $? -eq 0
check "token ripristinato" grep -q "glpat-FAKE-1234" "$NEW/.zshrc.d/90-secrets.zsh"
check "90-secrets perm 600" test "$(stat -c %a "$NEW/.zshrc.d/90-secrets.zsh")" = 600
check "chiave ssh riportata a 600" test "$(stat -c %a "$NEW/.ssh/id_test")" = 600
check "CLAUDE.md ripristinato" grep -q istruzioni "$NEW/.claude/CLAUDE.md"
check "memoria Claude ripristinata" test -f "$NEW/.claude/projects/-home-x/memory/MEMORY.md"
check "kube config ripristinato" grep -q kube-fake "$NEW/.kube/config"
check "nessun segreto nel repo" bash -c '! grep -rIl "glpat-\|AIzaSy\|hvs\.CAES\|ATATT3x" "$REPO" --exclude-dir=.git'

section "6. Installer software (nuovi)"
LIGHT=(glab Poetry OpenTofu HashiCorp ClaudeCode)
[ "$FULL" = 1 ] && LIGHT+=(GCloud AzureCLI)
./install_softwares.sh -i "${LIGHT[@]}" </dev/null >/tmp/inst.log 2>&1; check "install_softwares exit 0" test $? -eq 0
export PATH="$HOME/.local/bin:$PATH"
check "glab installato" command -v glab
check "poetry installato" test -x "$HOME/.local/bin/poetry"
check "tofu installato (dpkg)" dpkg -s tofu
check "terraform installato (dpkg, NON eseguito)" dpkg -s terraform
check "vault installato (dpkg)" dpkg -s vault
check "claude installato" bash -c 'command -v claude || test -x ~/.local/bin/claude'
if [ "$FULL" = 1 ]; then
  check "gcloud installato" command -v gcloud
  check "gke-gcloud-auth-plugin" command -v gke-gcloud-auth-plugin
  check "az installato" command -v az
fi
./install_softwares.sh -i glab </dev/null >/tmp/inst2.log 2>&1; check "re-run installer idempotente (exit 0)" test $? -eq 0

echo; echo "=========== RISULTATO: $PASS ok, $FAIL falliti ==========="
[ "$FAIL" -eq 0 ] || { echo "--- tail log ---"; tail -20 /tmp/real.log /tmp/inst.log 2>/dev/null; }
exit "$FAIL"
