"""Tests for the release gate decisions used by the workflows."""
import json
from pathlib import Path
import re
import subprocess
import sys
from unittest import TestCase, main


SCRIPT = Path(__file__).with_name("ci.py")
ROOT = SCRIPT.parents[2]
LOAD_WORKFLOW = ROOT / ".github/workflows/load.yml"


def job(name, conclusion="success", status="completed"):
    return {
        "name": name,
        "status": status,
        "conclusion": conclusion,
        "html_url": f"https://example.invalid/{name.replace(' ', '-')}"
    }


def pull_request(number=532, head_ref="fix/icon-sizes", labels=(), merged=True, base_ref="main"):
    return {
        "number": number,
        "base": {"ref": base_ref},
        "head": {"ref": head_ref},
        "labels": [{"name": label} for label in labels],
        "merged_at": "2026-12-16T12:00:00Z" if merged else None,
    }


def hotfix_context(**changes):
    context = {
        "pull_requests": [pull_request()],
        "portal_version": "3.7.0",
        "last_tag": "v3.7.0",
        "merge_subjects": [],
        "changed_files": [],
    }
    context.update(changes)
    return context


def run_cli(*arguments, input_text=""):
    return subprocess.run(
        [sys.executable, "-I", str(SCRIPT), *arguments],
        input=input_text,
        capture_output=True,
        text=True,
    )


class WatchedPathTests(TestCase):
    def test_github_glob_semantics(self):
        from ci import github_glob_match

        cases = [
            ("data*.lua", "data-updates.lua", True),
            ("data*.lua", "data/x.lua", False),
            ("settings*.lua", "settings-final-fixes.lua", True),
            ("graphics/**", "graphics/a/b.png", True),
            ("tests/load/**", "tests/load/ci.py", True),
            ("graphics/**", "graphics", False),
            ("literal[1].lua", "literal[1].lua", True),
        ]
        for pattern, path, expected in cases:
            with self.subTest(pattern=pattern, path=path):
                self.assertEqual(github_glob_match(pattern, path), expected)

    def test_watched_paths_match_real_workflow(self):
        from ci import watched_paths

        paths = watched_paths(LOAD_WORKFLOW.read_text(encoding="utf-8"))
        self.assertTrue(paths)
        self.assertEqual(paths[1], ".gitattributes")
        self.assertIn("data*.lua", paths)
        self.assertIn("graphics/**", paths)

    def test_gitattributes_change_is_watched(self):
        from ci import changes_watched, watched_paths

        patterns = watched_paths(LOAD_WORKFLOW.read_text(encoding="utf-8"))
        self.assertEqual(changes_watched({"files": [{"filename": ".gitattributes"}]}, patterns), "yes")

    def test_watched_paths_reject_different_event_lists(self):
        from ci import watched_paths

        workflow = """on:
  pull_request:
    paths:
      - prototypes/**
  push:
    paths:
      - scripts/**
"""
        with self.assertRaises(ValueError):
            watched_paths(workflow)

    def test_changes_watched_detects_only_matching_paths(self):
        from ci import changes_watched

        patterns = ["prototypes/**", "scripts/**"]
        self.assertEqual(changes_watched({"files": [{"filename": "changes/x.bugfix"}]}, patterns), "no")
        self.assertEqual(changes_watched({"files": [{"filename": "prototypes/a.lua"}]}, patterns), "yes")
        self.assertEqual(
            changes_watched(
                {"files": [{"filename": "docs/a.lua", "previous_filename": "scripts/a.lua"}]}, patterns
            ),
            "yes",
        )

    def test_changes_watched_returns_unknown_for_incomplete_compare(self):
        from ci import changes_watched

        self.assertEqual(changes_watched({"files": [{"filename": "prototypes/a.lua"}] * 300}, ["prototypes/**"]), "unknown")
        self.assertEqual(changes_watched({}, ["prototypes/**"]), "unknown")
        self.assertEqual(changes_watched([], ["prototypes/**"]), "unknown")

    def test_changes_watched_rejects_non_ancestor_compare_status(self):
        from ci import changes_watched

        for status in ("behind", "diverged"):
            with self.subTest(status=status):
                self.assertEqual(changes_watched({"status": status, "files": []}, ["prototypes/**"]), "unknown")
        self.assertEqual(changes_watched({"files": []}, ["prototypes/**"]), "no")

    def test_changes_watched_subcommand_reports_result_and_bad_json(self):
        compare = json.dumps({"files": [{"filename": "prototypes/a.lua"}]})
        result = run_cli("changes-watched", str(LOAD_WORKFLOW), input_text=compare)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, "yes\n")

        malformed = run_cli("changes-watched", str(LOAD_WORKFLOW), input_text="not json")
        self.assertEqual(malformed.returncode, 0, malformed.stderr)
        self.assertEqual(malformed.stdout, "unknown\n")

    def test_resolve_job_uses_the_versions_matrix_for_pull_requests_and_pushes(self):
        workflow = LOAD_WORKFLOW.read_text(encoding="utf-8")
        match = re.search(r"(?ms)^  resolve:\n(.*?)(?=^  [A-Za-z0-9_-]+:|\Z)", workflow)
        self.assertIsNotNone(match, "load.yml must define a resolve job")
        block = match.group(1)
        self.assertRegex(block, r"(?m)^    name: resolve mod sets, Factorio \$\{\{ matrix\.version \}\}$")
        self.assertRegex(block, r"(?m)^    needs: versions$")
        self.assertIn("if: github.event_name == 'pull_request' || github.event_name == 'push'", block)
        self.assertIn("--optional-mods tests/load/optional-mods.txt --extra-mod funit", block)
        self.assertIn("--optional-mods tests/load/former-recommended.txt", block)


