"""Tests for the audit of fixes that logged nothing during map creation."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from unittest import TestCase, main


SCRIPT = Path(__file__).with_name("idle_fixes.py")


class IdleFixesTests(TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.log = self.root / "create.log"
        self.lock = self.root / "mods.lock"
        self.fixes = self.root / "prototypes" / "fixes"
        (self.root / "info.json").write_text(json.dumps({
            "dependencies": ["Loaded-Mod >= 1.0.0", "? unloaded-optional >= 1.0.0"],
        }), encoding="utf-8")
        self.lock.write_text(json.dumps({"mods": [
            {"name": "Loaded-Mod", "version": "1.0.0"},
        ]}), encoding="utf-8")
        for folder, files in {
            "loaded_mod": ("logged.lua", "unlogged.lua"),
            "unloaded_optional": ("optional.lua",),
            "not-a-mod": ("unknown.lua",),
            "common": ("shared.lua",),
        }.items():
            directory = self.fixes / folder
            directory.mkdir(parents=True)
            for name in files:
                (directory / name).write_text("-- fix\n", encoding="utf-8")
        self.log.write_text(
            "1.0 Script @__razi-protocol__/prototypes/fixes/loaded_mod/logged.lua: applied\n",
            encoding="utf-8",
        )

    def tearDown(self):
        self.temp.cleanup()

    def test_only_loaded_fixes_without_log_and_unknown_folders_are_reported(self):
        result = subprocess.run(
            [sys.executable, "-I", str(SCRIPT), "--log", str(self.log), "--lock", str(self.lock),
             "--fixes", str(self.fixes)],
            capture_output=True,
            text=True,
        )
        output = result.stdout + result.stderr
        self.assertEqual(result.returncode, 0, output)
        self.assertIn("prototypes/fixes/loaded_mod/unlogged.lua", output)
        self.assertIn("not-a-mod", output)
        self.assertNotIn("prototypes/fixes/loaded_mod/logged.lua", output)
        self.assertNotIn("unloaded_optional", output)
        self.assertNotIn("common", output)

    def test_writes_the_same_report_to_github_step_summary(self):
        summary = self.root / "summary.md"
        result = subprocess.run(
            [sys.executable, "-I", str(SCRIPT), "--log", str(self.log), "--lock", str(self.lock),
             "--fixes", str(self.fixes)],
            capture_output=True,
            text=True,
            env={**os.environ, "GITHUB_STEP_SUMMARY": str(summary)},
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(summary.read_text(encoding="utf-8"), result.stdout)


if __name__ == "__main__":
    main()
