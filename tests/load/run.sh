#!/usr/bin/env bash
# Loads razi-protocol and the mods it needs in a real headless game, as a player gets it: a new map, then some ticks,
# for each difficulty. A prototype error, a Lua error at start or a bad number in the data (see check-mod/) fails it.
# The game logs are also scanned for warnings and errors (log_scan.py, accepted lines in log-allowed.txt).
# After the first new map the game writes the names of the prototypes in English and Russian, and two items, fluids,
# resources or map generator controls with one name fail it (tests/load/names.py, accepted ones in name-collisions.txt).
# Then the tests of tests/funit run in the same game with the FUnit mod; a failed test, a missing report or a suite that
# ran no test fails it too.
# Optional dependencies ("?") stay off unless --optional-mods names them. Needs bash, python3 and curl; downloading the
# game needs Linux x64.
#
#   FACTORIO_USERNAME=<account> FACTORIO_TOKEN=<player token> tests/load/run.sh
#   tests/load/run.sh --factorio-bin /path/to/factorio --pool ../razi-latest-mods     # no account, mods from a folder
#
#   --game VERSION        Factorio version; default the version of --factorio-bin, else the stable headless build
#   --factorio-bin PATH   use this game instead of downloading the headless build
#   --difficulty LIST     values of razi-difficulty-preset to load, default "normal nightmare"
#   --pool DIR            take the mods from the zips in DIR (newest of each), repeatable; no portal, no account
#   --optional-mods FILE  include optional mods from this list and their dependencies
#   --setting KEY=VALUE   set a mod startup setting; repeatable
#   --extra-own-names FILE also check a second razi-owned name baseline
#   --ticks N             ticks to run after the new map, default 60
#   --work DIR            working folder, default .load in the repository
#   --resolved            <work>/mods.lock was made by the caller (mods.py resolve): do not resolve again
#   --tree                load the working tree; by default the committed tree as `git archive` packs it, like a release
#   --no-funit            do not run the FUnit tests (tests/funit); the load check alone
#   --no-names            do not look for two prototypes with one name (tests/load/names.py)
#   --no-files            do not check files named by prototypes or their icon sizes
#   --png-sizes DIR       cache mod PNG sizes, default <repository>/.load/png-sizes
#   --no-own-names        do not check razi-owned prototype and setting names against their baseline
#   --update-own-names    write the current razi-owned names to tests/load/own-names.txt
#   --force               run the game load again when this tree and mod list already passed
#   --no-log-scan         do not scan the game logs for warnings and errors (tests/load/log_scan.py)
#   --ref REF             pack this git ref instead of HEAD; use it with --released-before to resolve its mods
#   --released-before DATE resolve portal releases no later than this ISO 8601 date
#   --no-check-mod        do not load the current check-mod or read razi-load-check from the game output
#   --test-mod DIR        add a test mod to every load; repeatable and independent of --no-check-mod
#   --bump-version        pack HEAD with its patch version raised by one; incompatible with --ref/--tree
#   --map-out PATH        copy the created map to PATH after its first create step
#   --map-in PATH         load PATH instead of creating a map, then run the ticks check
#   --keep-unused         leave other locks' files in the shared mods cache
#
# The mods are resolved with tests/load/mods.py (portal API, newest release for the game version), cached in
# <work>/mods-cache and linked into one folder per difficulty. FUnit is resolved with them, but only the folder of the
# tests has it, so the load check runs without it. With --pool, FUnit has to be in one of the folders too. Exit code 0
# means every difficulty loaded and passed its tests.
set -uo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
tools_dir="${FACTORIO_MOD_TOOLS:-$root/../factorio-mod-tools}"
original_args=("$@")
if [ "${GITHUB_ACTIONS:-}" != true ] && [ "${SANDBOX_HEAVY_HELD+x}" != x ] && [ "${SANDBOX_HEAVY:-}" != off ]; then
  exec python3 -I "$here/heavy_lock.py" "Load" -- "$0" "$@"
