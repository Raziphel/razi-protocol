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


if __name__ == "__main__":
    main()
