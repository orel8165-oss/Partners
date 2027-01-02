#!/usr/bin/env python3
"""Turns data/story/play/ch*.txt into the playable missions (game/story/ch*.json) and their text (data/loc/ch*.csv).

  == 1.1 | Hebrew title | English title | Hebrew date | English date      starts a mission
  scene PLACE rain=0 car=suv:6b5a44,-306,30,180 who=ethan : ethan@-315,70,180 maya@desk:sit guard@g1>g2
  go|use|find|drive|chase|puzzle|quiz|choice|say|talk|after|wide|card|wait|fx
  Texts follow a | in pairs, Hebrew then English: the objective, then the button.
  Indented lines are spoken: "ethan(phone): Hebrew | English", or "3-7" for lines 3 to 7 of this mission's script in docs/scripts,
  or "1.6:10" for another mission's. [house=0] in front makes a line, and ?house=0 a whole step, depend on a remembered choice.
Long lines are cut at the ends of sentences, so that each piece fits a subtitle."""
import csv, hashlib, json, pathlib, re, sys
ROOT = pathlib.Path(__file__).resolve().parent.parent
MAX = 90
# id: name in English and Hebrew
WHO = {"ethan": ("Ethan", "איתן"), "noah": ("Noah", "נואה"), "samuel": ("Samuel", "סמואל"), "samuel49": ("Samuel", "סמואל"), "marcus": ("Marcus", "מרקוס"), "victoria": ("Victoria", "ויקטוריה"),
       "daniel": ("Daniel", "דניאל"), "maya": ("Maya", "מאיה"), "julian": ("Julian", "ג'וליאן"), "owen": ("Owen", "אוון"), "isla": ("Isla", "איילה"), "oyelaran": ("Mr. Oyelaran", "מר אויילארן"),
       "adeyemi": ("Mrs. Adeyemi", "גברת אדיימי"), "nurse": ("Nurse", "אחות"), "guard": ("Guard", "שומר"), "leader": ("Team leader", "ראש הצוות"), "tech": ("Technician", "טכנאית"), "queue": ("Man in line", "איש בתור"),
       "pram": ("Woman", "אישה"), "oldman": ("Old man", "האיש הזקן"), "teen": ("Teenager", "נער"), "control": ("Control", "מוקד"), "calm": ("Calm voice", "קול רגוע"), "caller": ("Caller", "הקול בטלפון"),
       "both": ("Both brothers", "שניהם"), "driver": ("Driver", "נהג")}
DOC = {"MRS. ADEYEMI": "adeyemi", "MR. OYELARAN": "oyelaran", "TEAM LEAD": "leader", "CALM VOICE": "calm", "CALLER": "caller", "WOMAN": "pram", "TEENAGER": "teen", "TECHNICIAN": "tech",
       "OLD MAN": "oldman", "MAN IN LINE": "queue", "THE ONE WHO KEEPS IT": "keeper", "THE ONE WHO LEAVES": "leaver"}
NOTE = {"radio": "radio", "into radio": "radio", "phone": "phone", "on the phone": "phone", "whisper": "whisper", "whispers": "whisper", "recording": "recording", "film": "film", "on film": "film", "muffled": "muffled", "speakers": "loudspeakers", "over the speakers": "loudspeakers"}


def scripts():
    out = {}
    for n in range(1, 6):
        both = []
        for d in ("docs/scripts/he", "docs/scripts"):
            m, got = None, {}
            for l in open(ROOT / d / f"chapter-{n}.md", encoding="utf-8"):
                if (h := re.match(r"## (\d\.\d)", l)):
                    m = h[1]; got[m] = []
                if (h := re.match(r"\*\*([^*\[]+?):?\*\*(.*)", l)) and m:
                    notes = re.findall(r"\*\(([^)]*)\)\*", h[2])
                    text = re.sub(r"\s+", " ", re.sub(r"\*\([^)]*\)\*", " ", h[2]).replace("*", "")).strip()
                    got[m].append((h[1], text, notes))
            both.append(got)
        for m in both[0]:
            assert len(both[0][m]) == len(both[1][m]), m
            out[m] = [(DOC.get(e[0], e[0].lower()), h[1], e[1], " ".join(NOTE[x.lower()] for x in e[2] if x.lower() in NOTE)) for h, e in zip(both[0][m], both[1][m])]
    return out


SCRIPT = scripts()