fi
work="$root/.load"
png_sizes_dir="$root/.load/png-sizes"
game=""
bin=""
levels="normal nightmare"
ticks=60
tree=0
resolved=0
funit=1
check_names=1
check_files=1
check_own_names=1
update_own_names=0
check_log_scan=1
check_mod=1
keep_unused=0
force=0
ref=""
released_before=""
map_out=""
map_in=""
test_mods=()
bump_version=0
pools=()
optional_mods=()
settings_args=()
extra_own_names=""
while [ $# -gt 0 ]; do
  case "$1" in
    --game) game="$2"; shift 2 ;;
    --factorio-bin) bin="$2"; shift 2 ;;
    --difficulty) levels="$2"; shift 2 ;;
    --pool) pools+=(--pool "$2"); shift 2 ;;
    --optional-mods) optional_mods=(--optional-mods "$2"); shift 2 ;;
    --setting) settings_args+=("$2"); shift 2 ;;
    --extra-own-names) extra_own_names="$2"; shift 2 ;;
    --ticks) ticks="$2"; shift 2 ;;
    --work) work="$2"; shift 2 ;;
    --png-sizes) png_sizes_dir="$2"; shift 2 ;;
    --ref) ref="$2"; shift 2 ;;
    --released-before) released_before="$2"; shift 2 ;;
    --map-out) map_out="$2"; shift 2 ;;
    --map-in) map_in="$2"; shift 2 ;;
    --test-mod) test_mods+=(--extra "$2"); shift 2 ;;
    --bump-version) bump_version=1; shift ;;
    --resolved) resolved=1; shift ;;
    --tree) tree=1; shift ;;
    --no-funit) funit=0; shift ;;
    --no-names) check_names=0; shift ;;
    --no-files) check_files=0; shift ;;
    --no-own-names) check_own_names=0; shift ;;
    --update-own-names) update_own_names=1; shift ;;
    --no-log-scan) check_log_scan=0; shift ;;
    --no-check-mod) check_mod=0; shift ;;
    --keep-unused) keep_unused=1; shift ;;
    --force) force=1; shift ;;
    -h|--help) sed -n '2,/^set -uo/p' "$0" | sed '$d' | cut -c3-; exit 0 ;;
    *) echo "error: unknown argument $1" >&2; exit 2 ;;
  esac
done
if [ "$bump_version" -eq 1 ] && { [ -n "$ref" ] || [ "$tree" -eq 1 ]; }; then
  echo "error: --bump-version cannot be used with --ref or --tree" >&2
  exit 2
