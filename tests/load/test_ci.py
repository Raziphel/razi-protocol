"""Tests for the release gate decisions used by the workflows."""
import json
from pathlib import Path
import subprocess
import sys
from unittest import TestCase, main


SCRIPT = Path(__file__).with_name("ci.py")


def job(name, conclusion="success", status="completed"):
    return {
        "name": name,
        "status": status,
        "conclusion": conclusion,
        "html_url": f"https://example.invalid/{name.replace(' ', '-')}"
    }


class GateDecisionTests(TestCase):
    def decide(self, jobs, *, conclusion="success", status="completed", full=False):
        payload = {
            "run": {
                "status": status,
                "conclusion": conclusion,
                "url": "https://example.invalid/run",
            },
            "jobs": jobs,
        }
        command = [sys.executable, "-I", str(SCRIPT), "gate-decision"]
        if full:
            command.append("--full")
        result = subprocess.run(command, input=json.dumps(payload), capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        return json.loads(result.stdout)

    def test_regular_run_rejects_a_skipped_upgrade(self):
        upgrade = job("upgrade from v3.6.1", "skipped")
        decision = self.decide([
            job("load, Factorio 2.0.72 (stable)"),
            job("load with optional mods, Factorio 2.0.72"),
            upgrade,
        ])
        self.assertEqual(decision["state"], "failure")
        self.assertIn(upgrade["html_url"], decision["failed_urls"])

    def test_regular_run_passes_when_all_three_groups_succeed(self):
        decision = self.decide([
            job("load, Factorio 2.0.72 (stable)"),
            job("load with optional mods, Factorio 2.0.72"),
            job("upgrade from v3.6.1"),
        ])
        self.assertEqual(decision["state"], "success")

    def test_full_fallback_accepts_a_successful_hotfix_with_full_load(self):
        decision = self.decide([
            job("load hotfix"),
            job("load, Factorio 2.0.72 (stable)"),
            job("load with optional mods, Factorio 2.0.72", "skipped"),
            job("upgrade from v3.6.1", "skipped"),
        ], full=True)
        self.assertEqual(decision["mode"], "full")
        self.assertEqual(decision["state"], "success")

    def test_full_fallback_rejects_a_failed_hotfix_job(self):
        hotfix = job("load hotfix", "failure")
        decision = self.decide([
            hotfix,
            job("load, Factorio 2.0.72 (stable)"),
            job("load with optional mods, Factorio 2.0.72", "skipped"),
            job("upgrade from v3.6.1", "skipped"),
        ], full=True)
        self.assertEqual(decision["state"], "failure")
        self.assertIn(hotfix["html_url"], decision["failed_urls"])

    def test_incomplete_full_run_is_pending(self):
        decision = self.decide([], status="in_progress")
        self.assertEqual(decision["state"], "pending")


if __name__ == "__main__":
    main()
