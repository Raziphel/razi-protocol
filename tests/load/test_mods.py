"""Offline tests for the load mod resolver."""
import contextlib
import hashlib
import importlib.util
import io
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import struct
import tempfile
from types import SimpleNamespace
from unittest import TestCase, main
from unittest.mock import patch
import urllib.parse
import zipfile


MODS_PATH = Path(__file__).with_name("mods.py")
SPEC = importlib.util.spec_from_file_location("load_mods", MODS_PATH)
mods = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(mods)
CI_PATH = Path(__file__).with_name("ci.py")
FIRST_ERROR_PATH = Path(__file__).with_name("first_error.py")
RECIPE_WARNING_PATH = Path(__file__).with_name("recipe_warning.py")


def load_helper(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


LUA_TOKEN = re.compile(
    r"--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]|"
    r'"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|'
    r"[A-Za-z_][A-Za-z0-9_]*|\n|.", re.S
)
LUA_BLOCK_OPEN = {"function", "if", "do", "repeat"}
# These helpers are called only in prototype stages despite being reachable through shared literal requires.
ALLOWED_DATA_STAGE_REQUIRE_FUNCTIONS = set()


def scan_lua_requires(source):
    tokens = [match.group(0) for match in LUA_TOKEN.finditer(source)]
    stack, required = [], []
    line = 1
    for index, token in enumerate(tokens):
        if token in LUA_BLOCK_OPEN:
            stack.append(token)
        elif token in ("end", "until") and stack:
            stack.pop()
        elif token == "require":
            cursor = index + 1
            while cursor < len(tokens) and tokens[cursor] in (" ", "\t", "\n", "("):
                cursor += 1
            name = tokens[cursor][1:-1] if cursor < len(tokens) and tokens[cursor][:1] in ("'", '"') else None
            required.append((line, name, "function" in stack))
        line += token.count("\n")
    return required


def runtime_require_function_hits(root):
    seen, pending, hits = set(), ["control.lua"], []
    while pending:
        relative = pending.pop()
        if relative in seen:
            continue
        seen.add(relative)
        with open(os.path.join(root, relative), encoding="utf-8", errors="replace") as source_file:
            source = source_file.read()
        required = scan_lua_requires(source)
        for line, name, nested in required:
            if nested:
                hits.append((relative, name))
            if not name or name.startswith("__"):
                continue
            stem = name.replace(".", "/")
            for candidate in (stem + ".lua", stem + "/init.lua"):
                if os.path.isfile(os.path.join(root, candidate)):
                    pending.append(candidate)
                    break
    return seen, set(hits)


class ResolveTests(TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.info = self.root / "info.json"
        self.lock = self.root / "mods.lock"
        self.info.write_text(json.dumps({
            "name": "razi-protocol",
            "dependencies": [
                "required-root >= 1.0.0",
                "+ recommended-root >= 1.0.0",
            ],
        }))
        self.releases = {
            "required-root": ["required-child >= 1.0.0", "+ nested-recommended >= 1.0.0"],
            "required-child": [],
            "nested-recommended": [],
            "recommended-root": ["recommended-child >= 1.0.0"],
            "recommended-child": [],
        }

    def tearDown(self):
        self.temp.cleanup()

    def resolve(self, required_only, optional_mod=None, optional_mods=None):
        def portal_response(url):
            parts = urllib.parse.urlparse(url).path.rstrip("/").split("/")
            name = urllib.parse.unquote(parts[-2])
            dependencies = self.releases.get(name)
            if dependencies is None:
                return {"releases": []}
            return {"releases": [{
                "version": "1.0.0",
                "file_name": name + "_1.0.0.zip",
                "sha1": "0" * 40,
                "download_url": "https://example.invalid/" + name,
                "info_json": {
                    "factorio_version": "2.1",
                    "dependencies": dependencies,
                },
            }]}

        args = SimpleNamespace(
            info=str(self.info),
            game="2.1.24",
            out=str(self.lock),
            pool=None,
            extra_mod=None,
            optional_mod=optional_mod,
            optional_mods=optional_mods,
            leave_out=None,
            released_before=None,
            required_only=required_only,
        )
        with patch.object(mods, "get_json", side_effect=portal_response):
            with contextlib.redirect_stdout(io.StringIO()):
                mods.cmd_resolve(args)
        with self.lock.open() as file:
            return {mod["name"] for mod in json.load(file)["mods"]}

    def test_required_only_skips_plus_at_root_and_recursively(self):
        self.assertEqual(
            self.resolve(required_only=True),
            {"required-root", "required-child"},
        )

    def test_default_resolve_keeps_plus_at_root_and_recursively(self):
        self.assertEqual(
            self.resolve(required_only=False),
            {
                "required-root",
                "required-child",
                "nested-recommended",
                "recommended-root",
                "recommended-child",
            },
        )

    def test_a_nested_recommended_mod_conflicting_with_a_root_recommendation_is_an_error(self):
        self.releases["nested-recommended"] = ["! recommended-root", "nested-child"]
        self.releases["nested-child"] = []
        with self.assertRaises(SystemExit):
            self.resolve(required_only=False)

    def test_a_conflict_declared_by_the_other_mod_is_seen_too(self):
        self.releases["recommended-root"] = ["recommended-child >= 1.0.0", "! nested-recommended"]
        with self.assertRaises(SystemExit):
            self.resolve(required_only=False)

    def test_a_nested_recommended_mod_conflicting_with_a_required_mod_is_an_error(self):
        self.releases["required-root"] = ["required-child >= 1.0.0", "nested-recommended"]
        self.releases["nested-recommended"] = ["! recommended-root"]
        with self.assertRaises(SystemExit):
            self.resolve(required_only=False)

    def test_two_nested_recommendations_conflicting_with_each_other_warn_and_exclude_one(self):
        self.releases["required-root"] = ["required-child >= 1.0.0", "+ nested-recommended", "+ conflicting-recommended"]
        self.releases["nested-recommended"] = ["! conflicting-recommended"]
        self.releases["conflicting-recommended"] = []
        with contextlib.redirect_stderr(io.StringIO()) as stderr:
            names = self.resolve(required_only=False)
        self.assertNotEqual({"nested-recommended", "conflicting-recommended"} & names,
                            {"nested-recommended", "conflicting-recommended"})
        self.assertIn("is incompatible with", stderr.getvalue())

    def test_a_recommendation_the_root_declares_incompatible_is_left_out(self):
        self.info.write_text(json.dumps({"name": "razi-protocol", "dependencies": [
            "+ recommended-root", "? requested-root", "! forbidden-recommended"]}))
        self.releases["requested-root"] = ["+ forbidden-recommended"]
        self.releases["forbidden-recommended"] = ["! recommended-root"]
        optional_file = self.root / "optional-mods.txt"
        optional_file.write_text("requested-root\n")
        with contextlib.redirect_stderr(io.StringIO()) as stderr:
            names = self.resolve(required_only=False, optional_mods=str(optional_file))
        self.assertEqual(names, {"recommended-root", "recommended-child", "requested-root"})
        self.assertIn("the recommended forbidden-recommended is incompatible with razi-protocol", stderr.getvalue())

    def test_a_required_mod_the_root_declares_incompatible_is_still_an_error(self):
        self.info.write_text(json.dumps({"name": "razi-protocol", "dependencies": [
            "+ recommended-root", "? requested-root", "! forbidden-recommended"]}))
        self.releases["requested-root"] = ["forbidden-recommended"]
        self.releases["forbidden-recommended"] = []
        optional_file = self.root / "optional-mods.txt"
        optional_file.write_text("requested-root\n")
        with contextlib.redirect_stderr(io.StringIO()):
            with self.assertRaises(SystemExit):
                self.resolve(required_only=False, optional_mods=str(optional_file))

    def test_requested_optional_root_keeps_its_conflicting_nested_recommendation_fail_soft(self):
        self.info.write_text(json.dumps({"dependencies": ["? requested-root"]}))
        self.releases["requested-root"] = ["+ nested-recommended"]
        self.releases["nested-recommended"] = ["! requested-root"]
        optional_file = self.root / "optional-mods.txt"
        optional_file.write_text("requested-root\n")
        with contextlib.redirect_stderr(io.StringIO()) as stderr:
            names = self.resolve(required_only=False, optional_mods=str(optional_file))
        self.assertIn("requested-root", names)
        self.assertNotIn("nested-recommended", names)
        self.assertIn("the recommended nested-recommended is incompatible with requested-root", stderr.getvalue())

    def test_razi_incompatibility_with_a_nested_recommendation_warns_and_excludes_it(self):
        self.info.write_text(json.dumps({
            "name": "razi-protocol",
            "dependencies": ["required-root >= 1.0.0", "! nested-recommended"],
        }))
        self.releases["required-root"] = ["required-child >= 1.0.0", "+ nested-recommended"]
        with contextlib.redirect_stderr(io.StringIO()) as stderr:
            names = self.resolve(required_only=False)
        self.assertNotIn("nested-recommended", names)
        self.assertIn("the recommended nested-recommended is incompatible with razi-protocol", stderr.getvalue())

    def test_requested_optional_root_without_a_release_is_an_error(self):
        with contextlib.redirect_stderr(io.StringIO()) as stderr:
            with self.assertRaises(SystemExit):
                self.resolve(required_only=False, optional_mod=["unreleased-request"])
        self.assertIn("no release for game 2.1.24 of: unreleased-request", stderr.getvalue())

    def test_requested_optional_file_entry_without_a_release_is_an_error(self):
        optional_file = self.root / "optional-mods.txt"
        optional_file.write_text("unreleased-request\n")
        with contextlib.redirect_stderr(io.StringIO()) as stderr:
            with self.assertRaises(SystemExit):
                self.resolve(required_only=False, optional_mods=str(optional_file))
        self.assertIn("no release for game 2.1.24 of: unreleased-request", stderr.getvalue())


class RequestedConflictTests(TestCase):
    def test_two_requested_conflicting_roots_finish_and_are_left_for_the_game(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            info = root / "info.json"
            pool = root / "pool"
            pool.mkdir()
            lock = root / "mods.lock"
            info.write_text(json.dumps({"name": "razi-protocol", "dependencies": []}))
            for name, conflict in (("requested-alpha", "requested-beta"),
                                   ("requested-beta", "requested-alpha")):
                with zipfile.ZipFile(pool / (name + "_1.0.0.zip"), "w") as archive:
                    archive.writestr(name + "_1.0.0/info.json", json.dumps({
                        "name": name,
                        "version": "1.0.0",
                        "dependencies": ["! " + conflict],
                    }))

            result = subprocess.run(
                [sys.executable, "-I", str(MODS_PATH), "resolve", "--info", str(info),
                 "--game", "2.1.24", "--out", str(lock), "--pool", str(pool),
                 "--optional-mod", "requested-alpha", "--optional-mod", "requested-beta"],
                text=True, capture_output=True, timeout=5,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            with lock.open() as file:
                names = {entry["name"] for entry in json.load(file)["mods"]}
            self.assertEqual(names, {"requested-alpha", "requested-beta"})


class RuntimeRequireGuardTests(TestCase):
    def test_scanner_finds_a_nested_require_in_an_artificial_reachable_module(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "control.lua").write_text('require("scripts.entry")\n')
            (root / "scripts").mkdir()
            (root / "scripts/entry.lua").write_text(
                'require("scripts.top_level")\n'
                'local function callback() require("scripts.nested") end\n'
            )
            (root / "scripts/top_level.lua").write_text("return {}\n")
            (root / "scripts/nested.lua").write_text("return {}\n")
            seen, hits = runtime_require_function_hits(root)
        self.assertEqual(seen, {"control.lua", "scripts/entry.lua", "scripts/top_level.lua", "scripts/nested.lua"})
        self.assertEqual(hits, {("scripts/entry.lua", "scripts.nested")})

    def test_runtime_reachable_require_calls_are_top_level_or_explicit_data_stage_exceptions(self):
        root = Path(__file__).resolve().parents[2]
        seen, hits = runtime_require_function_hits(root)
        self.assertSetEqual(hits, ALLOWED_DATA_STAGE_REQUIRE_FUNCTIONS)


class UpgradeTagTests(TestCase):
    TAGS = ["v3.6.1", "v3.6.0", "v3.5.0", "v3.4.1", "v3.4.0", "v3.3.2", "v3.3.0"]

    def test_selects_latest_patch_from_each_of_the_three_latest_minors(self):
        self.assertEqual(mods.latest_minor_tags(self.TAGS), ["v3.6.1", "v3.5.0", "v3.4.1"])
        self.assertEqual(mods.latest_minor_tags(list(reversed(self.TAGS))), ["v3.6.1", "v3.5.0", "v3.4.1"])

    def test_upgrade_tags_command_adds_both_former_mod_scenarios(self):
        result = subprocess.run(
            [sys.executable, "-I", str(MODS_PATH), "upgrade-tags"],
            input="\n".join(self.TAGS), text=True, capture_output=True, check=True,
        )
        self.assertEqual(
            result.stdout.strip(),
            'matrix={"from":["v3.6.1","v3.5.0","v3.4.1","former","former-kept"]}',
        )

    def test_keep_former_and_remove_former_modes_are_mutually_exclusive(self):
        script = Path(__file__).with_name("upgrade.sh")
        environment = os.environ.copy()
        environment["SANDBOX_HEAVY"] = "off"
        result = subprocess.run(
            ["bash", str(script), "--keep-former", "--without-former"],
            env=environment, text=True, capture_output=True,
        )
        self.assertEqual(result.returncode, 2)
        self.assertIn("choose either", result.stderr)


class StripMediaTests(TestCase):
    def test_images_and_sounds_are_emptied_and_everything_else_is_kept(self):
        with tempfile.TemporaryDirectory() as temp:
            path = str(Path(temp) / "some-mod_1.0.0.zip")
            files = {
                "some-mod_1.0.0/": b"",
                "some-mod_1.0.0/info.json": b'{"name": "some-mod"}',
                "some-mod_1.0.0/data.lua": b"require('prototypes.item')",
                "some-mod_1.0.0/locale/en/some-mod.cfg": b"[item-name]\nthing=Thing",
                "some-mod_1.0.0/graphics/icon.PNG": b"\x89PNG" + bytes(4096),
                "some-mod_1.0.0/sounds/hum.ogg": b"OggS" + bytes(4096),
            }
            with zipfile.ZipFile(path, "w") as archive:
                for name, data in files.items():
                    archive.writestr(name, data)
            mods.strip_media(path)
            with zipfile.ZipFile(path) as archive:
                self.assertEqual(archive.namelist(), list(files))
                for name, data in files.items():
                    expected = b"" if name.endswith((".PNG", ".ogg")) else data
                    self.assertEqual(archive.read(name), expected, name)
            self.assertFalse(Path(path + ".slim").exists())

    def test_a_file_that_is_not_a_zip_is_left_as_it_is(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "broken_1.0.0.zip"
            path.write_bytes(b"not a zip")
            with self.assertRaises(zipfile.BadZipFile):
                mods.strip_media(str(path))
            self.assertEqual(path.read_bytes(), b"not a zip")
            self.assertFalse(Path(str(path) + ".slim").exists())


class ReleasedBeforeTests(TestCase):
    @staticmethod
    def release(version, released_at=None):
        release = {
            "version": version,
            "file_name": "sample_" + version + ".zip",
            "sha1": "0" * 40,
            "download_url": "/download/sample",
            "info_json": {"factorio_version": "2.1", "dependencies": []},
        }
        if released_at is not None:
            release["released_at"] = released_at
        return release

    def newest(self, releases, released_before=None, allow_later=False):
        with patch.object(mods, "get_json", return_value={"releases": releases}), \
                contextlib.redirect_stderr(io.StringIO()) as stderr:
            portal = mods.Portal("2.1.24", released_before)
            if allow_later:
                portal.allow_later("sample")
            result = portal.newest("sample")
        return result, stderr.getvalue()

    def test_default_uses_the_newest_release_without_a_date_filter(self):
        result, _ = self.newest([
            self.release("1.0.0", "2025-01-01T00:00:00Z"),
            self.release("2.0.0", "2026-01-01T00:00:00Z"),
        ])
        self.assertEqual(result["version"], "2.0.0")

    def test_release_after_cutoff_is_skipped(self):
        result, _ = self.newest([
            self.release("1.0.0", "2025-01-01T00:00:00Z"),
            self.release("2.0.0", "2026-01-02T00:00:00Z"),
        ], "2026-01-01T00:00:00Z")
        self.assertEqual(result["version"], "1.0.0")

    def test_release_on_cutoff_is_included(self):
        result, _ = self.newest([
            self.release("1.0.0", "2026-01-01T00:00:00Z"),
            self.release("2.0.0", "2026-01-01T00:00:01Z"),
        ], "2026-01-01T00:00:00Z")
        self.assertEqual(result["version"], "1.0.0")

    def test_release_and_cutoff_with_different_offsets_compare_as_the_same_utc_time(self):
        result, _ = self.newest([
            self.release("1.0.0", "2026-01-02T00:00:00Z"),
            self.release("2.0.0", "2026-01-02T00:00:01Z"),
        ], "2026-01-02T03:00:00+03:00")
        self.assertEqual(result["version"], "1.0.0")

    def test_release_without_released_at_is_skipped_with_a_warning(self):
        result, warning = self.newest([
            self.release("1.0.0", "2025-01-01T00:00:00Z"),
            self.release("2.0.0"),
        ], "2026-01-01T00:00:00Z")
        self.assertEqual(result["version"], "1.0.0")
        self.assertIn("sample 2.0.0 has no released_at, left out", warning)

    def test_earliest_later_release_is_taken_when_allowed_and_the_earlier_ones_were_deleted(self):
        result, warning = self.newest([
            self.release("3.0.15", "2026-01-08T00:00:00Z"),
            self.release("3.0.14", "2026-01-04T00:00:00Z"),
            self.release("3.0.16", "2026-01-10T00:00:00Z"),
        ], "2026-01-01T00:00:00Z", allow_later=True)
        self.assertEqual(result["version"], "3.0.14")
        self.assertEqual(warning, "")

    def test_the_earliest_later_release_is_chosen_by_date_not_by_version(self):
        result, _ = self.newest([
            self.release("2.9.9", "2026-01-10T00:00:00Z"),
            self.release("3.0.14", "2026-01-04T00:00:00Z"),
        ], "2026-01-01T00:00:00Z", allow_later=True)
        self.assertEqual(result["version"], "3.0.14")

    def test_later_release_is_not_taken_unless_allowed(self):
        result, warning = self.newest([self.release("3.0.14", "2026-01-04T00:00:00Z")], "2026-01-01T00:00:00Z")
        self.assertIsNone(result)
        self.assertEqual(warning, "")

    def test_later_release_is_not_taken_while_an_earlier_one_exists(self):
        result, warning = self.newest([
            self.release("1.0.0", "2025-01-01T00:00:00Z"),
            self.release("2.0.0", "2026-01-02T00:00:00Z"),
        ], "2026-01-01T00:00:00Z", allow_later=True)
        self.assertEqual(result["version"], "1.0.0")
        self.assertEqual(warning, "")

    def test_later_release_for_another_game_is_not_taken(self):
        other = self.release("3.0.0", "2026-01-02T00:00:00Z")
        other["info_json"] = {"factorio_version": "2.0", "dependencies": []}
        result, _ = self.newest([other], "2026-01-01T00:00:00Z", allow_later=True)
        self.assertIsNone(result)

    def test_later_release_needing_a_newer_game_is_not_taken(self):
        newer = self.release("3.0.0", "2026-01-02T00:00:00Z")
        newer["info_json"] = {"factorio_version": "2.1", "dependencies": ["base >= 2.1.30"]}
        result, _ = self.newest([newer], "2026-01-01T00:00:00Z", allow_later=True)
        self.assertIsNone(result)

    def test_later_release_without_released_at_is_not_taken(self):
        result, _ = self.newest([self.release("3.0.0")], "2026-01-01T00:00:00Z", allow_later=True)
        self.assertIsNone(result)


class ResolveReleasedBeforeTests(TestCase):
    """A required mod whose releases of the tag's day were deleted falls back; a "+" mod is left out as before."""

    def resolve(self, dependencies, releases, requires=None, asked=None):
        requires = requires or {}

        def portal_response(url):
            name = urllib.parse.unquote(urllib.parse.urlparse(url).path.rstrip("/").split("/")[-2])
            return {"releases": [{
                "version": version, "released_at": released_at, "file_name": "%s_%s.zip" % (name, version),
                "sha1": "0" * 40, "download_url": "https://example.invalid/" + name,
                "info_json": {"factorio_version": "2.1", "dependencies": requires.get(name, [])},
            } for version, released_at in releases.get(name, [])]}

        with tempfile.TemporaryDirectory() as temp:
            info, lock = Path(temp) / "info.json", Path(temp) / "mods.lock"
            info.write_text(json.dumps({"dependencies": dependencies}))
            args = SimpleNamespace(info=str(info), game="2.1.24", out=str(lock), pool=None, extra_mod=None,
                                   optional_mod=asked, optional_mods=None, leave_out=None,
                                   released_before="2026-01-01T00:00:00Z",
                                   required_only=False)
            with patch.object(mods, "get_json", side_effect=portal_response), \
                    contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()) as stderr:
                mods.cmd_resolve(args)
            self.stderr = stderr.getvalue()
            return {mod["name"]: mod["version"] for mod in json.loads(lock.read_text())["mods"]}

    def test_a_required_mod_takes_its_earliest_later_release(self):
        self.assertEqual(self.resolve(["deleted"], {"deleted": [("3.0.14", "2026-01-04T00:00:00Z")]}),
                         {"deleted": "3.0.14"})
        self.assertIn("deleted has no release up to 2026-01-01T00:00:00+00:00 on the portal any more, took the oldest "
                      "later one, 3.0.14", self.stderr)

    def test_a_recommended_mod_without_a_release_of_that_day_is_left_out(self):
        self.assertEqual(self.resolve(["+ later"], {"later": [("1.0.0", "2026-01-04T00:00:00Z")]}), {})

    def test_a_recommended_mod_that_another_mod_requires_falls_back(self):
        releases = {"later": [("1.0.0", "2026-01-04T00:00:00Z")], "needs-later": [("1.0.0", "2025-01-01T00:00:00Z")]}
        self.assertEqual(self.resolve(["+ later", "needs-later"], releases, {"needs-later": ["later"]}),
                         {"later": "1.0.0", "needs-later": "1.0.0"})

    def test_a_mod_first_required_by_a_fallen_back_mod_falls_back_too(self):
        releases = {"deleted": [("3.0.14", "2026-01-04T00:00:00Z")], "its-lib": [("1.0.0", "2026-01-05T00:00:00Z")]}
        self.assertEqual(self.resolve(["deleted"], releases, {"deleted": ["its-lib"]}),
                         {"deleted": "3.0.14", "its-lib": "1.0.0"})

    def test_a_fallback_is_dropped_with_the_excluded_mod_that_required_it(self):
        # middle recommends add-on, add-on requires lib (no release of that day) and is incompatible with the asked
        # rival: once add-on is left out, nothing requires lib any more, and the root only recommends it
        releases = {name: [("1.0.0", "2025-01-01T00:00:00Z")] for name in ("middle", "add-on", "rival")}
        releases["lib"] = [("1.0.0", "2026-01-04T00:00:00Z")]
        requires = {"middle": ["+ add-on"], "add-on": ["lib", "! rival"]}
        self.assertEqual(self.resolve(["middle", "+ lib"], releases, requires, asked=["rival"]),
                         {"middle": "1.0.0", "rival": "1.0.0"})
        self.assertNotIn("took the oldest later one", self.stderr)


class FetchTests(TestCase):
    def fetch_stale_file(self, keep_unused):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            lock = root / "mods.lock"
            cache = root / "cache"
            cache.mkdir()
            stale = cache / "unused_1.0.0.zip"
            stale.write_text("cached")
            lock.write_text(json.dumps({"mods": []}))
            args = SimpleNamespace(lock=str(lock), dir=str(cache), keep_unused=keep_unused)
            with contextlib.redirect_stdout(io.StringIO()):
                mods.cmd_fetch(args)
            return stale.exists()

    def test_keep_unused_preserves_files_missing_from_the_lock(self):
        self.assertTrue(self.fetch_stale_file(keep_unused=True))

    def test_default_fetch_removes_files_missing_from_the_lock(self):
        self.assertFalse(self.fetch_stale_file(keep_unused=False))


PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"


def make_icon_mod_zip(name="fixture", width=64, height=64):
    content = io.BytesIO()
    png = PNG_SIGNATURE + b"\x00\x00\x00\rIHDR" + struct.pack(">II", width, height)
    with zipfile.ZipFile(content, "w", zipfile.ZIP_DEFLATED) as archive:
        archive.writestr("%s_1.0.0/info.json" % name,
                         json.dumps({"name": name, "version": "1.0.0"}))
        archive.writestr("%s_1.0.0/graphics/icon.png" % name, png)
    return content.getvalue()


def make_png_sizes_tool(directory):
    directory.mkdir(parents=True, exist_ok=True)
    path = directory / "png_sizes.py"
    path.write_text(
        "import json, struct, zipfile\n"
        "def index_zip(path):\n"
        "    with zipfile.ZipFile(path) as archive:\n"
        "        info_name = next(name for name in archive.namelist() if name.endswith('/info.json'))\n"
        "        mod = json.loads(archive.read(info_name))['name']\n"
        "        prefix = info_name.rsplit('/', 1)[0] + '/'\n"
        "        result = {}\n"
        "        for name in archive.namelist():\n"
        "            if not name.startswith(prefix) or not name.lower().endswith('.png'):\n"
        "                continue\n"
        "            image = archive.read(name)\n"
        "            if len(image) >= 24 and image[:8] == b'\\x89PNG\\r\\n\\x1a\\n' and image[12:16] == b'IHDR':\n"
        "                result['__%s__/%s' % (mod, name[len(prefix):])] = struct.unpack('>II', image[16:24])\n"
        "        return result\n",
        encoding="utf-8",
    )
    return directory


def factorio_mod_tools_dir():
    configured = os.environ.get("FACTORIO_MOD_TOOLS")
    candidates = [Path(configured)] if configured else []
    candidates.append(Path(__file__).resolve().parents[3] / "factorio-mod-tools")
    for candidate in candidates:
        if (candidate / "load/png_sizes.py").is_file() and (candidate / "load/icons_check.py").is_file():
            return candidate
    return None


class PngSizeFetchTests(TestCase):
    def write_lock(self, path, entries):
        path.write_text(json.dumps({"mods": entries}), encoding="utf-8")

    def fake_portal(self, zip_bytes):
        class Response:
            def __init__(self, data):
                self.stream = io.BytesIO(data)

            def read(self, size=-1):
                return self.stream.read(size)

            def close(self):
                self.stream.close()

            def __enter__(self):
                return self

            def __exit__(self, *_):
                self.close()

        def urlopen(request, *args, **kwargs):
            url = request.full_url
            if "/api/bookmarks?" in url:
                return Response(b"[]")
            return Response(zip_bytes)

        return urlopen

    def entry(self, name, sha1):
        return {
            "name": name,
            "version": "1.0.0",
            "file_name": "%s_1.0.0.zip" % name,
            "sha1": sha1,
            "download_url": "/download/%s" % name,
        }

    def test_download_rejects_a_valid_archive_with_a_mismatched_sha1(self):
        zip_bytes = make_icon_mod_zip()
        entry = self.entry("fixture", "0" * 40)
        with tempfile.TemporaryDirectory() as temp:
            target = str(Path(temp) / entry["file_name"])
            with patch.object(mods.urllib.request, "urlopen", side_effect=self.fake_portal(zip_bytes)):
                result = mods.download(entry, target, "test-account", "test-token")
            self.assertEqual(result, "sha1 does not match")
            self.assertFalse(Path(target).exists())

    def fetch_args(self, root, lock, cache, sizes, tools):
        return SimpleNamespace(
            lock=str(lock), dir=str(cache), keep_unused=False,
            png_sizes=str(sizes), png_sizes_tools=str(tools),
        )

    def test_fetch_indexes_before_stripping_and_leaves_valid_cache_entries_untouched(self):
        zip_bytes = make_icon_mod_zip()
        sha1 = hashlib.sha1(zip_bytes).hexdigest()
        cached_sha1 = "a" * 40
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            lock, cache, sizes = root / "mods.lock", root / "cache", root / "png-sizes"
            cache.mkdir()
            tools = make_png_sizes_tool(root / "tools")
            cached_entry = self.entry("cached", cached_sha1)
            new_entry = self.entry("fixture", sha1)
            cached_archive = cache / cached_entry["file_name"]
            cached_archive.write_bytes(b"already cached")
            cached_index = sizes / (cached_sha1 + ".tsv")
            sizes.mkdir()
            cached_index_bytes = ("# png-sizes v1 sha1=%s\n__cached__/icon.png\t32\t32\n" % cached_sha1).encode()
            cached_index.write_bytes(cached_index_bytes)
            (sizes / (cached_sha1 + ".tsv.sha256")).write_text(
                hashlib.sha256(cached_index_bytes).hexdigest() + "\n", encoding="ascii")
            old_archive_time = cached_archive.stat().st_mtime_ns
            old_index_time = cached_index.stat().st_mtime_ns
            self.write_lock(lock, [cached_entry, new_entry])

            output = io.StringIO()
            with patch.dict(os.environ, {"FACTORIO_USERNAME": "test-account", "FACTORIO_TOKEN": "test-token"}):
                with patch.object(mods.urllib.request, "urlopen", side_effect=self.fake_portal(zip_bytes)):
                    with contextlib.redirect_stdout(output):
                        result = mods.cmd_fetch(self.fetch_args(root, lock, cache, sizes, tools))

            self.assertEqual(result, 0)
            self.assertEqual(cached_archive.read_bytes(), b"already cached")
            self.assertEqual(cached_archive.stat().st_mtime_ns, old_archive_time)
            self.assertEqual(cached_index.stat().st_mtime_ns, old_index_time)
            with zipfile.ZipFile(cache / new_entry["file_name"]) as archive:
                self.assertEqual(archive.read("fixture_1.0.0/graphics/icon.png"), b"")
            index = (sizes / (sha1 + ".tsv")).read_text(encoding="utf-8")
            self.assertTrue(index.startswith("# png-sizes v1 sha1=%s\n" % sha1))
            self.assertIn("__fixture__/graphics/icon.png\t64\t64", index)
            self.assertEqual((sizes / (sha1 + ".tsv.sha256")).read_text(encoding="ascii"),
                             hashlib.sha256(index.encode()).hexdigest() + "\n")
            self.assertIn("png sizes: 1 indexed, 1 from cache", output.getvalue())

    def test_fetch_rebuilds_an_index_without_a_checksum_without_replacing_cached_zip(self):
        zip_bytes = make_icon_mod_zip()
        sha1 = hashlib.sha1(zip_bytes).hexdigest()
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            lock, cache, sizes = root / "mods.lock", root / "cache", root / "png-sizes"
            cache.mkdir()
            sizes.mkdir()
            tools = make_png_sizes_tool(root / "tools")
            entry = self.entry("fixture", sha1)
            cached_archive = cache / entry["file_name"]
            cached_archive.write_bytes(b"the slim cache zip must stay untouched")
            (sizes / (sha1 + ".tsv")).write_text("# png-sizes v1 sha1=%s\n" % sha1)
            self.write_lock(lock, [entry])
            cached_bytes = cached_archive.read_bytes()
            output = io.StringIO()

            with patch.dict(os.environ, {"FACTORIO_USERNAME": "test-account", "FACTORIO_TOKEN": "test-token"}):
                with patch.object(mods.urllib.request, "urlopen", side_effect=self.fake_portal(zip_bytes)):
                    with contextlib.redirect_stdout(output):
                        result = mods.cmd_fetch(self.fetch_args(root, lock, cache, sizes, tools))

            self.assertEqual(result, 0)
            self.assertEqual(cached_archive.read_bytes(), cached_bytes)
            index = (sizes / (sha1 + ".tsv")).read_text(encoding="utf-8")
            self.assertIn("__fixture__/graphics/icon.png\t64\t64", index)
            self.assertIn("png sizes: 1 indexed, 0 from cache", output.getvalue())

    def test_fetch_rebuilds_a_truncated_index_with_a_valid_header_and_stale_checksum(self):
        zip_bytes = make_icon_mod_zip()
        sha1 = hashlib.sha1(zip_bytes).hexdigest()
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            lock, cache, sizes = root / "mods.lock", root / "cache", root / "png-sizes"
            cache.mkdir()
            sizes.mkdir()
            tools = make_png_sizes_tool(root / "tools")
            entry = self.entry("fixture", sha1)
            (cache / entry["file_name"]).write_bytes(b"cached archive stays untouched")
            index_path = sizes / (sha1 + ".tsv")
            truncated = ("# png-sizes v1 sha1=%s\n__fixture__/graphics/icon.png\t64\n" % sha1).encode()
            index_path.write_bytes(truncated)
            (sizes / (sha1 + ".tsv.sha256")).write_text(
                hashlib.sha256(truncated + b"64\n").hexdigest() + "\n", encoding="ascii")
            self.write_lock(lock, [entry])
            output = io.StringIO()

            with patch.dict(os.environ, {"FACTORIO_USERNAME": "test-account", "FACTORIO_TOKEN": "test-token"}):
                with patch.object(mods.urllib.request, "urlopen", side_effect=self.fake_portal(zip_bytes)):
                    with contextlib.redirect_stdout(output):
                        result = mods.cmd_fetch(self.fetch_args(root, lock, cache, sizes, tools))

            self.assertEqual(result, 0)
            rebuilt = index_path.read_bytes()
            self.assertIn(b"__fixture__/graphics/icon.png\t64\t64\n", rebuilt)
            self.assertEqual((sizes / (sha1 + ".tsv.sha256")).read_text(encoding="ascii"),
                             hashlib.sha256(rebuilt).hexdigest() + "\n")
            self.assertIn("png sizes: 1 indexed, 0 from cache", output.getvalue())

    def test_fetch_with_pool_entry_only_downloads_and_indexes_remote_mods(self):
        zip_bytes = make_icon_mod_zip()
        sha1 = hashlib.sha1(zip_bytes).hexdigest()
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            lock, cache, sizes = root / "mods.lock", root / "cache", root / "png-sizes"
            cache.mkdir()
            sizes.mkdir()
            tools = make_png_sizes_tool(root / "tools")
            remote_entry = self.entry("fixture", sha1)
            pool_entry = {
                "name": "pool-mod", "version": "1.0.0", "file_name": "pool-mod_1.0.0.zip",
                "path": str(root / "pool-mod_1.0.0.zip"),
            }
            self.write_lock(lock, [pool_entry, remote_entry])
            output = io.StringIO()

            with patch.dict(os.environ, {"FACTORIO_USERNAME": "test-account", "FACTORIO_TOKEN": "test-token"}):
                with patch.object(mods.urllib.request, "urlopen", side_effect=self.fake_portal(zip_bytes)):
                    with contextlib.redirect_stdout(output):
                        result = mods.cmd_fetch(self.fetch_args(root, lock, cache, sizes, tools))

            self.assertEqual(result, 0)
            self.assertTrue((cache / remote_entry["file_name"]).is_file())
            self.assertFalse((cache / pool_entry["file_name"]).exists())
            self.assertEqual({path.name for path in sizes.iterdir()}, {sha1 + ".tsv", sha1 + ".tsv.sha256"})
            self.assertIn("0 of 1 mods in the cache, 1 to download", output.getvalue())
            self.assertIn("png sizes: 1 indexed, 0 from cache", output.getvalue())

    def test_warm_fetch_and_icons_check_still_find_the_original_png_size(self):
        tools = factorio_mod_tools_dir()
        if tools is None:
            self.skipTest("factorio-mod-tools checkout is not available")
        zip_bytes = make_icon_mod_zip(width=64, height=64)
        sha1 = hashlib.sha1(zip_bytes).hexdigest()
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            lock, cache, sizes, linked = root / "mods.lock", root / "cache", root / "png-sizes", root / "mods"
            cache.mkdir()
            sizes.mkdir()
            entry = self.entry("fixture", sha1)
            self.write_lock(lock, [entry])
            output = io.StringIO()
            args = self.fetch_args(root, lock, cache, sizes, tools / "load")
            with patch.dict(os.environ, {"FACTORIO_USERNAME": "test-account", "FACTORIO_TOKEN": "test-token"}):
                with patch.object(mods.urllib.request, "urlopen", side_effect=self.fake_portal(zip_bytes)):
                    with contextlib.redirect_stdout(output):
                        self.assertEqual(mods.cmd_fetch(args), 0)

            with contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(mods.cmd_link(SimpleNamespace(
                    lock=str(lock), dir=str(cache), out=str(linked), with_extra_mods=False,
                    razi_zip=None, razi_dir=str(root / "razi"), extra=None,
                )), 0)
            dump = root / "data-raw-dump.json"
            dump.write_text(json.dumps({"item": {"oversized-icon": {
                "icon": "__fixture__/graphics/icon.png", "icon_size": 256,
            }}}), encoding="utf-8")
            command = [
                sys.executable, "-I", str(tools / "load/icons_check.py"),
                "--dump", str(dump), "--mods", str(linked), "--sizes", str(sizes), "--lock", str(lock),
            ]
            checked = subprocess.run(command, capture_output=True, text=True)
            self.assertEqual(checked.returncode, 1, checked.stdout + checked.stderr)
            self.assertIn("icon_size 256 does not fit", checked.stdout)

            warm_output = io.StringIO()
            with patch.object(mods.urllib.request, "urlopen", side_effect=AssertionError("warm fetch contacted portal")):
                with contextlib.redirect_stdout(warm_output):
                    self.assertEqual(mods.cmd_fetch(args), 0)
            self.assertIn("png sizes: 0 indexed, 1 from cache", warm_output.getvalue())
            checked_again = subprocess.run(command, capture_output=True, text=True)
            self.assertEqual(checked_again.returncode, 1, checked_again.stdout + checked_again.stderr)
            self.assertIn("icon_size 256 does not fit", checked_again.stdout)


class FormerRecommendedTests(TestCase):
    # Current recommendations excluded from the removal notice because they only provide UI, visuals,
    # or patches to other mods' prototypes rather than save content of their own.
    NO_SAVED_CONTENT = {
        "secretas-orbit-patch",
        "celestial-weather-additions-updated",
        "science-tab",
        "Cold_biters_K2_compatibility",
        "Explosive_biters_K2_compatibility",
        "Toxic_biters_K2_compatibility",
        "visible-planets",
        "kr-air-purifier-helper-updated",
        "RateCalculator",
        "what-items-do-i-have",
        "belt-visualizer",
        "BottleneckLite",
        "FilterHelper",
        "GUI_Unifyer",
        "Milestones",
        "ModuleInserterSimplified",
        "mining-patch-planner",
        "pump",
        "PipeVisualizer-2-1-Support",
        "dqol-resource-monitor",
        "Mined-Inserters-Dont-Leave-Items",
        "BarrelFluidIcons",
        "dynamic_platform_lighting",
        "QueueToFrontSE",
        "advanced_target_priorities",
    }

    def test_list_matches_the_removed_mod_notice_watch_list(self):
        root = Path(__file__).resolve().parents[2]
        source = (root / "scripts/migration/removed_mods.lua").read_text()
        watched_table = re.search(r"M\.watched\s*=\s*\{(.*?)\n\}", source, re.DOTALL)
        self.assertIsNotNone(watched_table)
        watched = set(re.findall(r'"([^"]+)"', watched_table.group(1)))
        former_recommended = {
            line.strip()
            for line in (Path(__file__).with_name("former-recommended.txt")).read_text().splitlines()
            if line.strip() and not line.lstrip().startswith("#")
        }
        dependencies = json.loads((root / "info.json").read_text())["dependencies"]
        current_recommended = {
            dependency[2:].split(" >=", 1)[0]
            for dependency in dependencies
            if dependency.startswith("+ ")
        }
        self.assertLessEqual(self.NO_SAVED_CONTENT, current_recommended)
        expected = former_recommended | (current_recommended - self.NO_SAVED_CONTENT)
        self.assertSetEqual(expected, watched)


class OptionalListTests(TestCase):
    """optional-mods.txt follows info.json and the code of razi."""

    # Listed without a dependency in info.json.
    NOT_DECLARED = {}
    # Named in the code, but left out of the list.
    NOT_LOADED = {
        "pelagos": "no 2.1 release",
        "dea-dia-system": "no 2.1 release",
        "FNEI": "crashes on a server without players: on_tick reads the player before any player event (FNEI 0.4.7 scripts/events.lua:62, utils/raw_technologies.lua:9)",
    }

    def setUp(self):
        self.root = Path(__file__).resolve().parents[2]
        info = json.loads((self.root / "info.json").read_text())
        self.optional = {name for prefix, name, _, _ in mods.dependencies_of(info) if prefix in ("?", "(?)")}
        self.listed = [
            line.strip()
            for line in (self.root / "tests/load/optional-mods.txt").read_text().splitlines()
            if line.strip() and not line.lstrip().startswith("#")
        ]

    def code(self):
        for path in sorted(self.root.rglob("*.lua")):
            parts = path.relative_to(self.root).parts
            if parts[0] not in ("tests", "tools") and not any(part.startswith(".") for part in parts):
                yield path.read_text()

    def test_every_listed_mod_is_an_optional_dependency(self):
        wrong = [name for name in self.listed if name not in self.optional and name not in self.NOT_DECLARED]
        self.assertEqual(wrong, [], "no longer optional in info.json, take them off tests/load/optional-mods.txt")

    def test_conflict_prone_recommendations_stay_optional(self):
        info = json.loads((self.root / "info.json").read_text())
        prefixes = {name: prefix for prefix, name, _, _ in mods.dependencies_of(info)}
        for name in ("LithiumBattery", "CircularColliderLab"):
            self.assertEqual(prefixes.get(name), "?", name + " remains a soft dependency")
        self.assertEqual(prefixes.get("khaosbioprocessinggroup"), "!")

    def test_every_optional_dependency_is_listed(self):
        missing = sorted(self.optional - set(self.listed) - set(self.NOT_LOADED))
        self.assertEqual(
            missing,
            [],
            "add these names to tests/load/optional-mods.txt: " + ", ".join(missing),
        )

    def test_an_optional_mod_that_the_code_names_is_listed(self):
        named = set()
        for text in self.code():
            named.update(name for name in self.optional if '"%s"' % name in text)
        self.assertIn("RenaiTransportation", named)
        missing = sorted(named - set(self.listed) - set(self.NOT_LOADED))
        self.assertEqual(missing, [], "razi has code for them, add them to tests/load/optional-mods.txt")

    def test_the_list_names_each_mod_once(self):
        self.assertEqual(sorted(self.listed), sorted(set(self.listed)))

    def test_real_weather_mods_are_loaded_together_for_smoke_limits(self):
        expected = {"real-rain", "real-steam", "real-smoke", "real-wind"}
        self.assertTrue(expected.issubset(self.listed), "load all Real weather mods together to check smoke limits")


class OptionalListOnlyTests(TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.file = self.root / "optional-mods.txt"
        self.file.write_text("alpha-mod\nbeta-mod\n")

    def tearDown(self):
        self.temp.cleanup()

    def run_list(self, name):
        return subprocess.run(
            [sys.executable, "-I", str(MODS_PATH), "optional-list", "--file", str(self.file), "--only", name],
            capture_output=True,
            text=True,
        )

    def test_only_returns_the_requested_listed_mod(self):
        result = self.run_list("beta-mod")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, 'matrix=["beta-mod"]\n')

    def test_only_rejects_a_mod_not_in_the_list(self):
        result = self.run_list("missing-mod")
        self.assertEqual(result.returncode, 1)
        self.assertIn("missing-mod", result.stderr)


class LeaveOutTests(TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.info = self.root / "info.json"
        self.info.write_text(json.dumps({"name": "razi-protocol", "dependencies": []}))
        self.pool = self.root / "pool"
        self.pool.mkdir()
        self.optional_file = self.root / "optional-mods.txt"
        self.lock = self.root / "mods.lock"

    def tearDown(self):
        self.temp.cleanup()

    def add_mod(self, name, dependencies=()):
        path = self.pool / (name + "_1.0.0.zip")
        with zipfile.ZipFile(path, "w") as archive:
            archive.writestr(name + "_1.0.0/info.json", json.dumps({
                "name": name,
                "version": "1.0.0",
                "factorio_version": "2.1",
                "dependencies": list(dependencies),
            }))

    def run_resolve(self, *options):
        return subprocess.run(
            [sys.executable, "-I", str(MODS_PATH), "resolve", "--info", str(self.info),
             "--game", "2.1.24", "--out", str(self.lock), "--pool", str(self.pool), *options],
            capture_output=True,
            text=True,
            timeout=5,
        )

    def lock_names(self):
        with self.lock.open() as file:
            return {mod["name"] for mod in json.load(file)["mods"]}

    def write_optional_file(self, *names):
        self.optional_file.write_text("\n".join(names) + "\n")

    def test_leave_out_removes_a_requested_optional_mod(self):
        self.add_mod("alpha-mod")
        self.add_mod("beta-mod")
        self.write_optional_file("alpha-mod", "beta-mod")

        result = self.run_resolve(
            "--optional-mods", str(self.optional_file), "--leave-out", "beta-mod",
        )

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("alpha-mod", self.lock_names())
        self.assertNotIn("beta-mod", self.lock_names())

    def test_leave_out_rejects_a_name_not_in_the_optional_set(self):
        self.write_optional_file("alpha-mod", "beta-mod")

        result = self.run_resolve(
            "--optional-mods", str(self.optional_file), "--leave-out", "missing-mod",
        )

        self.assertEqual(result.returncode, 1)
        self.assertIn("missing-mod", result.stderr)

    def test_leave_out_skips_a_nested_recommendation(self):
        self.add_mod("alpha-mod", ["+ beta-mod"])
        self.add_mod("beta-mod")
        self.write_optional_file("alpha-mod", "beta-mod")

        result = self.run_resolve(
            "--optional-mods", str(self.optional_file), "--leave-out", "beta-mod",
        )

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("alpha-mod", self.lock_names())
        self.assertNotIn("beta-mod", self.lock_names())

    def test_leave_out_rejects_a_required_dependency_with_both_names(self):
        self.add_mod("alpha-mod", ["beta-mod"])
        self.add_mod("beta-mod")
        self.write_optional_file("alpha-mod", "beta-mod")

        result = self.run_resolve(
            "--optional-mods", str(self.optional_file), "--leave-out", "beta-mod",
        )

        self.assertEqual(result.returncode, 1)
        self.assertIn("alpha-mod", result.stderr)
        self.assertIn("beta-mod", result.stderr)


class ModsDiffTests(TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.old = self.root / "old.lock"
        self.new = self.root / "new.lock"
        self.old.write_text(json.dumps({"mods": [
            {"name": "changed-mod", "version": "1.3.2"},
            {"name": "removed-mod", "version": "2.0.0"},
        ]}))
        self.new.write_text(json.dumps({"mods": [
            {"name": "added-mod", "version": "1.0.0"},
            {"name": "changed-mod", "version": "1.3.10"},
        ]}))

    def tearDown(self):
        self.temp.cleanup()

    def test_diff_reports_added_removed_and_changed_mods_sorted_by_name(self):
        result = subprocess.run(
            [sys.executable, "-I", str(MODS_PATH), "diff", "--old", str(self.old), "--new", str(self.new)],
            capture_output=True,
            text=True,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.splitlines(), [
            "added added-mod 1.0.0",
            "updated changed-mod 1.3.2 -> 1.3.10",
            "removed removed-mod 2.0.0",
        ])


class WorkflowDecisionTests(TestCase):
    def setUp(self):
        self.assertTrue(CI_PATH.is_file(), "tests/load/ci.py must hold the workflow decisions")
        self.ci = load_helper("load_ci", CI_PATH)

    def test_hotfix_uses_a_merged_pull_request_on_a_main_push(self):
        context = {
            "pull_requests": [{
                "number": 532,
                "base": {"ref": "main"},
                "head": {"ref": "dev"},
                "merged_at": "2026-12-16T12:00:00Z",
                "labels": [{"name": "released"}, {"name": "hotfix"}],
            }],
            "portal_version": "3.7.0",
            "last_tag": "v3.7.0",
            "merge_subjects": [],
            "changed_files": [],
        }
        self.assertTrue(self.ci.is_hotfix_push("push", "refs/heads/main", context)[0])
        self.assertFalse(self.ci.is_hotfix_push("pull_request", "refs/heads/main", context)[0])
        self.assertFalse(self.ci.is_hotfix_push("push", "refs/heads/dev", context)[0])
        context["pull_requests"][0]["labels"] = [{"name": "released"}]
        self.assertFalse(self.ci.is_hotfix_push("push", "refs/heads/main", context)[0])

    def test_gate_uses_only_a_present_non_skipped_hotfix_job(self):
        run = {"status": "in_progress", "conclusion": None, "url": "run-url"}
        jobs = [
            {"name": "load hotfix", "status": "completed", "conclusion": "success", "html_url": "hotfix-url"},
            {"name": "load, Factorio 2.1.25 (stable)", "status": "in_progress", "conclusion": None},
        ]
        decision = self.ci.gate_decision(run, jobs)
        self.assertEqual((decision["mode"], decision["state"]), ("hotfix", "success"))

    def test_gate_waits_for_and_propagates_the_hotfix_job_result(self):
        run = {"status": "in_progress", "conclusion": None, "url": "run-url"}
        queued = [{"name": "load hotfix", "status": "queued", "conclusion": None}]
        self.assertEqual(self.ci.gate_decision(run, queued)["state"], "pending")
        failed = [{"name": "load hotfix", "status": "completed", "conclusion": "failure", "html_url": "hotfix-url"}]
        self.assertEqual(self.ci.gate_decision(run, failed)["state"], "failure")

    def test_gate_falls_back_to_the_whole_run_if_hotfix_job_is_missing_or_skipped(self):
        running = {"status": "in_progress", "conclusion": None, "url": "run-url"}
        self.assertEqual(self.ci.gate_decision(running, [])["mode"], "full")
        self.assertEqual(self.ci.gate_decision(running, [])["state"], "pending")
        failed = {"status": "completed", "conclusion": "failure", "url": "run-url"}
        skipped = [{"name": "load hotfix", "status": "completed", "conclusion": "skipped"}]
        decision = self.ci.gate_decision(failed, skipped)
        self.assertEqual((decision["mode"], decision["state"]), ("full", "failure"))

    def test_gate_on_an_earlier_commit_ignores_its_hotfix_job(self):
        failed = {"status": "completed", "conclusion": "failure", "url": "run-url"}
        jobs = [{"name": "load hotfix", "status": "completed", "conclusion": "success", "html_url": "hotfix-url"}]
        decision = self.ci.gate_decision(failed, jobs, full_only=True)
        self.assertEqual((decision["mode"], decision["state"]), ("full", "failure"))

    def test_release_checks_run_for_non_hotfix_main_pushes(self):
        should_run = self.ci.should_run_release_checks
        self.assertFalse(should_run("pull_request", "refs/pull/12/merge", "main", False))
        self.assertTrue(should_run("push", "refs/heads/main", "", False))
        self.assertFalse(should_run("push", "refs/heads/main", "", True))
        self.assertFalse(should_run("pull_request", "refs/pull/12/merge", "dev", False))
        self.assertFalse(should_run("push", "refs/heads/dev", "", False))


class FirstErrorTests(TestCase):
    def setUp(self):
        self.assertTrue(FIRST_ERROR_PATH.is_file(), "tests/load/first_error.py must extract Load errors")
        self.first_error = load_helper("load_first_error", FIRST_ERROR_PATH)

    def test_report_extracts_the_first_error_from_each_failed_job_log(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "job-logs").mkdir()
            (root / "failed-jobs.tsv").write_text("123\tload, Factorio 2.1.25 (stable)\n")
            (root / "job-logs/123.log").write_text(
                "Run tests/load/run.sh\n"
                "exit code 1\n"
                "##[error]Error: Failed to load prototype\n"
            )
            errors = self.first_error.first_errors([root])
        self.assertEqual(len(errors), 1)
        self.assertIn("load, Factorio 2.1.25 (stable)", errors[0])
        self.assertIn("Error: Failed to load prototype", errors[0])

    def test_run_summary_reads_game_logs_without_treating_exit_code_as_the_error(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / "run-normal"
            root.mkdir()
            (root / "create.txt").write_text("exit code 1\n")
            (root / "create.log").write_text("2026-12-03T12:00:00.000Z Error while loading prototype\n")
            errors = self.first_error.first_errors([root])
        self.assertEqual(len(errors), 1)
        self.assertIn("Error while loading prototype", errors[0])


class RecipeWarningTests(TestCase):
    def setUp(self):
        self.assertTrue(RECIPE_WARNING_PATH.is_file(), "tests/load/recipe_warning.py must parse check-mod counts")
        self.warning = load_helper("load_recipe_warning", RECIPE_WARNING_PATH)

    def test_warns_at_the_recipe_threshold_from_check_mod_output(self):
        line = "razi-load-check: tile-effect 20 of 255, recipe 50000 of 65535, labs 12"
        self.assertEqual(
            self.warning.recipe_warning("normal", line),
            "::warning title=recipes (normal)::50000 recipes, the load check fails from 55000 (engine limit 65535)",
        )

    def test_does_not_warn_below_the_recipe_threshold(self):
        line = "razi-load-check: recipe 49999 of 65535, labs 12"
        self.assertEqual(self.warning.recipe_warning("nightmare", line), "")

    def test_does_not_parse_the_old_plural_output(self):
        line = "razi-load-check: recipes 50000 of 65535, labs 12"
        self.assertEqual(self.warning.recipe_warning("normal", line), "")


if __name__ == "__main__":
    main()
