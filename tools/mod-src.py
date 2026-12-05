#!/usr/bin/env python3
"""Find the file:line cited by a fix and inspect source files in the mods resolved for Load (see contributing.md)."""
import argparse
import fnmatch
import json
from pathlib import Path, PurePosixPath
import re
import sys
import zipfile


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_LOCK = ROOT / ".load" / "mods.lock"
DEFAULT_CACHE = ROOT / ".load" / "mods-cache"


def fail(message):
    print("error: " + message, file=sys.stderr)
    return 2


def load_mods(lock_path, cache_path, wanted=None):
    try:
        with lock_path.open(encoding="utf-8") as file:
            lock = json.load(file)
    except FileNotFoundError:
        raise ValueError("no mod lock at %s; create it with tests/load/mods.py resolve" % lock_path)
    except (OSError, json.JSONDecodeError) as error:
        raise ValueError("cannot read mod lock %s: %s" % (lock_path, error))

    mods = [mod for mod in lock.get("mods", []) if wanted is None or mod.get("name") == wanted]
    if wanted is not None and not mods:
        raise ValueError("mod is not in %s: %s" % (lock_path, wanted))
    for mod in mods:
        archive = cache_path / mod["file_name"]
        if not archive.is_file():
            raise ValueError("mod archive is missing: %s; fetch it with tests/load/mods.py fetch --lock %s --dir %s"
                             % (archive, lock_path, cache_path))
    return mods


def source_files(archive):
    for info in archive.infolist():
        if info.is_dir():
            continue
        parts = info.filename.split("/", 1)
        if len(parts) != 2 or not parts[1]:
            continue
        yield parts[1], info


def cmd_grep(args):
    try:
        pattern = re.compile(args.regex)
        mods = load_mods(args.lock, args.cache, args.mod)
        matches = []
        for mod in mods:
            with zipfile.ZipFile(args.cache / mod["file_name"]) as archive:
                for path, info in source_files(archive):
                    if not fnmatch.fnmatchcase(path, args.glob):
                        continue
                    data = archive.read(info).decode("utf-8", errors="replace")
                    for number, line in enumerate(data.splitlines(), 1):
                        if pattern.search(line):
                            output = "%s@%s:%s:%d: %s" % (mod["name"], mod["version"], path, number, line)
                            matches.append((mod["name"].casefold(), path.casefold(), number, output))
    except (OSError, KeyError, ValueError, zipfile.BadZipFile) as error:
        return fail(str(error))
    print("\n".join(match[3] for match in sorted(matches)))
    return 0


def line_range(value):
    match = re.fullmatch(r"([1-9]\d*)-([1-9]\d*)", value)
    if not match or int(match.group(1)) > int(match.group(2)):
        raise argparse.ArgumentTypeError("expected a line range A-B with A <= B and both numbers positive")
    return int(match.group(1)), int(match.group(2))


def cmd_show(args):
    try:
        mods = load_mods(args.lock, args.cache, args.mod)
        requested = PurePosixPath(args.path).as_posix()
        with zipfile.ZipFile(args.cache / mods[0]["file_name"]) as archive:
            for path, info in source_files(archive):
                if path == requested:
                    lines = archive.read(info).decode("utf-8", errors="replace").splitlines()
                    start, end = args.lines or (1, len(lines))
                    for number in range(start, min(end, len(lines)) + 1):
                        print("%d: %s" % (number, lines[number - 1]))
                    return 0
    except (OSError, KeyError, ValueError, zipfile.BadZipFile) as error:
        return fail(str(error))
    return fail("file is not in %s: %s" % (args.mod, args.path))


def cmd_list(args):
    try:
        mods = load_mods(args.lock, args.cache, args.mod)
        with zipfile.ZipFile(args.cache / mods[0]["file_name"]) as archive:
            paths = sorted(path for path, _ in source_files(archive))
    except (OSError, KeyError, ValueError, zipfile.BadZipFile) as error:
        return fail(str(error))
    print("\n".join(paths))
    return 0


def add_store_options(parser):
    parser.add_argument("--lock", type=Path, default=DEFAULT_LOCK)
    parser.add_argument("--cache", type=Path, default=DEFAULT_CACHE)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)

    grep = commands.add_parser("grep", help="search matching source lines")
    grep.add_argument("regex")
    grep.add_argument("--mod")
    grep.add_argument("--glob", default="*.lua")
    add_store_options(grep)
    grep.set_defaults(run=cmd_grep)

    show = commands.add_parser("show", help="print a source file with line numbers")
    show.add_argument("mod")
    show.add_argument("path")
    show.add_argument("--lines", type=line_range)
    add_store_options(show)
    show.set_defaults(run=cmd_show)

    list_files = commands.add_parser("list", help="list source files in a mod")
    list_files.add_argument("mod")
    add_store_options(list_files)
    list_files.set_defaults(run=cmd_list)

    args = parser.parse_args()
    return args.run(args)


if __name__ == "__main__":
    sys.exit(main())
