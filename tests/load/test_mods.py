"""Offline tests for the load mod resolver."""
import contextlib
import importlib.util
import io
import json
from pathlib import Path
import re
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

    def newest(self, releases, released_before=None):
        with patch.object(mods, "get_json", return_value={"releases": releases}), \
                contextlib.redirect_stderr(io.StringIO()) as stderr:
            result = mods.Portal("2.1.24", released_before).newest("sample")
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


class FormerRecommendedTests(TestCase):
    def test_list_matches_the_removed_mod_notice_watch_list(self):
        root = Path(__file__).resolve().parents[2]
        source = (root / "scripts/migration/removed_mods.lua").read_text()
        watched_table = re.search(r"M\.watched\s*=\s*\{(.*?)\n\}", source, re.DOTALL)
        self.assertIsNotNone(watched_table)
        expected = set(re.findall(r'"([^"]+)"', watched_table.group(1)))
        actual = {
            line.strip()
            for line in (Path(__file__).with_name("former-recommended.txt")).read_text().splitlines()
            if line.strip() and not line.lstrip().startswith("#")
        }
        self.assertSetEqual(expected, actual)


class OptionalListTests(TestCase):
    """optional-mods.txt follows info.json and the code of razi."""

    # Listed without a dependency in info.json.
    NOT_DECLARED = {
        "space-route-overlay": "the overlay orders itself after razi, a dependency would make a circle",
    }
    # Named in the code, but left out of the list.
    NOT_LOADED = {
        "pelagos": "no 2.1 release",
        "dea-dia-system": "no 2.1 release",
        "chemistry-tab": "kept out of the joint optional load because it conflicts with Lignumis' nested recommendation",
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

    def test_conflict_prone_recommendations_are_optional_and_chemistry_is_not_jointly_loaded(self):
        info = json.loads((self.root / "info.json").read_text())
        prefixes = {name: prefix for prefix, name, _, _ in mods.dependencies_of(info)}
        for name in ("chemistry-tab", "LithiumBattery", "CircularColliderLab"):
            self.assertEqual(prefixes.get(name), "?", name + " remains a soft dependency")
        self.assertNotIn("chemistry-tab", self.listed)

    def test_an_optional_mod_that_the_code_names_is_listed(self):
        named = set()
        for text in self.code():
            named.update(name for name in self.optional if '"%s"' % name in text)
        self.assertIn("RenaiTransportation", named)
        missing = sorted(named - set(self.listed) - set(self.NOT_LOADED))
        self.assertEqual(missing, [], "razi has code for them, add them to tests/load/optional-mods.txt")

    def test_the_list_names_each_mod_once(self):
        self.assertEqual(sorted(self.listed), sorted(set(self.listed)))


if __name__ == "__main__":
    main()
