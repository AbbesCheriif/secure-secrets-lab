#!/usr/bin/env python3
import json
import sys
from collections import Counter, defaultdict
from datetime import datetime, timezone
from pathlib import Path


def load_audit_log(path: str) -> list[dict]:
    entries = []
    with open(path) as f:
        for line in f:
            line = line.strip()
            if line:
                try:
                    entries.append(json.loads(line))
                except json.JSONDecodeError:
                    pass
    return entries


def parse_hour(entry: dict) -> str:
    ts = entry.get("time", "")
    try:
        dt = datetime.fromisoformat(ts.replace("Z", "+00:00"))
        return dt.strftime("%Y-%m-%d %H:00")
    except Exception:
        return "unknown"


def report(entries: list[dict]) -> None:
    path_counter: Counter = Counter()
    token_counter: Counter = Counter()
    auth_failures: Counter = Counter()
    requests_by_hour: Counter = Counter()

    for e in entries:
        path = e.get("request", {}).get("path", "-")
        accessor = e.get("auth", {}).get("accessor", "-")
        error = e.get("error", "")
        auth_method = e.get("auth", {}).get("display_name", "-")

        path_counter[path] += 1
        token_counter[accessor] += 1
        if error:
            auth_failures[auth_method] += 1
        requests_by_hour[parse_hour(e)] += 1

    print("=== Top 10 Secret Paths ===")
    for path, count in path_counter.most_common(10):
        print(f"  {count:6d}  {path}")

    print("\n=== Top 10 Client Tokens (by accessor) ===")
    for accessor, count in token_counter.most_common(10):
        print(f"  {count:6d}  {accessor}")

    print("\n=== Auth Failures by Method ===")
    for method, count in auth_failures.most_common():
        print(f"  {count:6d}  {method}")

    print("\n=== Requests by Hour ===")
    for hour in sorted(requests_by_hour.keys()):
        print(f"  {requests_by_hour[hour]:6d}  {hour}")


def main() -> None:
    log_path = sys.argv[1] if len(sys.argv) > 1 else "/vault/audit/audit.log"
    if not Path(log_path).exists():
        print(f"[ERROR] Audit log not found: {log_path}", file=sys.stderr)
        sys.exit(1)

    entries = load_audit_log(log_path)
    print(f"[INFO] Loaded {len(entries)} audit log entries from {log_path}\n")
    report(entries)


if __name__ == "__main__":
    main()
