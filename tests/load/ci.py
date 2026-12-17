"""Small, offline-testable decisions used by the Load and Release workflows."""
import json
import re
import sys


def github_glob_match(pattern, path):
    """Match the subset of GitHub Actions path-filter glob syntax used by Load."""
    if not isinstance(pattern, str) or not isinstance(path, str):
        return False

    expression = []
    index = 0
    while index < len(pattern):
        character = pattern[index]
        if character == "*":
            if index + 1 < len(pattern) and pattern[index + 1] == "*":
                expression.append(".*")
                index += 2
            else:
                expression.append("[^/]*")
                index += 1
        elif character == "?":
            expression.append("[^/]")
            index += 1
        else:
            expression.append(re.escape(character))
            index += 1
    return re.fullmatch("".join(expression), path) is not None


def _paths_for_event(load_yml_text, event):
    paths = []
    in_on = False
    current_event = None
    paths_indent = None
    list_indent = None

    for line in load_yml_text.splitlines():
        content = line.lstrip(" ")
        indent = len(line) - len(content)
        if not content or content.startswith("#"):
            continue

        if indent == 0:
            in_on = bool(re.fullmatch(r"on:\s*(?:#.*)?", content))
            current_event = None
            paths_indent = None
            list_indent = None
            continue
        if not in_on:
            continue

        if indent == 2:
            match = re.fullmatch(r"(pull_request|push):\s*(?:#.*)?", content)
            current_event = match.group(1) if match else None
            paths_indent = None
            list_indent = None
            continue
        if current_event != event:
            continue

        if indent == 4:
            if re.fullmatch(r"paths:\s*(?:#.*)?", content):
                paths_indent = indent
                list_indent = None
            else:
                paths_indent = None
                list_indent = None
            continue
        if paths_indent is None or indent <= paths_indent:
            continue

        if content.startswith("- "):
            if list_indent is None:
                list_indent = indent
            if indent != list_indent:
                continue
            value = content[2:].strip()
            if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
                value = value[1:-1]
            paths.append(value)

    return paths


def watched_paths(load_yml_text):
    """Read and cross-check the pull-request and push Load path filters."""
    pull_request_paths = _paths_for_event(load_yml_text, "pull_request")
    push_paths = _paths_for_event(load_yml_text, "push")
    if not pull_request_paths or not push_paths or pull_request_paths != push_paths:
        raise ValueError("Load pull_request and push paths must be non-empty and identical")
    return pull_request_paths


def changes_watched(compare, patterns):
    """Return whether a GitHub compare response changes a path watched by Load."""
    if not isinstance(compare, dict):
        return "unknown"
    if "status" in compare and compare["status"] not in ("ahead", "identical"):
        return "unknown"
    if not isinstance(compare.get("files"), list) or len(compare["files"]) >= 300:
        return "unknown"

    for changed_file in compare["files"]:
        if not isinstance(changed_file, dict):
            continue
        paths = [changed_file.get("filename"), changed_file.get("previous_filename")]
        for path in paths:
            if isinstance(path, str) and any(github_glob_match(pattern, path) for pattern in patterns):
                return "yes"
    return "no"


def earlier_gate(compare, patterns):
    """Choose whether an earlier Load on main can satisfy this commit's release gate."""
    if not isinstance(compare, dict):
        return "wait-unknown"
    if compare.get("status") not in ("ahead", "identical"):
        return "--full"

    watched = changes_watched(compare, patterns)
    if watched == "no":
        return ""
    if watched == "yes":
        return "wait"
    return "wait-unknown"


