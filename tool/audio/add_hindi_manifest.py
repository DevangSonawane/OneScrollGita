"""Adds the Hindi translation narration ("hi") to an existing app manifest.

  python3 -I tool/audio/add_hindi_manifest.py <manifest.json> <out_hi/hindi.json>

<manifest.json> is the live v2/manifest.json (download it first); it is
rewritten in place with "hi" next to "en". Every key must be a verse id the
manifest's English side already uses or covers, or nothing is written.
"""
import json
import pathlib
import sys

man_path, hi_path = map(pathlib.Path, sys.argv[1:3])
man = json.loads(man_path.read_text())
hi = json.loads(hi_path.read_text())
known = {e for t in man["en"].values() for e in t["entries"]} | set(man["en"])
bad = [k for k, t in hi.items() for e in [k, *t["entries"]] if e not in known]
if bad:
    sys.exit(f"unknown verse ids: {sorted(set(bad))}")
man["hi"] = {k: {f: t[f] for f in ("file", "entries", "ms", "bytes", "sha256")}
             for k, t in sorted(hi.items())}
man_path.write_text(json.dumps(man))
print(f"manifest: {len(man['sa'])} recitations, {len(man['en'])} English, "
      f"{len(man['hi'])} Hindi, {len(man.get('summaries', {}))} narrations")
