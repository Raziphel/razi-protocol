"""Tests for checking player-visible prototype names in the Factorio locale export."""
import importlib.util
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from unittest import TestCase, main


HERE = Path(__file__).parent
SCRIPT = HERE / "locale_check.py"
NAMES_SCRIPT = HERE / "names.py"
LOCALE_FILES = {
    "item": "item-locale.json",
    "fluid": "fluid-locale.json",
    "resource": "entity-locale.json",
    "autoplace-control": "autoplace-control-locale.json",
    "recipe": "recipe-locale.json",
    "technology": "technology-locale.json",
    "entity": "entity-locale.json",
}


class LocaleCheckTests(TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.en = self.root / "names-en"
        self.ru = self.root / "names-ru"
        self.en.mkdir()
        self.ru.mkdir()
        self.names = self.root / "names.json"
        self.dump = self.root / "data-raw-dump.json"
        self.allow = self.root / "locale-allowed.txt"
        self.allow.write_text("# language type/name rule # reason\n", encoding="utf-8")

    def tearDown(self):
        self.temp.cleanup()

    def check(self, rows, locales=None, *, dump=None, allow=None):
        self.names.write_text(json.dumps(rows), encoding="utf-8")
        locale_directories = {"en": self.en, "ru": self.ru}
        for language, folder in locale_directories.items():
            by_file = {file_name: {} for file_name in set(LOCALE_FILES.values())}
            for kind, prototypes in (locales or {}).get(language, {}).items():
                by_file[LOCALE_FILES[kind]].update(prototypes)
            for file_name, names in by_file.items():
                (folder / file_name).write_text(
                    json.dumps({"names": names}), encoding="utf-8")
        if dump is not None:
            self.dump.write_text(json.dumps(dump), encoding="utf-8")
        if allow is not None:
            self.allow.write_text(allow, encoding="utf-8")

        command = [sys.executable, "-I", str(SCRIPT), "--en", str(self.en), "--ru", str(self.ru),
                   "--names", str(self.names)]
        if dump is not None:
            command.extend(["--dump", str(self.dump)])
        command.extend(["--allow", str(self.allow)])
        return subprocess.run(command, capture_output=True, text=True)

    def test_normal_names_have_no_findings(self):
        result = self.check(
            [{"kind": "item", "type": "item", "name": "iron-plate"}],
            {"en": {"item": {"iron-plate": "Iron plate"}},
             "ru": {"item": {"iron-plate": "Железная пластина"}}},
            dump={"recipe": {}},
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("locale: 0 findings, 0 accepted", result.stdout)

    def test_unknown_key_strings_are_found_in_both_languages(self):
        result = self.check(
            [{"kind": "recipe", "type": "recipe", "name": "razi-convert-x"}],
            {"en": {"recipe": {"razi-convert-x": 'Unknown key: "recipe-name.razi-convert-x"'}},
             "ru": {"recipe": {"razi-convert-x": 'Unknown key: "recipe-name.razi-convert-x"'}}},
            dump={"recipe": {}},
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("locale: 2 findings, 0 accepted", result.stdout)
        self.assertEqual(result.stdout.count(": unknown-key:"), 2)

    def test_missing_recipe_with_own_localised_name_is_found(self):
        result = self.check(
            [{"kind": "recipe", "type": "recipe", "name": "razi-convert-x", "product": "item:plate"}],
            dump={"recipe": {"razi-convert-x": {"localised_name": ["recipe-name.razi-convert-x"]}}},
        )
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stdout.count(": unknown-key:"), 2)
        self.assertEqual(result.stdout.count("(not in the export)"), 2)

    def test_missing_recipe_with_product_name_and_no_localised_name_is_ignored(self):
        result = self.check(
            [{"kind": "recipe", "type": "recipe", "name": "razi-convert-x", "product": "item:plate"}],
            dump={"recipe": {"razi-convert-x": {}}},
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("locale: 0 findings, 0 accepted", result.stdout)

    def test_missing_recipe_without_product_is_found(self):
        result = self.check(
            [{"kind": "recipe", "type": "recipe", "name": "razi-convert-x"}],
            dump={"recipe": {"razi-convert-x": {}}},
        )
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stdout.count(": unknown-key:"), 2)

    def test_missing_item_fluid_and_technology_are_found(self):
        result = self.check([
            {"kind": "item", "type": "item", "name": "missing-item"},
            {"kind": "fluid", "type": "fluid", "name": "missing-fluid"},
            {"kind": "technology", "type": "technology", "name": "missing-tech"},
        ], dump={"recipe": {}})
        self.assertEqual(result.returncode, 1)
        self.assertIn("locale: 6 findings, 0 accepted", result.stdout)

    def test_without_dump_skips_missing_recipe_names_and_prints_note(self):
        result = self.check(
            [{"kind": "recipe", "type": "recipe", "name": "razi-convert-x", "product": "item:plate"}])
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("note: no dump, recipe names without a key are not checked", result.stdout)
        self.assertIn("locale: 0 findings, 0 accepted", result.stdout)

    def test_raw_numeric_and_prototype_parameters_are_found(self):
        for name in ("Plate of __1__", "Cell of __ITEM__ske_plutonium_238__"):
            with self.subTest(name=name):
                result = self.check(
                    [{"kind": "item", "type": "item", "name": "plate"}],
                    {"en": {"item": {"plate": name}}, "ru": {"item": {"plate": name}}},
                    dump={"recipe": {}},
                )
                self.assertEqual(result.returncode, 1)
                self.assertEqual(result.stdout.count(": raw-parameter:"), 2)

    def test_hidden_parameter_and_factoriopedia_prototypes_are_not_checked(self):
        result = self.check([
            {"kind": "item", "type": "item", "name": "hidden", "hidden": True},
            {"kind": "item", "type": "item", "name": "parameter", "parameter": True},
            {"kind": "technology", "type": "technology", "name": "internal",
             "hidden_in_factoriopedia": True},
        ], {
            "en": {"item": {"hidden": "Unknown key:", "parameter": "Unknown key:"},
                   "technology": {"internal": "Unknown key:"}},
            "ru": {"item": {"hidden": "Unknown key:", "parameter": "Unknown key:"},
                   "technology": {"internal": "Unknown key:"}},
        }, dump={"recipe": {}})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("locale: 0 findings, 0 accepted", result.stdout)

    def test_world_object_and_barrel_names_are_checked_but_default_visibility_is_unchanged(self):
        tree = {"kind": "entity", "type": "tree", "name": "tree"}
        barrel = {"kind": "item", "type": "item", "name": "barrel", "subgroup": "barrel"}
        sys.dont_write_bytecode = True
        names_spec = importlib.util.spec_from_file_location("load_names", NAMES_SCRIPT)
        names_module = importlib.util.module_from_spec(names_spec)
        names_spec.loader.exec_module(names_module)
        self.assertFalse(names_module.visible(tree))
        self.assertFalse(names_module.visible(barrel))

        result = self.check(
            [tree, barrel],
            {"en": {"entity": {"tree": "Unknown key:"}, "item": {"barrel": "Unknown key:"}},
             "ru": {"entity": {"tree": "Unknown key:"}, "item": {"barrel": "Unknown key:"}}},
            dump={"recipe": {}},
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("locale: 4 findings, 0 accepted", result.stdout)

    def test_repeated_words_are_found_in_english_and_russian(self):
        result = self.check(
            [{"kind": "item", "type": "item", "name": "iron-plate"}],
            {"en": {"item": {"iron-plate": "Iron iron plate"}},
             "ru": {"item": {"iron-plate": "Железная железная пластина"}}},
            dump={"recipe": {}},
        )
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stdout.count(": repeated-word:"), 2)

    def test_short_intervening_words_do_not_count_as_adjacent_repeats(self):
        result = self.check(
            [
                {"kind": "recipe", "type": "recipe", "name": "smasher"},
                {"kind": "recipe", "type": "recipe", "name": "one-to-one"},
                {"kind": "recipe", "type": "recipe", "name": "matter"},
            ],
            {
                "en": {"recipe": {
                    "smasher": "Smasher ex Smasher",
                    "one-to-one": "One-to-one",
                    "matter": "Matter from matter",
                }},
                "ru": {"recipe": {
                    "smasher": "Smasher ex Smasher",
                    "one-to-one": "One-to-one",
                    "matter": "Получить Куб материи из материи",
                }},
            },
            dump={"recipe": {}},
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("locale: 0 findings, 0 accepted", result.stdout)

    def test_not_selectable_entities_do_not_get_unknown_key_findings(self):
        result = self.check(
            [
                {"kind": "entity", "type": "container", "name": "dummy"},
                {"kind": "entity", "type": "container", "name": "selectable"},
            ],
            {
                "en": {"entity": {"dummy": "Unknown key:", "selectable": "Unknown key:"}},
                "ru": {"entity": {"dummy": "Unknown key:", "selectable": "Unknown key:"}},
            },
            dump={"container": {"dummy": {"flags": ["not-selectable-in-game"]}, "selectable": {}}},
        )
        self.assertEqual(result.returncode, 1)
        self.assertNotIn("entity/dummy: unknown-key:", result.stdout)
        self.assertEqual(result.stdout.count("entity/selectable: unknown-key:"), 2)

    def test_selectable_in_game_controls_unknown_key_findings(self):
        result = self.check(
            [
                {"kind": "entity", "type": "container", "name": "unselectable"},
                {"kind": "entity", "type": "container", "name": "selectable"},
                {"kind": "entity", "type": "container", "name": "default"},
            ],
            {
                "en": {"entity": {
                    "unselectable": "Unknown key:",
                    "selectable": "Unknown key:",
                    "default": "Unknown key:",
                }},
                "ru": {"entity": {
                    "unselectable": "Unknown key:",
                    "selectable": "Unknown key:",
                    "default": "Unknown key:",
                }},
            },
            dump={"container": {
                "unselectable": {"selectable_in_game": False},
                "selectable": {"selectable_in_game": True},
                "default": {},
            }},
        )
        self.assertEqual(result.returncode, 1)
        self.assertNotIn("entity/unselectable: unknown-key:", result.stdout)
        self.assertEqual(result.stdout.count("entity/selectable: unknown-key:"), 2)
        self.assertEqual(result.stdout.count("entity/default: unknown-key:"), 2)

    def test_short_repeated_words_are_ignored_and_rich_text_tags_are_removed(self):
        result = self.check(
            [{"kind": "item", "type": "item", "name": "mk-two"}],
            {"en": {"item": {"mk-two": "Mk II II [color=red]plate[/color]"}},
             "ru": {"item": {"mk-two": "Mk II II [color=red]plate[/color]"}}},
            dump={"recipe": {}},
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("locale: 0 findings, 0 accepted", result.stdout)

    def test_allowed_finding_is_accepted_and_allow_line_requires_a_reason(self):
        result = self.check(
            [{"kind": "item", "type": "item", "name": "plate"}],
            {"en": {"item": {"plate": "Iron iron plate"}},
             "ru": {"item": {"plate": "Железная пластина"}}},
            dump={"recipe": {}},
            allow="en item/plate repeated-word # legacy name retained for compatibility\n",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("locale: 1 findings, 1 accepted", result.stdout)

        result = self.check(
            [{"kind": "item", "type": "item", "name": "plate"}],
            {"en": {"item": {"plate": "Iron iron plate"}},
             "ru": {"item": {"plate": "Iron iron plate"}}},
            dump={"recipe": {}},
            allow="* item/plate repeated-word # retained in both locales\n",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("locale: 2 findings, 2 accepted", result.stdout)

        result = self.check([], allow="en item/plate repeated-word\n")
        self.assertEqual(result.returncode, 2)
        self.assertIn("reason", result.stderr.lower())

    def test_unused_allow_line_is_a_note_not_an_error(self):
        result = self.check(
            [{"kind": "item", "type": "item", "name": "plate"}],
            {"en": {"item": {"plate": "Iron plate"}}, "ru": {"item": {"plate": "Железная пластина"}}},
            dump={"recipe": {}},
            allow="* item/plate repeated-word # accepted while translation is being corrected\n",
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("note: unused", result.stdout)

    def test_allow_entry_requires_matching_language_and_rule(self):
        result = self.check(
            [{"kind": "item", "type": "item", "name": "plate"}],
            {"en": {"item": {"plate": "Iron iron plate"}},
             "ru": {"item": {"plate": "Железная железная пластина"}}},
            dump={"recipe": {}},
            allow="en item/plate unknown-key # a different language finding rule is not accepted\n",
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("locale: 2 findings, 0 accepted", result.stdout)

    def test_prototypes_missing_from_names_json_are_not_checked(self):
        result = self.check(
            [],
            {"en": {"item": {"unlisted": "Unknown key:"}}, "ru": {"item": {"unlisted": "Unknown key:"}}},
            dump={"recipe": {}},
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("locale: 0 findings, 0 accepted", result.stdout)

    def test_empty_run_script_arrays_use_safe_expansion(self):
        source = (HERE / "run.sh").read_text(encoding="utf-8")
        declared = set(re.findall(r"(?:local\s+-a\s+)?([A-Za-z_]\w*)=\(\)", source))
        safe_expansion = re.compile(r'\$\{([A-Za-z_]\w*)\[@\]\+"\$\{\1\[@\]}"\}')
        checked = safe_expansion.sub("", source)
        unguarded = {
            name for name in declared
            if re.search(r"\$\{" + re.escape(name) + r"\[@\]\}", checked)
        }
        self.assertNotIn("dump_args", unguarded)
        self.assertEqual(unguarded, {"files_args", "icons_args"})


if __name__ == "__main__":
    main()
