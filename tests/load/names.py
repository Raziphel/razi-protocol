#!/usr/bin/env python3
"""Finds different prototypes that show a player the same name (tests/load/run.sh). Standard library only.

  names.py --names names.json --locale en=DIR --locale ru=DIR [--allow name-collisions.txt]... [--known FILE]...
           [--report]

--names is the file the load check mod writes when the map is created (check-mod/control.lua): the items, fluids,
resources, map generator controls, recipes, technologies and entities with the mod that created them and their
visibility. Each --locale DIR holds the
*-locale.json files of `factorio --dump-prototype-locale` for that language: the names as the game resolves them,
localised_name and the fallbacks (an item without a name of its own takes the name of what it places) included.

Two prototypes collide when their names match in one language within one group:
  goods      items and fluids (a fluid and an item of the same name are as hard to tell apart in a recipe)
  resource   resource entities (the ore patches on the map)
  autoplace  map generator controls (the sliders of a new map)
  recipe     recipes with a name of their own (not the name of their main product)
  technology technologies
  entity     entities, when one of them is no item's (enemies, script-built machines: the item check misses them)
Names are compared without case, with a dash taken for a space and ё for е; a rich text tag counts by what it shows
([item=iron-plate] is "item=iron-plate"), so names that differ only by an icon are different.

Resources and map generator controls collide only on one planet: every planet has its own "Stone" slider, as the
base game has its own "Coal" on Nauvis and Vulcanus.

Left out, because a player does not see them or they are one thing to a player:
  - hidden prototypes and parameters (hidden = true, parameter = true)
  - items and fluids hidden in Factoriopedia (hidden_in_factoriopedia): internal helpers of other mods
  - resources and map generator controls of no planet's map generator (they never appear on a map)
  - several items that place the same entity (variants of one building)
  - an item and a fluid with the same id (one substance in two forms, a mod's choice)
  - items that place trees, plants, rocks or fish (world objects, named like the entity of the base game they copy)
  - filled barrels (subgroup "barrel"): named after their fluid, whose own collision is reported
  - quality variants, which are not separate prototypes
  - recipes named after their main product (the goods group compares that name), and recipes whose main products
    (or, without a product, their only ingredient) show one name: alternatives of one product, or recipes derived
    from goods that already collide ("Fill Hydrogen barrel", "Burn Hydrogen", "Bioinfuse Air purifier")
  - recipes, technologies and entities of one name from one mod: tiers and modes of one thing, the mod's choice
  - technologies that are not enabled, and the levels of one technology (`x-1`, `x-2`: the game adds the level),
    razi-protocol's card levels of it (`razi-cards-x-6`) included
  - entities that a player does not take for a building or a creature: effects, corpses, projectiles and the like
    (NOT_SHOWN), world objects (WORLD_OBJECTS) and resources (their own group)

Each allow file (--allow, repeatable) lists accepted collisions, one per line as prototype ids (`item:gold fluid:gold`) with a comment after
`#`. A collision passes when all of its prototypes are on one line. A line that no longer matches a collision is
reported as stale when all of its prototypes were loaded, so the list shrinks when a mod fixes its names. Exit code 1 on a new collision or a stale line;
--known (repeatable) takes a file of the same format whose lines pass collisions but are never stale: the list of
another mod set (the pack checks with razi's list). --report prints every collision with its mods and exits 0.
"""
import argparse
import json
import os
import re
import sys

GROUP_OF = {"item": "goods", "fluid": "goods", "resource": "resource", "autoplace-control": "autoplace",
            "recipe": "recipe", "technology": "technology", "entity": "entity"}
LOCALE_FILE = {"item": "item-locale.json", "fluid": "fluid-locale.json", "resource": "entity-locale.json",
               "autoplace-control": "autoplace-control-locale.json", "recipe": "recipe-locale.json",
               "technology": "technology-locale.json", "entity": "entity-locale.json"}
LEVEL = re.compile(r"-\d+$")
CARDS = "razi-cards-"
TAG = re.compile(r"\[([a-z-]+=[^\]]*)\]")
DASH = re.compile(r"[-\u2010\u2011\u2012\u2013\u2014]")


def normal(text):
    text = DASH.sub(" ", TAG.sub(lambda match: " <%s> " % match.group(1), text)).casefold().replace("ё", "е")
    return " ".join(text.split())


def read_locale(folder):
    names = {}
    for kind, file_name in LOCALE_FILE.items():
        path = os.path.join(folder, file_name)
        if not os.path.isfile(path):
            sys.exit("error: no %s; run factorio --dump-prototype-locale" % path)
        with open(path, encoding="utf-8") as file:
            names[kind] = json.load(file).get("names", {})
    return names


WORLD_OBJECTS = {"tree", "plant", "simple-entity", "fish", "cliff"}
NOT_SHOWN = {"arrow", "artillery-flare", "artillery-projectile", "beam", "character-corpse", "corpse",
             "deconstructible-tile-proxy", "entity-ghost", "explosion", "fire", "highlight-box", "item-entity",
             "item-request-proxy", "particle-source", "projectile", "rail-remnants", "smoke-with-trigger",
             "speech-bubble", "sticker", "stream", "tile-ghost", "proxy-container", "simple-entity-with-owner",
             "simple-entity-with-force", "lightning", "temporary-container"}


