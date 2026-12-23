#!/usr/bin/env python3
"""Validate the report written by the upgrade-base test mod."""
import argparse
import json
from pathlib import Path
import sys


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", required=True)
    parser.add_argument("--tag-version", required=True)
    parser.add_argument("--head-version", required=True)
    parser.add_argument("--expect-setting", action="append", default=[])
    args = parser.parse_args(argv)
    path = Path(args.report)
    try:
        report = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        print(f"upgrade base: report unavailable: {error}", file=sys.stderr)
        print("problems: 1")
        return 1

    problems = list(report.get("problems", []))
    if report.get("old_version") != args.tag_version:
        problems.append({"check": "old_version", "expected": args.tag_version, "got": report.get("old_version")})
    if report.get("new_version") != args.head_version:
        problems.append({"check": "new_version", "expected": args.head_version, "got": report.get("new_version")})
    settings = report.get("settings", {})
    mismatches = []
    for item in args.expect_setting:
        name, separator, expected = item.partition("=")
        if not separator:
            parser.error("--expect-setting must be name=value")
        got = settings.get(name)
        if str(got).lower() != expected.lower():
            mismatches.append(name)
            problems.append({"check": "startup setting", "where": name, "expected": expected, "got": got})

    for problem in report.get("problems", []):
        print("failure: " + json.dumps(problem, ensure_ascii=False, sort_keys=True))
    for problem in problems[len(report.get("problems", [])):]:
        print("failure: " + json.dumps(problem, ensure_ascii=False, sort_keys=True))
    for skipped in report.get("skipped", []):
        print("skipped: " + str(skipped))
    print("problems: " + str(len(problems)))
    if mismatches:
        print("setting mismatches: " + ",".join(mismatches))
    else:
        print("setting mismatches: ")
    toggles = report.get("toggles", {})
    for name, value in sorted(toggles.items()):
        if isinstance(value, bool):
            value = "true" if value else "false"
        print("toggle: " + name + "=" + str(value))
    return 1 if problems else 0


if __name__ == "__main__":
    raise SystemExit(main())
