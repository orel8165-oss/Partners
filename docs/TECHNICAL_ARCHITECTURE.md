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
| City | `world/city.gd`, `traffic.gd`, `signals.gd` | Street, sky, weather, rain, road mirror, traffic |
| Vault | `world/vault.gd` | Noah's interior. Only the place on screen is drawn |
| Screen | `ui/hud.gd`, `ui/menu.gd` | Mirrors itself in Hebrew. Sticks, pedals and the junction map stay the same way round |
| Shared | `core/` | Settings, save, sound, controls |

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

Measured in the Mobile renderer, medium setting: 90,000 to 360,000 triangles and 25 to 145 draw calls a frame in the scenes checked. The speed test ran 1.2 to 1.5 million at 60 fps on the phone, but without animated people or a mirror. **Frame rate in this game has not been measured on a device.**

## Rebuilding assets

| Assets | Command |
|---|---|
| Street, textures, light maps | `python3 tools/city/textures.py`, then `tools/city/build.py` and `tools/city/vault.py` |
| Vehicles | `GLTFPACK=<gltfpack> MESHOPT_LIB=<libmeshopt.so> python3 tools/vehicles/build.py`. The needed packages are listed at the top of the file |
| People | `python3 tools/characters/build.py`, with `MH_DATA` pointing at the MakeHuman data, `GLTFPACK` at gltfpack and `CMU_DATA` at a folder with the recordings named in `clips.py` (`<take>.bvh`, from `data/<subject>/` in github.com/una-dinosauria/cmu-mocap) |
| Sounds and music | `python3 tools/audio/build.py` |
| Voices | `python3 tools/voice/split.py <takes>` cuts the ElevenLabs takes into `game/assets/voice/he/<line key>.ogg`. A line without a file shows as text only. Voices and take ids are in `tools/voice/takes.json` |

## Tests

Run from `game/`:

- `godot --headless res://dev/bot.tscn -- --test=full --seed=1 --speed=8`. Other tests: `switch`, `save`, `retry`.
- `godot --headless res://dev/touch.tscn` sends real finger and key events to the screen controls.
- `godot --rendering-method mobile res://dev/shoot.tscn -- --steps=run@4 --out=/tmp/s` takes pictures of any step. Pass the rendering method, because giving only a driver silently picks the desktop renderer.

## Where assets come from

| Asset | Source | Licence |
|---|---|---|
| Bodies, clothes, hair | MakeHuman data, read from the npm package `ara3d-data` 1.4.0 | CC0 |
| Rubik font | The Rubik Project Authors, from `@fontsource/rubik` 6.0.1 | SIL Open Font License, in `game/assets/fonts/` |
| Walking, running, sprinting, turning, standing and talking | [CMU Graphics Lab Motion Capture Database](http://mocap.cs.cmu.edu), BVH version by Bruce Hahne | Free for research and commercial projects |
| Other animation, city, vehicles, textures, sounds, music | Made by the scripts in `tools/` | Original |
| The brothers' Hebrew voices | ElevenLabs `eleven_v4`, library voices "Nimrod" (Ethan) and "Dorian" (Noah) | Free plan: **not for commercial use**. Make them again on a paid plan before selling |