def cut(text, n):
    """The best way to cut a text in n pieces, or None when they do not fit."""
    atoms = re.findall(r".+?(?:[.?!…]+[\"”]?(?=\s|$)|,(?=\s)|$)\s*", text)
    best = None
    def go(k, left, parts):
        nonlocal best
        if left == 1:
            parts = parts + ["".join(atoms[k:]).strip()]
            if all(parts) and max(map(len, parts)) <= MAX:
                cost = sum(25 * p.endswith(",") for p in parts) + max(map(len, parts)) - min(map(len, parts)) * .5
                if best is None or cost < best[0]:
                    best = (cost, parts)
            return
        for e in range(k + 1, len(atoms) - left + 2):
            p = "".join(atoms[k:e]).strip()
            if len(p) > MAX:
                break
            go(e, left - 1, parts + [p])
    go(0, n, [])
    return best and best[1]


def pieces(he, en):
    for n in range(1, 9):
        a, b = cut(he, n), cut(en, n)
        if a and b:
            return list(zip(a, b))
    sys.exit(f"cannot cut: {he} | {en}")


class Chapter:
    def __init__(s, n):
        s.n, s.rows, s.seen, s.speakers, s.missions, s.chars = n, [], {}, {}, [], 0
        s.m = None

    def key(s, he, en, who="", note="", kind="S"):
        k = f"{kind}{s.m['id'].replace('.', '_')}_" + hashlib.sha1(f"{who}|{he}|{en}|{note}".encode()).hexdigest()[:6].upper()
        if k not in s.seen:
            s.seen[k] = 1
            s.rows.append([k, he, en, WHO[who][0] if who else "", note])
            if who:
                s.speakers[k] = who
                s.chars += len(he)
        return k

    def line(s, t):
        cond = ""
        if t.startswith("["):
            cond, t = t[1:].split("]", 1); t = t.strip()
        out = []
        if t.startswith("{"):
            out = [t[1:-1].split()]
        elif (h := re.fullmatch(r"(?:(\d\.\d):)?(\d+)(?:-(\d+))?((?:\s+\w+>\w+)*)", t)):
            m, a = h[1] or s.m["id"], int(h[2])
            for who, he, en, note in SCRIPT[m][a - 1:int(h[3] or a)]:
                who = dict(x.split(">") for x in h[4].split()).get(who, who)
                for x, y in pieces(he, en):
                    out.append(s.key(x, y, who, note))
        else:
            h = re.fullmatch(r"(\w+)(?:\(([^)]*)\))?: (.+?) \| (.+)", t)
            if h and h[1] == "msg":
                return s.line(("[" + cond + "] " if cond else "") + "{title STORY_2314 " + s.key(h[3], h[4], kind="M") + "}")
            if not h or h[1] not in WHO:
                sys.exit(f"{s.m['id']}: bad line: {t}")
            for x, y in pieces(h[3], h[4]):
                out.append(s.key(x, y, h[1], h[2] or ""))
        return [({"if": cond, "fx" if isinstance(x, list) else "key": x} if cond else x) for x in out]

    def text(s, parts, k, kind):
        return s.key(parts[k], parts[k + 1], kind=kind) if len(parts) > k + 1 and parts[k] else None


def value(v):
    try:
        return int(v)
    except ValueError:
        try:
            return float(v)
        except ValueError:
            return v


