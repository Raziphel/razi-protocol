"""Tests for detecting removed razi-owned prototype and setting names."""
from pathlib import Path
import subprocess
import sys
import tempfile
from unittest import TestCase, main


SCRIPT = Path(__file__).with_name("own_names.py")


class OwnNamesTests(TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.current = self.root / "current.json"
        self.baseline = self.root / "own-names.txt"
        self.migrations = self.root / "migrations"
        self.migrations.mkdir()

    def tearDown(self):
        self.temp.cleanup()

    def check(self):
        return subprocess.run(
            [sys.executable, "-I", str(SCRIPT), "--current", str(self.current),
             "--baseline", str(self.baseline), "--migrations", str(self.migrations)],
            capture_output=True,
            text=True,
        )

    def test_missing_name_without_migration_fails(self):
        self.current.write_text('["item/new-name"]\n')
        self.baseline.write_text("item/old-name\n")
        result = self.check()
        self.assertEqual(result.returncode, 1)
        self.assertIn("item/old-name", result.stdout + result.stderr)

    def test_a_json_rename_of_the_same_type_allows_removal(self):
        self.current.write_text("[]\n")
        self.baseline.write_text("technology/old-name\n")
        (self.migrations / "rename.json").write_text('{"technology": [["old-name", "new-name"]]}\n')
        result = self.check()
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_a_name_that_is_only_part_of_a_quoted_migration_name_still_fails(self):
        self.current.write_text("[]\n")
        self.baseline.write_text("entity/old-name\n")
        (self.migrations / "rename.lua").write_text('storage["old-name-new"] = true\n')
        result = self.check()
        self.assertEqual(result.returncode, 1)
        self.assertIn("entity/old-name", result.stdout + result.stderr)

    def test_a_json_rename_of_another_type_still_fails(self):
        self.current.write_text("[]\n")
        self.baseline.write_text("technology/old-name\n")
        (self.migrations / "rename.json").write_text('{"item": [["old-name", "new-name"]]}\n')
        result = self.check()
        self.assertEqual(result.returncode, 1)
        self.assertIn("technology/old-name", result.stdout + result.stderr)

    def test_a_json_rename_target_is_no_migration_of_that_name(self):
        self.current.write_text("[]\n")
        self.baseline.write_text("item/new-name\n")
        (self.migrations / "rename.json").write_text('{"item": [["old-name", "new-name"]]}\n')
        result = self.check()
        self.assertEqual(result.returncode, 1)

    def test_a_lua_log_line_or_comment_is_no_migration(self):
        self.current.write_text("[]\n")
        self.baseline.write_text("recipe/old-name\nrecipe/other-name\n")
        (self.migrations / "note.lua").write_text(
            'log("razi-protocol: replaced " .. "old-name")\n-- "other-name" went away\n')
        result = self.check()
        self.assertEqual(result.returncode, 1)
        self.assertIn("recipe/old-name", result.stdout)
        self.assertIn("recipe/other-name", result.stdout)

    def test_a_lua_migration_that_uses_the_name_allows_removal(self):
        self.current.write_text("[]\n")
        self.baseline.write_text("mod-setting/old-setting\n")
        (self.migrations / "settings.lua").write_text('local old = settings.global["old-setting"]\n')
        result = self.check()
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_new_name_is_reported_as_a_notice(self):
        self.current.write_text('["fluid/new-fluid", "item/old-item"]\n')
        self.baseline.write_text("item/old-item\n")
        result = self.check()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("::notice", result.stdout)
        self.assertIn("fluid/new-fluid", result.stdout)

    def test_missing_baseline_is_a_notice_and_passes(self):
        self.current.write_text("[]\n")
        result = self.check()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("no baseline", result.stdout.lower())


if __name__ == "__main__":
    main()
