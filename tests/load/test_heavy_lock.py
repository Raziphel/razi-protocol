"""Tests for serializing local Factorio loads."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
from unittest import TestCase, main


SCRIPT = Path(__file__).with_name("heavy_lock.py")
RUN_HELPER = """
import importlib.util
from pathlib import Path
import sys
spec = importlib.util.spec_from_file_location('load_heavy_lock', sys.argv[2])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
module.LOCK_PATH = Path(sys.argv[1])
raise SystemExit(module.main(sys.argv[3:]))
"""


class HeavyLockTests(TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.marker = Path(self.temp.name) / "started"
        self.lock = Path(self.temp.name) / "heavy.lock"
        self.env = os.environ.copy()
        self.env.pop("SANDBOX_HEAVY", None)
        self.env.pop("SANDBOX_HEAVY_HELD", None)

    def tearDown(self):
        self.temp.cleanup()

    def start_holder(self, seconds):
        command = [
            sys.executable, "-c",
            "from pathlib import Path; import sys, time; Path(sys.argv[1]).write_text('started'); time.sleep(float(sys.argv[2]))",
            str(self.marker), str(seconds),
        ]
        return subprocess.Popen(
            [sys.executable, "-I", "-c", RUN_HELPER, str(self.lock), str(SCRIPT), "first", "--", *command],
            env=self.env,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
        )

    def wait_for_marker(self, process):
        deadline = time.monotonic() + 5
        while time.monotonic() < deadline:
            if self.marker.exists():
                return
            if process.poll() is not None:
                stdout, stderr = process.communicate()
                self.fail(f"lock holder exited early: {stdout}\n{stderr}")
            time.sleep(0.01)
        process.kill()
        self.fail("lock holder did not start")

    def test_second_lock_waits_for_the_first(self):
        first = self.start_holder(0.5)
        try:
            self.wait_for_marker(first)
            started = time.monotonic()
            second = subprocess.run(
                [sys.executable, "-I", "-c", RUN_HELPER, str(self.lock), str(SCRIPT),
                 "second", "--", sys.executable, "-c", "pass"],
                env=self.env,
                capture_output=True,
                text=True,
                timeout=5,
            )
            elapsed = time.monotonic() - started
            self.assertEqual(second.returncode, 0, second.stderr)
            self.assertGreater(elapsed, 0.25, second.stderr)
            self.assertIn("waiting for the heavy lock", second.stderr.lower())
        finally:
            first.communicate(timeout=5)

    def test_off_runs_without_waiting_for_a_held_lock(self):
        first = self.start_holder(1.5)
        try:
            self.wait_for_marker(first)
            started = time.monotonic()
            off_env = self.env | {"SANDBOX_HEAVY": "off"}
            result = subprocess.run(
                [sys.executable, "-I", "-c", RUN_HELPER, str(self.lock), str(SCRIPT),
                 "off", "--", sys.executable, "-c", "print('ran')"],
                env=off_env,
                capture_output=True,
                text=True,
                timeout=2,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stdout, "ran\n")
            self.assertNotIn("waiting for the heavy lock", result.stderr.lower())
            self.assertLess(time.monotonic() - started, 1.0)
        finally:
            first.communicate(timeout=5)


if __name__ == "__main__":
    main()
