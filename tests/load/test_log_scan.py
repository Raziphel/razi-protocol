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

    def test_check_mod_notice_is_allowed_even_when_prototype_name_says_error(self):
        allowed = log_scan.read_allowed(SCRIPT.with_name("log-allowed.txt"))
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "factorio.log"
            path.write_text(
                "123.456 Script @__razi-protocol__/tests/load/check-mod/data-final-fixes.lua: "
                "razi-load-check: notice some-error-pack is unreachable\n"
                "123.457 Script @__another-mod__/control.lua: error: real failure\n",
                encoding="utf-8",
            )
            findings, used = log_scan.scan([path], allowed)

        self.assertEqual(findings, {"Script @__another-mod__/control.lua: error: real failure": 1})
        self.assertEqual([allowed[index][1] for index in used], [r"razi-load-check: notice\x20"])


if __name__ == "__main__":
    main()
