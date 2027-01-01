# Repository audit

Audited 2027-01-01 from a fresh clone of each repository at the commit listed. "Tested" means it was run; everything else comes from reading the code or the linked page.

Target hardware: a laptop with a GTX 960, 16 GB DDR3 and about 50 GB free, and a high-end phone such as the Galaxy S23 Ultra.

## Verdict

| Tool | Commit | Licence | Engine | Verdict |
|---|---|---|---|---|
| mcp-for-blender | `b4b723b` (2026-12-29), v2.7.1 | GPL-3.0-or-later | Any | **Use.** Tested |
| godot-mcp | `1209744` (2026-04-16) | MIT | Godot | **Use**, built from source. Tested |
| UnrealClaude | `1f97837` (2026-06-26), v1.5.1 | MIT | Unreal 5.7 only | **Not used.** The engine is Godot. Not tested |
| claude-code-game-studios | `abc0de7` (2026-11-09), v1.3.0 | MIT | Any | **Reference only** for now |
| blender-skills | `7867ac6` (2026-12-29), v2.2.0 | MIT | Any | **Reference.** Its vehicle, hard-surface and budget guides were followed |
| meshoptimizer / gltfpack | `f098fa6` (2026-12-30), v1.3 | MIT | Any | **Use.** Tested: thins out every vehicle and the city people |
| xatlas | `f700c77` (2022-07-26); Python binding 0.0.11 | MIT | Any | **Use.** Tested: lays out the vehicles' shading maps |
| autoremesher | `1068b15` (2026-12-07) | MIT | Any | **Not used in the build.** Tested, see below |
| ACE-Step 1.5 | `2e59c9d` (2026-12-14) | MIT code and model | Any | **Optional, not on this laptop** |
| Audio2Face-3D-Samples | `a2d0150` (2026-03-11) | Apache-2.0 samples; separate NVIDIA terms for the service and models | Unreal and Maya plugins | **Do not install.** The laptop cannot run it |

## mcp-for-blender

Lets Claude build and edit models in Blender.

- **Activity:** very active; the last commit was three days before this audit.
- **Code execution:** it runs arbitrary Python inside Blender by default. `.mcp.json` turns on its safe mode, which rejected a script importing `os` in our test.
- **Telemetry:** anonymous usage records are on by default. Prompts, code and screenshots are sent only if you opt in, and its terms then allow AI training and public datasets. `.mcp.json` turns all telemetry off; leave the add-on's consent box unticked.
- **Paid and online extras:** Meshy, Tripo, Hyper3D, World Labs, RenderBoy and others need keys or credit. Do not use them without approval. Poly Haven assets are CC0; Sketchfab models each have their own licence.
- **Licence:** GPL covers the tool. We do not ship it in the game.
- **Install script:** `install.sh` pipes a remote script and always takes the latest version. We use the pinned package instead.

## Model tools added on 2027-01-01

Orel asked for these for the car and character models. None of them ships inside the game.

