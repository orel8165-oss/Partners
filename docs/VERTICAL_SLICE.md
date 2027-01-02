# Vertical slice

Status: playable, waiting for a run on Orel's phone and laptop. Built in Godot 4.8 in `game/`. The mission is 1.4, "Lost Signal".

**Goal:** 10 to 15 minutes that prove both brothers, one street, one interior, one car and one scene work together on the phone and the laptop.

## Order of work

1. **Speed test.** A plain street with lights, rain and moving boxes, run on the phone and laptop. This sets the real art budget, so it comes before any art. Built: see `speed_test/`. First phone results are in `BUILD_LOG.md`. The High level, longer heat and the laptop are still to run.
2. **Two brothers.** Walking, camera, touch, keyboard and controller input, and switching. Built.
3. **Car.** Built.
4. **Mission and dialogue.** Built. The brothers' main Hebrew lines are voiced; the other characters are not.
5. **Light, weather, sound and polish.** First pass built.

## Acceptance tests

| # | Test | Pass |
|---|---|---|
| 1 | Play from start to finish, three times | No crash or blocked progress |
| 2 | Switch between Ethan and Noah 50 times, including mid-mission | Each keeps his position, state and objective |
| 3 | Mission needs both brothers in two places | Cannot be finished with only one |
| 4 | Drive one lap of the street at full speed | Car stays upright, camera never goes through walls |
| 5 | Dialogue scene | Mouth movement visibly matches speech, subtitles on |
| 6 | Change from golden hour to rainy night | No visible popping or missing light |
| 7 | Fail the mission, then retry | Returns to the last checkpoint |
| 8 | Save, close, reopen | Same brother, place, time and objective |
| 9 | Phone, 15 minutes of play | 30 fps average, 95% of frames under 40 ms, no crash |
| 10 | Laptop at 1080p on the low preset | 30 fps average, 95% of frames under 40 ms |
| 11 | Download size on the phone | Under 1 GB |

## Results, 1 January 2027

An automatic player (`game/dev/bot.gd`) plays the real game through the same controls a person uses. It sprints and skips dialogue, so its run takes about 5 minutes. Walking and hearing every line takes it 7.3 minutes, so a person should need roughly 8 to 10. That is a little under the 10 to 15 minute goal. All of this ran on a cloud machine with no graphics card.

| # | Result |
|---|---|
| 1 | Passed: three full runs with different random seeds |
| 2 | Passed: 107 switches in one run |
| 3 | Passed: the bot has to switch at every step that belongs to the other brother |
| 4 | Passed: reached 24 m/s, no tilt, camera never inside a wall |
| 5 | Partly: lips follow the written line and were checked in still pictures. The brothers' main lines now have voices, and the lips follow their length |
| 6 | Passed: the largest jump between 40 steps is 1% of full brightness |
| 7 | Passed: failed the escort on purpose and returned to the last junction |
| 8 | Passed: 16 close-and-reopen cycles during one mission |
| 9, 10 | **Not run.** Needs the phone and the laptop. Turn on FPS in the settings |
| 11 | Passed: the Android file is about 86 MB |

The numbers in tests 9 to 11 are starting proposals. Step 1 will confirm or change them. 60 fps on the phone is a stretch goal.

## Version 0.3

After the traffic, map and run-over changes, five automatic play-throughs (full, retry, save, switch and listen) finished the mission with no problems, including 20 close-and-reopen cycles. The touch test and the four traffic tests also passed. Tests 9 and 10 still need the phone and the laptop.

## Versions 0.4 and 0.5

0.4 added the bigger city, the drawn map, free roam, recorded movement, sprint, 76 voiced lines and the locked switch button. 0.5 adds the "what's new" window (`game/ui/news.gd`). Every release adds an entry there. The automatic play-throughs and the touch test passed on both. Tests 9 and 10 still need the phone and the laptop.

## Not in the slice

Crowds, a second car to drive, and voices for the other characters. Everyday traffic now drives on the whole grid.
