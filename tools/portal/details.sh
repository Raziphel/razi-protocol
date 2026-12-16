#!/usr/bin/env bash
# Sets the mod portal page of the mod in info.json: title, summary, description (tools/portal/description.md),
# category, tags, license, homepage and source URL. semantic-release-factorio uploads releases but never sets these.
# Needs an API key with "ModPortal: Edit Mods" in FACTORIO_TOKEN. https://wiki.factorio.com/Mod_details_API
#   gh workflow run portal.yml               run with the repository secret (.github/workflows/portal.yml)
#   FACTORIO_TOKEN=... tools/portal/details.sh
#   tools/portal/details.sh --dry-run        print the fields without sending them
#   tools/portal/details.sh --if-changed     update the page only when a field differs
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
info() { python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))[sys.argv[2]])' "$repo/info.json" "$1"; }

mode="${1:-}"
if [ "$#" -gt 1 ] || { [ -n "$mode" ] && [ "$mode" != "--dry-run" ] && [ "$mode" != "--if-changed" ]; }; then
  echo "usage: tools/portal/details.sh [--dry-run|--if-changed]" >&2
  exit 2
fi
mod=$(info name)
title="Razi Protocol"
summary="Seven star systems and more than 35 worlds from other planet mods on one route, from Nauvis to Deep Space, where planets need each other's goods and old bases stay useful to the end. Built on Space Age and Krastorio 2 Spaced Out."
category="mod-packs"
tags=(
  enemies
  combat
  environment
  circuit-network
  logistics
  logistic-network
  manufacturing
  planets
)
homepage="https://serpents.garden/discord"
source_url="https://github.com/Raziphel/razi-protocol"
fields=(
  -F "mod=$mod"
  -F "title=$title"
  -F "summary=$summary"
  -F "description=<$here/description.md"
  -F "category=$category"
  -F "license=default_gnugplv3"
  -F "homepage=$homepage"
  -F "source_url=$source_url"
)
for tag in "${tags[@]}"; do
  fields+=(-F "tags=$tag")
done

if [ "$mode" = "--dry-run" ]; then
  printf '%s\n' "${fields[@]}" | grep -v '^-F$'
  exit 0
fi

if [ "$mode" = "--if-changed" ]; then
  if ! page="$(curl -fsS "https://mods.factorio.com/api/mods/$mod/full")"; then
    echo "error: could not read the current portal page for $mod" >&2
    exit 1
  fi
  # The API returns a different license value, so license is intentionally excluded from this comparison.
  if PORTAL_TITLE="$title" PORTAL_SUMMARY="$summary" PORTAL_CATEGORY="$category" \
    PORTAL_TAGS="$(printf '%s\n' "${tags[@]}")" PORTAL_HOMEPAGE="$homepage" PORTAL_SOURCE_URL="$source_url" \
    python3 -I -c '
import json
import os
import sys

def normalized(value):
    return value.replace("\r\n", "\n").strip() if isinstance(value, str) else value

try:
    page = json.load(sys.stdin)
    description = open(sys.argv[1], encoding="utf-8").read()
except (OSError, json.JSONDecodeError) as error:
    print(f"error: cannot compare portal details: {error}", file=sys.stderr)
    raise SystemExit(2)
if not isinstance(page, dict):
    print("error: the portal returned an invalid page", file=sys.stderr)
    raise SystemExit(2)

expected = {
    "title": os.environ["PORTAL_TITLE"],
    "summary": os.environ["PORTAL_SUMMARY"],
    "description": description,
    "category": os.environ["PORTAL_CATEGORY"],
    "homepage": os.environ["PORTAL_HOMEPAGE"],
    "source_url": os.environ["PORTAL_SOURCE_URL"],
}
same = all(normalized(page.get(key)) == normalized(value) for key, value in expected.items())
expected_tags = {normalized(tag) for tag in os.environ["PORTAL_TAGS"].splitlines() if tag}
page_tags = {normalized(tag) for tag in page.get("tags", []) if isinstance(tag, str)}
raise SystemExit(0 if same and expected_tags == page_tags else 1)
' "$here/description.md" <<<"$page"; then
    echo "the portal page is up to date"
    exit 0
  else
    compare_status=$?
    if [ "$compare_status" -ne 1 ]; then
      exit 1
    fi
  fi
fi

if [ -z "${FACTORIO_TOKEN:-}" ]; then
  echo "error: FACTORIO_TOKEN is not set" >&2
  exit 1
fi

response=$(curl -sS -X POST https://mods.factorio.com/api/v2/mods/edit_details \
  -H "Authorization: Bearer $FACTORIO_TOKEN" "${fields[@]}")
python3 - "$response" "$mod" <<'PY'
import json, sys
response = json.loads(sys.argv[1])
if response.get("success"):
    print(f"updated https://mods.factorio.com/mod/{sys.argv[2]}")
else:
    print(f"error: {response.get('error')}: {response.get('message')}", file=sys.stderr)
    sys.exit(1)
PY
