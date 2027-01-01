# PARTNERS art guide

How Nova City looks, and how to keep that look on a Galaxy S23 Ultra and a GTX 960 in Godot 4.8.

![Color palettes](img/palettes.svg)

## 1. The look in one line

**A warm, lived-in coastal city with something cold and bright growing through it.**

The style is *simplified realism*. Real proportions, real materials and believable light, with cleaner shapes and fewer tiny
details than a photograph. It suits the story, and it still looks good when a phone has to draw less.

Three rules come before everything else:

1. **Light and color carry the mood.** Do not rely on an expensive effect to make a scene work.
2. **Never uniformly dark.** Every night scene has a warm light in it somewhere, and every chapter has daylight.
3. **Saturated green belongs to ORACLE.** See section 3.

Everything must be original. No real brands, no lookalike places, and nothing that resembles another game's signs, cars or characters.

## 2. Districts

| District | Colors | Shapes | Materials | Light |
|---|---|---|---|---|
| **Westside** | Apricot, faded coral, sea blue, cream | Low, horizontal, rounded corners, awnings | Sun-bleached paint, stucco, timber, sand, warm concrete | Golden hour, long soft shadows |
| **Downtown** | Steel blue, pale stone, glass grey, brass | Tall, vertical, strict grids | Glass-and-metal façades, polished stone, brushed steel | Cool and clear, bright sky in the glass |
| **Neon District** | Ink, magenta, cyan, paper yellow | Narrow, stacked, overhanging, cables | Wet asphalt, painted metal, tile, plastic signs | Many small colored lights on dark ground |
| **The Docks** | Rust, slate, sodium orange, sea grey | Huge simple blocks, cranes, diagonals | Corrugated steel, rope, oily water, salt stains | Overcast by day, pools of orange by night |
| **Skyline Hills** | Bone, cypress, pale gold, dusk violet | Long low terraces, curves, open space | Smooth plaster, pale wood, clipped hedges | Soft, even, slightly too perfect |
| **Salt flats** | White, straw, washed blue | One flat line | Salt crust, mud, weathered wood | Huge sky, hard sun or none |
| **THE CORE** | Near-black, cold white, one warm lamp | Circles and a deep well | Dark metal, cable, and wool and enamel in Samuel's room | Slow light from below, and a kettle lamp |

**Telling districts apart.** In a small grey thumbnail, each district should still be recognisable from its outline alone.

## 3. Color as story

| Color | Means | Rule |
|---|---|---|
| **Signal green** `#2FE39B` | ORACLE is guiding someone | Only for lights and lines ORACLE controls. No green shop signs, clothes or menus. Plants stay muted and yellowish. |
| **Amber** `#F2A541` | Ethan, home, honesty | His interface, the wagon's dashboard, kitchen lamps |
| **Cyan** `#45C4E6` | Noah, curiosity | His interface, Moth's eye, his repairs |
| **Cold white** `#E6F0F5` | VANTAGE | Lobbies, uniforms, screens |
| **Red** `#E5484D` | In Chapters 1 to 4, danger. In Chapter 5, the safe way out. | Shown alongside a shape, never color alone |

Traffic lights use shape as well as color, a circle for go and a bar for stop, so the green clue works for color-blind players.

**When the brothers share a scene well, amber and cyan light appear together.** After 3.8 each brother's scenes lose the other's
color. Both return at the glass wall in 4.7.

## 4. Chapters

| Chapter | Palette shift | Weather |
|---|---|---|
| 1. The Reunion | Warm and full of color | Golden evening, first rain |
| 2. Something Is Wrong | Same colors, green creeping in at the edges | Storm, mist at dawn |
| 3. The Betrayal | Contrast rises, then neon goes out completely in the blackout | Wind, candlelight, grey rain |
| 4. The Truth | Drained and wide. Flashback in deep blue and orange. | Hard sun, salt haze, high wind |
| 5. Partners | City too clean and too green, then human light returns | Still day, storm, clear morning |

## 5. Characters

- **Recognisable at 20 metres** from outline and one color. Ethan is a broad, dark upright shape with amber. Noah is a loose, layered shape with cyan.
- **Faces are realistic but clean.** Put detail in the eyes, brows and mouth, where phones show it best. Skip pores.
- **Skin** gets warmth from the painted texture, because the phone renderer has no subsurface scattering.
- **Hair** is made of solid shapes with a few loose cards. Avoid large see-through hair, which is slow on phones.
- **Clothes age.** Ethan's jacket gains salt stains in Chapter 4. Noah's gains a new patch in the epilogue.

| Character | Outline | Color | One thing to remember |
|---|---|---|---|
| Ethan | Square, hands in pockets | Charcoal, amber | Father's old station wagon |
| Noah | Patched, asymmetric | Navy, cyan | Two-star patch |
| Samuel | Stooped, soft | Oatmeal, faded red | The sweater |
| Marcus | Straight, perfectly cut | Slate, silver | Watch on the right wrist |
| Victoria | Sharp, slim | Ink, deep plum | Very good shoes |
| Daniel | Heavy, relaxed | Old fire-service blue | Soup flask |
| Maya | Bags, straps, scarf | Mustard, ink | Paper notebook |