class HotfixDecisionTests(TestCase):
    def test_hotfix_branch_pull_request_matches_current_portal_release(self):
        from ci import is_hotfix_push

        self.assertEqual(
            is_hotfix_push("push", "refs/heads/main", hotfix_context()),
            (True, "hotfix from fix/icon-sizes"),
        )

    def test_old_portal_release_disables_hotfix_path(self):
        from ci import is_hotfix_push

        hotfix, reason = is_hotfix_push(
            "push",
            "refs/heads/main",
            hotfix_context(
                pull_requests=[pull_request(number=530, head_ref="fix/release-3.7.0-scripts")],
                portal_version="3.6.1",
            ),
        )
        self.assertFalse(hotfix)
        self.assertEqual(reason, "last tag v3.7.0 is not the portal version 3.6.1")

    def test_dev_release_without_label_is_ordinary(self):
        from ci import is_hotfix_push

        self.assertEqual(
            is_hotfix_push(
                "push", "refs/heads/main", hotfix_context(pull_requests=[pull_request(head_ref="dev")])
            ),
            (False, "ordinary release from dev"),
        )

    def test_dev_release_with_hotfix_label_uses_hotfix_path(self):
        from ci import is_hotfix_push

        result = is_hotfix_push(
            "push",
            "refs/heads/main",
            hotfix_context(pull_requests=[pull_request(head_ref="dev", labels=("hotfix",))]),
        )
        self.assertEqual(result, (True, "hotfix from dev"))

    def test_canary_release_without_label_is_ordinary(self):
        from ci import is_hotfix_push

        self.assertEqual(
            is_hotfix_push(
                "push", "refs/heads/main", hotfix_context(pull_requests=[pull_request(head_ref="canary")])
            ),
            (False, "ordinary release from canary"),
        )

    def test_unmerged_pull_request_is_not_a_hotfix(self):
        from ci import is_hotfix_push

        self.assertEqual(
            is_hotfix_push(
                "push", "refs/heads/main", hotfix_context(pull_requests=[pull_request(merged=False)])
            ),
            (False, "no merged pull request into main"),
        )

    def test_merged_pull_request_without_head_or_hotfix_label_is_ordinary(self):
        from ci import is_hotfix_push

        pull_request_without_head = pull_request()
        pull_request_without_head.pop("head")
        self.assertEqual(
            is_hotfix_push(
                "push",
                "refs/heads/main",
                hotfix_context(pull_requests=[pull_request_without_head]),
            ),
            (False, "ordinary release from unknown"),
        )

    def test_portal_unavailable_is_not_a_hotfix(self):
        from ci import is_hotfix_push

        hotfix, reason = is_hotfix_push("push", "refs/heads/main", hotfix_context(portal_version=None))
        self.assertFalse(hotfix)
        self.assertEqual(reason, "last tag v3.7.0 is not the portal version null")

    def test_unrelated_release_line_merge_disables_hotfix_path(self):
        from ci import is_hotfix_push

        context = hotfix_context(merge_subjects=["Merge pull request #531 from owner/dev"])
        hotfix, reason = is_hotfix_push("push", "refs/heads/main", context)
        self.assertFalse(hotfix)
        self.assertEqual(reason, "release line #531 merged since v3.7.0")

    def test_same_pull_request_number_does_not_disable_hotfix_path(self):
        from ci import is_hotfix_push

        context = hotfix_context(merge_subjects=["Merge pull request #532 from owner/dev"])
        self.assertEqual(
            is_hotfix_push("push", "refs/heads/main", context),
            (True, "hotfix from fix/icon-sizes"),
        )

    def test_compatibility_change_disables_hotfix_path(self):
        from ci import is_hotfix_push

        context = hotfix_context(changed_files=["scripts/compatibility/x.lua"])
        self.assertEqual(
            is_hotfix_push("push", "refs/heads/main", context),
            (False, "compatibility files changed: scripts/compatibility/x.lua"),
        )

        context = hotfix_context(changed_files=["prototypes/compatibility/x.lua"])
        self.assertEqual(
            is_hotfix_push("push", "refs/heads/main", context),
            (False, "compatibility files changed: prototypes/compatibility/x.lua"),
        )

    def test_push_outside_main_is_not_a_hotfix(self):
        from ci import is_hotfix_push

        self.assertEqual(is_hotfix_push("push", "refs/heads/dev", hotfix_context()), (False, "not a push to main"))

    def test_hotfix_subcommand_returns_json_decision(self):
        result = run_cli(
            "hotfix", "push", "refs/heads/main", input_text=json.dumps(hotfix_context())
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout), {"hotfix": True, "reason": "hotfix from fix/icon-sizes"})


