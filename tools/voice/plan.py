#!/usr/bin/env python3
"""Lists what still has to be recorded, as prompts ready for ElevenLabs. Usage: python3 tools/voice/plan.py [chapter] [speaker]

One prompt holds lines of one speaker, one line each, up to about 350 characters. Every character costs one credit.
Without a speaker it prints only the totals. Lines that already have a file are left out.
"""
import collections, csv, pathlib, sys
root = pathlib.Path(__file__).resolve().parent.parent.parent
done = {p.stem for p in (root / "game/assets/voice/he").glob("*.ogg")}
chapter, speaker = (sys.argv[1:] + [None, None])[:2]
total, lines = collections.Counter(), collections.Counter()
groups = []
for path in sorted((root / "data/loc").glob("*.csv")):
    if chapter and path.stem != chapter:
        continue
    for r in csv.DictReader(open(path, encoding="utf-8")):
        who = r["_speaker"]
        if not who or r["keys"] in done:
            continue
        if "{" in r["he"]:
            print("PLACEHOLDER, one recording per value:", r["keys"])
            continue
        total[who] += len(r["he"]) + 1
        lines[who] += 1
        if who == speaker:
            if not groups or sum(len(t) + 1 for _, t, _ in groups[-1]) + len(r["he"]) > 350:
                groups.append([])
            groups[-1].append((r["keys"], r["he"], r["_note"]))
if speaker:
    for g in groups:
        print("\n== " + " ".join(k for k, _, _ in g))
        print("\n".join(t for _, t, _ in g))
        for k, _, n in g:
            if n:
                print(f"   note {k}: {n}")
else:
    for who, n in total.most_common():
        print(f"{who:20} {lines[who]:4} lines {n:6} credits")
    print(f"{'TOTAL':20} {sum(lines.values()):4} lines {sum(total.values()):6} credits")
