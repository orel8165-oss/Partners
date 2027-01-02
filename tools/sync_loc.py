"""Copies the game text into the Godot project and writes who speaks each line. Run after editing data/loc/, and tools/play.py after editing data/story/play/."""
import csv, json, pathlib, shutil
root = pathlib.Path(__file__).resolve().parent.parent
who = {}
KEY = {"Ethan": "ethan", "Noah": "noah", "Control": "control", "Daniel": "daniel", "Driver": "driver", "Teenager": "teen", "Van driver": "luis",
       "Ambulance driver": "ambulance", "Paramedic": "paramedic", "Marcus": "marcus"}
(root / "game/loc").mkdir(exist_ok=True)
for n in ("lost_signal", "ui", "ch1", "ch2", "ch3", "ch4", "ch5"):
    shutil.copy(root / f"data/loc/{n}.csv", root / f"game/loc/{n}.csv")
for r in csv.DictReader(open(root / "data/loc/lost_signal.csv", encoding="utf-8-sig")):
    if r["_speaker"]:
        who[r["keys"]] = KEY[r["_speaker"]]
json.dump(who, open(root / "game/mission/speakers.json", "w"), indent=0)
print(len(who), "lines")