class GateDecisionTests(TestCase):
    def decide(self, jobs, *, conclusion="success", status="completed", full=False):
        payload = {
            "run": {
                "databaseId": 49743392450,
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
        self.assertFalse(decision["cancelled"])

    def test_regular_run_rejects_a_failed_optional_mod_group(self):
        optional = job("load with optional mods, Factorio 2.0.72", "failure")
        decision = self.decide([
            job("load, Factorio 2.0.72 (stable)"), optional, job("upgrade from v3.6.1"),
        ])
        self.assertEqual(decision["state"], "failure")
        self.assertIn(optional["html_url"], decision["failed_urls"])

    def test_regular_run_rejects_a_failed_workflow_conclusion_with_successful_jobs(self):
        decision = self.decide([
            job("load, Factorio 2.0.72 (stable)"),
            job("load with optional mods, Factorio 2.0.72"),
            job("upgrade from v3.6.1"),
        ], conclusion="failure")
        self.assertEqual(decision["state"], "failure")
        self.assertIn("https://example.invalid/run", decision["failed_urls"])

    def test_regular_run_rejects_a_missing_required_group(self):
        decision = self.decide([
            job("load, Factorio 2.0.72 (stable)"), job("upgrade from v3.6.1"),
        ])
        self.assertEqual(decision["state"], "failure")
        self.assertIn("https://example.invalid/run", decision["failed_urls"])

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

    def test_cancelled_run_fails_with_id_and_cancelled_flag(self):
        decision = self.decide([], conclusion="cancelled")
        self.assertEqual(decision["state"], "failure")
        self.assertTrue(decision["cancelled"])
        self.assertEqual(decision["run_id"], 49743392450)

        pending = self.decide([], conclusion="cancelled", status="in_progress")
        self.assertEqual(pending["state"], "failure")
        self.assertTrue(pending["cancelled"])

    def test_cancelled_full_run_fails_even_when_each_required_job_succeeded(self):
        decision = self.decide([
            job("load, Factorio 2.0.72 (stable)"),
            job("load with optional mods, Factorio 2.0.72"),
            job("upgrade from v3.6.1"),
        ], conclusion="cancelled")
        self.assertEqual(decision["state"], "failure")
        self.assertTrue(decision["cancelled"])

    def test_cancelled_hotfix_job_fails_in_hotfix_mode(self):
        decision = self.decide([job("load hotfix", "cancelled")])
        self.assertEqual(decision["mode"], "hotfix")
        self.assertEqual(decision["state"], "failure")
        self.assertTrue(decision["cancelled"])

    def test_successful_hotfix_job_passes_even_when_run_is_cancelled(self):
        decision = self.decide([job("load hotfix")], conclusion="cancelled")
        self.assertEqual(decision["mode"], "hotfix")
        self.assertEqual(decision["state"], "success")
        self.assertFalse(decision["cancelled"])
        self.assertEqual(decision["failed_urls"], [])

    def test_failure_and_cancellation_in_required_groups_is_a_real_failure(self):
        failed_load = job("load, Factorio 2.0.72 (stable)", "failure")
        cancelled_optional = job("load with optional mods, Factorio 2.0.72", "cancelled")
        decision = self.decide([
            failed_load,
            cancelled_optional,
            job("upgrade from v3.6.1"),
        ], conclusion="failure")
        self.assertEqual(decision["state"], "failure")
        self.assertFalse(decision["cancelled"])
        self.assertIn(failed_load["html_url"], decision["failed_urls"])

    def test_incomplete_full_run_is_pending(self):
        decision = self.decide([], status="in_progress")
        self.assertEqual(decision["state"], "pending")
        self.assertFalse(decision["cancelled"])


class EarlierGateTests(TestCase):
    def test_earlier_gate_checks_watched_paths_and_compare_status(self):
        cases = [
            ({"status": "ahead", "files": []}, "\n"),
            ({"status": "ahead", "files": [{"filename": "prototypes/x.lua"}]}, "wait\n"),
            ({"status": "identical", "files": []}, "\n"),
            ({"status": "behind", "files": []}, "--full\n"),
            ({"status": "ahead", "files": [{"filename": "docs/x.md"}] * 300}, "wait-unknown\n"),
        ]
        for compare, expected in cases:
            with self.subTest(compare=compare):
                result = run_cli("earlier-gate", str(LOAD_WORKFLOW), input_text=json.dumps(compare))
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.stdout, expected)

    def test_earlier_gate_reports_unknown_on_invalid_json(self):
        result = run_cli("earlier-gate", str(LOAD_WORKFLOW), input_text="not json")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, "wait-unknown\n")


