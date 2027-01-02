# Build log

## 2027-01-01: audit and tool setup

Everything here ran on a temporary cloud machine (Ubuntu 24.04, no graphics card). **Nothing has been installed on the laptop or phone.**

| Step | Result |
|---|---|
| Cloned the six repositories and read their docs, install scripts and key code | Done |
| mcp-for-blender 2.7.1 with Blender 4.0.2 | Passed: connected, read the scene, added an object, and safe mode blocked a script importing `os` |
| Godot 4.8 stable, checksum verified | Runs |
| godot-mcp built from `1209744` | Passed: 14 tools, created a scene, refused a script path as a node type |
| UnrealClaude, ACE-Step, Audio2Face | Not run. See the audit |

No game project exists yet, and frame rate has not been measured on any device.

## 2027-01-01: speed test 0.1

`speed_test/` is a seeded street at three detail levels, each at golden hour and on a rainy night, with a 15 minute heat test. It shows average fps, the 95th percentile frame time, graphics time and triangle count, and saves `report.json` locally. It sends nothing.

- All six steps and the results screen ran on the cloud machine with software drawing. Those frame rates mean nothing for real devices.
- The Android file is signed with a throwaway test key and its signature verifies. Orel later ran it on a phone; see the results below.
- The Windows file has not been run on Windows, and it is not signed.
- It does not test animated characters, large textures or streaming, so real budgets must sit below its results.
- Build it again with `speed_test/build.sh`. On the cloud machine, the Android folder Godot checks for was made from Ubuntu's `apksigner`, `zipalign` and `adb` plus empty folders, because this export type does not compile Android code.

### Results: Galaxy S23 Ultra, 2027-01-01

SM-S918B, Adreno 740, Mobile renderer on Vulkan, 3088x1440, capped at 60 Hz.

| Test | Average fps | 95% of frames under (ms) | Graphics (ms) | Triangles |
|---|---|---|---|---|
| Low, golden hour | 60 | 21.5 | 10.3 | 0.25 M |
| Low, rainy night | 60 | 21.7 | 11.4 | 0.42 M |
| Medium, golden hour | 60 | 21.9 | 12.3 | 1.48 M |
| Medium, rainy night | 60 | 21.6 | 12.5 | 1.20 M |
| Heat test, minute 1 (Medium, rainy night) | 60 | 20.3 | 12.5 | 1.72 M |

Not measured yet: the High level, heat after one minute, and the laptop.

## 2027-01-01: Lost Signal 0.2

The first playable mission, in `game/`. Results are in [VERTICAL_SLICE.md](VERTICAL_SLICE.md).

- Build with `game/build.sh`. The Android file is signed with a throwaway test key, so remove an older version from the phone before installing a newer one.
- The exported game was started on Linux and drew the title screen. The Android and Windows files have not been run on a phone or on Windows.
- The character tool inside `ara3d` was blocked by the session's safety check and was not run. Only the CC0 data files were used, with our own builder.
- Voices: 76 of the brothers' 117 Hebrew lines were made with ElevenLabs at Orel's request, on the free plan, which does not allow commercial use. They must be made again on a paid plan before the game is sold. The sound has not been checked by a Hebrew speaker yet.

## 2027-01-01: new vehicles and better characters

- All seven vehicles were rebuilt with curved bodywork, set-in glass, door gaps, lamps, real wheels and a baked shading map. Each has 14,000 to 18,000 triangles up close and fewer further away.
- The car shader shows the street's lit shop fronts and windows in paint and glass.
- The brothers have a skin shader, a soft hairline, sewn seams and soft shadows baked into clothes. City people went from about 30,000 triangles to 12,000.
- New clips for both brothers: `fall` and `getup`.
- Triangles in the busiest checked view, the junction at 1900x886: 638,000, up from 472,000. Orel's S23 Ultra held 60 fps with 1.2 to 1.5 million plain ones. **Frame rate with these models has not been measured on a phone.**

## 2027-01-01: Lost Signal 0.3

Fixes after Orel played 0.2 on the phone.

