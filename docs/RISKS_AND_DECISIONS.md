# Risks and decisions

## Hardware

| | Have | Source |
|---|---|---|
| Graphics | GTX 960 (video memory not confirmed; usually 2 or 4 GB) | Orel, 2027-01-01 |
| Memory | 16 GB DDR3 | Orel, 2027-01-01 |
| Disk | 50 GB, read as free space | Orel, 2027-01-01 |
| Phone target | High-end, such as the Galaxy S23 Ultra | Orel, 2027-01-01 |

Still unknown: exact GPU variant and video memory, CPU, Windows version, SSD or hard disk, and whether there is a second drive.

## Engine comparison

| | Unreal 5.9 | Godot 4.8 |
|---|---|---|
| Disk | One user reported [about 70 GB for 5.8.1](https://forums.unrealengine.com/t/storage-required-to-install-unreal-engine-5-8-1/2740177). Visual Studio [typically adds 20 to 50 GB](https://learn.microsoft.com/en-us/visualstudio/releases/2022/system-requirements). Android tools, caches and the project come on top | Editor 133 MB on Linux (measured). All export templates 2.1 GB unpacked (measured). Android tools extra |
| Recommended PC | [32 GB memory, 8 GB video memory](https://dev.epicgames.com/documentation/unreal-engine/hardware-and-software-specifications-for-unreal-engine?lang=en-US) | Needs a Vulkan, Direct3D 12 or older OpenGL card |
| Best lighting (Lumen) | Needs an RTX 2000 card or newer on PC. [Experimental on phones](https://dev.epicgames.com/documentation/unreal-engine/using-lumen-global-illumination-on-mobile-in-unreal-engine?lang=en-US) and not recommended for shipping | No equivalent on the Mobile renderer |
| Phone | Supported: [Adreno 5xx to 8xx](https://dev.epicgames.com/documentation/unreal-engine/android-development-requirements-for-unreal-engine?lang=en-US) | Supported through the Mobile renderer |
| Open-world tools | Strong and built in | We write district streaming ourselves |
| Top visual ceiling | Higher | Lower |
| Claude can build and test in the cloud | No. Epic's engine images need a GitHub account linked to Epic, and the cloud machine has no graphics card | Yes, tested |
| Files | Mostly binary, edited through the editor | Mostly text, easy to review |

**Godot on a phone.** [Godot's Mobile renderer](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html) has no volumetric fog, screen-space reflections, screen-space ambient occlusion, SDFGI or subsurface scattering. The phone look would rely on baked light, reflection probes, glow, depth fog and wet-surface materials. Forward+ can add the rest on a strong PC.

**Outcome:** Godot 4.8. Unreal is the better visual match for the brief, but does not fit the laptop.

## Decision log

| Date | Decision | Status |
|---|---|---|
| 2027-01-01 | Add a high-end phone as a target | Decided by Orel |
| 2027-01-01 | Use Godot 4.8 | Decided by Orel after seeing the disk and hardware figures above. Replaces an earlier pick of Unreal the same day |
| 2027-01-01 | Use the Mobile renderer as the shared base for phone and laptop | Holds 60 fps at Medium on an S23 Ultra. Laptop not tested |
| 2027-01-01 | Use Blender through mcp-for-blender, pinned to 2.7.1, safe mode on, telemetry off | Done, reversible |
| 2027-01-01 | Hebrew is the default language, with right-to-left layout | Decided by Orel |
| 2027-01-01 | Leave out Audio2Face | Hardware cannot run it |
| 2027-01-01 | Hebrew is the default language, English second | Decided by Orel |
| 2027-01-01 | Build the slice from our own scripts plus CC0 MakeHuman data, with no bought assets | Done, reversible |
| 2027-01-01 | No voices in the slice. The free ElevenLabs plan does not allow commercial use | Open: needs Orel's choice |
| 2027-01-01 | Install only one engine integration | From the brief |

## Main risks

| Risk | Response |
|---|---|
| A 17 to 23 hour open world is far beyond one person and one pass | Finish the slice first, then add one district at a time |
| The brief's look exceeds a phone and a GTX 960 | Set the art style around baked light and strong colour; treat heavy effects as PC extras |
| Phones slow down as they heat up | Test for 15 minutes, not 30 seconds |
| Binary assets outgrow GitHub | Decide on Git LFS or other storage before adding real art |
| Generated music or models may have unclear rights | Record the source and licence of every asset; human review before release |
