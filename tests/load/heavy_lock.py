#!/usr/bin/env python3
"""Run a command while holding the machine-wide Factorio load lock."""
from datetime import datetime, timezone
import fcntl
import os
from pathlib import Path
import subprocess
import sys
import time


LOCK_PATH = Path("/tmp/factorio-sandbox-heavy.lock")


def owner_description(lock_file):
    lock_file.seek(0)
    record = lock_file.readline().strip()
    fields = record.split("|", 2)
    if len(fields) == 3:
        return f"{fields[2]} (pid {fields[0]})"
    return record or "an owner that has not written its label yet"


def run(label, command):
    if os.environ.get("SANDBOX_HEAVY") == "off" or "SANDBOX_HEAVY_HELD" in os.environ:
        return subprocess.call(command)

    with LOCK_PATH.open("a+", encoding="utf-8") as lock_file:
        try:
            fcntl.flock(lock_file.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            owner = owner_description(lock_file)
            for _ in range(10):
                if owner:
                    break
                time.sleep(0.01)
                owner = owner_description(lock_file)
            print(f"waiting for the heavy lock held by {owner}", file=sys.stderr, flush=True)
            fcntl.flock(lock_file.fileno(), fcntl.LOCK_EX)

        lock_file.seek(0)
        lock_file.truncate()
        timestamp = datetime.now(timezone.utc).isoformat(timespec="seconds")
        lock_file.write(f"{os.getpid()}|{timestamp}|{label}\n")
        lock_file.flush()
        child_env = os.environ.copy()
        child_env["SANDBOX_HEAVY_HELD"] = str(os.getpid())
        try:
            return subprocess.call(command, env=child_env)
        finally:
            fcntl.flock(lock_file.fileno(), fcntl.LOCK_UN)


def main(argv):
    if len(argv) < 3 or argv[1] != "--" or not argv[2:]:
        print("usage: heavy_lock.py <label> -- <command...>", file=sys.stderr)
        return 2
    return run(argv[0], argv[2:])


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
