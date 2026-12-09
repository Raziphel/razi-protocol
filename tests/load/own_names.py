#!/usr/bin/env python3
"""Check the razi-owned prototype and setting names written by the load check."""
import argparse
import json
from pathlib import Path
import re
import sys


QUOTED_STRING = re.compile(r'"((?:\\.|[^"\\])*)"')
MIGRATION_REQUIRE = re.compile(r"\brequire\s*\(\s*['\"](scripts\.migration(?:\.[A-Za-z0-9_]+)*)['\"]\s*\)")


def strip_lua_comments(text):
    """Remove Lua line and long comments while leaving quoted strings intact."""
    output = []
    index = 0
    while index < len(text):
        if text[index] in "\"'":
            quote = text[index]
            start = index
            index += 1
            while index < len(text):
                if text[index] == "\\":
                    index += 2
                elif text[index] == quote:
                    index += 1
                    break
                else:
                    index += 1
            output.append(text[start:index])
            continue

        if text.startswith("--", index):
            long_open = re.match(r"--\[(=*)\[", text[index:])
            if long_open:
                closing = "]" + long_open.group(1) + "]"
                start = index + long_open.end()
                end = text.find(closing, start)
                end = len(text) if end < 0 else end + len(closing)
                output.append("".join("\n" if char == "\n" else " " for char in text[index:end]))
                index = end
            else:
                end = text.find("\n", index)
                if end < 0:
                    break
                output.append("\n")
                index = end + 1
            continue

        output.append(text[index])
        index += 1
    return "".join(output)


def read_names(path):
    try:
        value = json.loads(Path(path).read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        raise ValueError(f"cannot read current names from {path}: {error}") from error
    if isinstance(value, dict):
        names = value.get("names")
        holders = value.get("holders")
        if not isinstance(names, list) or any(not isinstance(name, str) for name in names):
            raise ValueError(f"{path} names must be a JSON array of names")
        if not isinstance(holders, list) or any(not isinstance(name, str) for name in holders):
            raise ValueError(f"{path} holders must be a JSON array of item names")
        if any("/" in name for name in holders):
            raise ValueError(f"{path} holder names must not include a prototype type")
        value = set(names) - {f"item/{name}" for name in holders}
    elif isinstance(value, list) and all(isinstance(name, str) for name in value):
        value = set(value)
    else:
        raise ValueError(f"{path} must contain a JSON array of names or an object with names and holders")
    if any("/" not in name for name in value):
        raise ValueError(f"every name in {path} must start with a type and slash")
    return value


def lua_names(text):
    """Quoted strings of a Lua migration, except in comments and in log or print lines."""
    names = set()
    for line in strip_lua_comments(text).splitlines():
        code = line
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
    """Return names handled by migrations and their required scripts.migration modules."""
    directory = Path(directory)
    if not directory.is_dir():
        raise ValueError(f"migrations directory does not exist: {directory}")
    root = directory.parent
    typed, untyped = set(), set()
    modules = []
    for path in sorted(directory.rglob("*")):
        if not path.is_file():
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        if path.suffix == ".json":
            typed |= json_names(path, text)
        elif path.suffix == ".lua":
            untyped |= lua_names(text)
            modules.extend(MIGRATION_REQUIRE.findall(strip_lua_comments(text)))

    seen = set()
    while modules:
        module = modules.pop()
        if module in seen:
            continue
        seen.add(module)
        path = root.joinpath(*module.split(".")).with_suffix(".lua")
        if not path.is_file():
            raise ValueError(f"cannot read required migration module {module}: {path} does not exist")
        text = path.read_text(encoding="utf-8", errors="replace")
        untyped |= lua_names(text)
        modules.extend(MIGRATION_REQUIRE.findall(strip_lua_comments(text)))
    return typed, untyped


def annotation_text(value):
    return value.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")


def read_baseline(path, required=False):
    path = Path(path)
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except OSError as error:
        if not required and not path.exists():
            return None
        raise ValueError(f"cannot read own-name baseline {path}: {error}") from error
    baseline = {line.strip() for line in lines if line.strip() and not line.lstrip().startswith("#")}
    for name in baseline:
        if "/" not in name:
            raise ValueError(f"every name in {path} must start with a type and slash")
    return baseline


def validate_options(write=False, optional_mods=False):
    if write and optional_mods:
        raise ValueError("cannot update own-name baseline while loading optional mods")
    return 0


def check(current_path, baseline_path, migrations_path, extra_baselines=None, write=False):
    current = read_names(current_path)
    baseline_path = Path(baseline_path)
    extra_baselines = extra_baselines or []
    if write:
        baseline_path.parent.mkdir(parents=True, exist_ok=True)
        baseline_path.write_text("".join(name + "\n" for name in sorted(current)), encoding="utf-8")
        print(f"::notice title=Own-name baseline updated::{annotation_text(str(baseline_path))}")
        return 0
    baseline = read_baseline(baseline_path)
    if baseline is None:
        print(f"::notice title=No own-name baseline::no baseline at {annotation_text(str(baseline_path))}")
        baseline = set()
    for extra_baseline in extra_baselines:
        baseline |= read_baseline(extra_baseline, required=True)

    typed, untyped = migrated_names(migrations_path)
    # Settings have no JSON migration; a Lua migration mentioning a setting explicitly accepts its removal.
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
    parser.add_argument("--current")
    parser.add_argument("--baseline")
    parser.add_argument("--migrations")
    parser.add_argument("--extra-baseline", action="append", default=[])
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--optional-mods", action="store_true")
    parser.add_argument("--validate-options", action="store_true")
    args = parser.parse_args(argv)
    if args.validate_options:
        return validate_options(args.write, args.optional_mods)
    if not args.current or not args.baseline or not args.migrations:
        parser.error("--current, --baseline, and --migrations are required")
    return check(args.current, args.baseline, args.migrations, args.extra_baseline, args.write)


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except ValueError as error:
        print(f"error: {error}", file=sys.stderr)
        raise SystemExit(1)