- **FPS counter and street goal mark off the screen.** In a right-to-left layout, a control with no size is anchored from the right edge and grows out of the screen. Both now sit in boxes with a real size. `game/dev/touch.gd` checks them in Hebrew and English.
- **Traffic.** Cars follow routes, obey lights, stop for people and at crosswalks, and keep the junction clear. They enter and leave only through underpasses at the street ends.
- **Being hit.** A slow touch pushes Ethan and hurts. A hard hit knocks him down and returns to the last checkpoint.
- **Map.** A small map under the objective and a full map (tap it, M, or Back on a controller), both with the goal marked.
- **Checks.** `game/dev/traffic_test.gd` has four tests: cross, stand, jump and flow. Run the tests with `--fixed-fps 60`: a raised `Engine.time_scale` also makes physics steps bigger and gives false results.
- **New cars and characters** from PR 5 and PR 6 are included, with the new fall clip. Each car carries its own far versions, because the ones Godot makes opened dark cracks along the body seams. The junction view draws about 530,000 triangles at 1900x886, well below the 1.2 to 1.5 million that held 60 fps in the phone speed test.
- Not run on a phone or on Windows by us.

## 2027-01-01: Lost Signal 0.4

- The portrait shows the brother being played, with his name under it. Holding it still shows what he notices.
- Switching has its own button at the bottom right. `hud.can_switch` is only true when the step needs the other brother, so the button stays hidden and Tab is ignored until then.
- Sprint button: a tap keeps it on until the stick is let go, and holding it works too. On a keyboard, Shift sprints and plain movement jogs.
- **Movement.** Walking, running, sprinting, turning on the spot, standing and talking now come from recordings of real people (`tools/characters/mocap.py`). Each character walks like a different person.
- People go where they face, swing round smoothly, lean into curves, and step up kerbs without a jump. Changing between walk, run and sprint keeps the legs in step. Footsteps sound when a foot lands.
- Planted feet slide less. In `game/dev/moves.tscn`, which plays every movement in a row, Ethan went from 0.72 to 0.23 m/s walking and from 0.95 to 0.29 running.
- Sprinting widens the view a little. Settings ends with the credits that the movement recordings and the voices ask for.
- Merged: voices (PR 7), movement (PR 8), and the bigger city, map and free roam (PR 9). On the combined game the full, save, retry and switch runs, the touch test, the crossing test and the free roam test passed.
- `game/dev/cost.tscn` times drawn frames at three places on the drive. On the cloud machine the bigger city costs about the same as 0.3, within its noise. Times there only mean something side by side, and only as a median. The phone is not measured.
- Switching plays a short move: the camera leans in, a sweep in the other brother's colour shows his face, and the camera pulls back from him. With reduced motion it is a plain fade.

## Godot link

Run `node tools/setup_godot_mcp.mjs` and set `GODOT_PATH` to the Godot 4.8 program. **Undo:** delete `tools/vendor/` and the `godot` entry in `.mcp.json`.

## Blender link on the laptop

Needs [Blender](https://www.blender.org/download/) and [uv](https://docs.astral.sh/uv/). No administrator rights are needed for these two steps.

1. Run `uvx mcp-for-blender==2.7.1 install-addon`.
2. In Blender, open Edit > Preferences > Add-ons and enable "MCP for Blender". Leave the telemetry consent box unticked.

Claude Code then picks up `.mcp.json` when opened in this folder.

**Undo:** disable and remove the add-on in Blender, delete `.mcp.json`, and run `uv cache clean mcp-for-blender`.

## 0.6, 2027-01-02: frame rate

- Reported from an S23 Ultra: about 15 FPS in play and 30 in cutscenes.
- Likely cause, not yet measured on a phone: the HUD took 144 draws and 9,278 triangles a frame, all rebuilt each time, and the round map forced a copy of the screen. It is now 50 draws and 984 triangles, and nothing copies the screen.
- `Pace` keeps the 3D picture within a pixel budget and lowers the resolution when the rate drops below 50.
- Settings has a speed test that lists what each part costs on the phone. G is the graphics time, R the drawing code, C the game code, in milliseconds.
- Shapes drawn every frame must use `Marks`, not polygons.
- Tested: full, save, switch and retry runs, four traffic tests, free roam and touch. Traffic tests need speed 1.

## 0.7, 2027-01-02: the whole story

- PR 10 on top of 0.6: 37 more missions and three endings.
- Tested here: 1.1 to 1.3, 2.5 to 2.7, 3.4, 3.5, 5.7, the three endings of 5.8, the joints between missions, Lost Signal, touch, free roam and crossings. The story branch ran every mission.
- Not measured on a phone. The new lines have no voices yet.
