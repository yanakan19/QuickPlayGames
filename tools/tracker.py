#!/usr/bin/env python3
"""Check docs/TRACKER.md and docs/tracker/*.md.

    python3 tools/tracker.py              check, then count entries by status
    python3 tools/tracker.py open         list everything not finished
    python3 tools/tracker.py next GAME    print the next free ID
"""

import collections
import pathlib
import re
import sys

DOCS = pathlib.Path(__file__).resolve().parent.parent / "docs"
STATUSES = ("Done", "Partly", "In progress", "Queued", "Dropped", "Superseded")
FIELDS = ("Asked", "Did", "Version")
HEAD = re.compile(r"^### ([A-Z]+)-(\d{3}) · (.+) · (.+)$")

# The example entry sits in a code block, so code blocks are left out.
index = re.sub(r"^```.*?^```", "", (DOCS / "TRACKER.md").read_text(), flags=re.M | re.S)
entries, errors, prefixes = {}, [], {}

for path in sorted((DOCS / "tracker").glob("*.md")):
    text = path.read_text()
    title = re.match(r"# .+ \(([A-Z]+)\)\n", text)
    if not title:
        errors.append(f"{path.name}: the first line must be '# Name (PREFIX)'")
        continue
    prefix = title[1]
    if prefix in prefixes:
        errors.append(f"{path.name}: {prefix} is already used by {prefixes[prefix]}")
    prefixes[prefix] = path.name
    if f"(tracker/{path.name})" not in index or f"`{prefix}`" not in index:
        errors.append(f"{path.name}: not listed in TRACKER.md with `{prefix}`")
    for block in re.split(r"^(?=### )", text, flags=re.M)[1:]:
        line = block.split("\n", 1)[0]
        head = HEAD.match(line)
        if not head:
            errors.append(f"{path.name}: cannot read '{line}'")
            continue
        name = f"{head[1]}-{head[2]}"
        status = head[4]
        if head[1] != prefix:
            errors.append(f"{name}: belongs in another file")
        if name in entries:
            errors.append(f"{name}: used twice")
        kind = "Superseded" if re.fullmatch(r"Superseded by [A-Z]+-\d{3}", status) else status
        if kind not in STATUSES or status == "Superseded":
            errors.append(f"{name}: unknown status '{status}'")
        for field in FIELDS:
            if f"\n- {field}: " not in block:
                errors.append(f"{name}: no '{field}' line")
        entries[name] = (kind, head[3])
    for name in re.findall(r"\b[A-Z]+-\d{3}\b", text):
        entries.setdefault("refs", []).append((path.name, name))

refs = entries.pop("refs", [])
refs += [("TRACKER.md", name) for name in re.findall(r"\b[A-Z]+-\d{3}\b", index)]
errors += [f"{where}: {name} does not exist" for where, name in refs if name not in entries]
errors += [
    f"TRACKER.md: links to missing {name}"
    for name in re.findall(r"\(tracker/([\w-]+\.md)\)", index)
    if name not in prefixes.values()
]

command = sys.argv[1] if len(sys.argv) > 1 else ""
if command == "next":
    prefix = sys.argv[2].upper()
    if prefix not in prefixes:
        sys.exit(f"Unknown prefix. Use one of: {', '.join(sorted(prefixes))}")
    used = [int(name[-3:]) for name in entries if name.startswith(prefix + "-")]
    print(f"{prefix}-{max(used, default=0) + 1:03d}")
    sys.exit()
if command == "open":
    for name, (status, title) in entries.items():
        if status in ("Partly", "In progress", "Queued"):
            print(f"{status:12} {name:11} {title}")

for error in errors:
    print("FAIL ", error)
counts = collections.Counter(status for status, _ in entries.values())
print(f"{len(entries)} entries:", ", ".join(f"{s} {counts[s]}" for s in STATUSES))
sys.exit(1 if errors else 0)