fi
case "$png_sizes_dir" in
  /*) ;;
  *) png_sizes_dir="$root/$png_sizes_dir" ;;
esac
check_png_sizes=0
if [ "$check_files" -eq 1 ] && [ -z "$map_in" ]; then
  for level in $levels; do
    if [ "$level" = normal ]; then
      if [ ! -f "$tools_dir/load/files_check.py" ] || [ ! -f "$tools_dir/load/icons_check.py" ] \
        || [ ! -f "$tools_dir/load/png_sizes.py" ] || [ ! -f "$tools_dir/lua/game-png-sizes.txt.gz" ]; then
        if [ "${GITHUB_ACTIONS:-}" = true ] && [ "${GITHUB_EVENT_NAME:-}" = schedule ] \
          && [ -z "${FACTORIO_MOD_TOOLS:-}" ]; then
          echo "::warning title=File checks skipped::The workflow from main does not install factorio-mod-tools; file and icon checks are skipped"
          check_files=0
          break
        fi
        echo "error: no factorio-mod-tools in $tools_dir; set FACTORIO_MOD_TOOLS or pass --no-files" >&2
        exit 2
      fi
      check_png_sizes=1
      break
    fi
  done
fi
if [ -n "$extra_own_names" ] && [ ! -f "$extra_own_names" ]; then
  echo "error: extra own-name baseline does not exist: $extra_own_names" >&2
  exit 2
fi
own_name_option_args=(--validate-options)
[ "$update_own_names" -eq 1 ] && own_name_option_args+=(--write)
if [ -n "$extra_own_names" ] || [ "${#optional_mods[@]}" -gt 0 ]; then
  own_name_option_args+=(--optional-mods)
fi
python3 -I "$here/own_names.py" "${own_name_option_args[@]}" || exit 2
if [ -n "$ref" ] && [ "$tree" -eq 1 ]; then
  echo "error: --ref and --tree cannot be used together" >&2
  exit 2
fi
mkdir -p "$work" || exit 2
work="$(cd "$work" && pwd)"

info_file="$root/info.json"
if [ -n "$ref" ]; then
  info_file="$work/info.json"
  git -C "$root" show "$ref:info.json" > "$info_file" || exit 2
fi

py() { python3 -I "$here/$1" "${@:2}"; }
# limit <seconds> <command...>: macOS has no timeout
limit() { local seconds="$1"; shift; perl -e 'alarm shift; exec @ARGV' "$seconds" "$@"; }

# --- the game ---------------------------------------------------------------------------------------------------
if [ -z "$bin" ]; then
  if [ -z "$game" ]; then
    game="$(curl -fsS --retry 3 https://factorio.com/api/latest-releases | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["stable"]["headless"])')" || exit 1
  fi
  bin="$work/factorio-$game/factorio/bin/x64/factorio"
  if [ ! -x "$bin" ]; then
    if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
      echo "error: the headless build is for Linux x64; pass --factorio-bin" >&2; exit 2
    fi
    echo "downloading Factorio $game (headless)"
    mkdir -p "$work/factorio-$game" || exit 1
    curl -fsSL --retry 3 -o "$work/factorio-$game.tar.xz" "https://factorio.com/get-download/$game/headless/linux64" || { echo "error: cannot download Factorio $game" >&2; exit 1; }
    tar -xJf "$work/factorio-$game.tar.xz" -C "$work/factorio-$game" || exit 1
    rm -f "$work/factorio-$game.tar.xz"
  fi
fi
[ -x "$bin" ] || { echo "error: no game at $bin" >&2; exit 2; }
built="$("$bin" --version < /dev/null | sed -n 's/^Version: \([0-9.]*\).*/\1/p' | head -1)"
[ -n "$built" ] || { echo "error: cannot read the version of $bin" >&2; exit 2; }
if [ -n "$game" ] && [ "$game" != "$built" ]; then
  echo "error: $bin is Factorio $built, not $game" >&2; exit 2
fi
game="$built"
echo "Factorio $game"

# --- the mods ---------------------------------------------------------------------------------------------------
extra_mod=()
[ "$funit" -eq 1 ] && extra_mod=(--extra-mod funit)
released_before_arg=()
[ -n "$released_before" ] && released_before_arg=(--released-before "$released_before")
if [ "$resolved" -eq 0 ]; then
  py mods.py resolve --info "$info_file" --game "$game" --out "$work/mods.lock" ${extra_mod[@]+"${extra_mod[@]}"} ${released_before_arg[@]+"${released_before_arg[@]}"} ${pools[@]+"${pools[@]}"} ${optional_mods[@]+"${optional_mods[@]}"} || exit 1
fi

cacheable=1
if [ -n "$ref" ] || [ -n "$map_in" ] || [ -n "$map_out" ] || [ "$update_own_names" -eq 1 ]; then
  cacheable=0
fi
args_json="$(python3 -I -c 'import json,sys; print(json.dumps([arg for arg in sys.argv[1:] if arg != "--force"], separators=(",", ":")))' -- "${original_args[@]}")"
if [ "$cacheable" -eq 1 ] && [ "${GITHUB_ACTIONS:-}" != true ] && [ "$force" -eq 0 ] \
  && [ -f "$work/last-green.json" ] && [ -z "$(git -C "$root" status --porcelain)" ]; then
  tree_hash="$(git -C "$root" rev-parse 'HEAD^{tree}')" || exit 1
  lock_hash="$(python3 -I -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$work/mods.lock")" || exit 1
  if python3 -I - "$work/last-green.json" "$tree_hash" "$lock_hash" "$args_json" <<'PY'
import json
import sys

try:
    saved = json.load(open(sys.argv[1], encoding="utf-8"))
except (OSError, json.JSONDecodeError):
    raise SystemExit(1)
expected = {"tree": sys.argv[2], "lock": sys.argv[3], "args": json.loads(sys.argv[4])}
raise SystemExit(0 if all(saved.get(key) == value for key, value in expected.items()) else 1)
PY
  then
    echo "same tree and mods as the last green run; --force runs again"
    exit 0
  fi