def is_hotfix_push(event_name, ref, context):
    """Decide whether a main push can use the quick hotfix Load path."""
    if event_name != "push" or ref != "refs/heads/main":
        return False, "not a push to main"

    context = context if isinstance(context, dict) else {}
    pull_requests = context.get("pull_requests")
    merged_prs = []
    for pull_request in pull_requests if isinstance(pull_requests, list) else []:
        if not isinstance(pull_request, dict):
            continue
        base = pull_request.get("base")
        if (isinstance(base, dict) and base.get("ref") == "main" and pull_request.get("merged_at")):
            merged_prs.append(pull_request)
    if not merged_prs:
        return False, "no merged pull request into main"

    def head_ref(pull_request):
        head = pull_request.get("head")
        value = head.get("ref") if isinstance(head, dict) else None
        return value if isinstance(value, str) and value else "unknown"

    def has_hotfix_label(pull_request):
        labels = pull_request.get("labels")
        return isinstance(labels, list) and any(
            isinstance(label, dict) and label.get("name") == "hotfix" for label in labels
        )

    candidates = [
        pull_request for pull_request in merged_prs
        if has_hotfix_label(pull_request) or head_ref(pull_request) not in ("unknown", "dev", "canary")
    ]
    if not candidates:
        return False, f"ordinary release from {head_ref(merged_prs[0])}"

    candidate_head = head_ref(candidates[0])
    portal_version = context.get("portal_version")
    portal_version = portal_version.strip() if isinstance(portal_version, str) else ""
    last_tag = context.get("last_tag")
    last_tag = last_tag.strip() if isinstance(last_tag, str) else ""
    if not portal_version or not last_tag or last_tag != f"v{portal_version}":
        return False, (
            f"last tag {last_tag or 'null'} is not the portal version {portal_version or 'null'}"
        )

    pull_request_numbers = {
        str(pull_request["number"])
        for pull_request in merged_prs
        if pull_request.get("number") is not None
    }
    subjects = context.get("merge_subjects")
    if isinstance(subjects, list):
        for subject in subjects:
            if not isinstance(subject, str):
                continue
            match = re.match(r"^Merge pull request #(\d+) from [^/\s]+/(?:dev|canary)(?:\s|$)", subject)
            if match and match.group(1) not in pull_request_numbers:
                return False, f"release line #{match.group(1)} merged since {last_tag}"

    changed_files = context.get("changed_files")
    if isinstance(changed_files, list):
        for path in changed_files:
            if isinstance(path, str) and path.startswith(("prototypes/compatibility/", "scripts/compatibility/")):
                return False, f"compatibility files changed: {path}"

    return True, f"hotfix from {candidate_head}"


def should_run_release_checks(event_name, ref, base_ref, is_hotfix):
    """Run optional-mod and upgrade loads on ordinary pushes to main, so the release gate waits for them."""
    return event_name == "push" and ref == "refs/heads/main" and not is_hotfix


def _result(mode, state, failed_urls, cancelled, run):
    return {
        "mode": mode,
        "state": state,
        "failed_urls": list(dict.fromkeys(url for url in failed_urls if url)),
        "cancelled": cancelled,
        "run_id": run.get("databaseId"),
    }


def _was_cancelled(run, relevant_jobs):
    if run.get("conclusion") == "cancelled":
        return True
    return (
        any(job.get("conclusion") == "cancelled" for job in relevant_jobs)
        and not any(job.get("conclusion") == "failure" for job in relevant_jobs)
    )


