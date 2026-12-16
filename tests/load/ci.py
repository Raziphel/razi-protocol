"""Small, offline-testable decisions used by the Load and Release workflows."""
import json
import sys


def is_hotfix_push(event_name, ref, pull_requests):
    """A hotfix is a main-branch push whose associated pull request has the hotfix label."""
    if event_name != "push" or ref != "refs/heads/main":
        return False
    for pull_request in pull_requests if isinstance(pull_requests, list) else []:
        labels = pull_request.get("labels", []) if isinstance(pull_request, dict) else []
        if any(isinstance(label, dict) and label.get("name") == "hotfix" for label in labels):
            return True
    return False


def should_run_release_checks(event_name, ref, base_ref, is_hotfix):
    """Run optional-mod and upgrade loads on ordinary pushes to main, so the release gate waits for them."""
    return event_name == "push" and ref == "refs/heads/main" and not is_hotfix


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
        if any(job.get("status") != "completed" for job in hotfix_jobs):
            state = "pending"
        elif all(job.get("conclusion") == "success" for job in hotfix_jobs):
            state = "success"
        else:
            state = "failure"
        failed = [job.get("html_url") for job in hotfix_jobs if job.get("conclusion") not in (None, "success", "skipped")]
        return {"mode": "hotfix", "state": state, "failed_urls": [url for url in failed if url]}

    if run.get("status") != "completed":
        return {"mode": "full", "state": "pending", "failed_urls": []}

    failed_urls = []
    missing_groups = []
    failed = run.get("conclusion") != "success"
    required_groups = ["load, Factorio"]
    if hotfix_jobs:
        required_groups.append("load hotfix")
    else:
        required_groups.extend(["load with optional mods", "upgrade from"])

    for prefix in required_groups:
        group = [
            job for job in jobs
            if isinstance(job, dict) and isinstance(job.get("name"), str) and job["name"].startswith(prefix)
        ]
        if not group:
            failed = True
            missing_groups.append(prefix)
            continue
        for job in group:
            if job.get("conclusion") != "success":
                failed = True
                url = job.get("html_url")
                if url:
                    failed_urls.append(url)

    if failed:
        if run.get("url") and (missing_groups or not failed_urls):
            failed_urls.append(run["url"])
        return {"mode": "full", "state": "failure", "failed_urls": list(dict.fromkeys(failed_urls))}
    return {"mode": "full", "state": "success", "failed_urls": []}


def main(argv):
    if len(argv) == 4 and argv[1] == "hotfix":
        pull_requests = json.load(sys.stdin)
        print(str(is_hotfix_push(argv[2], argv[3], pull_requests)).lower())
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
    print("usage: ci.py hotfix EVENT REF | release-checks EVENT REF BASE_REF HOTFIX | gate-decision [--full]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