class WorkflowReviewFixTests(TestCase):
    def test_release_gate_uses_earlier_gate_and_limits_commit_runs_to_main(self):
        release = (ROOT / ".github/workflows/release.yml").read_text(encoding="utf-8")
        self.assertNotIn("earlier-mode", release)
        self.assertIn("earlier-gate", release)
        commit_run_lines = [
            line for line in release.splitlines()
            if "gh_retry run list" in line and '--commit "$SHA"' in line
        ]
        self.assertEqual(len(commit_run_lines), 1)
        self.assertIn("--branch main", commit_run_lines[0])

    def test_hotfix_diff_disables_rename_detection(self):
        load = LOAD_WORKFLOW.read_text(encoding="utf-8")
        diff_lines = [line for line in load.splitlines() if "git diff --name-only" in line]
        self.assertEqual(len(diff_lines), 1)
        self.assertIn("--no-renames", diff_lines[0])

    def test_hotfix_failure_report_includes_resolve_result(self):
        load = LOAD_WORKFLOW.read_text(encoding="utf-8")
        match = re.search(r"(?ms)^  report-hotfix-load:\n(.*?)(?=^  [A-Za-z0-9_-]+:|\Z)", load)
        self.assertIsNotNone(match, "load.yml must define report-hotfix-load")
        block = match.group(1)
        self.assertIn("needs: [versions, load, resolve]", block)
        self.assertIn("needs.resolve.result", block)
        self.assertIn("RESOLVE_RESULT", block)


class FactorioModToolsPinTests(TestCase):
    def test_all_workflow_pins_match_one_release(self):
        pins = []
        for workflow in sorted((ROOT / ".github/workflows").glob("*.yml")):
            for line in workflow.read_text(encoding="utf-8").splitlines():
                if "factorio-mod-tools" in line:
                    pins.extend(re.findall(r"\b[0-9a-fA-F]{40}\b", line))

        self.assertGreaterEqual(len(pins), 6, "expected the release, notes, and three Load pins")
        self.assertEqual(len(set(pins)), 1, f"factorio-mod-tools pins differ: {pins}")


