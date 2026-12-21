"""Tests archive version changes and run.sh option constraints without starting the game."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import zipfile
from unittest import TestCase, main


LOAD_DIR = Path(__file__).resolve().parent
RUN_SCRIPT = LOAD_DIR / "run.sh"
ARCHIVE_VERSION = LOAD_DIR / "archive_version.py"


class ArchiveVersionTests(TestCase):
    def test_bump_rewrites_only_info_json_in_a_versioned_zip(self):
        with tempfile.TemporaryDirectory() as temporary:
            archive = Path(temporary) / "razi-protocol_3.7.2.zip"
            prefix = "razi-protocol_3.7.2/"
            with zipfile.ZipFile(archive, "w") as output:
                output.writestr(prefix + "info.json", json.dumps({"name": "razi-protocol", "version": "3.7.1"}))
                output.writestr(prefix + "control.lua", "return {}\n")

            bumped = subprocess.run(
                [sys.executable, "-I", str(ARCHIVE_VERSION), "bump", "3.7.1"],
                capture_output=True,
                text=True,
                check=False,
            )
            self.assertEqual(bumped.returncode, 0, bumped.stderr)
            self.assertEqual(bumped.stdout, "3.7.2\n")

            rewritten = subprocess.run(
                [sys.executable, "-I", str(ARCHIVE_VERSION), "rewrite", str(archive), bumped.stdout.strip()],
                capture_output=True,
                text=True,
                check=False,
            )
            self.assertEqual(rewritten.returncode, 0, rewritten.stderr)

            with zipfile.ZipFile(archive) as result:
                self.assertEqual(result.namelist(), [prefix + "info.json", prefix + "control.lua"])
                info = json.loads(result.read(prefix + "info.json"))
                self.assertEqual(info["version"], "3.7.2")
                self.assertEqual(result.read(prefix + "control.lua"), b"return {}\n")


class RunFlagTests(TestCase):
    def test_bump_version_rejects_ref_and_tree_before_any_game_call(self):
        environment = os.environ.copy()
        environment["SANDBOX_HEAVY"] = "off"
        for conflicting in ("--ref", "--tree"):
            with self.subTest(conflicting=conflicting):
                arguments = ["bash", str(RUN_SCRIPT), "--bump-version", conflicting]
                if conflicting == "--ref":
                    arguments.append("HEAD")
                result = subprocess.run(arguments, env=environment, capture_output=True, text=True, check=False)
                self.assertEqual(result.returncode, 2)
                self.assertIn("--bump-version cannot be used with --ref or --tree", result.stderr)


if __name__ == "__main__":
    main()