def gate_decision(run, jobs, full_only=False):
    """Return which part of a Load run the release gate must wait for and its current result.

    full_only: the run belongs to an earlier commit, so wait for its completed full Load result.
    """
    run = run if isinstance(run, dict) else {}
    jobs = jobs if isinstance(jobs, list) else []
    hotfix_jobs = [
        job for job in jobs
        if isinstance(job, dict) and job.get("name") == "load hotfix" and job.get("conclusion") != "skipped"
    ]
    if hotfix_jobs and not full_only:
        if all(
            job.get("status") == "completed" and job.get("conclusion") == "success"
            for job in hotfix_jobs
        ):
            return _result("hotfix", "success", [], False, run)
        failed = [
            job.get("html_url") for job in hotfix_jobs
            if job.get("conclusion") not in (None, "success", "skipped")
        ]
        cancelled = _was_cancelled(run, hotfix_jobs)
        if cancelled:
            state = "failure"
        elif any(job.get("status") != "completed" for job in hotfix_jobs):
            state = "pending"
        elif all(job.get("conclusion") == "success" for job in hotfix_jobs):
            state = "success"
        else:
            state = "failure"
        if run.get("conclusion") == "cancelled" and not failed:
            failed.append(run.get("url"))
        return _result("hotfix", state, failed, cancelled, run)

    required_groups = ["load, Factorio"]
    if hotfix_jobs:
        required_groups.append("load hotfix")
    else:
        required_groups.extend(["load with optional mods", "upgrade from"])

    required_jobs = []
    missing_groups = []
    for prefix in required_groups:
        group = [
            job for job in jobs
            if isinstance(job, dict) and isinstance(job.get("name"), str) and job["name"].startswith(prefix)
        ]
        if not group:
            missing_groups.append(prefix)
        required_jobs.extend(group)

    cancelled = _was_cancelled(run, required_jobs)
    if run.get("status") != "completed":
        state = "failure" if cancelled else "pending"
        failed = [job.get("html_url") for job in required_jobs if job.get("conclusion") == "cancelled"]
        if run.get("conclusion") == "cancelled":
            failed.append(run.get("url"))
        return _result("full", state, failed, cancelled, run)

    failed_urls = []
    failed = run.get("conclusion") != "success"
    for prefix in required_groups:
        group = [
            job for job in jobs
            if isinstance(job, dict) and isinstance(job.get("name"), str) and job["name"].startswith(prefix)
        ]
        if not group:
            failed = True
            continue
        for job in group:
            if job.get("conclusion") != "success":
                failed = True
                failed_urls.append(job.get("html_url"))

    if failed:
        if run.get("url") and (missing_groups or not any(failed_urls)):
            failed_urls.append(run["url"])
        return _result("full", "failure", failed_urls, cancelled, run)
    return _result("full", "success", [], cancelled, run)


def main(argv):
    if len(argv) == 4 and argv[1] == "hotfix":
        context = json.load(sys.stdin)
        hotfix, reason = is_hotfix_push(argv[2], argv[3], context)
        json.dump({"hotfix": hotfix, "reason": reason}, sys.stdout, separators=(",", ":"))
        sys.stdout.write("\n")
        return 0
    if len(argv) == 3 and argv[1] == "changes-watched":
        try:
            compare = json.load(sys.stdin)
            with open(argv[2], encoding="utf-8") as load_yml:
                patterns = watched_paths(load_yml.read())
            result = changes_watched(compare, patterns)
        except (OSError, ValueError, json.JSONDecodeError):
            result = "unknown"
        print(result)
        return 0
    if len(argv) == 3 and argv[1] == "earlier-gate":
        try:
            compare = json.load(sys.stdin)
            with open(argv[2], encoding="utf-8") as load_yml:
                patterns = watched_paths(load_yml.read())
            result = earlier_gate(compare, patterns)
        except (OSError, ValueError, json.JSONDecodeError):
            result = "wait-unknown"
        print(result)
        return 0
    if len(argv) == 6 and argv[1] == "release-checks":
        print(str(should_run_release_checks(argv[2], argv[3], argv[4], argv[5].lower() == "true")).lower())
        return 0
    if len(argv) in (2, 3) and argv[1] == "gate-decision" and argv[2:] in ([], ["--full"]):
        payload = json.load(sys.stdin)
        decision = gate_decision(payload.get("run"), payload.get("jobs"), full_only=argv[2:] == ["--full"])
        json.dump(decision, sys.stdout, separators=(",", ":"))
        sys.stdout.write("\n")
        return 0
    print(
        "usage: ci.py hotfix EVENT REF | changes-watched LOAD_YML | earlier-gate LOAD_YML | "
        "release-checks EVENT REF BASE_REF HOTFIX | gate-decision [--full]",
        file=sys.stderr,
    )
    return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
