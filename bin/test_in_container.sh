#!/bin/bash
# Test effimero: lancia tutto in un container Docker usa-e-getta (--rm) basato su ubuntu:24.04.
#   ./test_in_container.sh          # test veloce (installer leggeri)
#   ./test_in_container.sh --full   # include anche GCloud e AzureCLI (scarica centinaia di MB)
# Il repo viene copiato nel container (sola lettura dall'host): niente resta sul tuo sistema.
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FULL=0; [ "${1:-}" = "--full" ] && FULL=1
IMAGE="${TEST_IMAGE:-ubuntu:24.04}"
exec docker run --rm -e FULL="$FULL" -v "$ROOT":/src:ro "$IMAGE" bash -c '
  set -e
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq && apt-get install -y -qq sudo curl wget git gnupg ca-certificates lsb-release >/dev/null
  useradd -m -s /bin/bash tester && echo "tester ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/tester
  cp -r /src /home/tester/repo && chown -R tester:tester /home/tester/repo
  su tester -c "FULL=$FULL bash /home/tester/repo/bin/tests/container_test.sh"
'
