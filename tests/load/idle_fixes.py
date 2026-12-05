#!/usr/bin/env python3
"""List fixes that logged nothing while the new map was created."""
import argparse
import json
import os
from pathlib import Path
import re
import sys


DEPENDENCY = re.compile(r"^\s*(!|\?|\(\?\)|~|\+)?\s*(.+?)\s*(?:(<=|>=|<|>|=)\s*([\d.]+)\s*)?$")


def mod_key(name):
    # Spaces become underscores in fix folder names; underscores and dashes are equivalent there.
    return re.sub(r"[-_ ]", "-", name).casefold()


def read_json(path, label):
    try:
        with path.open(encoding="utf-8") as file:
            return json.load(file)
    except (OSError, json.JSONDecodeError) as error:
        print("warning: cannot read %s %s: %s" % (label, path, error), file=sys.stderr)
        return {}


def dependency_names(info):
    names = set()
    for dependency in info.get("dependencies", []):
        match = DEPENDENCY.match(dependency)
        if match:
            names.add(mod_key(match.group(2)))
    return names


def make_report(log_path, lock_path, fixes_path):
    lock = read_json(lock_path, "mod lock")
    info_path = fixes_path.resolve().parents[1] / "info.json"
    info = read_json(info_path, "info.json")
    try:
        log = log_path.read_text(encoding="utf-8", errors="replace")
    except OSError as error:
        print("warning: cannot read game log %s: %s" % (log_path, error), file=sys.stderr)
        log = ""

    loaded = {mod_key(mod["name"]) for mod in lock.get("mods", []) if isinstance(mod, dict) and "name" in mod}
    declared = dependency_names(info)
    no_log = []
    unknown = []
    if fixes_path.is_dir():
        folders = sorted((path for path in fixes_path.iterdir() if path.is_dir()), key=lambda path: path.name.casefold())
    else:
        folders = []
    for folder in folders:
        if folder.name.casefold() == "common":
            continue
        files = sorted(folder.glob("*.lua"), key=lambda path: path.name.casefold())
        if not files:
            continue
        key = mod_key(folder.name)
        if key not in loaded:
            if key not in declared:
                unknown.append(folder.name)
            continue
        for path in files:
            source = "__razi-protocol__/prototypes/fixes/%s/%s" % (folder.name, path.name)
            if source not in log:
                no_log.append("prototypes/fixes/%s/%s" % (folder.name, path.name))

    lines = ["## Fixes with no log line"]
    lines.extend("- " + path for path in no_log)
    if not no_log:
        lines.append("- None")
    lines.extend(["", "## Folder is not a mod name"])
    lines.extend("- " + folder for folder in unknown)
    if not unknown:
        lines.append("- None")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--log", type=Path, required=True)
    parser.add_argument("--lock", type=Path, required=True)
    parser.add_argument("--fixes", type=Path, required=True)
    args = parser.parse_args()
    report = make_report(args.log, args.lock, args.fixes)
    sys.stdout.write(report)
    summary_value = os.environ.get("GITHUB_STEP_SUMMARY")
    summary = Path(summary_value) if summary_value else None
    if summary is not None:
        try:
            with summary.open("a", encoding="utf-8") as file:
                file.write(report)
        except OSError as error:
            print("warning: cannot write GitHub step summary %s: %s" % (summary, error), file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
