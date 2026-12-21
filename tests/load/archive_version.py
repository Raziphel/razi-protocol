#!/usr/bin/env python3
"""Raise a mod archive's patch version without changing the repository's info.json."""
import argparse
import json
import os
from pathlib import Path
import re
import tempfile
import zipfile


VERSION = re.compile(r"([0-9]+)\.([0-9]+)\.([0-9]+)\Z")


def bump_patch(version):
    match = VERSION.fullmatch(version)
    if not match:
        raise ValueError("version must have major.minor.patch form: " + version)
    major, minor, patch = match.groups()
    return f"{major}.{minor}.{int(patch) + 1}"


def rewrite_archive(archive_path, version):
    archive_path = Path(archive_path)
    info_name = f"razi-protocol_{version}/info.json"
    temporary_path = None
    try:
        with zipfile.ZipFile(archive_path, "r") as source:
            matches = [entry for entry in source.infolist() if entry.filename == info_name]
            if len(matches) != 1:
                raise ValueError(f"archive must contain exactly one {info_name}")

            try:
                info = json.loads(source.read(matches[0]))
            except (UnicodeDecodeError, json.JSONDecodeError) as error:
                raise ValueError(f"cannot read {info_name}: {error}") from error
            if not isinstance(info, dict):
                raise ValueError(f"{info_name} must contain a JSON object")
            info["version"] = version
            replacement = (json.dumps(info, ensure_ascii=False, indent=1) + "\n").encode("utf-8")

            with tempfile.NamedTemporaryFile(
                dir=archive_path.parent,
                prefix=archive_path.name + ".",
                suffix=".tmp",
                delete=False,
            ) as temporary:
                temporary_path = Path(temporary.name)

            with zipfile.ZipFile(temporary_path, "w") as destination:
                destination.comment = source.comment
                for entry in source.infolist():
                    data = replacement if entry.filename == info_name else source.read(entry)
                    destination.writestr(entry, data)

        os.replace(temporary_path, archive_path)
        temporary_path = None
    finally:
        if temporary_path is not None:
            temporary_path.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)
    bump = subparsers.add_parser("bump", help="print the next patch version")
    bump.add_argument("version")
    rewrite = subparsers.add_parser("rewrite", help="rewrite info.json in the versioned archive")
    rewrite.add_argument("archive")
    rewrite.add_argument("version")
    args = parser.parse_args()
    try:
        if args.command == "bump":
            print(bump_patch(args.version))
        else:
            rewrite_archive(args.archive, args.version)
    except (OSError, ValueError, zipfile.BadZipFile) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
