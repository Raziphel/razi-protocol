"""Offline tests for the load mod resolver."""
import contextlib
import importlib.util
import io
import json
from pathlib import Path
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

    def resolve(self, required_only):
        def portal_response(url):
            parts = urllib.parse.urlparse(url).path.rstrip("/").split("/")
            name = urllib.parse.unquote(parts[-2])
            return {"releases": [{
                "version": "1.0.0",
                "file_name": name + "_1.0.0.zip",
                "sha1": "0" * 40,
                "download_url": "https://example.invalid/" + name,
                "info_json": {
                    "factorio_version": "2.1",
                    "dependencies": self.releases[name],
                },
            }]}

        args = SimpleNamespace(
            info=str(self.info),
            game="2.1.24",
            out=str(self.lock),
            pool=None,
            extra_mod=None,
            optional_mod=None,
            optional_mods=None,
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

    def test_a_nested_recommended_mod_that_conflicts_is_left_out_with_what_only_it_brings(self):
        self.releases["nested-recommended"] = ["! recommended-root", "nested-child"]
        self.releases["nested-child"] = []
        with contextlib.redirect_stderr(io.StringIO()) as stderr:
            names = self.resolve(required_only=False)
        self.assertEqual(names, {"required-root", "required-child", "recommended-root", "recommended-child"})
        self.assertIn("the recommended nested-recommended is incompatible with recommended-root", stderr.getvalue())

    def test_a_conflict_declared_by_the_other_mod_is_seen_too(self):
        self.releases["recommended-root"] = ["recommended-child >= 1.0.0", "! nested-recommended"]
        with contextlib.redirect_stderr(io.StringIO()):
            names = self.resolve(required_only=False)
        self.assertNotIn("nested-recommended", names)
        self.assertIn("recommended-root", names)

    def test_a_conflict_with_a_required_mod_is_left_to_the_game(self):
        self.releases["required-root"] = ["required-child >= 1.0.0", "nested-recommended"]
        self.releases["nested-recommended"] = ["! recommended-root"]
        names = self.resolve(required_only=False)
        self.assertLessEqual({"nested-recommended", "recommended-root"}, names)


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


if __name__ == "__main__":
    main()
