#!/usr/bin/env bash
# Run the same local checks as the check job in release.yml.
set -uo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
cd "$root" || exit 2

tool="${FACTORIO_MOD_TOOLS:-../factorio-mod-tools}/bin/factorio-mod-check"
failed=0
"$tool" < /dev/null || failed=1
tests/run.sh || failed=1
exit "$failed"
