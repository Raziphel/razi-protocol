"""Tests for searching cached mod sources."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from unittest import TestCase, main
import zipfile


SCRIPT = Path(__file__).resolve().parents[2] / "tools" / "mod-src.py"


class ModSourceTests(TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.lock = self.root / "mods.lock"
        self.cache = self.root / "mods-cache"
        self.cache.mkdir()
        entries = [
            {"name": "sample-mod", "version": "1.0.0", "file_name": "sample-mod_1.0.0.zip"},
            {"name": "other-mod", "version": "2.0.0", "file_name": "other-mod_2.0.0.zip"},
        ]
        self.lock.write_text(json.dumps({"mods": entries}), encoding="utf-8")
        with zipfile.ZipFile(self.cache / entries[0]["file_name"], "w") as archive:
            archive.writestr("sample-mod_1.0.0/a.lua", "local value = 1\nneedle = true\nlast = false\n")
            archive.writestr("sample-mod_1.0.0/nested/b.lua", "needle in nested file\n")
        with zipfile.ZipFile(self.cache / entries[1]["file_name"], "w") as archive:
            archive.writestr("other-mod_2.0.0/other.lua", "needle from other mod\n")

    def tearDown(self):
        self.temp.cleanup()

    def run_tool(self, *args):
        return subprocess.run(
            [sys.executable, "-I", str(SCRIPT), *args, "--lock", str(self.lock), "--cache", str(self.cache)],
            capture_output=True,
            text=True,
        )

    def test_grep_prints_relative_paths_and_mod_filter(self):
        result = self.run_tool("grep", "needle", "--mod", "sample-mod")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            result.stdout.splitlines(),
            [
                "sample-mod@1.0.0:a.lua:2: needle = true",
                "sample-mod@1.0.0:nested/b.lua:1: needle in nested file",
            ],
        )
        result = self.run_tool("list", "sample-mod")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.splitlines(), ["a.lua", "nested/b.lua"])

    def test_show_selects_line_range(self):
        result = self.run_tool("show", "sample-mod", "a.lua", "--lines", "2-3")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, "2: needle = true\n3: last = false\n")


if __name__ == "__main__":
    main()
