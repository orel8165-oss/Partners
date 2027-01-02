# Technical architecture

Godot 4.8, Mobile renderer on both phone and laptop. The game is in `game/`. `main.gd` owns everything and is the best place to start reading.

## Parts

| Part | Files | What it does |
|---|---|---|
| Game | `main.gd` | Builds the stage, switches brothers, camera set-ups for scenes, world changes (`fx`) |
| Mission | `mission/mission.gd`, `mission/lost_signal.json` | Plays a list of steps. A new mission is mostly a new JSON file |
| People | `actors/actor.gd`, `gaze.gd` | Walking, clips, head and eye aim, blinking, lips |
| Car | `actors/car.gd` | Steering with a grip limit and weight shift. It moves on the ground plane, so it cannot roll over |
| Camera | `actors/rig.gd` | Follows, or holds a shot. A sphere test keeps it out of walls |
| City | `world/city.gd`, `signals.gd` | The whole grid, sky, weather, rain, road mirror, train, big wheel |
| Traffic | `world/traffic.gd`, `cruise.gd` | `traffic.gd` runs the mission's cars on and around Mercy Avenue. `cruise.gd` runs everyday cars on all other streets, takes over mission cars that leave, and finds the way for the map |
| Free roam | `mission/roam.gd` | The city without a mission: a car, landmarks to find, a destination picked on the map |
| Map | `ui/map.gd`, `assets/city/map.png` | The picture is drawn from the real buildings by `tools/city/picture.py`. Names, people and the route are drawn live |
| Vault | `world/vault.gd` | Noah's interior. Only the place on screen is drawn |
| Screen | `ui/hud.gd`, `ui/menu.gd` | Mirrors itself in Hebrew. Sticks, pedals and the junction map stay the same way round |
| Shared | `core/` | Settings, save, sound, controls |

## The story

Mission 1.4 is its own code in `game/mission/`. The other 37 run on one engine, `game/story/story.gd`.

- **Scripts:** `data/story/play/ch1.txt` to `ch5.txt` say what happens: scenes, tasks, lines, choices. The format is at the top of `tools/play.py`, which turns them into `game/story/chN.json` and `data/loc/chN.csv`. Lines marked only by number come from `docs/scripts/`. After a change run `python3 tools/play.py && python3 tools/sync_loc.py && python3 tools/check_loc.py`.
- **Parts:** `nav.gd` finds a way around furniture, `guard.gd` is somebody or a camera that watches, `puzzle.gd` is the wires, order and timing tasks. A scene that is lost gets easier each time.
- **Places:** the 26 rooms, roofs and tunnels are built by `tools/city/sets.py` into `game/assets/sets/`. `game/world/place.gd` loads only the ones a scene needs, far from the city, and the city stops while one is shown.
- **Choices:** kept in `user://story.json`, apart from the save, so replaying a mission can change them. 0 is the honest answer. The third ending needs Julian's record to be public and at least four honest answers.
- **Blackout:** `City.power` at 0 turns off every sign, window and street lamp through one shader value.
- **Limits:** a room stays under 150 draws and about 250,000 triangles with its people. The widest view in the core is at 300,000.

## Saving

The world always follows from the step number. Loading replays the world changes of earlier steps at once, then puts people, car and sky back where they were. A save holds the current moment and the last checkpoint. It is written to a temporary file first and the previous save is kept as a backup. When steps in a mission file change order, raise `VERSION` in `core/save.gd`.

## Text

Edit `data/loc/*.csv`, then run `python3 tools/sync_loc.py`. Lips come from the letters of the line in either language. Hebrew leaves most vowels out, so open shapes are added between consonants.

## How it stays fast

- Lamp and sign light on the street is baked into two small maps, so the street needs no real lamps. Five moving lights only touch people and cars.
- Rooms behind windows are drawn inside the glass shader and add no shapes.
- Each vehicle, wheels included, is one mesh with one material. Its three far versions are stored in the same `.glb`, built by `tools/vehicles/lods.py`.
- The road mirror draws at 30 to 60% size, without ground or small detail. The low setting has none.
- Sun shadows fade out before full night, which saves a whole pass.

