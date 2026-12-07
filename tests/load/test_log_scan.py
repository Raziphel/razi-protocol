"""Tests that merge audit warnings are reported by the load log scanner."""
import importlib.util
from pathlib import Path
import tempfile
from unittest import TestCase, main


SCRIPT = Path(__file__).with_name("log_scan.py")
SPEC = importlib.util.spec_from_file_location("log_scan", SCRIPT)
log_scan = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(log_scan)


class MergeWarningTests(TestCase):
    def test_timestamped_merge_warning_is_a_finding(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "factorio.log"
            line = "123.456 razi-protocol: warning: merge a -> b: recipe example reads a\n"
            path.write_text(line, encoding="utf-8")
            findings, used = log_scan.scan([path], [])

        self.assertEqual(findings, {line.strip().split(" ", 1)[1]: 1})
        self.assertEqual(used, set())


if __name__ == "__main__":
    main()