def visible(row, world=False):
    if row.get("hidden") or row.get("parameter"):
        return False
    if row["kind"] in ("item", "fluid", "recipe", "entity") and row.get("hidden_in_factoriopedia"):
        return False
    if row["kind"] == "entity" and (row["type"] in NOT_SHOWN or (not world and row["type"] in WORLD_OBJECTS)):
        return False
    if row["kind"] in ("resource", "autoplace-control") and not row.get("planets"):
        return False
    if row["kind"] == "item" and not world and (row.get("place_type") in WORLD_OBJECTS or row.get("subgroup") == "barrel"):
        return False
    return True


def thing(row, names):
    """What a player takes for one thing: an entity for the items that place it, a substance for an item and a fluid
    of one id, a product for the recipes that make what shows one name."""
    if row["kind"] == "recipe" and row.get("product"):
        kind, name = row["product"].split(":", 1)
        shown = names.get(kind, {}).get(name)
        return "product:" + (normal(shown) if shown else row["product"])
    if row.get("place_result"):
        return "entity:" + row["place_result"]
    if row["kind"] in ("item", "fluid"):
        return "goods:" + row["name"]
    if row["kind"] == "technology":
        name = row["name"][len(CARDS):] if row["name"].startswith(CARDS) else row["name"]
        return "technology:" + LEVEL.sub("", name)
    return ident(row)


def planets(row):
    # an empty Lua table comes out of table_to_json as {}
    return set(row["planets"]) if isinstance(row.get("planets"), list) else set()


def ident(row):
    return ("item" if row["kind"] == "item" else row["kind"]) + ":" + row["name"]


def named_after_product(row, names):
    product = row.get("product")
    if not product:
        return False
    kind, name = product.split(":", 1)
    shown = names.get(kind, {}).get(name)
    return shown is not None and normal(shown) == normal(names["recipe"].get(row["name"], ""))


def collisions(rows, names):
    """{(group, normal name): [rows]} of the groups that have more than one thing with that name."""
    found = {}
    for row in rows:
        if not visible(row):
            continue
        shown = names[row["kind"]].get(row["name"])
        if not shown or (row["kind"] == "recipe" and named_after_product(row, names)):
            continue
        found.setdefault((GROUP_OF[row["kind"]], normal(shown)), []).append(dict(row, shown=shown))
    result = {}
    for key, members in found.items():
        if key[0] == "entity" and all(m.get("has_item") for m in members):
            # buildings that items place: the goods group compares the names of their items
            continue
        if key[0] in ("recipe", "technology", "entity") and len({m["mod"] for m in members}) == 1:
            continue
        if key[0] in ("resource", "autoplace"):
            # a resource or a control collides only with one of another thing on the same planet
            members = [m for m in members
                       if any(thing(o, names) != thing(m, names) and planets(o) & planets(m) for o in members)]
        if len({thing(m, names) for m in members}) > 1:
            result[key] = sorted(members, key=ident)
    return result


def read_allow(paths, known=False):
    """[("file:line", {ids}, known)] of all allow files."""
    allowed = []
    for path in paths or []:
        with open(path, encoding="utf-8") as file:
            for number, line in enumerate(file, 1):
                ids = line.split("#", 1)[0].split()
                if ids:
                    allowed.append(("%s:%d" % (path, number), set(ids), known))
    return allowed


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--names", required=True)
    parser.add_argument("--locale", action="append", required=True, metavar="LANG=DIR")
    parser.add_argument("--allow", action="append")
    parser.add_argument("--known", action="append")
    parser.add_argument("--report", action="store_true")
    args = parser.parse_args()
    with open(args.names, encoding="utf-8") as file:
        rows = json.load(file)
    allowed = read_allow(args.allow) + read_allow(args.known, known=True)
    used = set()
    new = []
    for spec in args.locale:
        language, folder = spec.split("=", 1)
        for (group, _), members in sorted(collisions(rows, read_locale(folder)).items()):
            ids = {ident(m) for m in members}
            line = next((number for number, accepted, _ in allowed if ids <= accepted), None)
            if line is not None:
                used.add(line)
            text = "%s %s \"%s\": %s" % (language, group, members[0]["shown"],
                                          ", ".join("%s (%s)" % (ident(m), m["mod"]) for m in members))
            if args.report:
                print(("allowed " if line is not None else "") + text)
            elif line is None:
                new.append(text)
    # a line about mods that this run did not load is not stale
    present = {ident(row) for row in rows if visible(row)}
    stale = [number for number, accepted, known in allowed if not known and number not in used and accepted <= present]
    if args.report:
        for number in stale:
            print("stale line " + number)
        return 0
    for text in new:
        print("::error title=two prototypes with one name::" + text)
    for number in stale:
        print("::error title=stale name collision::%s matches no collision; remove it" % number)
    if new:
        print("Give one of them a name of its own in locale/en and locale/ru, or add the pair to %s with a reason."
              % " or ".join(args.allow or ["an allow file"]))
    if not new and not stale:
        print("names: no new collisions (%d prototypes, %s)" % (len(rows), ", ".join(s.split("=")[0] for s in args.locale)))
    return 1 if new or stale else 0


if __name__ == "__main__":
    sys.exit(main())
