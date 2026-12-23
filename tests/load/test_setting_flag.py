"""Tests repeatable startup-setting arguments in a copy of the load runner."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
from unittest import TestCase, main


class SettingFlagTests(TestCase):
    def test_repeated_settings_reach_both_settings_writes_after_the_preset(self):
        source = Path(__file__).with_name("run.sh")
        script_text = source.read_text(encoding="utf-8")
        script_text = script_text.replace(
            'python3 -I "$here/own_names.py" "${own_name_option_args[@]}" || exit 2',
            ': # Skip repository name validation in the isolated runner copy',
        )
        script_text = script_text.replace(
            'py() { python3 -I "$here/$1" "${@:2}"; }',
            'py() { printf \'%s\\0\' "$@" "" >> "$RAZI_SETTING_TEST_CAPTURE"; }',
        )
        self.assertIn("Skip repository name validation", script_text)
        self.assertIn("RAZI_SETTING_TEST_CAPTURE", script_text)

        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            subprocess.run(["git", "init", "-q", str(root)], check=True)
            subprocess.run(
                [
                    "git", "-C", str(root), "-c", "user.name=t", "-c",
                    "user.email=t@t", "commit", "-q", "--allow-empty", "-m", "init",
                ],
                check=True,
            )
            load_dir = root / "tests" / "load"
            load_dir.mkdir(parents=True)
            script = load_dir / "run.sh"
            script.write_text(script_text, encoding="utf-8")
            (root / "info.json").write_text(json.dumps({"version": "0.0.0"}), encoding="utf-8")

            work = root / "work"
            work.mkdir()
            (work / "mods.lock").write_text(
                json.dumps({"mods": [{"name": "funit"}]}), encoding="utf-8"
            )
            factorio = root / "factorio"
            factorio.write_text(
                "#!/usr/bin/env bash\n"
                'if [ "${1:-}" = "--version" ]; then echo "Version: 2.1.25"; fi\n'
                "exit 0\n",
                encoding="utf-8",
            )
            factorio.chmod(0o755)
            capture = root / "py-arguments.bin"
            environment = os.environ.copy()
            environment.update({
                "GITHUB_ACTIONS": "true",
                "SANDBOX_HEAVY_HELD": "1",
                "RAZI_SETTING_TEST_CAPTURE": str(capture),
            })
            result = subprocess.run(
                [
                    "bash", str(script),
                    "--factorio-bin", str(factorio),
                    "--difficulty", "normal",
                    "--work", str(work),
                    "--resolved", "--tree", "--pool", str(root / "pool"),
                    "--no-names", "--no-files", "--no-own-names", "--no-log-scan", "--no-check-mod",
                    "--setting", "example-first=one",
                    "--setting", "example-second=two words",
                    "--test-mod", str(root / "first-test-mod"),
                    "--test-mod", str(root / "second-test-mod"),
                ],
                env=environment,
                capture_output=True,
                text=True,
                check=False,
            )
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

            records = []
            current = []
            for raw in capture.read_bytes().split(b"\0"):
                if raw:
                    current.append(raw.decode())
                elif current:
                    records.append(current)
                    current = []
            settings_writes = [
                record for record in records
                if record[:2] == ["mod_settings.py", "write"]
            ]
            self.assertEqual(len(settings_writes), 2)
            for record in settings_writes:
                self.assertEqual(
                    record[5:],
                    [
                        "razi-difficulty-preset=normal",
                        "example-first=one",
                        "example-second=two words",
                    ],
                )
            links = [record for record in records if record[:2] == ["mods.py", "link"]]
            self.assertEqual(len(links), 2)
            extras = [
                links[0][index + 1]
                for index, argument in enumerate(links[0][:-1])
                if argument == "--extra"
            ]
            self.assertEqual(
                extras,
                [str(root / "first-test-mod"), str(root / "second-test-mod")],
            )
            self.assertNotIn(str(root / "first-test-mod"), links[1])
            self.assertNotIn(str(root / "second-test-mod"), links[1])


if __name__ == "__main__":
    main()
