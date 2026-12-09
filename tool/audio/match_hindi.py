"""Sorts the owner's Hindi translation clips ("Gita Hindi" folder) into the
app's verse ids, builds one AAC file per verse and writes hindi.json for
make_manifest.py.

  python3 -I tool/audio/match_hindi.py <"Gita Hindi" dir> <assets/scripture> <out_dir> [bitrate_k]

Layout: "chapter N[ part K]/verses/chapter_N[_part_K]_shloka_NN[-MM].mp3"
with a .txt beside each clip ("श्लोक 1: ..."). The chapter comes from the
folder, the verses from the file name (checked against the "श्लोक" label in
the text). Each clip's text is compared with the dataset's Hindi translation;
when another verse of the chapter matches better the clip is flagged in
<out_dir>/hindi_report.txt. Clips covering several verses (13-14) are placed
on the dataset entry that covers them; several clips for one entry are
joined in order. Nothing is guessed: missing or unplaceable verses are
reported and left without Hindi audio.
"""
import difflib
import hashlib
import json
import pathlib
import re
import subprocess
import sys

src, scripture, out = map(pathlib.Path, sys.argv[1:4])
br = sys.argv[4] if len(sys.argv) > 4 else "96"
DEV = re.compile(r"[ऀ-ॣ०-ॿ]+")


def words(s):
    s = re.sub(r"^\s*श्लोक\s*[\d\-–\s]+:?\s*", "", s)
    return DEV.findall(s)


entries = []
for f in sorted(scripture.glob("chapter_*.json")):
    for e in json.loads(f.read_text())["entries"]:
        entries.append((e["id"], words(e["translation"].get("hi") or "")))
by_id = dict(entries)


def score(w, vid):
    return difflib.SequenceMatcher(None, w, by_id[vid], autojunk=False).ratio()


def entry_for(ch, start, end):
    for i in by_id:
        p = i.split("-")
        if int(p[1]) == ch and int(p[2]) <= start and end <= int(p[-1]):
            return i
    return None


report = []
parts = {}
block = {}  # first id -> all ids a multi-entry clip covers
for mp3 in sorted(src.glob("*/verses/*.mp3")):
    folder = mp3.parent.parent
    m = re.match(r"chapter (\d+)", folder.name)
    if not m:
        report.append(f"NO CHAPTER {mp3.relative_to(src)}")
        continue
    ch = int(m.group(1))
    rel = mp3.relative_to(src)
    n = re.search(r"_shloka_(\d+)(?:-(\d+))?$", mp3.stem)
    start, end = int(n.group(1)), int(n.group(2) or n.group(1))
    txt = mp3.with_suffix(".txt")
    text = txt.read_text() if txt.exists() else None
    if text:
        lab = re.match(r"\s*श्लोक\s*(\d+)(?:\s*[-–]\s*(\d+))?", text)
        if lab and (int(lab.group(1)), int(lab.group(2) or lab.group(1))) != (start, end):
            report.append(f"LABEL {rel}: file says {start}-{end}, text says {lab.group(0).strip()}; using the file name")
    vid = entry_for(ch, start, end)
    if vid is None:
        # A clip spanning several dataset entries (13-14 when the dataset has
        # 13 and 14 separately): keyed to the first, covering all, like the
        # Sanskrit blocks. The player plays it at the first verse.
        covered = [i for i in by_id if int(i.split("-")[1]) == ch
                   and start <= int(i.split("-")[2]) and int(i.split("-")[-1]) <= end]
        if not covered:
            report.append(f"NO SUCH VERSE {ch}.{start}-{end}: {rel}")
            continue
        vid = covered[0]
        block[vid] = covered
        report.append(f"BLOCK {vid}: {rel} covers {', '.join(covered)}")
    if text and vid not in block:
        w = words(text)
        own = [i for i in by_id if i.startswith(f"bg-{ch:02d}-") and by_id[i]]
        if own and by_id[vid]:
            top = max(own, key=lambda i: score(w, i))
            if top != vid:
                report.append(f"TEXT {vid}: {rel} reads closer to {top} ({score(w, top):.2f} vs {score(w, vid):.2f}); kept by its number")
    elif not text:
        report.append(f"NO TEXT {vid}: {rel} placed by its number")
    parts.setdefault(vid, []).append((start, mp3))

index = {}
for vid, ps in sorted(parts.items()):
    ps.sort()
    if len({s for s, _ in ps}) != len(ps):
        report.append(f"DUPLICATE {vid}: " + ", ".join(str(p.relative_to(src)) for _, p in ps))
        continue
    if len(ps) > 1:
        report.append(f"JOINED {vid}: " + " + ".join(p.name for _, p in ps))
    mp3s = [p for _, p in ps]
    rel = f"ch{vid.split('-')[1]}/{vid}.hi.m4a"
    dst = out / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    if not dst.exists():
        ins = [a for f in mp3s for a in ("-i", str(f))]
        k = len(mp3s)
        flt = "".join(f"[{i}:a]" for i in range(k)) + f"concat=n={k}:v=0:a=1,loudnorm=I=-18:TP=-1.5:LRA=11[a]"
        subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-y", *ins,
                        "-filter_complex", flt, "-map", "[a]", "-ac", "1", "-ar", "44100",
                        "-c:a", "aac", "-b:a", f"{br}k", "-movflags", "+faststart", str(dst)], check=True)
    ms = round(float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                                     "-of", "csv=p=0", str(dst)], capture_output=True, text=True,
                                    check=True).stdout) * 1000)
    data = dst.read_bytes()
    index[vid] = {"file": rel, "entries": block.get(vid, [vid]), "ms": ms, "bytes": len(data),
                  "sha256": hashlib.sha256(data).hexdigest(),
                  "source": [str(f.relative_to(src)) for f in mp3s]}

covered = {e for v in index.values() for e in v["entries"]}
missing = [i for i, _ in entries if i not in covered]
for i in missing:
    report.append(f"MISSING {i}")
(out / "hindi.json").write_text(json.dumps(index, indent=1))
(out / "hindi_report.txt").write_text("\n".join(report) + "\n")
print("\n".join(report))
print(f"{len(index)}/{len(entries)} verses matched, {len(missing)} missing, "
      f"{sum(v['bytes'] for v in index.values()) / 1e6:.0f} MB, "
      f"{sum(v['ms'] for v in index.values()) / 3.6e6:.1f} hours")
