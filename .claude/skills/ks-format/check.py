#!/usr/bin/env python3
"""Check the .ks lines changed between a base commit and HEAD against formatting.md.

Usage: check.py [BASE]   (default origin/main). Only committed changes are seen.
"""
import re
import subprocess
import sys


def git(*args):
    return subprocess.check_output(["git", "-c", "core.quotepath=false", *args])


def added_lines(base):
    """Return {path: [line numbers added or changed since base]}."""
    diff = git("diff", "-U0", "--find-renames", "--no-color", "--no-ext-diff",
               "--no-textconv", "--src-prefix=a/", "--dst-prefix=b/",
               f"{base}...HEAD").decode("utf-8", "replace")
    changed, path, in_header = {}, None, False
    for line in diff.split("\n"):
        if line.startswith("diff --git "):
            path, in_header = None, True
        elif in_header and line.startswith("+++ b/"):
            name = line[6:].rstrip("\t\r")
            path = name if name.lower().endswith(".ks") else None
        elif line.startswith("@@"):
            in_header = False
            if path:
                start, count = re.match(r"@@ \S+ \+(\d+)(?:,(\d+))?", line).groups()
                first = int(start)
                changed.setdefault(path, []).extend(
                    range(first, first + int(count or 1)))
    return changed


def check_file(path, numbers):
    data = git("show", f"HEAD:{path}")
    lines = data.decode("utf-8-sig", "replace").replace("\r\n", "\n").split("\n")
    wanted = set(numbers)
    if 1 in wanted and data.startswith(b"\xef\xbb\xbf"):
        yield 1, "file starts with a byte order mark"
    try:
        data.decode("utf-8")
    except UnicodeDecodeError:
        yield 1, "file is not UTF-8"
    for n in sorted(wanted):
        line = lines[n - 1]
        indent = line[: len(line) - len(line.lstrip(" \t"))]
        if line.strip() and " " in indent:
            yield n, "indent with tabs, not spaces"
        if line != line.rstrip():
            yield n, "trailing spaces or tabs"
        if line.split("//")[0].strip() == "{":
            previous = next((p for p in reversed(lines[: n - 1]) if p.strip()), "")
            if not previous.split("//")[0].rstrip().endswith("gv_ext)"):
                yield n, "put '{' at the end of the line above"
        if path.startswith("Library/"):
            match = re.match(r"\s*(?:(?:global|local|declare)\s+)*function\s+(\w+)",
                             line, re.IGNORECASE)
            if match and not match[1].lower().startswith(("ff_", "hf_")):
                yield n, f"library function '{match[1]}' should start ff_ or hf_"


def escape(text):
    return text.replace("%", "%25").replace(":", "%3A").replace(",", "%2C")


def main():
    base = sys.argv[1] if len(sys.argv) > 1 else "origin/main"
    total = 0
    for path, numbers in added_lines(base).items():
        for n, message in check_file(path, numbers):
            total += 1
            # GitHub turns this form into a note on the line in the pull request.
            print(f"::error file={escape(path)},line={n}::{message}")
            print(f"{path}:{n}: {message}")
    print(f"{total} formatting problem(s)")
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main())