## 6. Materials

- **Small shared library.** Aim for about 40 base materials for the whole city, changed with color and wear instead of new textures.
- **Roughness does the work.** Dry, damp and wet versions of a surface sell weather better than any effect.
- **Edge wear and dirt** are painted into shared trim textures or vertex colors.
- **Normal maps** on hero and standard assets only. Distant assets use none.
- **Displacement** is not used on the phone. Shape that matters is modeled.
- **Glass** is solid and reflective with painted-in rooms behind it. Real transparency is for windows the player can touch.
- **Repeating patterns**, such as Voronoi cracks, salt and tile, are baked into textures and not calculated live.

## 7. Light and weather in Godot

The phone uses Godot's **Mobile** renderer. A stronger PC can use **Forward+**. The laptop should try both, and the
speed test in the vertical slice decides which it uses.

| Goal from the brief | On the phone | PC extra with Forward+ |
|---|---|---|
| Soft bounced light | Baked lightmaps for interiors, signs and street lamps | Baked, plus screen-space indirect light if there is speed to spare |
| Sun and moon | One live directional light with cascaded shadows | Longer shadow distance, softer edges |
| Contact shadows | Soft dark decals under people and cars | Real contact shadows |
| Ambient occlusion | Baked into textures and lightmaps | Screen-space ambient occlusion |
| Wet reflections | Reflection probes, low roughness, painted puddles | Screen-space reflections |
| Mirror-like water or floors | Reflection probe, or a simple flipped copy in one hero scene | Same |
| Volumetric fog and light shafts | Depth and height fog, plus soft see-through cards used sparingly | Volumetric fog |
| Clouds | Painted moving sky layers | Same, with more layers |
| Glow on neon | Godot's glow, kept low | Same, higher quality |
| Skin glow | Painted into the texture | Subsurface scattering |
| Depth of field and motion blur | Blur in cutscenes only, if the test allows. No motion blur. | Depth of field in cutscenes. Motion blur needs custom work and is optional. |
| Rain and sparks | Small particle counts near the camera, and moving textures further away | More particles |
| Smooth edges | MSAA or FXAA, chosen by test | MSAA or TAA |

**Hard limits on the phone renderer.** At most 8 point lights, 8 spotlights, 8 decals and 8 reflection probes can affect one
mesh, so large floors and walls are split into sections. This matters most in the Neon District.

**Time of day.** The sun, sky, fog and colors change smoothly. Only light that does not move with the sun, such as lamps, signs and
interiors, is fully baked. The speed test must include a golden hour to rainy night change, since that is the riskiest part.

**Every scene is approved on the phone first.** If it only works with the PC extras, it is not finished.

## 8. Starting budgets

Educated guesses. First phone results: an S23 Ultra held 60 fps with 1.2 to 1.5 million untextured triangles, shadows included (see `BUILD_LOG.md`). Characters and textures are still unmeasured, so these limits stay for now. The phone column is also the laptop's low setting.

| | Phone | PC high |
|---|---|---|
| Triangles in view | 500,000 | 1,500,000 |
| Draw calls in view | 500 | 1,500 |
| Main characters | 25,000 triangles | 50,000 |
| City people, close | 12,000 | 12,000 |
| Hero car | 20,000 | 40,000 |
| Street car, closest detail level | 18,000 | 18,000 |
| Textures, hero | 1024 to 2048 px | 2048 px |
| Textures, everything else | 512 to 1024 px | 1024 px |
| Live lights casting shadows, besides the sun | 1 or 2 | 4 |

- Three detail levels for anything larger than a chair, and then a flat card or nothing.
- Repeated objects such as lamps, railings and crates are drawn as one group.
- Use Godot's GPU texture compression for all 3D textures. It picks a suitable format for each platform.

## 9. Signs, screens and interface

- Signs use invented names and simple symbols. Keep an approved list so that no real business appears by accident.
- **Ethan's interface** is warm, sparse and rounded. **Noah's** is cooler and annotated. Layout never changes between them.
- The route line is thin, signal green and a little too smooth. It snaps in 4.6. Maya's map replaces it with brown ink on paper.
- The switch portrait shows the other brother's real surroundings. When locked it is an empty frame, not a greyed-out face.
- Screens are designed in Hebrew first and mirrored for English. Rules are in [HEBREW.md](HEBREW.md).
- Text needs strong contrast and must be readable on a 6.8-inch screen in sunlight.

## 10. Checklist for every asset

1. Is it original, with its source and licence recorded?
2. Does it read clearly at phone size?
3. Does it use the shared materials and the district's colors?
4. Is there any green that is not ORACLE's?
5. Are its detail levels and collision shape done?
6. Has it been seen in the game at golden hour, at night and in rain?

## Sources

Feature support and the per-mesh limits come from Godot's own documentation, read on 1 January 2027:
[renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html),
[decals](https://docs.godotengine.org/en/stable/tutorials/3d/using_decals.html),
[reflection probes](https://docs.godotengine.org/en/stable/tutorials/3d/global_illumination/reflection_probes.html) and
[lightmaps](https://docs.godotengine.org/en/stable/tutorials/3d/global_illumination/using_lightmap_gi.html).
