# Vertical slice

Status: proposed. Built in Godot 4.8. Story details come from the mission documents.

**Goal:** 10 to 15 minutes that prove both brothers, one street, one interior, one car and one scene work together on the phone and the laptop.

## Order of work

1. **Speed test.** A plain street with lights, rain and moving boxes, run on the phone and laptop. This sets the real art budget, so it comes before any art. Built: see `speed_test/`. First phone results are in `BUILD_LOG.md`. The High level, longer heat and the laptop are still to run.
2. **Two brothers.** Walking, camera, touch and controller input, and switching.
3. **Car.**
4. **Mission and dialogue.**
5. **Light, weather, sound and polish.**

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

The numbers in tests 9 to 11 are starting proposals. Step 1 will confirm or change them. 60 fps on the phone is a stretch goal.

## Not in the slice

Traffic, crowds, other districts, more than one car, and final voices.
