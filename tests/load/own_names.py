#!/usr/bin/env python3
"""Check the razi-owned prototype and setting names written by the load check."""
import argparse
import json
from pathlib import Path
import re
import sys


QUOTED_STRING = re.compile(r'"((?:\\.|[^"\\])*)"')


def read_names(path):
    try:
        value = json.loads(Path(path).read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        raise ValueError(f"cannot read current names from {path}: {error}") from error
    if not isinstance(value, list) or any(not isinstance(name, str) for name in value):
        raise ValueError(f"{path} must contain a JSON array of names")
    if any("/" not in name for name in value):
        raise ValueError(f"every name in {path} must start with a type and slash")
    return set(value)


def lua_names(text):
    """Quoted strings of a Lua migration, except in comments and in log or print lines."""
    names = set()
    for line in text.splitlines():
        code = line.split("--", 1)[0]
        if re.search(r"\b(log|print)\s*\(", code):
            continue
        for match in QUOTED_STRING.finditer(code):
            literal = '"' + match.group(1) + '"'
            try:
                names.add(json.loads(literal))
            except json.JSONDecodeError:
                names.add(match.group(1))
    return names


def json_names(path, text):
    """type/old-name of every rename pair in a JSON migration."""
    try:
        value = json.loads(text)
    except json.JSONDecodeError as error:
        raise ValueError(f"cannot read migration {path}: {error}") from error
    names = set()
    if not isinstance(value, dict):
        raise ValueError(f"{path} must be a JSON object of rename lists")
    for kind, pairs in value.items():
        for pair in pairs if isinstance(pairs, list) else []:
            if isinstance(pair, list) and len(pair) == 2 and isinstance(pair[0], str):
                names.add(f"{kind}/{pair[0]}")
    return names


def migrated_names(directory):
    """(type/name renamed by JSON migrations, names a Lua migration handles by value)."""
    directory = Path(directory)
    if not directory.is_dir():
        raise ValueError(f"migrations directory does not exist: {directory}")
    typed, untyped = set(), set()
    for path in directory.rglob("*"):
        if not path.is_file():
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        if path.suffix == ".json":
            typed |= json_names(path, text)
        elif path.suffix == ".lua":
            untyped |= lua_names(text)
    return typed, untyped


def annotation_text(value):
    return value.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")


def check(current_path, baseline_path, migrations_path, write=False):
    current = read_names(current_path)
    baseline_path = Path(baseline_path)
    if write:
        baseline_path.parent.mkdir(parents=True, exist_ok=True)
        baseline_path.write_text("".join(name + "\n" for name in sorted(current)), encoding="utf-8")
        print(f"::notice title=Own-name baseline updated::{annotation_text(str(baseline_path))}")
        return 0
    if not baseline_path.is_file():
        print(f"::notice title=No own-name baseline::no baseline at {annotation_text(str(baseline_path))}")
        return 0

    try:
        baseline = {
            line.strip()
            for line in baseline_path.read_text(encoding="utf-8").splitlines()
            if line.strip()
        }
    except OSError as error:
        raise ValueError(f"cannot read own-name baseline {baseline_path}: {error}") from error
    for name in baseline:
        if "/" not in name:
            raise ValueError(f"every name in {baseline_path} must start with a type and slash")

    typed, untyped = migrated_names(migrations_path)
    missing = sorted(
        entry for entry in baseline - current
        if entry not in typed and entry.partition("/")[2] not in untyped
    )
    for entry in missing:
        print(f"::error title=Own name disappeared::{annotation_text(entry)}")
    added = sorted(current - baseline)
    if added:
        names = ", ".join(annotation_text(entry) for entry in added)
        print(f"::notice title=New own names::{names}")
    return 1 if missing else 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--current", required=True)
    parser.add_argument("--baseline", required=True)
    parser.add_argument("--migrations", required=True)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args(argv)
    return check(args.current, args.baseline, args.migrations, args.write)


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except ValueError as error:
        print(f"error: {error}", file=sys.stderr)
        raise SystemExit(1)
