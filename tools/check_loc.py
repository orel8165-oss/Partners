#!/usr/bin/env python3
"""Check the game text in data/loc/*.csv. Usage: python3 tools/check_loc.py"""
import csv
import re
import sys
from pathlib import Path

MAX_CHARS = 90  # two comfortable subtitle lines on a phone
bad, seen, count = [], set(), 0
for path in sorted((Path(__file__).resolve().parent.parent / "data/loc").glob("*.csv")):
    raw = path.read_bytes()
    if raw.startswith(b"\xef\xbb\xbf"):
        bad.append(f"{path.name} starts with a byte order mark")
    rows = list(csv.reader(raw.decode("utf-8").splitlines()))
    if rows[0] != ["keys", "he", "en", "_speaker", "_note"]:
        bad.append(f"{path.name} has the wrong header")
    for row in rows[1:]:
        if len(row) != 5:
            bad.append(f"{path.name}: {row[0]} has {len(row)} columns")
            continue
        key, he, en = row[:3]
        count += 1
        if key in seen or not re.fullmatch(r"[A-Z0-9_]+", key):
            bad.append(f"{key} is repeated or badly formed")
        seen.add(key)
        if not he.strip() or not en.strip():
            bad.append(f"{key} is missing a language")
        if not re.search("[\u05d0-\u05ea]", he) and key != "SET_LANG_EN":
            bad.append(f"{key} has no Hebrew letters")
        if re.search("[\u0591-\u05c7\u200e\u200f\u202a-\u202e]", he):
            bad.append(f"{key} contains vowel points or hidden direction marks")
        if sorted(re.findall(r"{\w+}", he)) != sorted(re.findall(r"{\w+}", en)):
            bad.append(f"{key} placeholders differ between languages")
        if max(len(he), len(en)) > MAX_CHARS:
            bad.append(f"{key} is too long for a subtitle ({len(he)} he, {len(en)} en)")
print(f"{count} lines checked")
for b in bad:
    print("PROBLEM:", b)
print("FAILED" if bad else "OK")
sys.exit(bool(bad))
