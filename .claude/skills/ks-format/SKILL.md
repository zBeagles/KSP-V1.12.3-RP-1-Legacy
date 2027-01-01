---
name: ks-format
description: Check and fix the formatting of kOS (.ks) files. Use before committing or opening a pull request that changes .ks code, when reviewing such a pull request, or when its "ks format" check fails.
---

# kOS formatting

1. Read `formatting.md` in this folder. "My rules" overrides the inferred rules.
2. Commit the work, then run `python3 .claude/skills/ks-format/check.py origin/main`.
3. Fix what it reports, on the changed lines only. Do not reformat the rest of a file.
4. Read the diff (`git diff origin/main...HEAD -- '*.ks'`) for the rules the script cannot check.
5. Never change what the code does while fixing formatting.

When the rules change, update `formatting.md` and, for a mechanical rule, `check.py` in the same commit.
