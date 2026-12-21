#!/usr/bin/env bash
# Checks maps from older razi releases after loading them with the current mod set.
#
#   tests/load/upgrade.sh --from <tag> [--factorio-bin PATH] [--game VERSION] [--work DIR]
#   tests/load/upgrade.sh --from <tag> --toggle-settings [--factorio-bin PATH] [--game VERSION] [--work DIR]
#   tests/load/upgrade.sh --without-former [--factorio-bin PATH] [--game VERSION] [--work DIR]
#   tests/load/upgrade.sh --keep-former [--factorio-bin PATH] [--game VERSION] [--work DIR]
#
# --from creates a map with the tag's mod releases available at its commit date, then loads it with HEAD.
# --without-former creates a map with formerly recommended mods, then loads it without those no longer recommended.
# --keep-former creates and loads a map with the current mod and all formerly recommended mods enabled.
# Both checks run on Normal, without FUnit or prototype-name checks. Their logs and mod locks stay under --work.
set -uo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
if [ "${GITHUB_ACTIONS:-}" != true ] && [ "${SANDBOX_HEAVY_HELD+x}" != x ] && [ "${SANDBOX_HEAVY:-}" != off ]; then
  exec python3 -I "$here/heavy_lock.py" "Load upgrade" -- "$0" "$@"
fi
mode=""
from=""
factorio_bin=""
game=""
work=".load-upgrade"
toggle_settings=0

usage_error() {
  echo "error: $1" >&2
  exit 2
}

while [ $# -gt 0 ]; do
  case "$1" in
    --from)
      [ $# -ge 2 ] || usage_error "--from needs a tag"
      [ -z "$mode" ] || usage_error "choose either --from or --without-former"
      mode=from
      from="$2"
      shift 2
      ;;
    --without-former)
      [ -z "$mode" ] || usage_error "choose either --from or --without-former"
      mode=without-former
      shift
      ;;
    --keep-former)
      [ -z "$mode" ] || usage_error "choose one upgrade mode"
      mode=keep-former
      shift
      ;;
    --factorio-bin)
      [ $# -ge 2 ] || usage_error "--factorio-bin needs a path"
      factorio_bin="$2"
      shift 2
      ;;
    --game)
      [ $# -ge 2 ] || usage_error "--game needs a version"
      game="$2"
      shift 2
      ;;
    --work)
      [ $# -ge 2 ] || usage_error "--work needs a directory"
      work="$2"
      shift 2
      ;;
    --toggle-settings)
      toggle_settings=1
      shift
      ;;
    -h|--help)
      sed -n '2,/^set -uo/p' "$0" | sed '$d' | cut -c3-
      exit 0
      ;;
    *) usage_error "unknown argument $1" ;;
  esac
done

[ -n "$mode" ] || usage_error "pass --from <tag>, --without-former, or --keep-former"
[ -n "$from" ] || [ "$mode" != from ] || usage_error "--from needs a tag"
[ "$toggle_settings" -eq 0 ] || [ "$mode" = from ] || usage_error "--toggle-settings requires --from"
mkdir -p "$work/mods-cache" || exit 1
work="$(cd "$work" && pwd)" || exit 1

game_args=()
[ -n "$factorio_bin" ] && game_args+=(--factorio-bin "$factorio_bin")
[ -n "$game" ] && game_args+=(--game "$game")

prepare_work() {
  local dir="$work/$1" link="$work/$1/mods-cache"
  mkdir -p "$dir" || return 1
  if [ -L "$link" ] && [ "$(readlink "$link")" = "../mods-cache" ]; then
    return 0
  fi
  if [ -e "$link" ] || [ -L "$link" ]; then
    echo "error: $link exists and is not the shared mods-cache symlink" >&2
    return 2
  fi
  ln -s ../mods-cache "$link"
}

