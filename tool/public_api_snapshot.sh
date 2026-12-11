#!/usr/bin/env bash
# Lists public top-level declarations reachable from the package barrels.
# Respects `export 'x.dart' show A, B`.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="${1:-}"

python3 - "$OUT" <<'PY'
import re
import sys
from pathlib import Path

root = Path(".").resolve()
out_path = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] else None

entries = [
    "lib/lib/health_messenger_ui.dart",
    "lib/lib/health_messenger_client.dart",
    "lib/lib/health_messenger_push.dart",
    "lib/lib/health_messenger_client_testing.dart",
]

export_re = re.compile(
    r"""^export\s+(['\"])(.+?)\1(?:\s+show\s+([^;]+))?(?:\s+hide\s+([^;]+))?;?\s*$"""
)
decl_pats = [
    re.compile(r"^(?:abstract\s+)?class\s+([A-Z][A-Za-z0-9_]*)"),
    re.compile(r"^enum\s+([A-Z][A-Za-z0-9_]*)"),
    re.compile(r"^mixin\s+([A-Z][A-Za-z0-9_]*)"),
    re.compile(r"^extension\s+([A-Z][A-Za-z0-9_]*)"),
    re.compile(r"^typedef\s+([A-Z][A-Za-z0-9_]*)"),
    re.compile(r"^[A-Za-z_][A-Za-z0-9_<>?,\[\] ]*\s+([a-z][A-Za-z0-9_]*)\("),
]

# path -> allowed names or None (all)
allowed = {}
walked = set()
queue = [((root / e).resolve(), None) for e in entries]


def parse_names(raw):
    if not raw:
        return set()
    return {p.strip().split()[0] for p in raw.split(",") if p.strip()}


while queue:
    path, shows = queue.pop()
    if not path.exists():
        continue
    key = (path, None if shows is None else frozenset(shows))
    if key in walked:
        continue
    walked.add(key)

    if path not in allowed:
        allowed[path] = shows
    elif allowed[path] is None or shows is None:
        allowed[path] = None
    else:
        allowed[path] = set(allowed[path]) | set(shows)

    text = path.read_text(encoding="utf-8")
    for line in text.splitlines():
        m = export_re.match(line.strip())
        if not m:
            continue
        rel = m.group(2)
        if rel.startswith("package:"):
            continue
        show_names = parse_names(m.group(3))
        show_set = show_names if show_names else None
        hide_set = parse_names(m.group(4))
        if show_set is not None and hide_set:
            show_set = show_set - hide_set
        target = (path.parent / rel).resolve()
        try:
            target.relative_to(root)
        except ValueError:
            continue
        queue.append((target, show_set))

rows = [
    "# public API snapshot — regenerate with: ./tool/public_api_snapshot.sh tool/public_api.snapshot.txt",
    "# barrels: " + " ".join(entries),
]
for path in sorted(allowed):
    shows = allowed[path]
    rel = path.relative_to(root).as_posix()
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line or line[0].isspace():
            continue
        name = None
        for pat in decl_pats:
            m = pat.match(line)
            if m:
                name = m.group(1)
                break
        if not name or name.startswith("_"):
            continue
        if shows is not None and name not in shows:
            continue
        rows.append("%s|%s" % (rel, line))

body = [rows[0], rows[1]] + sorted(set(rows[2:]))
text = "\n".join(body) + "\n"
if out_path:
    Path(out_path).write_text(text, encoding="utf-8")
    print("Wrote %s (%d decls)" % (out_path, len(body) - 2))
else:
    sys.stdout.write(text)
PY