- Cars come and go only where the camera cannot see them, within 260 metres. The mission keeps its own streets to itself.
- Blocks hide what is behind them, so only the near streets are drawn. The open map stops the 3D picture.

Measured in the Mobile renderer, medium setting: 40,000 to 610,000 triangles and 15 to 390 draw calls a frame in the scenes checked. The heaviest is the crowded crossing in the mission. The speed test ran 1.2 to 1.5 million at 60 fps on the phone, but without animated people or a mirror. **Frame rate in this game has not been measured on a device.**

## Rebuilding assets

| Assets | Command |
|---|---|
| Street, textures, light maps | `python3 tools/city/textures.py`, then `tools/city/city.py` (streets, collision, lights, layout and the map picture, about 15 seconds) and `tools/city/vault.py`. `build.py` only holds the shared parts |
| Vehicles | `GLTFPACK=<gltfpack> MESHOPT_LIB=<libmeshopt.so> python3 tools/vehicles/build.py`. The needed packages are listed at the top of the file |
| People | `python3 tools/characters/build.py`, with `MH_DATA` pointing at the MakeHuman data, `GLTFPACK` at gltfpack and `CMU_DATA` at a folder with the recordings named in `clips.py` (`<take>.bvh`, from `data/<subject>/` in github.com/una-dinosauria/cmu-mocap) |
| Sounds and music | `python3 tools/audio/build.py` |
| Voices | `python3 tools/voice/split.py <takes>` cuts the ElevenLabs takes into `game/assets/voice/he/<line key>.ogg`. A line without a file shows as text only. Voices and take ids are in `tools/voice/takes.json` |

## Tests

Run from `game/`:

- `godot --headless res://dev/bot.tscn -- --test=full --seed=1 --speed=8`. Other tests: `switch`, `save`, `retry`.
- `godot --headless res://dev/touch.tscn` sends real finger and key events to the screen controls.
- `godot --headless --fixed-fps 60 res://dev/traffic_test.tscn -- --test=cross`, also `stand`, `jump` and `flow`.
- `godot --headless --fixed-fps 60 res://dev/roam_test.tscn` plays free roam. `--walk=1` walks to every landmark.
- `res://dev/tour.tscn -- --views=all --w=1 --out=/tmp/t` takes a picture of every district.
- `godot --rendering-method mobile res://dev/shoot.tscn -- --steps=run@4 --out=/tmp/s` takes pictures of any step. Pass the rendering method, because giving only a driver silently picks the desktop renderer.

The story has two tests of its own. `dev/story_bot.tscn -- --from=2.1 --to=2.4 --pick=0` plays missions through the real controls (`--pick=final=2,record=1` sets choices, `--shots=dir` keeps pictures). `dev/story_test.tscn` checks mission order, saving, continuing and the title menu. Both need `--headless --fixed-fps 60`, except when taking pictures.

## Where assets come from

| Asset | Source | Licence |
|---|---|---|
| Bodies, clothes, hair | MakeHuman data, read from the npm package `ara3d-data` 1.4.0 | CC0 |
| Rubik font | The Rubik Project Authors, from `@fontsource/rubik` 6.0.1 | SIL Open Font License, in `game/assets/fonts/` |
| Walking, running, sprinting, turning, standing and talking | [CMU Graphics Lab Motion Capture Database](http://mocap.cs.cmu.edu), BVH version by Bruce Hahne | Free for research and commercial projects |
| Other animation, city, vehicles, textures, sounds, music | Made by the scripts in `tools/` | Original |
| The brothers' Hebrew voices | ElevenLabs `eleven_v4`, library voices "Nimrod" (Ethan) and "Dorian" (Noah) | Free plan: **not for commercial use**. Make them again on a paid plan before selling |