if [ "$mode" = from ]; then
  tag_date="$(git -C "$root" log -1 --format=%cI "$from")" || exit 2
  [ -n "$tag_date" ] || usage_error "cannot read the commit date for $from"
  map="$work/map-$from.zip"
  from_work="$work/from-$from"
  to_work="$work/to-$from"

  prepare_work "from-$from" || exit $?
  "$here/run.sh" --ref "$from" --released-before "$tag_date" --difficulty normal --no-funit --no-names --no-files \
    --no-log-scan --no-check-mod --test-mod "$here/upgrade-base" --ticks 1 --map-out "$map" \
    --work "$from_work" ${game_args[@]+"${game_args[@]}"} --keep-unused
  code=$?
  if [ "$code" -ne 0 ]; then
    echo "::error title=the map of $from could not be made with the mods of its day::"
    exit "$code"
  fi

  prepare_work "to-$from" || exit $?
  "$here/run.sh" --difficulty normal --no-funit --no-names --no-files --map-in "$map" --bump-version \
    --test-mod "$here/upgrade-base" --ticks 600 \
    --work "$to_work" ${game_args[@]+"${game_args[@]}"} --keep-unused
  code=$?
  if [ "$code" -ne 0 ]; then
    echo "::error title=razi-protocol does not load the map of $from::"
    exit "$code"
  fi

  tag_version="$(git -C "$root" show "$from:info.json" | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["version"])')" || exit 2
  head_version="$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$root/info.json")" || exit 2
  head_version="$(python3 -I "$here/archive_version.py" bump "$head_version")" || exit 2
  report="$to_work/run-normal/script-output/razi-upgrade-base.json"
  report_args=(--report "$report" --tag-version "$tag_version" --head-version "$head_version")
  base_output="$(python3 -I "$here/upgrade_base.py" "${report_args[@]}" 2>&1)"
  base_code=$?
  printf '%s\n' "$base_output"
  base_problems="$(printf '%s\n' "$base_output" | sed -n 's/^problems: //p' | tail -1)"
  [ -n "$base_problems" ] || base_problems=1
  if [ "$base_code" -ne 0 ]; then
    echo "::warning title=upgrade base ($from)::$base_problems problems, see $report"
  fi
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    {
      echo
      echo '### Upgrade base'
      echo
      echo '| Check | Result | Report |'
      echo '| --- | --- | --- |'
      printf '| upgrade base (%s) | %s problems | %s |\n' "$from" "$base_problems" "$report"
    } >> "$GITHUB_STEP_SUMMARY"
  fi

  if [ "$toggle_settings" -eq 1 ]; then
    toggle_args=()
    while IFS= read -r line; do
      case "$line" in
        toggle:*) toggle_args+=(--setting "${line#toggle: }") ;;
      esac
    done <<< "$base_output"
    if [ "${#toggle_args[@]}" -gt 0 ]; then
      toggled_work="$work/to-$from-toggled"
      prepare_work "to-$from-toggled" || exit $?
      "$here/run.sh" --difficulty normal --no-funit --no-names --no-files --map-in "$map" --bump-version \
        --test-mod "$here/upgrade-base" "${toggle_args[@]}" --ticks 600 \
        --work "$toggled_work" ${game_args[@]+"${game_args[@]}"} --keep-unused
      code=$?
      if [ "$code" -ne 0 ]; then
        echo "::error title=razi-protocol does not load the toggled map of $from::"
        exit "$code"
      fi
      expect_args=()
      index=0
      while [ "$index" -lt "${#toggle_args[@]}" ]; do
        if [ "${toggle_args[$index]}" = "--setting" ]; then
          index=$((index + 1))
          expect_args+=(--expect-setting "${toggle_args[$index]}")
        fi
        index=$((index + 1))
      done
      toggled_report="$toggled_work/run-normal/script-output/razi-upgrade-base.json"
      toggled_output="$(python3 -I "$here/upgrade_base.py" --report "$toggled_report" \
        --tag-version "$tag_version" --head-version "$head_version" "${expect_args[@]}" 2>&1)"
      toggled_code=$?
      printf '%s\n' "$toggled_output"
      toggled_problems="$(printf '%s\n' "$toggled_output" | sed -n 's/^problems: //p' | tail -1)"
      [ -n "$toggled_problems" ] || toggled_problems=1
      mismatch="$(printf '%s\n' "$toggled_output" | sed -n 's/^setting mismatches: //p' | tail -1)"
      toggle_names="$(printf '%s\n' "$base_output" | sed -n 's/^toggle: \([^=]*\)=.*/\1/p' | paste -sd, -)"
      if [ "$toggled_code" -ne 0 ]; then
		echo "::warning title=startup settings switched ($from)::$toggled_problems problems; toggled: ${toggle_names:-none}; mismatched: ${mismatch:-none}"
      fi
      if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
        printf '| startup settings switched (%s) | %s problems; mismatched: %s | %s |\n' "$from" \
          "$toggled_problems" "${mismatch:-none}" "$toggled_report" >> "$GITHUB_STEP_SUMMARY"
      fi
    else
      echo "no new or changed startup settings since $from"
    fi
  fi
  exit 0
