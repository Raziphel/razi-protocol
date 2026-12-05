"""Format an early warning for the recipe prototype limit reported by check-mod."""
import re
import sys


RECIPE_COUNT = re.compile(r"\brecipe ([0-9]+) of 65535\b")
WARN_FROM = 50000


def recipe_warning(level, check_line):
    match = RECIPE_COUNT.search(check_line)
    if not match:
        return ""
    recipes = int(match.group(1))
    if recipes < WARN_FROM:
        return ""
    return (
        f"::warning title=recipes ({level})::{recipes} recipes, the load check fails from 55000 "
        "(engine limit 65535)"
    )


def main(argv):
    if len(argv) != 3:
        print("usage: recipe_warning.py LEVEL CHECK_LINE", file=sys.stderr)
        return 2
    print(recipe_warning(argv[1], argv[2]))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
