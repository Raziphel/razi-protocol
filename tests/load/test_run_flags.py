"""Tests archive version changes and run.sh option constraints without starting the game."""
import json
import os
from pathlib import Path
import re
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
    def test_icon_warnings_are_emitted_without_prefix_and_trimmed(self):
        source = RUN_SCRIPT.read_text(encoding="utf-8")
        match = re.search(r"(?ms)^emit_icon_warnings\(\) \{\n.*?^\}", source)
        self.assertIsNotNone(match)
        long_warning = "x" * 905
        output = "warning: first icon warning\ninfo: ignored\nwarning: " + long_warning
        result = subprocess.run(
            ["bash", "-c", match.group(0) + '\nemit_icon_warnings "$1"', "test", output],
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.splitlines(), [
            "::warning title=Icon size::first icon warning",
            "::warning title=Icon size::" + "x" * 900,
        ])

    def test_run_missing_files_emits_icon_warnings_on_success_and_failure(self):
        source = RUN_SCRIPT.read_text(encoding="utf-8")
        emit_match = re.search(r"(?ms)^emit_icon_warnings\(\) \{\n.*?^\}", source)
        run_match = re.search(r"(?ms)^run_missing_files\(\) \{\n.*?^\}", source)
        self.assertIsNotNone(emit_match)
        self.assertIsNotNone(run_match)

        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            work = root / "work"
            run_dir = work / "run-normal"
            (run_dir / "script-output").mkdir(parents=True)
            (run_dir / "config.ini").write_text("", encoding="utf-8")
            (run_dir / "script-output" / "data-raw-dump.json").write_text("{}", encoding="utf-8")
            game_root = root / "game"
            (game_root / "data" / "base").mkdir(parents=True)
            (game_root / "doc-html").mkdir()
            (game_root / "doc-html" / "prototype-api.json").write_text("{}", encoding="utf-8")
            tools = root / "tools"
            (tools / "load").mkdir(parents=True)
            (tools / "lua").mkdir()
            (tools / "lua" / "game-assets.txt.gz").touch()
            (tools / "lua" / "game-png-sizes.txt.gz").touch()
            (tools / "load" / "files_check.py").write_text(
                "print('warning: files warning')\n", encoding="utf-8")
            (tools / "load" / "icons_check.py").write_text(
                "import os, sys\n"
                "print('warning: icon warning')\n"
                "if os.environ['ICON_STATUS'] != '0': print('error: icon failure')\n"
                "sys.exit(int(os.environ['ICON_STATUS']))\n",
                encoding="utf-8",
            )
            harness = "\n".join((
                emit_match.group(0),
                run_match.group(0),
                "limit() { return 0; }",
                f"work={str(work)!r}",
                f"bin={str(game_root / 'bin' / 'factorio')!r}",
                f"tools_dir={str(tools)!r}",
                "game=2.1.25",
                f"png_sizes_dir={str(root / 'png-sizes')!r}",
                "summary=''",
                "run_missing_files normal",
            ))

            for icon_status, expected_code in (("0", 0), ("1", 1)):
                with self.subTest(icon_status=icon_status):
                    environment = os.environ.copy()
                    environment["ICON_STATUS"] = icon_status
                    result = subprocess.run(
                        ["bash", "-c", harness],
                        env=environment,
                        capture_output=True,
                        text=True,
                        check=False,
                    )
                    self.assertEqual(result.returncode, expected_code, result.stdout + result.stderr)
                    self.assertIn("::warning title=Icon size::icon warning", result.stdout)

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

    def run_tools_preflight(self, variables, arguments=()):
        """Run only the tools gate from a temporary copy, before any game or network work."""
        source = RUN_SCRIPT.read_text(encoding="utf-8")
        marker = 'if [ -n "$extra_own_names" ] && [ ! -f "$extra_own_names" ]; then'
        self.assertEqual(source.count(marker), 1)
        checkpoint = (
            'printf "PREFLIGHT check_files=%s check_png_sizes=%s\\n" '
            '"$check_files" "$check_png_sizes"\nexit 0\n'
        )
        source = source.replace(marker, checkpoint + marker)

        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            load_dir = root / "tests" / "load"
            load_dir.mkdir(parents=True)
            script = load_dir / "run.sh"
            script.write_text(source, encoding="utf-8")
            environment = os.environ.copy()
            for key in ("GITHUB_ACTIONS", "GITHUB_EVENT_NAME", "FACTORIO_MOD_TOOLS"):
                environment.pop(key, None)
            environment["SANDBOX_HEAVY"] = "off"
            environment.update(variables)
            return subprocess.run(
                ["bash", str(script), *arguments],
                env=environment,
                capture_output=True,
                text=True,
                check=False,
            )

    def test_scheduled_load_without_tools_warns_and_skips_only_file_checks(self):
        for tools_variable in ({}, {"FACTORIO_MOD_TOOLS": ""}):
            with self.subTest(tools_variable=tools_variable):
                result = self.run_tools_preflight({
                    "GITHUB_ACTIONS": "true",
                    "GITHUB_EVENT_NAME": "schedule",
                    **tools_variable,
                })
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertIn("::warning title=File checks skipped::", result.stdout)
                self.assertIn("workflow from main does not install factorio-mod-tools", result.stdout)
                self.assertIn("PREFLIGHT check_files=0 check_png_sizes=0", result.stdout)
                self.assertNotIn("error: no factorio-mod-tools", result.stderr)

    def test_missing_tools_still_fail_outside_unconfigured_schedule(self):
        contexts = (
            {"GITHUB_ACTIONS": "true", "GITHUB_EVENT_NAME": "push"},
            {"GITHUB_ACTIONS": "true", "GITHUB_EVENT_NAME": "pull_request"},
            {"GITHUB_ACTIONS": "true", "GITHUB_EVENT_NAME": "workflow_dispatch"},
            {"GITHUB_ACTIONS": "true", "GITHUB_EVENT_NAME": "schedule", "FACTORIO_MOD_TOOLS": "/missing/tools"},
            {},
        )
        for variables in contexts:
            with self.subTest(variables=variables):
                result = self.run_tools_preflight(variables)
                self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
                self.assertIn("error: no factorio-mod-tools", result.stderr)
                self.assertNotIn("::warning title=File checks skipped::", result.stdout)

    def test_explicit_no_files_matches_schedule_skip_at_the_tools_gate(self):
        scheduled = self.run_tools_preflight({
            "GITHUB_ACTIONS": "true",
            "GITHUB_EVENT_NAME": "schedule",
        })
        explicit = self.run_tools_preflight({}, arguments=("--no-files",))
        self.assertEqual(scheduled.returncode, 0, scheduled.stdout + scheduled.stderr)
        self.assertEqual(explicit.returncode, 0, explicit.stdout + explicit.stderr)
        self.assertIn("PREFLIGHT check_files=0 check_png_sizes=0", scheduled.stdout)
        self.assertIn("PREFLIGHT check_files=0 check_png_sizes=0", explicit.stdout)

        source = RUN_SCRIPT.read_text(encoding="utf-8")
        self.assertIn('[ "$check_files" -eq 1 ] && [ "$missing_files_checked" -eq 0 ]', source)
        self.assertIn('&& [ "${GITHUB_ACTIONS:-}" != true ] && [ "$force" -eq 0 ]', source)


if __name__ == "__main__":
    main()