fi

if [ "$mode" = keep-former ]; then
  map="$work/map-former-kept.zip"
  from_work="$work/from-former-kept"
  to_work="$work/to-former-kept"
  prepare_work from-former-kept || exit $?
  "$here/run.sh" --optional-mods "$here/former-recommended.txt" --difficulty normal --no-funit --no-names --no-files \
    --no-log-scan --ticks 1 --map-out "$map" --work "$from_work" ${game_args[@]+"${game_args[@]}"} --keep-unused
  code=$?
  if [ "$code" -ne 0 ]; then
    echo "::error title=the map with formerly recommended mods could not be made::"
    exit "$code"
  fi

  prepare_work to-former-kept || exit $?
  "$here/run.sh" --optional-mods "$here/former-recommended.txt" --difficulty normal --no-funit --no-names --no-files \
    --map-in "$map" --ticks 600 --work "$to_work" ${game_args[@]+"${game_args[@]}"} --keep-unused
  code=$?
  if [ "$code" -ne 0 ]; then
    echo "::error title=razi-protocol does not load the map with formerly recommended mods kept enabled::"
    exit "$code"
  fi

  python3 -I - "$here/former-recommended.txt" "$from_work/mods.lock" "$to_work/mods.lock" <<'PY'
import json
from pathlib import Path
import sys

former_path, from_lock, to_lock = map(Path, sys.argv[1:])
former = {
    line.strip()
    for line in former_path.read_text().splitlines()
    if line.strip() and not line.lstrip().startswith("#")
}
def present(path):
    return {mod["name"] for mod in json.loads(path.read_text())["mods"]}

missing = former - (present(from_lock) & present(to_lock))
if missing:
    print("error: formerly recommended mods were not kept in both loads: " + ", ".join(sorted(missing)), file=sys.stderr)
    sys.exit(1)
print("all formerly recommended mods stayed enabled for both loads")
PY
  exit $?
fi

map="$work/map-former.zip"
from_work="$work/from-former"
to_work="$work/to-former"
prepare_work from-former || exit $?
"$here/run.sh" --optional-mods "$here/former-recommended.txt" --difficulty normal --no-funit --no-names --no-files \
  --no-log-scan --ticks 1 --map-out "$map" --work "$from_work" ${game_args[@]+"${game_args[@]}"} --keep-unused
code=$?
if [ "$code" -ne 0 ]; then
  echo "::error title=the map with formerly recommended mods could not be made::"
  exit "$code"
fi

prepare_work to-former || exit $?
"$here/run.sh" --difficulty normal --no-funit --no-names --no-files --map-in "$map" --ticks 600 \
  --work "$to_work" ${game_args[@]+"${game_args[@]}"} --keep-unused
code=$?
if [ "$code" -ne 0 ]; then
  echo "::error title=razi-protocol does not load the map without formerly recommended mods::"
  exit "$code"
fi

python3 -I - "$here/former-recommended.txt" "$to_work/mods.lock" "$to_work/run-normal/ticks.log" <<'PY'
import json
from pathlib import Path
import sys

former_path, lock_path, log_path = map(Path, sys.argv[1:])
former = {
    line.strip()
    for line in former_path.read_text().splitlines()
    if line.strip() and not line.lstrip().startswith("#")
}
present = {mod["name"] for mod in json.loads(lock_path.read_text())["mods"]}
marker = "razi-protocol: removed mods:"
lines = [line.split(marker, 1)[1] for line in log_path.read_text(errors="replace").splitlines() if marker in line]
if not lines:
    print("error: the ticks log has no 'razi-protocol: removed mods:' line", file=sys.stderr)
    sys.exit(1)
required = former - present
reported_lines = [
    {name.strip() for name in line.split(",") if name.strip()}
    for line in lines
]
if not any(required <= reported for reported in reported_lines):
    missing = required - set.union(set(), *reported_lines)
    detail = ", ".join(sorted(missing)) if missing else "the required names are split across multiple lines"
    print("error: removed-mod log does not cover all required names on one line: " + detail, file=sys.stderr)
    sys.exit(1)
print("removed-mod notice covers all formerly recommended mods absent from the current lock")
PY
