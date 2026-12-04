#!/usr/bin/env python3
"""Read the RaziLib version required by this mod. Standard library only."""
import json
from pathlib import Path
import re
import sys


DEPENDENCY = re.compile(r"^\s*(?:[!?~+]\s*|\(\?\)\s*)?razi_lib\s*>=\s*(\d+(?:\.\d+)*)\s*$")
VERSION = re.compile(r"^\d+(?:\.\d+)*$")


def min_version(info_path):
    """Return the version in the `razi_lib >= X` dependency or raise ValueError."""
    try:
        info = json.loads(Path(info_path).read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        raise ValueError(f"cannot read {info_path}: {error}") from error
    for dependency in info.get("dependencies", []):
        if not isinstance(dependency, str):
            continue
        match = DEPENDENCY.fullmatch(dependency)
        if match:
            return match.group(1)
    raise ValueError(f"{info_path} has no 'razi_lib >= X' dependency")


def version_key(version):
    if not isinstance(version, str) or not VERSION.fullmatch(version):
        raise ValueError(f"invalid version: {version!r}")
    return tuple(int(part) for part in version.split("."))


def is_newer(left, right):
    left_key, right_key = version_key(left), version_key(right)
    width = max(len(left_key), len(right_key))
    return left_key + (0,) * (width - len(left_key)) > right_key + (0,) * (width - len(right_key))


def main(argv):
    if len(argv) == 3 and argv[1] == "ref":
        print("v" + min_version(argv[2]))
        return 0
    if len(argv) == 4 and argv[1] == "newer":
        required = min_version(argv[2])
        try:
            local_info = json.loads(Path(argv[3]).read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as error:
            raise ValueError(f"cannot read {argv[3]}: {error}") from error
        local = local_info.get("version")
        if is_newer(local, required):
            print(
                f"warning: local RaziLib {local} is newer than required {required}; "
                f"CI tests on v{required}",
                file=sys.stderr,
            )
        return 0
    print("usage: razi_lib_version.py ref <info.json> | newer <info.json> <RaziLib/info.json>", file=sys.stderr)
    return 2


if __name__ == "__main__":
    try:
        raise SystemExit(main(sys.argv))
    except ValueError as error:
        print(f"error: {error}", file=sys.stderr)
        raise SystemExit(1)
