"""Tests validation and reporting for upgrade-base game output."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from unittest import TestCase, main


SCRIPT = Path(__file__).with_name("upgrade_base.py")


def run(report, *arguments):
    return subprocess.run(
        [sys.executable, "-I", str(SCRIPT), "--report", str(report),
         "--tag-version", "3.6.1", "--head-version", "3.7.2", *arguments],
        capture_output=True, text=True, check=False,
    )


class UpgradeBaseTests(TestCase):
    def test_versions_and_report_pass(self):
        with tempfile.TemporaryDirectory() as temporary:
            report = Path(temporary) / "report.json"
            report.write_text(json.dumps({"old_version": "3.6.1", "new_version": "3.7.2",
                                          "problems": [], "settings": {}, "toggles": {}, "skipped": []}))
            result = run(report)
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertIn("problems: 0", result.stdout)

    def test_versions_mismatch_are_problems(self):
        with tempfile.TemporaryDirectory() as temporary:
            report = Path(temporary) / "report.json"
            report.write_text(json.dumps({"old_version": "3.5.0", "new_version": "3.7.1", "problems": []}))
            result = run(report)
            self.assertEqual(result.returncode, 1)
            self.assertIn('"check": "old_version"', result.stdout)
            self.assertIn('"check": "new_version"', result.stdout)

    def test_report_problems_fail_and_skips_are_printed(self):
        with tempfile.TemporaryDirectory() as temporary:
            report = Path(temporary) / "report.json"
            report.write_text(json.dumps({"old_version": "3.6.1", "new_version": "3.7.2",
                                          "problems": [{"check": "machine"}], "skipped": ["missing recipe"]}))
            result = run(report)
            self.assertEqual(result.returncode, 1)
            self.assertIn("failure:", result.stdout)
            self.assertIn("skipped: missing recipe", result.stdout)

    def test_missing_report_is_a_problem(self):
        with tempfile.TemporaryDirectory() as temporary:
            report = Path(temporary) / "missing.json"
            result = run(report)
            self.assertEqual(result.returncode, 1)
            self.assertIn("problems: 1", result.stdout)

    def test_expected_startup_setting_is_checked_and_toggles_are_printed(self):
        with tempfile.TemporaryDirectory() as temporary:
            report = Path(temporary) / "report.json"
            report.write_text(json.dumps({"old_version": "3.6.1", "new_version": "3.7.2", "problems": [],
                                          "settings": {"razi-mode": True},
                                          "toggles": {"razi-mode": False}}))
            result = run(report, "--expect-setting", "razi-mode=true")
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertIn("toggle: razi-mode=false", result.stdout)

            mismatch = run(report, "--expect-setting", "razi-mode=false")
            self.assertEqual(mismatch.returncode, 1)
            self.assertIn("setting mismatches: razi-mode", mismatch.stdout)

    def test_toggle_values_round_trip_through_setting_and_expected_setting_arguments(self):
        values = {"switch": True, "count": 4, "factor": 1.5, "choice": "two words"}
        with tempfile.TemporaryDirectory() as temporary:
            report = Path(temporary) / "report.json"
            report.write_text(json.dumps({"old_version": "3.6.1", "new_version": "3.7.2", "problems": [],
                                          "settings": values, "toggles": values}))
            printed = run(report)
            settings = [line.removeprefix("toggle: ") for line in printed.stdout.splitlines()
                        if line.startswith("toggle: ")]
            self.assertEqual(settings, ["choice=two words", "count=4", "factor=1.5", "switch=true"])

            expected = [argument for value in settings for argument in ("--expect-setting", value)]
            verified = run(report, *expected)
            self.assertEqual(verified.returncode, 0, verified.stdout + verified.stderr)


if __name__ == "__main__":
    main()
