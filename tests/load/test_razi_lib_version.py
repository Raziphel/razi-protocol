"""Tests for selecting the RaziLib version required by info.json."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from unittest import TestCase, main


SCRIPT = Path(__file__).with_name("razi_lib_version.py")


class RaziLibVersionTests(TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.info = self.root / "info.json"
        self.lib_info = self.root / "RaziLib" / "info.json"
        self.lib_info.parent.mkdir()

    def tearDown(self):
        self.temp.cleanup()

    def run_script(self, *args):
        return subprocess.run(
            [sys.executable, "-I", str(SCRIPT), *map(str, args)],
            capture_output=True,
            text=True,
        )

    def test_ref_reads_the_minimum_razi_lib_dependency(self):
        self.info.write_text(json.dumps({"dependencies": ["base >= 2.1.0", "razi_lib >= 1.3.2"]}))
        result = self.run_script("ref", self.info)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, "v1.3.2\n")

    def test_ref_fails_when_razi_lib_dependency_is_missing(self):
        self.info.write_text(json.dumps({"dependencies": ["base >= 2.1.0"]}))
        result = self.run_script("ref", self.info)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("has no 'razi_lib >= X' dependency", result.stderr)

    def test_newer_warns_when_local_razi_lib_exceeds_the_requirement(self):
        self.info.write_text(json.dumps({"dependencies": ["razi_lib >= 1.3.2"]}))
        self.lib_info.write_text(json.dumps({"version": "1.3.10"}))
        result = self.run_script("newer", self.info, self.lib_info)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("1.3.10", result.stderr)
        self.assertIn("v1.3.2", result.stderr)


if __name__ == "__main__":
    main()
