#!/usr/bin/env python3
"""Find new warnings and errors in Factorio logs (tests/load/run.sh). Standard library only.

  log_scan.py --log FILE [--log FILE]... [--allow log-allowed.txt]

Only timestamped log lines are checked, so continuation lines and table dumps are left alone. A line is accepted when
one of the regular expressions in --allow matches it after the timestamp is removed. Each expression should have a
comment above it explaining why the line is accepted. Unused expressions are reported as notes.
"""
import argparse
import re
import sys

TIMESTAMP = re.compile(r"^\s*\d+\.\d+ ")
WARNING_OR_ERROR = re.compile(r"\b(?:warning|error)\b|unresearchable", re.IGNORECASE)
# PlanetsLib writes these warnings with log(), without the text shown by its localized game.print message.
PLANETSLIB_WARNING = re.compile(r"@__PlanetsLib__/scripts/unreachable-techs\.lua:\d+: PlanetsLib:", re.IGNORECASE)
MAX_FINDINGS = 20
MAX_LINE_LENGTH = 700


def read_allowed(path):
    """Return [(file:line, expression, compiled expression)] from one allow file."""
    allowed = []
    with open(path, encoding="utf-8", errors="replace") as file:
        for number, line in enumerate(file, 1):
            expression = line.strip()
            if not expression or expression.startswith("#"):
                continue
            try:
                compiled = re.compile(expression, re.IGNORECASE)
            except re.error as error:
                raise ValueError("%s:%d: invalid regular expression: %s" % (path, number, error)) from error
            allowed.append(("%s:%d" % (path, number), expression, compiled))
    return allowed


def scan(paths, allowed):
    """Return unallowed findings and the indexes of allow expressions that matched."""
    findings = {}
    used = set()
    for path in paths:
        with open(path, encoding="utf-8", errors="replace") as file:
            for line in file:
                line = line.rstrip("\r\n")
                timestamp = TIMESTAMP.match(line)
                if not timestamp or not (WARNING_OR_ERROR.search(line) or PLANETSLIB_WARNING.search(line)):
                    continue
                finding = line[timestamp.end():]
                matches = [index for index, (_, _, expression) in enumerate(allowed)
                           if expression.search(finding)]
                if matches:
                    used.update(matches)
                else:
                    findings[finding] = findings.get(finding, 0) + 1
    return findings, used


def print_findings(findings):
    total = sum(findings.values())
    for finding, count in list(findings.items())[:MAX_FINDINGS]:
        output = "[%dx] %s" % (count, finding)
        if len(output) > MAX_LINE_LENGTH:
            output = output[:MAX_LINE_LENGTH - 1] + "…"
        print(output)
    if total:
        print("log scan: %d unallowed occurrence(s) in %d unique line(s)" % (total, len(findings)))
    else:
        print("log scan: no unallowed warnings or errors")


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--log", action="append", required=True, metavar="FILE")
    parser.add_argument("--allow", metavar="FILE")
    args = parser.parse_args()

    try:
        allowed = read_allowed(args.allow) if args.allow else []
        findings, used = scan(args.log, allowed)
    except (OSError, ValueError) as error:
        print("error: %s" % error, file=sys.stderr)
        return 2

    print_findings(findings)
    for index, (location, _, _) in enumerate(allowed):
        if index not in used:
            print("note: %s did not match any log finding; remove or update it" % location)
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())