fi

if [ ${#pools[@]} -eq 0 ]; then
  fetch_args=(fetch --lock "$work/mods.lock" --dir "$work/mods-cache")
  [ "$keep_unused" -eq 1 ] && fetch_args+=(--keep-unused)
  if [ "$check_png_sizes" -eq 1 ]; then
    mkdir -p "$png_sizes_dir" || exit 1
    fetch_args+=(--png-sizes "$png_sizes_dir" --png-sizes-tools "$tools_dir/load")
  fi
  py mods.py "${fetch_args[@]}" || exit 1
elif [ "$keep_unused" -eq 1 ]; then
  echo "warning: --keep-unused has no effect with --pool" >&2
fi
if [ "$check_png_sizes" -eq 1 ] && [ ${#pools[@]} -gt 0 ]; then
  mkdir -p "$png_sizes_dir" || exit 1
fi

if [ "$funit" -eq 1 ] && ! grep -q '"name": "funit"' "$work/mods.lock"; then
  echo "error: funit is not in $work/mods.lock; resolve with --extra-mod funit (or pass --no-funit)" >&2; exit 2
fi

# the mod as a release packs it (files marked export-ignore left out), or the working tree
version="$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$info_file")"
if [ "$bump_version" -eq 1 ]; then
  version="$(python3 -I "$here/archive_version.py" bump "$version")" || exit 2
fi
razi=()
if [ "$tree" -eq 1 ]; then
  razi=(--razi-dir "$root")
else
  git -C "$root" diff --quiet HEAD -- . 2> /dev/null || echo "note: uncommitted changes are not loaded (--tree loads them)"
  rm -f "$work"/razi-protocol_*.zip
  archive_ref="${ref:-HEAD}"
  git -C "$root" archive --format=zip --prefix="razi-protocol_$version/" -o "$work/razi-protocol_$version.zip" "$archive_ref" || exit 1
  if [ "$bump_version" -eq 1 ]; then
    python3 -I "$here/archive_version.py" rewrite "$work/razi-protocol_$version.zip" "$version" || exit 1
    echo "razi-protocol packed as $version"
  fi
  razi=(--razi-zip "$work/razi-protocol_$version.zip")
fi

# --- one difficulty -----------------------------------------------------------------------------------------------
failed=0
summary=""
names=$check_names
map_written=0
missing_files_checked=0
emit_icon_warnings() {
  local output="$1" line
  while IFS= read -r line; do
    echo "::warning title=Icon size::$line"
  done < <(printf '%s\n' "$output" | grep '^warning:' | sed 's/^warning: //' | cut -c1-900)
}
run_missing_files() {
  local level="$1" dir="$work/run-$1" started code game_root api files_output files_code=0 icons_code=0
  local icons_started icons_output first_error
  local -a files_args=() icons_args=()
  started=$(date +%s)
  limit 1500 "$bin" -c "$dir/config.ini" --dump-data < /dev/null > "$dir/dump.txt" 2>&1
  code=$?
  if [ "$code" -ne 0 ]; then
    echo "::error title=razi-protocol does not dump its data ($level)::exit code $code; see below"
    tail -20 "$dir/dump.txt" | cut -c1-700
    summary="$summary| $level | missing-files | FAILED, exit code $code |  |"$'\n'
    return 1
  fi

  game_root="$(dirname "$bin")/.."
  [ -d "$game_root/data/base" ] || game_root="$(dirname "$bin")/../.."
  api="$game_root/doc-html/prototype-api.json"
  if [ ! -f "$api" ]; then
    api="$work/prototype-api-$game.json"
    [ -s "$api" ] || curl -fsSL --retry 3 -o "$api" "https://lua-api.factorio.com/$game/prototype-api.json" || {
      rm -f "$api"
      api=""
      echo "No prototype-api.json for $game: fields the game ignores count as loaded"
    }
  fi

  files_args=(--dump "$dir/script-output/data-raw-dump.json" --mods "$dir/mods" --data "$game_root/data"
    --game-list "$tools_dir/lua/game-assets.txt.gz" --game-version "$game")
  [ -n "$api" ] && files_args+=(--api "$api")
  if files_output="$(python3 -I "$tools_dir/load/files_check.py" "${files_args[@]}" 2>&1)"; then
    printf '%s\n' "$files_output" | tee "$dir/missing-files.txt"
    while IFS= read -r line; do
      echo "::warning title=File named by a prototype is missing::${line#warning: }"
    done < <(printf '%s\n' "$files_output" | grep '^warning' | cut -c1-900)
    echo "ok   $level missing-files"
    summary="$summary| $level | missing-files | ok | $(( $(date +%s) - started )) s |"$'\n'
  else
    printf '%s\n' "$files_output" | tee "$dir/missing-files.txt" >&2
    echo "::error title=Missing files::A prototype names a file that does not exist; a game with graphics will not start"
    printf '%s\n' "$files_output" | sed -n '/^missing/,$p' | head -60 | cut -c1-700
    summary="$summary| $level | missing-files | FAILED |  |"$'\n'
    files_code=1
  fi

  icons_started=$(date +%s)
  icons_args=(--dump "$dir/script-output/data-raw-dump.json" --mods "$dir/mods" --sizes "$png_sizes_dir"
    --lock "$work/mods.lock" --data "$game_root/data"
    --game-sizes "$tools_dir/lua/game-png-sizes.txt.gz" --game-version "$game")
  [ -n "$api" ] && icons_args+=(--api "$api")
  if icons_output="$(python3 -I "$tools_dir/load/icons_check.py" "${icons_args[@]}" 2>&1)"; then
    printf '%s\n' "$icons_output" | tee "$dir/icon-sizes.txt"
    echo "ok   $level icon-sizes"
    summary="$summary| $level | icon-sizes | ok | $(( $(date +%s) - icons_started )) s |"$'\n'
  else
    printf '%s\n' "$icons_output" | tee "$dir/icon-sizes.txt" >&2
    first_error="$(printf '%s\n' "$icons_output" | sed -n '/^error:/ {p;q;}')"
    [ -n "$first_error" ] || first_error="$(printf '%s\n' "$icons_output" | head -1)"
    first_error="${first_error#error: }"
    echo "::error title=Icon size::$first_error"
    summary="$summary| $level | icon-sizes | FAILED |  |"$'\n'
    icons_code=1
  fi
  emit_icon_warnings "$icons_output"
  [ "$files_code" -eq 0 ] && [ "$icons_code" -eq 0 ]
}

run_level() {
  local level="$1" dir="$work/run-$1" step started code check_line recipe_warning
  local -a own_names_args=()
  rm -rf "$dir"; mkdir -p "$dir/config" || return 1
  check_mod_arg=()
  [ "$check_mod" -eq 1 ] && check_mod_arg=(--extra "$here/check-mod")
  py mods.py link --lock "$work/mods.lock" --dir "$work/mods-cache" --out "$dir/mods" \
    ${razi[@]+"${razi[@]}"} ${check_mod_arg[@]+"${check_mod_arg[@]}"} ${test_mods[@]+"${test_mods[@]}"} > /dev/null || return 1
  py mod_settings.py write "$dir/mods/mod-settings.dat" --game "$game" "razi-difficulty-preset=$level" \
    ${settings_args[@]+"${settings_args[@]}"} || return 1
  local readdata="__PATH__system-read-data__"
  [ -d "$(dirname "$bin")/../../data/base" ] && readdata="__PATH__executable__/../../data"
  printf '[path]\nread-data=%s\nwrite-data=%s\n[other]\nenable-new-mods=false\n' "$readdata" "$dir" > "$dir/config.ini"

  steps=(create ticks)
  if [ -n "$map_in" ]; then
    cp "$map_in" "$dir/map.zip" || return 1
    steps=(ticks)
  fi
  for step in "${steps[@]}"; do
    started=$(date +%s)
    if [ "$step" = create ]; then
      limit 1500 "$bin" -c "$dir/config.ini" --create "$dir/map.zip" < /dev/null > "$dir/$step.txt" 2>&1
    else
      limit 1500 "$bin" -c "$dir/config.ini" --benchmark "$dir/map.zip" --benchmark-ticks "$ticks" --benchmark-runs 1 < /dev/null > "$dir/$step.txt" 2>&1
    fi
    code=$?
    cp "$dir/factorio-current.log" "$dir/$step.log" 2>/dev/null || : > "$dir/$step.log"
    if [ $code -ne 0 ]; then
      echo "::error title=razi-protocol does not load ($level, $step)::exit code $code; the game's error is below"
      # a prototype error is in the log; the stack trace of a Lua error is at the end of the game's output
      { grep -hE -A3 " Error |Failed to load" "$dir/$step.log" || tail -20 "$dir/$step.txt"; } | cut -c1-700
      summary="$summary| $level | $step | FAILED, exit code $code |  |"$'\n'
      return 1
    fi
    echo "ok   $level $step ($(( $(date +%s) - started )) s)"
    summary="$summary| $level | $step | ok | $(( $(date +%s) - started )) s |"$'\n'
    if [ "$step" = create ] && [ -n "$map_out" ] && [ "$map_written" -eq 0 ]; then
      mkdir -p "$(dirname "$map_out")" || return 1
      cp "$dir/map.zip" "$map_out" || return 1
      map_written=1
    fi
  done
  if [ "$level" = normal ] && [ "$check_files" -eq 1 ] && [ "$missing_files_checked" -eq 0 ] && [ -z "$map_in" ]; then
    missing_files_checked=1
    run_missing_files "$level" || return 1
  fi
  if [ "$check_log_scan" -eq 1 ]; then
    started=$(date +%s)
    if [ -n "$map_in" ]; then
      py log_scan.py --log "$dir/ticks.log" --allow "$here/log-allowed.txt" | tee "$dir/log-scan.txt"
      code=${PIPESTATUS[0]}
    else
      py log_scan.py --log "$dir/create.log" --log "$dir/ticks.log" --allow "$here/log-allowed.txt" | tee "$dir/log-scan.txt"
      code=${PIPESTATUS[0]}
    fi
    if [ "$code" -ne 0 ]; then
      echo "::error title=warnings in the game log ($level)::see $dir/log-scan.txt"
      summary="$summary| $level | log | FAILED, see the log |  |"$'\n'
      return 1
    fi
    echo "ok   $level log"
    summary="$summary| $level | log | ok | $(( $(date +%s) - started )) s |"$'\n'
  fi
  if [ "$check_mod" -eq 1 ]; then
    check_source=create
    [ -n "$map_in" ] && check_source=ticks
    check_line=$(grep -h "razi-load-check:" "$dir/$check_source.txt" | sed 's/^ *[0-9.]* Script @[^ ]* //' | head -1)
    echo "$check_line"
    notice_count=$(grep -c 'razi-load-check: notice ' "$dir/$check_source.txt" || true)
    if [ "$notice_count" -gt 0 ]; then
      grep -m 20 'razi-load-check: notice ' "$dir/$check_source.txt" \
        | sed 's/^ *[0-9.]* Script @[^ ]* razi-load-check: notice //' \
        | while IFS= read -r notice; do
            echo "::warning title=check-mod ($level)::$notice"
          done
    fi
    summary="$summary| $level | check-mod | $notice_count warnings |  |"$'\n'
    if [ "$check_source" = create ]; then
      while IFS= read -r gate_line; do
        echo "::notice::$gate_line"
      done < <(grep -E 'razi-protocol: gate .* unlockers' "$dir/create.log" \
        | sed 's/^ *[0-9.]* Script @[^ ]* //')
    fi
    unused_line=$(grep -h "razi-load-check: unused exceptions " "$dir/$check_source.txt" \
      | sed 's/^ *[0-9.]* Script @[^ ]* //' | head -1)
    if [ -n "$unused_line" ]; then
      echo "::notice title=unused check-mod exceptions ($level)::$unused_line"
    fi
    recipe_warning=$(py recipe_warning.py "$level" "$check_line")
    [ -z "$recipe_warning" ] || echo "$recipe_warning"
  fi
  if [ "$names" -eq 1 ]; then
    names=0
    run_names "$level" || return 1
  fi
  if [ "$level" = normal ] && [ "$check_mod" -eq 1 ] && [ -z "$map_in" ] && [ "$check_own_names" -eq 1 ]; then
    own_names_args=()
    [ "$update_own_names" -eq 1 ] && own_names_args=(--write)
    [ -n "$extra_own_names" ] && own_names_args+=(--extra-baseline "$extra_own_names")
    py own_names.py --current "$dir/script-output/razi-load-check/own-names.json" \
      --baseline "$here/own-names.txt" --migrations "$root/migrations" ${own_names_args[@]+"${own_names_args[@]}"} || return 1
  fi
  if [ "$level" = normal ] && [ "${GITHUB_ACTIONS:-}" = true ] && [ -z "$map_in" ]; then
    py idle_fixes.py --log "$dir/create.log" --lock "$work/mods.lock" --fixes "$root/prototypes/fixes" \
      | tee "$dir/idle-fixes.txt"
  fi
  [ "$funit" -eq 1 ] && { run_funit "$level" || return 1; }
  return 0
}

# Two prototypes with one name (tests/load/names.py): the check mod wrote the prototypes when the map was created, the
# game writes their names in English and in Russian. Once per run: the names do not depend on the difficulty.
run_names() {
  local level="$1" dir="$work/run-$1" language started code locale_code locale_counts
  local locale_findings locale_accepted locale_warnings
  local -a dump_args=()
  started=$(date +%s)
  for language in en ru; do
    rm -rf "$dir/names-$language"
    { cat "$dir/config.ini"; printf '[general]\nlocale=%s\n' "$language"; } > "$dir/config-$language.ini"
    if ! limit 1500 "$bin" -c "$dir/config-$language.ini" --dump-prototype-locale < /dev/null > "$dir/names-$language.txt" 2>&1; then
      echo "::error title=razi-protocol does not load ($level, names $language)::see $dir/names-$language.txt"
      tail -20 "$dir/names-$language.txt" | cut -c1-700
      summary="$summary| $level | names | FAILED, no $language names |  |"$'\n'
      return 1
    fi
    mkdir -p "$dir/names-$language" && mv "$dir"/script-output/*-locale.json "$dir/names-$language/" || return 1
  done
  py names.py --names "$dir/script-output/razi-load-check/names.json" --locale "en=$dir/names-en" \
    --locale "ru=$dir/names-ru" --allow "$here/name-collisions.txt" | tee "$dir/names.txt"
  code=${PIPESTATUS[0]}

  [ -f "$dir/script-output/data-raw-dump.json" ] && dump_args=(--dump "$dir/script-output/data-raw-dump.json")
  # Locale findings stay warnings until a separate change follows a week of clean night runs.
  py locale_check.py --en "$dir/names-en" --ru "$dir/names-ru" \
    --names "$dir/script-output/razi-load-check/names.json" ${dump_args[@]+"${dump_args[@]}"} \
    --allow "$here/locale-allowed.txt" | tee "$dir/locale-check.txt"
  locale_code=${PIPESTATUS[0]}
  locale_counts=$(sed -n 's/^locale: \([0-9][0-9]*\) findings, \([0-9][0-9]*\) accepted$/\1 \2/p' \
    "$dir/locale-check.txt")
  if [ -z "$locale_counts" ] || [ "$locale_code" -gt 1 ]; then
    echo "::error title=Locale check failed ($level)::see $dir/locale-check.txt"
    summary="$summary| $level | locale | FAILED, see the log |  |"$'\n'
    return 1
  fi
  read -r locale_findings locale_accepted <<< "$locale_counts"
  locale_warnings=$((locale_findings - locale_accepted))
  if { [ "$locale_code" -eq 0 ] && [ "$locale_warnings" -gt 0 ]; } \
    || { [ "$locale_code" -eq 1 ] && [ "$locale_warnings" -eq 0 ]; }; then
    echo "::error title=Locale check failed ($level)::unexpected result; see $dir/locale-check.txt"
    summary="$summary| $level | locale | FAILED, unexpected result |  |"$'\n'
    return 1
  fi
  if [ "$locale_warnings" -gt 0 ]; then
    echo "::warning title=Locale::$locale_warnings names with Unknown key, raw parameters or repeated words, see $dir/locale-check.txt"
  else
    echo "ok   $level locale (0 warnings)"
  fi
  summary="$summary| $level | locale | $locale_warnings warnings |  |"$'\n'

  if [ "$code" -ne 0 ]; then
    summary="$summary| $level | names | FAILED, see the log |  |"$'\n'
    return 1
  fi
  echo "ok   $level names ($(( $(date +%s) - started )) s)"
  summary="$summary| $level | names | ok | $(( $(date +%s) - started )) s |"$'\n'
}

# The tests of tests/funit: the scenario starts a new map with a player, runs the tests and ends the game with exit code
# 0 only when all passed (--test-scenario). --test-ticks is not used: it ends a stuck run with 0. The report is read as well.
run_funit() {
  local level="$1" dir="$work/run-$1" started code
  rm -rf "$dir/test-mods" "$dir/script-output"
  py mods.py link --lock "$work/mods.lock" --dir "$work/mods-cache" --out "$dir/test-mods" ${razi[@]+"${razi[@]}"} --extra "$root/tests/funit" --with-extra-mods > /dev/null || return 1
  py mod_settings.py write "$dir/test-mods/mod-settings.dat" --game "$game" "razi-difficulty-preset=$level" \
    ${settings_args[@]+"${settings_args[@]}"} || return 1
  started=$(date +%s)
  limit 1500 "$bin" -c "$dir/config.ini" --mod-directory "$dir/test-mods" --test-scenario zzz-razi-funit/funit-razi < /dev/null > "$dir/test.txt" 2>&1
  code=$?
  # the game can end with 0 and leave no usable report (a suite that did not start); the report decides
  if [ $code -eq 0 ] && ! py funit_report.py "$dir/script-output/funit-report-razi.json" > "$dir/test-report.txt" 2>&1; then
    code=1
    cat "$dir/test-report.txt"
  elif [ $code -ne 0 ]; then
    { grep -hE "__FUNIT__.*(FAILURE|ERROR)__|No tests found|non-recoverable| Error " "$dir/test.txt" || tail -20 "$dir/test.txt"; } | head -20 | cut -c1-700
  fi
  if [ $code -ne 0 ]; then
    echo "::error title=FUnit tests failed ($level)::exit code $code; see above"
    summary="$summary| $level | tests | FAILED, exit code $code |  |"$'\n'
    return 1
  fi
  echo "ok   $level tests, $(cat "$dir/test-report.txt") ($(( $(date +%s) - started )) s)"
  summary="$summary| $level | tests | ok, $(cat "$dir/test-report.txt") | $(( $(date +%s) - started )) s |"$'\n'
}

for level in $levels; do
  echo "== razi-difficulty-preset = $level"
  run_level "$level" || failed=1
done

if [ "$failed" -ne 0 ] && [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  first_error="$(py first_error.py "$work"/run-*)"
  {
    echo
    echo "### First Load error"
    echo
    if [ -n "$first_error" ]; then
      echo '```text'
      printf '%s\n' "$first_error"
      echo '```'
    else
      echo "No error line was found in the Load logs."
    fi
  } >> "$GITHUB_STEP_SUMMARY"
fi

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### Game load, Factorio $game"
    echo
    echo "| difficulty | step | result | time |"
    echo "| --- | --- | --- | --- |"
    printf '%s' "$summary"
    echo
    echo "$(python3 -I -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["mods"]))' "$work/mods.lock") mods besides razi-protocol."
  } >> "$GITHUB_STEP_SUMMARY"
fi
if [ "$failed" -eq 0 ] && [ "$cacheable" -eq 1 ] && [ -z "$(git -C "$root" status --porcelain)" ]; then
  tree_hash="$(git -C "$root" rev-parse 'HEAD^{tree}')" || exit 1
  lock_hash="$(python3 -I -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$work/mods.lock")" || exit 1
  python3 -I - "$work/last-green.json" "$tree_hash" "$lock_hash" "$args_json" <<'PY' || exit 1
import json
import sys

path, tree_hash, lock_hash, args = sys.argv[1:]
with open(path, "w", encoding="utf-8") as file:
    json.dump({"tree": tree_hash, "lock": lock_hash, "args": json.loads(args)}, file, indent=1)
    file.write("\n")
PY
fi
[ $failed -eq 0 ] && echo "loaded: $levels" || echo "FAILED" >&2
exit $failed