- **blender-skills:** 95 text guides plus a small copy script. No network calls were found in the scripts or the skills, except one optional skill for Meshy, a paid service, which is not used. Its `.mcp.json` starts an unpinned `blender-mcp`, so do not copy that file over ours. We read the guides and did not install the pack: most of its 95 skills do not concern this game.
- **meshoptimizer:** built from source. `gltfpack` runs offline. `tools/vehicles/build.py` and `tools/characters/build.py` call it. Godot uses the same library for its detail levels.
- **xatlas:** no commits since 2022, but small, finished and without dependencies. We use the [Python binding](https://github.com/mworchel/xatlas-python) that its README links to.
- **autoremesher:** built from source and run on the sedan's paintwork: 3,326 triangles became 943 quads in 0.3 seconds. It reads and writes OBJ only, so materials, texture positions and bone weights are lost. Our models need all three. It would help with a raw sculpt or a 3D scan.
- **mcp-for-blender:** already set up, see above. The models are built by scripts so that they can be rebuilt exactly, so it was not needed for this step.

## godot-mcp

Opens Godot projects, runs them, reads errors, and edits scenes.

- **Do not use the npm package.** Version 0.1.1 was published before the 2026-04-16 fix that stops a crafted node name from running an arbitrary script. We compared the published file with the source: the fix is missing. Build commit `1209744` instead.
- **Dependencies:** `npm audit` reports 5 advisories (4 high, 1 moderate) in axios, form-data, follow-redirects and zod. The source never imports axios, and the server talks over a local pipe, so exposure is low.
- **Activity:** no commits since April 2026.

## UnrealClaude

Adds a Claude chat panel and editor-control tools to Unreal.

- **Version:** the plugin and its README target Unreal 5.7 only. Current Unreal is 5.9, and there have been no commits since June 2026.
- **Permissions:** its chat panel always runs Claude with `--dangerously-skip-permissions` and with shell access (`ClaudeSubsystem.cpp:99`). That conflicts with the brief's safety rules and would need a code change.
- **Maturity:** its README says Blueprint editing has bugs and should not be fully relied on.
- **Build:** needs compiling from source, so a full C++ toolchain.
- **Maintained alternative:** Unreal 5.9 documents [Epic's own MCP server](https://dev.epicgames.com/documentation/unreal-engine/unreal-mcp-in-unreal-editor?lang=en-US). It can write a Claude Code config, accepts only local connections by default and covers more of the editor. Epic labels it experimental, and it has no authentication.

## claude-code-game-studios

A project template with 49 agent roles, about 75 skills and a set of hooks.

- **Fit:** its README says the Godot, Unity and Unreal route has not been tested the way its browser-game route has.
- **Cost and friction:** roles ask before every file write and can start more agents, which uses a lot of a Claude plan.
- **Safety:** hooks are local shell scripts. The only network call found in the hooks is an update check to GitHub.
- **Plan:** not copied in wholesale, because it would replace this repository's `CLAUDE.md`, settings and workflow. Borrow individual checklists, such as engine notes and performance review.

## ACE-Step 1.5

Generates music from text.

- **Hardware:** its guide asks for at least 4 GB of video memory, about 10 GB of disk for the core models, and recommends a CUDA card. A GTX 960 is at or under that floor.
- **Rights:** the [model card](https://huggingface.co/ACE-Step/acestep-v15-base/blob/main/README.md) says output may be used commercially and that training data was licensed, royalty-free or synthetic. That is the authors' claim and we have not verified it. **Needs a human check before release.**
- **Plan:** not needed for the slice. Revisit for score sketches on stronger hardware.

## Audio2Face-3D-Samples

Client samples for an NVIDIA service that turns speech into face animation. The repository does not contain the model.

- **Hardware:** the [support matrix](https://docs.nvidia.com/ace/audio2face-3d-microservice/2.0/text/support-matrix.html) lists 16 GB cards and up, and about 9 GB of video memory plus a little per stream as the general floor. It is tested on Ubuntu 24.04.
- **Other needs:** Docker and an NVIDIA API key, which means an account login.
- **Engine plugins:** [NVIDIA lists Maya and Unreal 5.5 and 5.6](https://developer.nvidia.com/blog/nvidia-open-sources-audio2face-animation-model). None for Godot.
- **Plan for the slice:** mouth shapes driven by timed dialogue. That also suits a phone better. An offline lip-sync tool is still to be chosen and audited.

## CMU motion capture recordings

Recorded movement of real people, used for walking, running, sprinting, turning, standing and talking.

- **Rights:** the database says the data is "free for use in research and commercial projects worldwide". It asks published work to carry this text, so it belongs in the game's credits: "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217."
- **Safety:** plain text files of joint angles. Nothing from the repository is run. Our own `tools/characters/mocap.py` reads them.
- **Limits:** no fingers, rough wrists, and some takes (subjects 141 and 143) play at twice their real speed. The fastest usable run is about 4.8 m/s, so the sprint is that run with slightly larger movements.

## Other candidates named in the brief

| Candidate | Finding |
|---|---|
| Jolt Physics | Built into Godot. Unreal uses its own Chaos physics, so skip it there |
| Terrain3D | Godot only. v1.1.0 [lists support for Godot 4.5 to 4.8+](https://github.com/TokisanGames/Terrain3D/releases). Phone performance not tested |
| Recast Navigation | Both engines already include navigation based on it. No separate install |
| Voxel Tools, Effekseer | No need identified. Not evaluated further |
