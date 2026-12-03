"""Find the first useful error in a failed Load job or its uploaded artifacts."""
from pathlib import Path
import re
import sys


ERROR = re.compile(r"Failed to load|(?:^|\s)Error\b|^error:|FAILED\b|__FUNIT__.*(?:FAILURE|ERROR)__", re.IGNORECASE)
TIMESTAMP = re.compile(r"^\ufeff?\d{4}-\d\d-\d\dT[\d:.]+Z ?")
GENERIC = re.compile(r"exit code \d+|^FAILED$", re.IGNORECASE)
TEXT_SUFFIXES = {".log", ".txt"}


def read_lines(path):
    try:
        return [TIMESTAMP.sub("", line).strip() for line in path.read_text(errors="replace").splitlines()]
    except OSError:
        return []


def from_job_log(lines):
    # Lines echoed from a step's script are marked with the color code [36;1m.
    lines = [line for line in lines if "[36;1m" not in line]
    for line in lines:
        if ERROR.search(line) and not GENERIC.search(line):
            return line
    for line in lines:
        if line.startswith("##[error]") and not GENERIC.search(line):
            return line.removeprefix("##[error]")
    return None


def text_files(path):
    if path.is_file():
        return [path] if path.suffix.lower() in TEXT_SUFFIXES else []
    if path.is_dir():
        return sorted(file for file in path.rglob("*") if file.is_file() and file.suffix.lower() in TEXT_SUFFIXES)
    return []


def _from_report_directory(root):
    found = []
    jobs = root / "failed-jobs.tsv"
    if jobs.is_file():
        for row in jobs.read_text(errors="replace").splitlines():
            job_id, separator, name = row.partition("\t")
            if not separator:
                continue
            line = from_job_log(read_lines(root / "job-logs" / f"{job_id}.log"))
            if line:
                found.append(f"{name}: {line[:500]}")
    if found:
        return found[:10]

    artifacts = root / "artifacts"
    for path in text_files(artifacts):
        line = next((candidate for candidate in read_lines(path) if ERROR.search(candidate)), None)
        if line:
            found.append(f"{path.relative_to(artifacts)}: {line[:500]}")
            break
    return found


def first_errors(paths):
    """Return useful first errors, preferring per-job logs over downloaded artifacts."""
    paths = [Path(path) for path in paths]
    for root in paths:
        if root.is_dir() and (root / "failed-jobs.tsv").is_file():
            return _from_report_directory(root)

    for root in paths:
        for path in text_files(root):
            line = from_job_log(read_lines(path))
            if line:
                label = path.name if root.is_file() else f"{root.name}/{path.relative_to(root)}"
                return [f"{label}: {line[:500]}"]
    return []


def main(argv):
    if len(argv) < 2:
        print("usage: first_error.py PATH [PATH ...]", file=sys.stderr)
        return 2
    print("\n".join(first_errors(argv[1:])))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