class IconSizeWorkflowTests(TestCase):
    @staticmethod
    def job(name):
        match = re.search(r"(?ms)^  %s:\n(.*?)(?=^  [A-Za-z0-9_-]+:|\Z)" % re.escape(name), LOAD_WORKFLOW.read_text(encoding="utf-8"))
        if match is None:
            raise AssertionError("load.yml has no %s job" % name)
        return match.group(1)

    @staticmethod
    def step(job, name):
        match = re.search(r"(?ms)^      - name: %s\n(.*?)(?=^      - name: |\Z)" % re.escape(name), job)
        if match is None:
            raise AssertionError("job has no %s step" % name)
        return match.group(1)

    def test_icon_jobs_restore_shared_indexes_and_checkout_tools_before_fetch(self):
        for name in ("load", "load-hotfix", "load-optional"):
            with self.subTest(job=name):
                job = self.job(name)
                fetch = 'tests/load/mods.py fetch --lock '
                self.assertIn("--png-sizes .load/png-sizes --png-sizes-tools \"$FACTORIO_MOD_TOOLS/load\"", job)
                fetch_position = job.index(fetch)
                self.assertLess(job.index("- name: Restore the PNG size cache"), fetch_position)
                self.assertLess(job.index("- name: Checkout factorio-mod-tools"), fetch_position)
                self.assertLess(job.index("- name: Move factorio-mod-tools out of the workspace"), fetch_position)
                self.assertIn("path: .load/png-sizes", job)
                self.assertIn("key: png-sizes-v2-${{ steps.mods.outputs.key }}", job)
                self.assertIn("restore-keys: png-sizes-v2-", job)
                self.assertRegex(job, r"(?m)^\s+ref: [0-9a-f]{40} # factorio-mod-tools v\d+\.\d+\.\d+$")
                if name == "load-hotfix":
                    self.assertNotIn("Save the PNG size cache", job)
                else:
                    save = self.step(job, "Save the PNG size cache")
                    self.assertIn("steps.png-sizes-cache.outputs.cache-hit != 'true'", save)
                    self.assertIn("actions/cache/save@55cc8345863c7cc4c66a329aec7e433d2d1c52a9", save)
                    self.assertIn("key: png-sizes-v2-${{ steps.mods.outputs.key }}", save)

    def test_load_jobs_keep_locks_for_the_release_gate(self):
        cases = (
            ("load", "Keep the mod lock for the release gate", "mods-lock-load-${{ matrix.version }}", ".load/mods.lock"),
            ("load-optional", "Keep the mod lock for the release gate", "mods-lock-optional-${{ matrix.version }}", ".load-optional/mods.lock"),
            ("upgrade", "Keep the mod locks for the release gate", "mods-lock-upgrade-${{ matrix.from }}", ".load-upgrade/from-*/mods.lock"),
        )
        for job_name, step_name, artifact_name, artifact_path in cases:
            with self.subTest(job=job_name):
                upload = self.step(self.job(job_name), step_name)
                self.assertIn("if: always()", upload)
                self.assertIn("uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9", upload)
                self.assertIn("name: " + artifact_name, upload)
                if job_name == "upgrade":
                    self.assertIn("path: |", upload)
                    self.assertIn(".load-upgrade/from-*/mods.lock", upload)
                    self.assertIn(".load-upgrade/to-*/mods.lock", upload)
                else:
                    self.assertIn("path: " + artifact_path, upload)
                self.assertIn("retention-days: 90", upload)
                self.assertIn("include-hidden-files: true", upload)

    def test_upgrade_toggles_only_first_tag_and_uploads_base_report(self):
        job = self.job("upgrade")
        load_step = self.step(job, "Load a map from a previous release")
        self.assertIn("matrix.from == fromJSON(needs['upgrade-list'].outputs.matrix).from[0]", load_step)
        self.assertIn("--toggle-settings", load_step)
        self.assertIn("tests/load/upgrade.sh --from", load_step)

        artifact = self.step(job, "Keep the upgrade-base report")
        self.assertIn("if: always() && startsWith(matrix.from, 'v')", artifact)
        self.assertIn("name: upgrade-base-${{ matrix.from }}", artifact)
        self.assertIn(".load-upgrade/to-*/run-normal/script-output/razi-upgrade-base.json", artifact)
        self.assertIn("retention-days: 90", artifact)
        self.assertIn("include-hidden-files: true", artifact)


if __name__ == "__main__":
    main()
