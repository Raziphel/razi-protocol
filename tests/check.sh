#!/usr/bin/env bash
# Run the same local checks as the check job in release.yml, plus the Load tooling tests of load.yml.
set -uo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
cd "$root" || exit 2

tool="${FACTORIO_MOD_TOOLS:-../factorio-mod-tools}/bin/factorio-mod-check"
# The mutant check runs the Lua tests the way tests/run.sh does.
RAZI_LIB_PATH="$(cd "${RAZI_LIB_PATH:-../RaziLib}" && pwd)" || exit 2
export RAZI_LIB_PATH
export LUA_INIT=@tests/lua/razi_lib_bootstrap.lua
failed=0
"$tool" --mutants < /dev/null || failed=1
tests/run.sh || failed=1
python3 -I -m unittest discover -s tests/load -p 'test_*.py' < /dev/null || failed=1
exit "$failed"
