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

## Blender link on the laptop

Needs [Blender](https://www.blender.org/download/) and [uv](https://docs.astral.sh/uv/). No administrator rights are needed for these two steps.

1. Run `uvx mcp-for-blender==2.7.1 install-addon`.
2. In Blender, open Edit > Preferences > Add-ons and enable "MCP for Blender". Leave the telemetry consent box unticked.

Claude Code then picks up `.mcp.json` when opened in this folder.

**Undo:** disable and remove the add-on in Blender, delete `.mcp.json`, and run `uv cache clean mcp-for-blender`.
