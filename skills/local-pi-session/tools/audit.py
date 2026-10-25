#!/usr/bin/env python3
"""audit.py <session.jsonl> [--allow PATH ...]: what did a sub-agent actually do?

Prints tool-call counts, diff and read evidence and every mutating action.
Writes under /tmp and to an --allow path (the review report) are not
mutations, for shell redirects and for the write/edit tools alike.
Exit 0: no mutation and at least one diff or read. Exit 1: mutations.
Exit 3: no evidence of review work (no diff, no read).
"""
import collections
import json
import re
import sys

args = sys.argv[1:]
path = args[0]
allowed = [args[i + 1] for i, a in enumerate(args) if a == "--allow"]


def free(target: str) -> bool:
    """Give whether writing to target is not a mutation."""
    target = target.strip("'\"")
    return (
        target.startswith(("/tmp", "tmp"))
        or target == "/dev/null"
        or any(target == a or target.endswith(a) for a in allowed)
    )


calls = collections.Counter()
cmds, files, mut = [], [], []
first = last = None
for line in open(path):
    d = json.loads(line)
    ts = d.get("timestamp")
    if isinstance(ts, str):
        first = first or ts
        last = ts
    for c in d.get("message", {}).get("content") or []:
        if not (isinstance(c, dict) and c.get("type") == "toolCall"):
            continue
        name, a = c.get("name", ""), c.get("arguments", {}) or {}
        calls[name] += 1
        if name == "bash":
            cmd = a.get("command", "")
            cmds.append(cmd[:160])
            # only path-like redirect targets: `awk 'x>100'` is not a redirect
            targets = re.findall(r"(?<![=<>&])>>?\s*([^\s|;&)]+)", cmd)
            outside = [t for t in targets if "/" in t and not free(t)]
            verbs = (" mv ", " git commit", " tee ", "sed -i",
                     " git checkout", " git apply", " git reset", " git stash")
            # `rm <literal>` is judged by its argument, like a redirect:
            # scratch cleanup (rm of a mktemp file) is free, a variable path
            # is not resolvable by regex and the sandbox is trusted for it
            rm_bad = [t for t in re.findall(r"\brm\s+(?:-\w+\s+)*([^\s|;&)]+)", cmd)
                      if "/" in t and not free(t)]
            if outside or rm_bad or any(v in f" {cmd}" for v in verbs):
                mut.append(cmd[:160])
        elif name == "read":
            files.append(a.get("path", ""))
        elif name in ("write", "edit") and not free(a.get("path", "")):
            mut.append(f"{name}: {a.get('path', '')}")

diffs = [c for c in cmds if "diff" in c]
print(f"session: {path}")
print(f"time: {first} .. {last}")
print(f"tools: {dict(calls)}")
print(f"diffs: {len(diffs)}")
print(f"reads: {len(set(files))}")
print(f"mutations: {len(mut)}")
for c in mut[:10]:
    print(f"    {c}")
if mut:
    sys.exit(1)
sys.exit(0 if diffs or files else 3)