def compile_chapter(path):
    c = Chapter(int(path.stem[-1]))
    steps, talk, mode, sub = [], [], None, None
    for raw in path.read_text(encoding="utf-8").splitlines():
        if not raw.strip() or raw.lstrip().startswith("#"):
            continue
        if raw.startswith("== "):
            i, *x = [p.strip() for p in raw[3:].split("|")]
            steps = []
            c.m = {"id": i, "steps": steps}
            c.missions.append(c.m)
            k = "STORY_M_" + i.replace(".", "_")
            c.rows.append([k, x[0], x[1], "", "Mission title"])
            c.m["title"] = k
            c.m["when"] = c.key(x[2], x[3], kind="W")
            first = True
            continue
        if raw[0] in " \t":
            t = raw.strip()
            if mode["t"] == "find" and t.startswith("@"):
                sub = {"at": t[1:], "lines": []}; mode["spots"].append(sub)
            elif mode["t"] in ("choice", "quiz") and t.startswith("- "):
                o = ""
                if (h := re.search(r" \{(.+)\}$", t)):
                    o = h[1]; t = t[:h.start()]
                a, b = t[2:].split(" | ")
                sub = {"key": c.key(a.strip(), b.strip(), kind="C"), "lines": []}
                if o:
                    sub["open"] = o
                mode["options"].append(sub)
            elif mode["t"] == "puzzle" and t.startswith("- "):
                a, b = t[2:].split(" | ")
                mode["items"].append(c.key(a.strip(), b.strip(), kind="P"))
            elif mode["t"] == "puzzle" and t.startswith("! "):
                mode["slip"] += c.line(t[2:])
            elif mode["t"] == "talk":
                talk += c.line(t)
            elif mode["t"] == "after":
                steps[-1].setdefault("after", []).extend(c.line(t))
            elif mode["t"] in ("find", "choice", "quiz"):
                sub["lines"] += c.line(t)
            else:
                mode["lines"] += c.line(t)
            continue
        cond = ""
        if raw.startswith("?"):
            cond, raw = raw[1:].split(" ", 1)
        head, *texts = [p.strip() for p in raw.split(" | ")]
        cast = ""
        if head.startswith("scene"):
            head, cast = head.split(" : ") if " : " in head else (head, "")
        w = head.split()
        t = w[0]
        if t in ("talk", "after"):
            mode = {"t": t}; continue
        e = {"t": t, "lines": []}
        if cond:
            e["if"] = cond
        pos = [x for x in w[1:] if not re.match(r"^\w+=", x)]
        e.update({a: value(b) for a, b in (x.split("=", 1) for x in w[1:] if re.match(r"^\w+=", x))})
        if t == "fx":
            e["do"] = [x.split() for x in head[3:].split(";")]
        elif t == "scene":
            e["place"] = pos[0]
            e.update({p: True for p in pos[1:]})
            e.setdefault("who", "ethan")
            need = {pos[0]}
            e["cast"], e["guards"] = [], []
            for x in cast.split():
                who, at = x.split("@")
                need |= {p.split(".")[0] for p in re.split("[>:]", at) if re.match(r"^[a-z_]\w*\.\w", p)}
                if who in ("guard", "eye") or ">" in at:
                    at, *o = at.split("~")
                    g = {"stops": at.split(">")}
                    if who == "eye":
                        g["eye"] = True
                        if o: g["sweep"] = float(o[0])
                        if o[1:]: g["reach"] = float(o[1])
                    else:
                        g["who"] = who
                        if o: g["reach"] = float(o[0])
                    e["guards"].append(g)
                    continue
                d = {"who": "guard" if who == "officer" else who}
                if "?" in at:
                    at, d["if"] = at.split("?")
                at, *clip = at.split(":")
                d["at"] = at
                if clip: d["clip"] = clip[0]
                e["cast"].append(d)
            e["places"] = sorted(need - {"street"})
            if "car" in e:
                k, r = e["car"].split(":"); r = r.split(",")
                e["car"] = [k, r[0]] + [float(x) for x in r[1:]]
            if first:
                e["title"] = True; first = False
        elif t in ("go", "use", "find", "drive"):
            if t != "drive":
                e["who"] = pos.pop(0)
            else:
                e["who"] = "ethan"
            if t == "find":
                e["spots"] = []
            else:
                e["at"] = pos[0]
            o = c.text(texts, 0, "O")
            if o: e["obj"] = o
            if t in ("use", "find"):
                e["verb"] = c.text(texts, 2, "V") or sys.exit(f"no button: {raw}")
        elif t == "chase":
            e["kind"] = pos[0]; e.setdefault("mode", "catch"); e["path"] = e["path"].split(">")
            e.setdefault("who", "ethan")
            e["roads"] = "roads" in pos
            e["obj"] = c.text(texts, 0, "O")
            if "paint" in e: e["paint"] = str(e["paint"])
        elif t == "puzzle":
            e["kind"] = pos[0]; e["items"] = []; e["slip"] = []; e["title"] = c.text(texts, 0, "P")
        elif t in ("choice", "quiz"):
            e["options"] = []; e.setdefault("who", "ethan"); e.setdefault("right", 0)
            if t == "choice": e["choice"] = pos[0]
        elif t == "wide":
            e["look"] = pos[0]; e["cam"] = [float(x) for x in str(e["cam"]).split(",")]
        elif t == "card":
            e["title"] = c.text(texts, 0, "T"); e["sub"] = c.text(texts, 2, "T")
        elif t == "wait":
            e["secs"] = float(pos[0])
        elif t != "say":
            sys.exit(f"unknown: {raw}")
        if t not in ("fx", "scene") and talk:
            e["lines"] = talk + e["lines"]; talk = []
        if t in ("fx", "scene"):
            del e["lines"]
        steps.append(e)
        mode, sub = e, None
    json.dump({"missions": c.missions, "speakers": c.speakers}, open(ROOT / f"game/story/ch{c.n}.json", "w", encoding="utf-8"), ensure_ascii=False, indent=0)
    with open(ROOT / f"data/loc/ch{c.n}.csv", "w", encoding="utf-8", newline="") as f:
        o = csv.writer(f, lineterminator="\n"); o.writerow(["keys", "he", "en", "_speaker", "_note"]); o.writerows(c.rows)
    print(f"chapter {c.n}: {len(c.missions)} missions, {sum(len(m['steps']) for m in c.missions)} steps, {len(c.speakers)} spoken lines, {c.chars} Hebrew characters")


if __name__ == "__main__":
    for p in sorted((ROOT / "data/story/play").glob("ch*.txt")):
        compile_chapter(p)
