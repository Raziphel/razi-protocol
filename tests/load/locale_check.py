#!/usr/bin/env python3
"""Check player-visible prototype names in the English and Russian locale exports."""
import argparse
import importlib.util
import json
from pathlib import Path
import re
import sys


RULES = {"unknown-key", "raw-parameter", "repeated-word"}
RAW_PARAMETER = re.compile(r"__[1-9]__|__[A-Z_]+__.+?__")
RICH_TEXT = re.compile(r"\[[^\]]*\]")
WORD = re.compile(r"[A-Za-zА-Яа-яЁё]+")


def load_names_module():
    """Load names.py by path; isolated Python does not put this folder on sys.path."""
    sys.dont_write_bytecode = True
    path = Path(__file__).with_name("names.py")
    spec = importlib.util.spec_from_file_location("load_names", path)
    if spec is None or spec.loader is None:
        raise OSError("cannot load names.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def read_json(path, description):
    try:
        with open(path, encoding="utf-8") as file:
            return json.load(file)
    except (OSError, ValueError) as error:
        raise ValueError("cannot read %s %s (%s)" % (description, path, error)) from error


def read_allow(path, kinds):
    entries = []
    try:
        file = open(path, encoding="utf-8")
    except OSError as error:
        raise ValueError("cannot read allow file %s (%s)" % (path, error)) from error
    with file:
        for number, line in enumerate(file, 1):
            body, marker, reason = line.partition("#")
            if not body.strip():
                continue
            fields = body.split()
            if len(fields) != 3 or not marker or not reason.strip():
                raise ValueError("%s:%d: expected '<language|*> <type>/<name> <rule> # reason'" % (path, number))
            language, prototype, rule = fields
            kind, slash, name = prototype.partition("/")
            if language not in ("en", "ru", "*") or not slash or not name or kind not in kinds or rule not in RULES:
                raise ValueError("%s:%d: invalid language, prototype type or rule" % (path, number))
            entries.append({"language": language, "kind": kind, "name": name,
                            "rule": rule, "source": "%s:%d" % (path, number)})
    return entries


def repeated_word(text):
    plain = RICH_TEXT.sub(" ", text)
    words = [match.group(0).casefold() for match in WORD.finditer(plain)]
    return any(left == right and len(left) >= 3 for left, right in zip(words, words[1:]))


def recipe_has_own_name(row, dump):
    recipes = dump.get("recipe", {})
    recipe = recipes.get(row["name"], {}) if isinstance(recipes, dict) else {}
    return isinstance(recipe, dict) and "localised_name" in recipe and recipe["localised_name"] is not None


def not_selectable(row, dump):
    if dump is None or row["kind"] != "entity":
        return False
    prototypes = dump.get(row["type"], {})
    prototype = prototypes.get(row["name"], {}) if isinstance(prototypes, dict) else {}
    if isinstance(prototype, dict) and prototype.get("selectable_in_game") is False:
        return True
    flags = prototype.get("flags", []) if isinstance(prototype, dict) else []
    return isinstance(flags, list) and "not-selectable-in-game" in flags


def scan(rows, locales, dump, names_module):
    findings = []
    for row in rows:
        if not names_module.visible(row, world=True) or row.get("hidden_in_factoriopedia"):
            continue
        kind = row["kind"]
        name = row["name"]
        skip_unknown = not_selectable(row, dump)
        for language in ("en", "ru"):
            shown = locales[language][kind].get(name)
            if shown is None or shown == "":
                if skip_unknown:
                    continue
                if kind == "recipe":
                    if dump is None:
                        continue
                    if not recipe_has_own_name(row, dump) and row.get("product"):
                        continue
                findings.append((language, kind, name, "unknown-key", "(not in the export)"))
                continue
            if not isinstance(shown, str):
                shown = str(shown)
            if "Unknown key:" in shown and not skip_unknown:
                findings.append((language, kind, name, "unknown-key", shown))
            if RAW_PARAMETER.search(shown):
                findings.append((language, kind, name, "raw-parameter", shown))
            if repeated_word(shown):
                findings.append((language, kind, name, "repeated-word", shown))
    return sorted(findings)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--en", required=True, help="English names directory")
    parser.add_argument("--ru", required=True, help="Russian names directory")
    parser.add_argument("--names", required=True, help="names.json from this load run")
    parser.add_argument("--dump", help="optional data-raw-dump.json from this load run")
    parser.add_argument("--allow", required=True, help="accepted locale findings with reasons")
    args = parser.parse_args()

    try:
        names_module = load_names_module()
        rows = read_json(args.names, "prototype names")
        if not isinstance(rows, list):
            raise ValueError("prototype names must contain a JSON array")
        for row in rows:
            if (not isinstance(row, dict) or row.get("kind") not in names_module.GROUP_OF
                    or not isinstance(row.get("name"), str) or not isinstance(row.get("type"), str)):
                raise ValueError("prototype names contain an invalid row")
        try:
            locales = {"en": names_module.read_locale(args.en), "ru": names_module.read_locale(args.ru)}
        except SystemExit as error:
            raise ValueError(str(error)) from error
        dump = None
        if args.dump:
            dump = read_json(args.dump, "prototype dump")
            if not isinstance(dump, dict):
                raise ValueError("prototype dump must contain a JSON object")
        allowed = read_allow(args.allow, names_module.GROUP_OF)
    except (OSError, ValueError) as error:
        print("error: %s" % error, file=sys.stderr)
        return 2

    findings = scan(rows, locales, dump, names_module)
    used = set()
    accepted = 0
    for language, kind, name, rule, shown in findings:
        print("%s %s/%s: %s: %s" % (language, kind, name, rule, shown))
        for index, entry in enumerate(allowed):
            if (entry["language"] in (language, "*") and entry["kind"] == kind
                    and entry["name"] == name and entry["rule"] == rule):
                used.add(index)
                accepted += 1
                break
    for index, entry in enumerate(allowed):
        if index not in used:
            print("note: unused %s %s/%s %s" %
                  (entry["source"], entry["kind"], entry["name"], entry["rule"]))
    if dump is None:
        print("note: no dump, recipe names without a key are not checked")
    print("locale: %d findings, %d accepted" % (len(findings), accepted))
    return 1 if len(findings) > accepted else 0


if __name__ == "__main__":
    sys.exit(main())
