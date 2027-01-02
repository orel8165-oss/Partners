"""The indoor places of the story. Run: python3 sets.py [name ...]. Each is one file in game/assets/sets with its solid boxes, lights and named places."""
import sys
import numpy as np
from setkit import *
ALL = {}
def place(f): ALL[f.__name__] = f; return f


@place
def arcade():  # Pixel Orchard: dead machines, live soldering irons
    s = Set("arcade", 3, amb="#6a5f9a", amb_e=.5); s.room(-6, -8, 6, 6, 3.3, ("stone", "#4a4656"), ("brick", "#7d6a78"), "#3a3644", win=[("s", 3, 3.2, .8, 2.5)], view="city")
    for i, z in enumerate((-5.6, -4.2, -2.8, -1.4, 0)): s.arcade(-5.5, z, 90, ["#7a2f5a", "#2f4f7a", "#7a4a2f", "#3f6a5f", "#5a3f7a"][i], ["#ff8a5a", "#58b0ff", "#ffd24a", "#ff6a9a", "#a88aff"][i], i % 2 == 0)
    for i, x in enumerate((-3.6, -2.6)): s.arcade(x, -7.5, 0, ["#2f6a7a", "#8a3a3a"][i], ["#6ad0ff", "#ffb050"][i], i == 0)
    s.table(3.6, -5.2, 2.6, 1., .9, 0, "#8a6a48", "#3b4046"); s.table(4.9, -2.6, 2.4, .9, .9, 90, "#8a6a48", "#3b4046"); s.shelf(1.2, -7.75, 0, 1.6, 2.2, .4, "#565b60", "boxes"); s.shelf(5.7, .8, -90, 2., 2.2, .4, "#565b60", "boxes")
    s.at(3.6, -5.2, 0, .9); s.box("metal", (-1.1, 0, -.4), (-.7, .28, -.1), lin("#c7922f")); s.box("metal", (-.5, 0, -.35), (.0, .1, .1), STEEL * .6); s.box("metal", (-.12, .1, -.2), (-.42, .16, 0), DARK); s.cyl("metal", (.5, 0, -.3), .015, .015, .5, DARK, 6); s.cyl("glow", (.5, .44, -.3), .09, .03, .06, lin("#ffe2b0"), 8); s.box("metal", (.7, 0, 0), (1., .06, .3), lin("#3f6a8f")); [s.cyl("metal", (.35 + i * .07, 0, .3), .012, .012, .12, lin(c), 5) for i, c in enumerate(("#d23b2e", "#ffd24a", "#58b0ff", "#e9e0cc"))]; s.y = 0
    s.stool(3.0, -4.3, "#a8402f", .68); s.stool(4.2, -4.3, "#3f6a8f", .68); s.sofa(1.2, 5.4, 180, 2., "#5a4a7a"); s.rug(.2, 2.2, 3.2, 2.4, "#5a2f4f"); s.pendant(3.6, -5.0, 2.1, 3.3, "#ffcf8a", "#7a3a2c"); s.pendant(4.8, -2.6, 2.1, 3.3, "#ffcf8a", "#7a3a2c"); s.pendant(0, 1.6, 2.3, 3.3, "#ff9ac8", "#3a3644")
    s.sign(-1, 2.5, -7.95, 0, 2.4, .6, "#ff7ab0"); s.pic(2.9, 1.9, -7.95, 0, .9, .6, "#4f8aa8"); s.crate(-1., -7.4, .7, .6, .6); s.crate(-1.1, -7.45, .5, .4, .45, 12, y=.6, solid=False); s.door(-2.2, 6, 180, "#7a3a5a"); s.papers(5.98, 1.7, -2.6, -90, 1.8, 1.1, 8)
    s.light(3.6, 1.9, -4.9, "#ffc98a", 2.2, 6, 1); s.light(-4.2, 2.4, -3, "#c070ff", 1.5, 6.5); s.light(0, 2.4, 2, "#ff9ac0", 1.3, 7); s.light(4.6, 1.9, -1.6, "#ffc98a", 1.2, 5)
    s.mark("in", -2.2, 4.6, 180).mark("bench", 3.0, -4.35, 180).mark("her", 4.25, -4.35, 180).mark("game", -3.6, -6.5, 180).mark("play", -4.6, -2.8, -90).mark("mid", 0, -2, 180).mark("door", -2.2, 5.1, 0).mark("shelf", 1.2, -7, 180); return s


@place
def lobby():  # VANTAGE Tower, ground floor
    s = Set("lobby", 4, amb="#aab4c8", amb_e=.75, exp=1.35); s.room(-9, -14, 9, 8, 5., ("tile", "#c8c6c0"), ("plaster", "#dcd9d0"), "#f0ede4", open=[("n", 0, 2.4, 2.6)], win=[("s", -5, 5.5, .3, 4.3), ("s", 5, 5.5, .3, 4.3), ("w", 2, 7, .6, 4.2)], skirt="#6d6f72", view="day")
    s.room(-2.2, -17.5, 2.2, -14.16, 2.8, ("stone", "#8d8b86"), ("metal", "#9aa2a8"), "#e8e6e0", skirt=None, open=[("s", 0, 2.4, 2.6)])
    for a in (-7, 7):
        for z in (-10, -3.5, 3): s.at(a * .86, z); s.box("stone", (-.35, 0, -.35), (.35, 5, .35), lin("#b8b4a8"), solid=True)
    s.at(0, 1.6); [s.box("metal", (x - .12, 0, -.6), (x + .12, 1.05, .6), lin("#5b6770"), solid=True) or s.box("glow", (x - .1, 1.05, -.5), (x + .1, 1.06, .5), lin("#8fd0ff") * .7) for x in (-2.7, -1.5, 1.5, 2.7)]; s.wall((-6, 0, -.05), (-2.7, 1.1, .05)); s.wall((2.7, 0, -.05), (6, 1.1, .05)); s.rail(-5.6, 1.6, -2.9, 1.6); s.rail(2.9, 1.6, 5.6, 1.6); s.at(0, 1.6); s.wall((-5.6, 0, -.3), (-9, 1.2, .3)); s.wall((5.6, 0, -.3), (9, 1.2, .3)); [s.box("cloth", (x - 1.2, 0, -.35), (x + 1.2, .7, .35), lin("#4f6b46")) or s.box("stone", (x - 1.35, 0, -.42), (x + 1.35, .45, .42), lin("#8d8b86")) for x in (-7.3, 7.3)]
    s.counter(0, -7.4, 4.4, 0, .8, 1.05, "#39505f", "#e4e0d4"); s.at(0, -13.9, 0, 3.4); s.box("metal", (-2.6, -.35, 0), (2.6, .5, .08), lin("#2c3a44")); [s.box("glow", (-2. + i * .6, -.15, .08), (-2. + i * .6 + .36, .28, .1), lin("#dff0ff") * .9) for i in range(7)]; s.y = 0
    s.sofa(-6.6, -7, 90, 2.4, "#4a6478"); s.sofa(-4., -7, -90, 2.4, "#4a6478"); s.table(-5.3, -7, .7, 1.2, .42, 0, "#8a6a48"); s.plant(-8.3, -12.8, 2.1); s.plant(8.3, -12.8, 2.1); s.plant(-8.2, 6.8, 1.9); s.rug(-5.3, -7, 3.4, 3, "#3d5566")
    # the glass booth for the voice pass
    s.at(6.2, -9); g = lin("#55626c"); [s.box("metal", (a, 0, b), (a + .06, 2.5, b + .06), g) for a, b in ((-1.6, -1.6), (1.54, -1.6), (-1.6, 1.54), (-.5, 1.54))]; s.box("metal", (-1.6, 2.5, -1.6), (1.6, 2.58, 1.6), g); s.box("metal", (-1.6, 1.1, -1.6), (-1.56, 1.14, 1.6), g); s.wall((-1.65, 0, -1.6), (-1.5, 2.5, 1.6)); s.wall((-1.6, 0, 1.5), (-.45, 2.5, 1.65)); s.box("metal", (-1.6, 1.1, 1.56), (-.5, 1.14, 1.6), g); s.table(6.4, -10.1, 1.2, .5, .95, 0, "#55626c"); s.monitor(6.6, -10.1, 0, .95, .5, "text", "#8fd0ff"); s.at(6.1, -10., 0, .95); s.cyl("metal", (0, 0, 0), .012, .012, .35, BLACK, 6); s.cyl("metal", (0, .35, .03), .035, .035, .09, DARK, 8); s.y = 0
    for x in (-4.5, 4.5):
        for z in (-9, -2, 5): s.strip(x, z, 4.9, 2.4, turn=90)
    s.light(0, 4.2, -2, "#fff0d8", 2.2, 13, 1); s.light(0, 3.8, -10.5, "#e8f2ff", 1.8, 9); s.light(-6, 3, 5, "#ffd9a8", 2., 9); s.light(6.2, 2.2, -8.8, "#dff0ff", 1.2, 5)
    s.mark("in", 0, 6.2, 180).mark("gate", 0, 2.6, 180).mark("gate2", .9, 2.9, 200).mark("gate3", -.9, 3.9, 170).mark("desk", 0, -6.3, 180).mark("staff", 0, -8.3, 0).mark("booth", 6.1, -9.3, 180).mark("booth2", 5.1, -6.4, 160).mark("tech", 7.1, -7.7, 200).mark("lift", 0, -15.6, 180).mark("lift2", -1., -15.9, 180).mark("lifta", -.6, -15.4, 0).mark("liftb", .7, -15.5, 0).mark("sofa", -5.3, -4.9, 180); return s


@place
def training():  # a mock street with smoke and volunteers
    s = Set("training", 5, amb="#9aa0b0", amb_e=.55, exp=1.45, fog=.012); s.room(-9, -24, 9, 6, 6.5, ("slab", "#8a8c90"), ("plaster", "#9aa0a4"), "#4a5058", win=[("e", -2, 6, 3.4, 5.4)], skirt=None)
    s.at(0, 0); [s.box("glow", (-.07, .004, z), (.07, .012, z + 1.4), lin("#ffe2a0") * .18, skip="Y") for z in np.arange(-22, 4, 2.8)]
    def shop(x0, x1, z, h, c, door=None, side=1):  # a thin house front made of boards
        s.at(0, 0); s.box("wood", (x0, 0, z - .1), (x1, h, z + .1), lin(c), solid=True)
    for x, t, c in ((-8.2, 90, "#8c5a44"), (8.2, -90, "#5f7368")):
        for z in (-18.5, -11.5): s.at(x, z, t); s.box("wood", (-2.6, 0, -.6), (2.6, 3.6, 0), lin(c), solid=True); [s.box("metal", (a - .45, 1.5, 0), (a + .45, 2.8, .03), lin("#2b333a")) for a in (-1.5, 1.5)]; s.box("metal", (-.45, 0, 0), (.45, 2.1, .04), lin(c) * .5); s.box("wood", (-2.6, 3.6, -.6), (2.6, 3.75, .25), lin(c) * .6)
    s.at(0, -14.2); s.box("wood", (-5.6, 0, -.12), (-1.1, 3.4, .12), lin("#7f6a50"), solid=True); s.box("wood", (1.1, 0, -.12), (5.6, 3.4, .12), lin("#7f6a50"), solid=True); s.box("wood", (-1.1, 2.3, -.12), (1.1, 3.4, .12), lin("#7f6a50"))
    s.at(-3.2, -6.5, 12); s.box("metal", (-.9, .25, -2.), (.9, .95, 2.), lin("#9c3b2c"), solid=True); s.box("metal", (-.75, .95, -1.1), (.75, 1.5, .8), lin("#2b333a")); [s.cyl("metal", (a, .32, b), .32, .32, .2, BLACK, 14, axis="x") for a in (-.95, .75) for b in (-1.3, 1.3)]
    for x, z in ((2.4, -4), (3.4, -4.4), (2.9, -5.2), (-5.8, -9), (4.6, -9.2)): s.crate(x, z, .9, .8, .8, 15, "#8a7350")
    s.at(5.4, -21.5); s.box("metal", (-.4, 0, -.3), (.4, 1.5, .3), lin("#c7922f"), solid=True); s.box("metal", (-.3, .6, .3), (.3, 1.3, .33), DARK); s.cyl("metal", (0, 1., .33), .13, .13, .05, lin("#d23b2e"), 12, axis="z"); s.at(-5.6, -21.5); s.box("metal", (-.5, 0, -.3), (.5, 1.7, .3), lin("#5b6770"), solid=True); s.quad("glow", [(-.35, 1., .31), (.35, 1., .31), (.35, 1.5, .31), (-.35, 1.5, .31)], lin("#ffb765") * .5)
    s.rail(-8.9, 3.2, -2, 3.2); s.desk(6.2, 4.6, 180, 2.2, screens=2, kind="cam")
    for z in (-20, -12, -4, 3): s.strip(-3.5, z, 6.3, 3, turn=90); s.strip(3.5, z, 6.3, 3, turn=90)
    s.light(0, 5.4, -2.5, "#ffe8cc", 2.3, 13, 1); s.light(0, 4.6, -11, "#ffb27a", 1.7, 10); s.light(0, 4.8, -19.5, "#cfe0ff", 2., 11)
    s.mark("in", 0, 4.6, 180).mark("start", 0, 1.6, 180).mark("start2", 1.6, 1.8, 180).mark("coach", -2.8, 2.2, 150).mark("car", -1.6, -6.6, -90).mark("hurt", -3.0, -9.3, 30).mark("gap", 0, -12.9, 180).mark("valve", 5.4, -20.6, 180).mark("panel", -5.6, -20.6, 180).mark("vol", 3.4, -17.6, -40).mark("end", 0, -18, 0).mark("end2", 1.3, -18.3, 0).mark("end3", .6, -16.2, 180); return s


@place
def office():  # Marcus Hale's office
    s = Set("office", 6, amb="#9a94a0", amb_e=.55, exp=1.4); s.room(-5, -7, 5, 4, 3.4, ("wood", "#6b4a33"), ("plaster", "#b9ab92"), "#e0d8c8", win=[("n", 0, 7.5, .4, 3.0), ("w", -2.5, 4.2, .4, 3.)], dado=("wood", "#5a3d2a"), view="city")
    s.rug(0, -2.2, 4.4, 3.4, "#6a2f2a"); s.table(0, -4.2, 2.4, 1.1, .77, 0, "#4f3524"); s.office_chair(0, -5.2, 0, "#3a2a22"); s.chair(-.9, -2.5, 180, "#4f3524", "#7a3a2c"); s.chair(.9, -2.5, 180, "#4f3524", "#7a3a2c"); s.monitor(.8, -4.4, 180, .77, .5, "map"); s.at(-.8, -4.1, 0, .77); s.cyl("metal", (0, 0, 0), .07, .09, .02, BRASS, 12); s.cyl("metal", (0, .02, 0), .012, .012, .32, BRASS, 6); s.cyl("glow", (0, .3, 0), .13, .07, .12, lin("#ffcf8a") * .8, 12); s.y = 0
    s.shelf(4.7, -3.6, -90, 2.4, 2.5, .36, "#4f3524"); s.shelf(4.7, -1., -90, 2.4, 2.5, .36, "#4f3524"); s.sofa(-3.9, 1.6, 90, 2.1, "#5a3a30"); s.table(-2.6, 1.6, .6, 1.1, .42, 0, "#4f3524"); s.plant(4.3, 3.3, 1.8); s.plant(-4.4, -6.3, 1.5); s.door(1.8, 4, 180, "#4f3524"); s.pic(-1.2, 1.9, 3.97, 180, 1.3, .8, "#7f9ab0"); s.clock(4.97, 2.75, -2.3, -90); s.counter(3.6, 2.2, 1.5, -90, .5, .85, "#4f3524", "#3a2c20"); s.at(3.6, 2.2, 0, .85); s.cyl("glow", (0, 0, .2), .05, .05, .2, lin("#bcd6e0") * .15, 10); s.cyl("metal", (0, 0, -.1), .04, .04, .1, STEEL, 8); s.y = 0
    s.light(-.6, 2.4, -3.4, "#ffc78a", 2., 7, 1); s.light(-3, 2.4, 1.8, "#ffcf9a", 1.4, 6); s.light(3, 2.5, -1, "#ffcf9a", 1.1, 6); s.light(0, 2.4, -6.4, "#8aa8ff", .9, 6)
    s.mark("in", 1.8, 2.9, 180).mark("a", -.9, -1.5, 180).mark("b", .9, -1.5, 180).mark("marcus", 0, -3.2, 0).mark("vic", 3.1, -2.2, -90).mark("desk", 0, -3.3, 180).mark("win", -2.6, -5.9, 180).mark("door", 1.8, 3.2, 0); return s


@place
def kitchen():  # Noah's rented room above the Marlin: one pot, two forks
    s = Set("kitchen", 7, amb="#7c84a8", amb_e=.5); s.room(-4, -5, 4, 4, 2.9, ("wood", "#8a6445"), ("plaster", "#a9b09a"), "#cfc8b4", win=[("n", 1.6, 2.2, .95, 2.3), ("e", -1, 2.4, .9, 2.3)], view="city")
    s.counter(-2.4, -4.65, 1.6, 0, col="#6f8478"); s.stove(-1.25, -4.65); s.counter(-.35, -4.65, 1.1, 0, col="#6f8478"); s.fridge(-3.6, -3.5, 90, "#c9b48a"); s.at(-2.4, -4.8, 0, 1.6); s.box("wood", (-.8, 0, -.15), (.8, .6, .15), lin("#6f8478") * 1.1); s.y = 0; s.at(-.35, -4.8, 0, 1.6); s.box("wood", (-.5, 0, -.15), (.5, .03, .12), WOOD); [s.cyl("stone", (-.35 + i * .16, .03, 0), .05, .05, .1, lin(c), 8) for i, c in enumerate(("#b5543c", "#e9e0cc", "#3f6a8f", "#e0a03c", "#e9e0cc"))]; s.y = 0
    s.table(1.2, -1.6, 1.2, .9, .75, 0, "#8a5a3a"); s.chair(.25, -1.6, 90, "#6a4630"); s.chair(2.15, -1.6, -90, "#6a4630"); s.at(1.2, -1.6, 0, .75); [s.cyl("stone", (a, 0, 0), .07, .13, .025, CREAM, 12) or s.cyl("cloth", (a, .02, 0), .08, .03, .03, lin("#d9a34a"), 8) for a in (-.35, .35)]; s.cyl("glow", (0, 0, -.25), .03, .03, .1, lin("#ffcf8a") * .7, 6); s.y = 0
    s.bed(-3.3, 2.6, 180, 1.1, "#a3532f"); s.sofa(3.4, 2.2, -90, 1.7, "#4a5f6a"); s.shelf(-.4, 3.8, 180, 1.3, 1.8, .3, "#6a4a30", k=.6); s.crate(1.2, 3.4, .6, .45, .5); s.crate(1.25, 3.4, .45, .35, .4, 20, y=.45, solid=False); s.crate(-1.9, 3.5, .6, .4, .5, 8); s.rug(.9, 1.2, 2.4, 1.8, "#3f6070"); s.door(3.2, 4, 180, "#6b4a33"); s.pic(-3.98, 1.7, .2, 90, .6, .45, "#3b4a7a"); s.pendant(1.2, -1.6, 1.95, 2.9, "#ffc27a", "#b5543c"); s.plant(3.5, -4.5, .9)
    s.light(1.2, 1.9, -1.55, "#ffbf78", 2.2, 6, 1); s.light(-1.8, 2.2, -3.8, "#ffd9a8", 1.3, 4.5); s.light(-2, 2., 2.2, "#ff9a5a", .9, 5); s.light(3, 2., -3.6, "#6f9aff", .8, 5)
    s.mark("in", 3.0, 2.9, 180).mark("stove", -1.25, -3.85, 180).mark("sink", -2.4, -3.85, 180).mark("seat_a", .25, -1.55, 90).mark("seat_b", 2.15, -1.55, -90).mark("window", 1.6, -4.3, 180).mark("window2", 3.2, -1, 90).mark("bag", 1.2, 2.7, 0).mark("bed", -2.4, 2.4, -90).mark("door", 3.1, 3.1, 0).mark("fridge", -2.8, -3.4, -90).mark("plates", -.35, -3.85, 180); return s


@place
def sublet():  # Ethan's flat and the laundromat below it
    s = Set("sublet", 8, amb="#8a90a4", amb_e=.6); s.room(-4, -5, 4, 3, 2.9, ("wood", "#9a8468"), ("plaster", "#c8c4ba"), "#d8d4c8", win=[("n", 0, 2.6, .8, 2.3)], view="city")
    s.bed(-3.2, -3.4, 0, 1.1, "#5d6a74"); s.table(2.6, -3.8, 1.1, .7, .75, 0, "#8a6a48"); s.chair(2.6, -3.1, 180); s.counter(3.65, -.9, 2.2, -90, col="#8a8f92"); s.stove(3.65, .7, -90); s.crate(-3.4, 1.9, .7, .5, .5); s.crate(-2.6, 2.3, .6, .45, .5, 10); s.door(1.2, 3, 180, "#7a6a58"); s.pendant(.2, -1.2, 2.1, 2.9, "#ffe2b8", "#8a8f92"); s.coat(-1.4, 2.98, 180, "#3d4a5a")
    s.room(-5, 12, 5, 20, 3., ("tile", "#b9c4c0"), ("plaster", "#a8c0bc"), "#e0e4dc", win=[("s", 0, 7, .7, 2.5)], skirt="#55626c", view="city")
    for i in range(6): x = -3.75 + i * 1.5; s.at(x, 12.5); s.box("metal", (-.36, 0, -.35), (.36, .95, .33), CREAM * 1.05, solid=True); s.cyl("metal", (0, .48, .33), .23, .23, .03, STEEL, 18, axis="z", cap=False); s.at(x, 12.5); s.quad("metal", [(-.17, .32, .345), (.17, .32, .345), (.17, .66, .345), (-.17, .66, .345)], lin("#26333c")); s.box("metal", (-.3, .82, .33), (.3, .9, .345), DARK)
    s.table(0, 16.2, 2.6, 1., .88, 0, "#c9c2b0", "#7f888c"); s.at(0, 16.2, 0, .88); s.box("cloth", (-.9, 0, -.3), (-.3, .16, .25), lin("#dfe4e6")); s.box("cloth", (.3, 0, -.25), (.8, .22, .2), lin("#8fb0c8")); s.y = 0; s.booth(-4.6, 17.4, 90, 2., "#3f7a8a"); s.door(4.9, 18, -90, "#55626c"); [s.strip(x, 16, 2.9, 2.4, "#eaf6ff", 90) for x in (-2.5, 2.5)]
    s.light(.2, 2., -1.2, "#ffdcb0", 2., 6.5, 1); s.light(-2.6, 2.1, -3.4, "#8aa4ff", .8, 5); s.light(-2.5, 2.6, 16, "#e0f2ff", 1.7, 7); s.light(2.5, 2.6, 16, "#e0f2ff", 1.7, 7)
    s.mark("in", 1.2, 2., 180).mark("mid", .2, -1.4, 0).mark("noah", .2, .5, 180).mark("bed", -2.3, -3, -90).mark("crate", -2.9, 1.3, 0).mark("coat", -1.4, 2.2, 0).mark("table", 2.5, -2.6, 180).mark("door", 1.2, 2.2, 0).mark("wash_in", 3.9, 17.6, -90).mark("fold_a", -1.2, 15.3, 90).mark("fold_b", 1.2, 15.3, -90).mark("sheet", 1.5, 17.2, 180); return s


@place
def calder():  # an office left in one evening, twelve years ago
    s = Set("calder", 9, amb="#56688a", amb_e=.5, exp=1.7, fog=.012); w = ("plaster", "#8f9488"); f = ("wood", "#6a6658")
    s.room(-7, -9, 7, 5, 3.2, f, w, "#8a8a80", open=[("n", 3.5, 1.3, 2.3)], win=[("w", -3, 4, 1., 2.5)], view="night"); s.room(-2, -17, 7, -9.16, 3.2, f, w, "#8a8a80", open=[("s", 3.5, 1.3, 2.3)], win=[("n", 2, 3, 1., 2.5)], view="night")
    for x, z, t in ((-4.6, -6.6, 0), (-1.6, -6.6, 0), (-4.6, -2.2, 0), (-1.6, -2.2, 0), (4.9, -5.2, 90)): s.desk(x, z, t, 1.5, "#6a5a48", 1, "plain", "#0a1420", "#4a4438")
    s.shelf(6.7, -1, -90, 2.4, 2.2, .4, "#6b7276", "boxes", k=.5); s.shelf(6.7, 1.7, -90, 2.4, 2.2, .4, "#6b7276", "boxes", k=.25); s.shelf(-6.7, 2.4, 90, 2.4, 2.2, .4, "#6b7276", "boxes", k=.6)
    for i, c in enumerate(("#5a5348", "#4a5f6a", "#7a4b3a", "#5b6b4c")): s.coat(-3.2 + i * .75, 4.98, 180, c)
    s.door(2.6, 5, 180, "#55524a"); s.papers(-6.98, 1.7, .4, 90, 1.6, 1.2, 10); s.clock(1.2, 2.2, -8.98); s.at(1.2, -8.99, 0, 1.5); s.box("wood", (-.24, -.02, 0), (.24, .0, .05), WOOD2); s.y = 0; s.at(.4, 1.6); [s.box("cloth", (s.R.uniform(-5, 5), .0, s.R.uniform(-5, 2)),) if 0 else None]
    for i in range(26): x, z, t = s.R.uniform(-5.5, 5.5), s.R.uniform(-8, 4), s.R.uniform(0, 360); s.at(x, z, t); s.quad("cloth", [(-.1, .006, .14), (.1, .006, .14), (.1, .006, -.14), (-.1, .006, -.14)], PAPER * s.R.uniform(.5, .8))
    s.shelf(-1.7, -13, 90, 3., 2.3, .45, "#6b7276", "boxes", k=.15); s.table(3.2, -13.4, 2.6, 1.2, .78, 0, "#5f5344"); [s.chair(3.2 + a, -13.4 + b, t, "#55524a") for a, b, t in ((-.7, -.95, 0), (.7, -.95, 0), (-.7, .95, 180), (.9, 1.1, 150))]; s.rack(6.4, -15.6, -90, "#ffb54d", .15); s.rack(6.4, -14.6, -90, "#ffb54d", .1); s.at(3.2, -13.4, 0, .78); s.cyl("stone", (.4, 0, .2), .035, .04, .09, CREAM, 8); s.box("cloth", (-.5, 0, -.2), (-.2, .04, .2), lin("#8c6a3a")); s.y = 0
    s.light(-3, 2.4, -3.4, "#8fb0e8", 1.5, 8, 1); s.light(3.4, 2.3, -3, "#ffb878", .9, 6.5); s.light(3, 2.3, -13.6, "#8fb0e8", 1.3, 7.5); s.light(.8, 2.1, -8, "#ffd9a8", .9, 3.5)
    s.mark("in", 2.6, 3.8, 180).mark("coats", -2, 4.1, 0).mark("desk1", -1.6, -5.2, 180).mark("desk2", -4.6, -.8, 180).mark("cup", 4., -5.2, 90).mark("files", 5.9, .6, 90).mark("rack", 5.5, -15, 90).mark("table", 3.0, -11.9, 180).mark("shelf", -.9, -13, -90).mark("clock", 1.2, -8.2, 180).mark("clock2", .3, -7.6, 150).mark("hall", 3.5, -9.2, 180).mark("noah", 1.2, 3.6, 180).mark("g1", -6, -4.4, 90).mark("g2", 5.6, 3, -90).mark("g3", -5.9, 3.6, 90).mark("g4", 2.4, -4.2, 90).mark("exit", 2.4, -16.2, 180); return s


@place
def print_shop():  # Maya's office above, the print shop below (one floor, two rooms)
    s = Set("print_shop", 10, amb="#8a7c8c", amb_e=.5); s.room(-5, -6, 5, 4, 3., ("wood", "#7a5a40"), ("brick", "#a8836a"), "#c8bfa8", open=[("s", -3, 1.2, 2.3)], win=[("n", 1.5, 3.4, .9, 2.4)], view="city"); s.room(-7, 4.16, 7, 15, 3.6, ("slab", "#8a8880"), ("brick", "#8f6f5c"), "#9a9080", open=[("n", -3, 1.2, 2.3)], win=[("s", 3.5, 4, .8, 2.6)], view="city")
    s.papers(-2.5, 1.65, -5.98, 0, 3.6, 1.9, 34); s.papers(-4.98, 1.65, -2.6, 90, 4.4, 1.9, 36); s.papers(4.98, 1.7, 1.6, -90, 2.6, 1.6, 18); s.table(.6, -2.6, 2.2, 1.1, .76, 0, "#6a4a30"); s.chair(.6, -3.6, 0); s.chair(.2, -1.5, 180); s.shelf(4.7, -1.6, -90, 2.2, 2.4, .36, "#5a3f2a"); s.shelf(4.7, -4.2, -90, 2.2, 2.4, .36, "#5a3f2a"); s.sofa(3.6, 3.4, 180, 1.8, "#6a7a5a"); s.rug(.8, .6, 2.8, 2., "#7a3f2f"); s.coat(-.9, 3.98, 180, "#8c5a2f"); s.pendant(.6, -2.5, 2., 3., "#ffcb8a", "#4f6b5a")
    s.at(.6, -2.6, 0, .76); [s.box("cloth", (a, i * .01, b), (a + .21, i * .01 + .009, b + .29), PAPER * s.R.uniform(.8, 1)) for i, (a, b) in enumerate([(s.R.uniform(-.9, .7), s.R.uniform(-.45, .2)) for _ in range(14)])]; s.box("metal", (.5, .0, -.4), (.85, .16, -.1), DARK); s.y = 0
    for x, z, c in ((-4.4, 8.4, "#4f6a5a"), (.2, 8.4, "#5a5f66")): s.at(x, z); s.box("metal", (-1.1, 0, -.7), (1.1, 1., .7), lin(c), solid=True); s.box("metal", (-1.1, 1., -.5), (-.5, 1.6, .5), lin(c) * .8); s.box("metal", (.6, 1., -.5), (1.1, 1.45, .5), lin(c) * .8); [s.cyl("metal", (a, 1.12, -.6), .11, .11, 1.2, STEEL, 12, axis="z") for a in (-.25, .05, .35)]; s.box("cloth", (-.45, 1.25, -.4), (.55, 1.27, .4), PAPER)
    for i, (x, z) in enumerate(((5.9, 6), (5.9, 7.4), (4.6, 5.3), (-6.2, 12), (-6.1, 13.4), (4.9, 11.5))): s.crate(x, z, 1., .7 + .25 * (i % 3), .9, i * 7 % 20, "#d9cfb8")
    s.door(6.99, 12.8, -90, "#4a5a50"); s.door(-3, 14.98, 180, "#5a4434"); s.strip(-4.4, 8.4, 3.5, 2); s.strip(.2, 8.4, 3.5, 2)
    s.light(.6, 2., -2.4, "#ffc284", 2.1, 6.5, 1); s.light(-3.4, 2.3, -3.6, "#ffd9a8", 1.2, 5.5); s.light(-2.2, 2.9, 8.6, "#ffe6c4", 1.9, 8); s.light(4.4, 2.6, 12, "#9ab0ff", 1.1, 7)
    s.mark("in", -3, 13.6, 180).mark("up", -3, 3.2, 180).mark("desk", .6, -1.3, 180).mark("maya", .6, -3.7, 0).mark("wall", -3.9, -2.6, -90).mark("wall2", -2.6, -5, 180).mark("window", 2.4, -4.9, 180).mark("shelf", 3.8, -2.8, 90).mark("coat", -.9, 3.2, 0).mark("press", -2.3, 9.6, 160).mark("press2", 1.9, 9.4, -90).mark("side", 5.9, 12.8, 90).mark("street", -3, 14, 0).mark("glove", 2.6, 2.4, 0).mark("floor", -1.4, .4, 180).mark("g1", -5.4, 13.4, 0).mark("g2", 5.2, 13.6, 180).mark("g3", 3.4, 6.4, -90).mark("ma", 1.6, -.9, 210); return s


@place
def archive():  # Hall of Records, stack level C
    s = Set("archive", 11, amb="#6f7690", amb_e=.42, exp=1.6, fog=.01); s.room(-11, -22, 11, 5, 3.6, ("slab", "#8a8478"), ("plaster", "#a09a8a"), "#8a867a", skirt=None)
    for i, z in enumerate((-4, -8, -12, -16)):
        for x in (-7.4, -2.5, 2.5, 7.4):
            if (x, z) == (2.5, -12): s.shelf(x, z, 0, 4., 2.7, .5, "#6b7276", "boxes", 5, k=.95); continue
            s.shelf(x, z, 0, 4., 2.7, .5, "#6b7276", "boxes", 5, k=.93)
    s.shelf(-10.6, -19.6, 90, 3.6, 2.7, .5, "#6b7276", "boxes", 5); s.at(4., -20.4); s.shelf(4., -21.6, 0, 3.4, 2.7, .5, "#6b7276", "boxes", 5, k=0); s.shelf(7.9, -21.6, 0, 3.6, 2.7, .5, "#6b7276", "boxes", 5); s.counter(-6.4, 2., 3.4, 0, .7, 1., "#5a4434", "#7a5f44"); s.table(-1, -20.3, 2., .9, .78, 0, "#6a4a30"); s.chair(-1, -19.4, 180); s.door(8, 5, 180, "#5a4434"); s.door(-10.99, -14, 90, "#7a3a2c"); s.sign(-10.95, 2.5, -14, 90, .9, .3, "#ff8a5a")
    s.at(-1, -20.3, 0, .78); s.box("cloth", (-.5, 0, -.25), (.1, .05, .2), lin("#3f4f3a")); s.cyl("metal", (.7, 0, -.2), .06, .08, .02, BRASS, 10); s.cyl("metal", (.7, .02, -.2), .012, .012, .3, BRASS, 6); s.cyl("glow", (.7, .3, -.2), .12, .05, .08, lin("#ffcf8a"), 10); s.y = 0
    for z in (-2, -10, -18): s.strip(0, z, 3.5, 2.2, "#ffe8c8", 0, .6)
    s.light(0, 3.1, -2, "#ffdcae", 1.7, 9, 1); s.light(0, 3.1, -10, "#ffdcae", 1.5, 9); s.light(.5, 2.2, -19.2, "#ffc88a", 1.8, 7); s.light(-8.6, 2.6, -14, "#8aa4e0", 1., 7)
    s.mark("in", 8, 3.7, 180).mark("maya", 6.6, 3.2, 180).mark("ledger", -6.4, .9, 0).mark("gap", 4., -20.6, 180).mark("dust", 2.5, -11, 180).mark("slip", -1, -19, 180).mark("copy", 7.9, -20.6, 180).mark("stair", -10, -14, -90).mark("m2", 5.2, -19.8, -140).mark("g1", -9.9, -6, 90).mark("g2", 9.9, -6, -90).mark("g3", 9.9, -14, -90).mark("g4", -4.9, -14, 90).mark("g5", 0, -10, 90).mark("g6", -9.9, -10, 90).mark("hide", 0, -6, 180); return s


@place
def floor13():  # the hidden processing floor
    s = Set("floor13", 12, amb="#3f5f8a", amb_e=.55, exp=1.65, fog=.02, bg="#03070c"); s.room(-12, -30, 12, 5, 4.6, ("metal", "#4a5864"), ("metal", "#55646f"), "#2a343c", open=[("s", 0, 2.2, 2.5)], skirt=None); s.room(-2., 5.16, 2., 10, 2.7, ("metal", "#5a666e"), ("metal", "#7a868e"), "#c0c8cc", open=[("n", 0, 2.2, 2.5)], skirt=None)
    for x in (-9.6, -6.4, -3.2, 3.2, 6.4, 9.6):
        for z in np.arange(-24, 0, 1.): 
            if abs(z + 8) < .6 or abs(z + 16) < .6 or abs(z + 9) < .6 or abs(z + 17) < .6: continue
            s.rack(x, z, 90 if x < 0 else -90, "#9ad0ff", .5, 2.5, 1., oracle=True)
    s.at(0, -27); s.cyl("metal", (0, 0, 0), 1.5, 1.4, .5, lin("#33424c"), 24); s.cyl("glow", (0, .5, 0), .75, .75, 3.6, ORACLE * .3, 24, cap=False); s.wall((-1.2, 0, -1.2), (1.2, 3, 1.2)); [s.cyl("metal", (0, .9 + i * .8, 0), .95, .95, .09, STEEL * .7, 24) for i in range(5)]
    s.desk(-5.6, -27.6, 0, 1.8, "#4a5864", 2, "text", "#35ff9a", None); s.desk(5.6, -27.6, 0, 1.8, "#4a5864", 2, "map", "#35ff9a", None)
    for x, z in ((-11.5, -8.4), (11.5, -16.4), (-11.5, -25)): t = 90 if x < 0 else -90; s.at(x, z, t); s.box("metal", (-.5, .4, -.4), (.5, 1.9, -.1), lin("#c7922f") * .8, solid=True); s.box("metal", (-.35, .7, -.1), (.35, 1.6, -.07), DARK); s.cyl("glow", (0, 1.72, -.09), .05, .05, .03, lin("#ff9a5a"), 10, axis="z")
    for z in (-3, -11, -19, -27): s.strip(-1.6, z, 4.5, 3, "#bfe0ff", 90, .7); s.strip(1.6, z, 4.5, 3, "#bfe0ff", 90, .7)
    s.at(0, 0); [s.box("metal", (-11.5, 4.1, z - .15), (11.5, 4.3, z + .15), DARK) for z in (-4, -12, -20)]
    s.light(0, 3.8, -5, "#9ac8ff", 2., 11, 1); s.light(-7.6, 3.4, -13, "#6fb0ff", 1.6, 10); s.light(0, 2.4, -25.6, "#35ff9a", 1.9, 9); s.light(7.6, 3.4, -13, "#6fb0ff", 1.6, 10)
    s.mark("lift", 0, 8.6, 180).mark("in", 0, 3.6, 180).mark("p1", -10.9, -8.4, -90).mark("p2", 10.9, -16.4, 90).mark("p3", -10.9, -25, -90).mark("log", -5.6, -26.8, 180).mark("tree", 5.6, -26.8, 180).mark("vic", -2.4, -24.6, 150).mark("core", 0, -24.9, 180).mark("out", 0, 4.2, 0).mark("out2", 0, 7.4, 0).mark("g1", -1, -12, 0).mark("g2", 8, -8.5, -90).mark("g3", -8, -16.5, 90).mark("g4", 1, -3, 180).mark("g5", -8, -8.5, 90).mark("g6", 8, -16.5, -90).mark("shaft", -4.8, -16.5, -90).mark("window", 11, -27.5, 90); return s


@place
def ops():  # the VANTAGE operations room
    s = Set("ops", 13, amb="#7f8fae", amb_e=.55); s.room(-8, -10, 8, 6, 4.2, ("tile", "#6a7078"), ("plaster", "#8d959c"), "#4a525a", open=[("s", 5, 1.8, 2.4)], skirt="#3a4148"); s.room(3.4, 6.16, 6.6, 9.4, 2.6, ("metal", "#5a666e"), ("metal", "#8a949a"), "#d0d6d8", open=[("n", 5, 1.8, 2.4)], skirt=None)
    for i in range(5):
        for j in range(2): s.at(-5 + i * 2.5, -9.95, 0, 1.3 + j * 1.35); s.box("metal", (-1.2, -.62, 0), (1.2, .62, .06), BLACK); s.show(0, 0, .065, 2.3, 1.16, ["cam", "map", "graph", "cam"][(i + j) % 4], lin(["#8fc4ff", "#6fb4ff", "#9ad0ff"][(i * 2 + j) % 3])); s.y = 0
    for x, z in ((-4.6, -5), (-1.5, -5), (1.6, -5), (-4.6, -1.6), (-1.5, -1.6), (1.6, -1.6), (4.7, -5)): s.desk(x, z, 0, 1.9, "#5a5f64", 2, ["cam", "map", "text", "graph"][int(s.R.integers(4))])
    s.plant(7.3, -9.2, 1.7); s.plant(-7.3, 5.2, 1.5); s.sofa(-6.8, 2.4, 90, 2., "#4a6478"); s.counter(-3, 5.5, 2.4, 180, .6, .9, "#5a666e"); s.at(-2.6, 5.5, 0, .9); s.cyl("stone", (0, 0, 0), .05, .07, .1, lin("#b5543c"), 10); s.y = 0; s.door(-7.99, -3, 90, "#55626c"); s.papers(7.98, 1.6, 1.5, -90, 2., 1.3, 8)
    for x in (-4.5, 0, 4.5): s.strip(x, -3.5, 4.1, 2.4, "#eaf4ff", 90, .7)
    s.light(0, 3.4, -3, "#dfeaff", 2., 11, 1); s.light(-3, 2.4, -8.2, "#7ab4ff", 1.8, 8); s.light(4, 2.4, -8.2, "#7ab4ff", 1.6, 8); s.light(-3, 2.8, 3.4, "#ffd9a8", 1.6, 7)
    s.mark("in", 5, 4.6, 180).mark("desk", 1.6, -4.0, 180).mark("seat", -1.5, -3.95, 180).mark("desk_side", -.1, -4.1, 180).mark("soup", .2, -3.4, 120).mark("wall", 0, -8.3, 180).mark("pens", -3, 4.6, 0).mark("paper", 7, 1.5, 90).mark("a", 3.1, 1.4, -90).mark("b", -5.4, 2.4, -90).mark("c", 3.2, -3.2, 150).mark("lift", 5, 7.9, 180).mark("lift_out", 5, 5.1, 180).mark("marcus", 5, 7.6, 180).mark("vic", 3.7, 4.4, 60).mark("col", -4.6, -4, 180); return s


@place
def diner():  # the Marlin, before dawn
    s = Set("diner", 14, amb="#7a86ac", amb_e=.5); s.room(-7, -5, 7, 4, 3.1, ("tile", "#a8a08c"), ("plaster", "#b8a888"), "#d8cfb8", win=[("s", -2.5, 7.5, .85, 2.5), ("w", -.5, 5, .85, 2.5)], dado=("metal", "#8c3b2e"), view="city")
    for x in (-5, -2.2, .6): s.booth(x - .95, 2.6, 90, 1.5); s.booth(x + .95, 2.6, -90, 1.5); s.table(x, 2.6, .8, 1.3, .76, 0, "#d8cfbd", "#8a929a"); s.pendant(x, 2.5, 1.9, 3.1, "#ffc27a", "#8c3b2e")
    s.counter(-.5, -2.4, 7., 0, .7, 1.02, "#8c3b2e", "#d8cfbd"); [s.stool(x, -1.5) for x in np.arange(-3.5, 2.6, 1.)]; s.counter(-.5, -4.6, 7, 0, .5, .95, "#6b7276"); s.at(-2, -4.7, 0, .95); s.box("metal", (-.4, 0, -.15), (.4, .6, .2), STEEL); s.cyl("metal", (1.2, 0, 0), .14, .14, .35, STEEL, 12); [s.cyl("stone", (2 + i * .14, 0, 0), .05, .05, .09, CREAM, 8) for i in range(6)]; s.y = 0
    s.at(5.9, -4.5); s.box("metal", (-.5, 0, -.3), (.5, 1.5, .3), lin("#7a4b2f"), solid=True); s.box("glow", (-.4, .7, .3), (.4, 1.35, .32), lin("#ff9a5a") * .5); s.door(5.4, 4, 180, "#4a6a72", glass=True); s.sign(-.5, 2.5, -4.97, 0, 3.4, .55, "#ffb050"); s.pic(4., 1.9, -4.97, 0, .8, .55, "#3f6a8f"); s.plant(6.4, 3.3, 1.2)
    s.at(-2.2, 2.6, 0, .76); [s.cyl("stone", (a, 0, b), .08, .12, .02, CREAM, 12) or s.cyl("cloth", (a, .02, b), .04, .03, .02, lin("#ffc43a"), 8) for a, b in ((-.2, 0), (.2, 0))]; s.cyl("metal", (0, 0, -.45), .03, .03, .1, lin("#b5382c"), 8); s.y = 0
    s.light(-2.2, 1.9, 2.5, "#ffbd78", 2.1, 6, 1); s.light(.6, 1.9, 2.5, "#ffbd78", 1.1, 5); s.light(-1, 2.6, -2.8, "#ffe0b4", 1.6, 7); s.light(-6, 2.2, .5, "#7a9aff", 1., 6)
    s.mark("in", 5.3, 2.7, 200).mark("bar", -.5, -1.4, 180).mark("seat_a", -3.1, 2.5, 90).mark("seat_b", -1.3, 2.5, -90).mark("booth", -2.2, 1.3, 0).mark("door", 5.3, 3., 0).mark("wash", -6.2, -3.6, -150).mark("wash2", 3.8, -.4, 90).mark("glass", -.4, 3., 0).mark("cook", -.5, -3.5, 0); return s


@place
def loft():  # Tannery Lofts: six students and a pot of soup
    s = Set("loft", 15, amb="#8a7c98", amb_e=.5); s.room(-8, -11, 8, 5, 4.4, ("wood", "#8f7352"), ("brick", "#b0785c"), "#8a7a6a", win=[("n", -3, 5, 1., 3.6), ("n", 4, 4, 1., 3.6), ("e", -4, 5, 1., 3.6)], view="city"); s.room(-8, 5.16, -2, 12, 3.2, ("slab", "#7a7c80"), ("brick", "#8a7064"), "#6a6c70", skirt=None, open=[("n", -5, 1.4, 2.4)]); s.solid = [q for q in s.solid if not (q[0][2] >= 5 and q[1][2] < 5.4 and q[0][0] < -5.7 and q[1][0] > -4.3)]
    s.at(-5, 5); s.marks = {}
    s.table(-3.5, -6, 2.6, 1.1, .78, 0, "#8a6a48"); s.table(1.5, -7.2, 2.6, 1.1, .78, 0, "#8a6a48"); s.table(4.6, -1.6, 2., 1., .78, 90, "#8a6a48"); [s.chair(x, z, t, "#5f6a5a") for x, z, t in ((-4.2, -7, 0), (-2.8, -5, 180), (1.1, -6.2, 180), (2.2, -8.2, 0), (5.6, -1.2, -90))]
    for x, z in ((-3.9, -6), (1.2, -7.2), (4.6, -2.)): s.at(x, z, 0, .78); [s.cyl("metal", (i * .22, 0, s.R.uniform(-.3, .3)), .04, .04, .13, lin(c), 8) or s.cyl("glow", (i * .22, .13, 0), .012, .012, .02, lin("#ffb765"), 6) for i, c in enumerate(("#e9e0cc", "#3f6a8f", "#c7922f"))]; s.y = 0
    s.monitor(2.3, -7.3, 0, .78, .56, "graph", "#ffb765"); s.monitor(-2.8, -6.1, 20, .78, .5, "graph", "#ffb765"); s.sofa(5.6, 3.9, 180, 2.2, "#a3532f"); s.rug(4.2, 2, 3.4, 2.4, "#3f6070"); s.shelf(-7.7, -2, 90, 2.4, 2.3, .36, "#6a4a30"); s.counter(-1, 4.5, 2.4, 180, .6, .92, "#7a6a50"); s.at(-1, 4.5, 0, .92); s.cyl("metal", (0, 0, 0), .2, .21, .26, lin("#8a929a"), 14); s.y = 0; s.papers(7.98, 1.7, 1, -90, 2.6, 1.7, 22); s.at(-7.98, -6.5, 90, 1.8); s.box("cloth", (-1.3, -.8, 0), (1.3, .8, .03), PAPER); [s.box("cloth", (-1.1 + i * .24, -.65, .031), (-1.0 + i * .24, -.65 + .1 * i + s.R.uniform(0, .25), .035), lin("#c0503a")) for i in range(9)]; s.y = 0
    s.plant(6.9, -9.9, 1.9); s.plant(-7.2, -10, 1.6); s.plant(.2, -10.2, 1.2); [s.pendant(x, z, 2.5, 4.4, "#ffc884", "#3a4a44") for x, z in ((-3.5, -6), (1.5, -7), (4.6, -1))]; s.door(-5, 12, 180, "#7a3a2c"); s.door(-7.99, 9, 90, "#55626c")
    s.light(-3.3, 2.4, -5.6, "#ffc07a", 2., 8, 1); s.light(2.4, 2.4, -6.4, "#ffc07a", 1.6, 8); s.light(4, 2.4, .4, "#ffb070", 1.5, 8); s.light(-5, 2.6, 8.6, "#9ab4e8", 1.3, 7)
    s.mark("in", -5, 10.6, 180).mark("panel", -7, 9, -90).mark("door", -5, 6.6, 180).mark("inside", -4.6, 3.2, 180).mark("ayala", -1.2, -2.4, 0).mark("ethan", -2.2, .2, 180).mark("noah", -.2, .2, 180).mark("chart", -7, -6.5, -90).mark("s1", -4.6, -3.8, 40).mark("s2", 2.8, -4.8, -20).mark("s3", 1.4, -4.6, 0).mark("copy", 2.2, -6.2, 180).mark("sensors", -3.9, -4.7, 180).mark("team", -5, 6.2, 180).mark("team2", -4.3, 8, 180).mark("team3", -5.7, 8.2, 180).mark("block", -5, 4.2, 0); return s


@place
def ballroom():  # Hotel Marisol
    s = Set("ballroom", 16, amb="#8f7f70", amb_e=.55, exp=1.4); s.room(-12, -18, 12, 8, 7., ("wood", "#8a5a38"), ("plaster", "#d2bd96"), "#e8dcc0", open=[("s", -9, 1.6, 2.5)], win=[("n", -7, 3.4, .5, 5.6), ("n", 0, 3.4, .5, 5.6), ("n", 7, 3.4, .5, 5.6)], dado=("wood", "#6a3a2a"), view="city"); s.room(-11, 8.16, -7, 22, 3., ("slab", "#8a8880"), ("plaster", "#a8a498"), "#b8b4a8", open=[("n", -9, 1.6, 2.5)], skirt=None)
    for x in (-11.4, 11.4):
        for z in (-14, -7, 0, 6): s.at(x, z); s.box("stone", (-.4, 0, -.4), (.4, 7, .4), lin("#e0cfa8"), solid=True); s.at(x * .955, z, 90 if x < 0 else -90); s.box("glow", (-.07, 2.4, .0), (.07, 2.8, .12), lin("#ffd08a"))
    for x, z in ((-5, -10), (0, -12.5), (5, -10), (-7, -3), (7, -3), (-3, 2.5), (4, 3)): s.at(x, z); s.cyl("cloth", (0, .7, 0), .85, .85, .05, lin("#efe6d2"), 22); s.cyl("cloth", (0, .25, 0), .78, .85, .45, lin("#efe6d2") * .9, 22, cap=False); s.cyl("metal", (0, 0, 0), .3, .1, .3, BRASS, 12); s.wall((-.8, 0, -.8), (.8, .75, .8)); s.cyl("glow", (0, .75, 0), .03, .03, .2, lin("#ffd08a") * .8, 6); [s.cyl("glow", (np.cos(a) * .5, .75, np.sin(a) * .5), .025, .03, .14, lin("#ffe0a0") * .12, 6) for a in (0, 1.6, 3.1, 4.7)]
    for x, z in ((-5, -5), (5, -5), (0, 3)):  # chandeliers
        s.at(x, z, 0, 4.7); s.box("metal", (-.02, .3, -.02), (.02, 2.3, .02), BRASS); [s.cyl("metal", (0, h, 0), r, r, .05, BRASS, 20) for r, h in ((.9, 0), (.55, .35))]; [s.cyl("glow", (np.cos(a) * r, h + .05, np.sin(a) * r), .035, .03, .14, lin("#ffe0a0") * 1.2, 6) for r, h, n in ((.85, 0, 10), (.5, .35, 6)) for a in np.linspace(0, 6.28, n, False)]; s.y = 0
    s.at(0, -16.4); s.box("wood", (-4.4, 0, -1.3), (4.4, .45, 1.3), lin("#5a3424"), solid=True); s.box("cloth", (-4.4, .45, -1.3), (4.4, .46, 1.3), lin("#7a2a24"), skip="Y"); s.at(-1.4, -16); s.box("wood", (-.3, .45, -.2), (.3, 1.55, .2), WOOD2); s.at(0, 7.95, 180, 3.2); s.box("metal", (-3, -.8, 0), (3, .8, .05), lin("#26323c")); [s.box("glow", (-2.2 + i * .65, -.2, .05), (-2.2 + i * .65 + .4, .28, .07), lin("#dff0ff") * .7) for i in range(7)]; s.y = 0
    s.counter(10.4, 3.5, 4, -90, .7, 1.05, "#5a3424", "#3a2c20"); s.plant(-10.4, -16.6, 2.2); s.plant(10.4, -16.6, 2.2); s.at(0, 0); [s.box("wood", (-10.9, -.0, z), (-7.1, .0 + .02, z + .3), lin("#6a6c70")) for z in np.arange(9, 22, .6)]; s.door(-9, 22, 180, "#5a4434")
    s.light(-5, 4.2, -5, "#ffc884", 2.4, 12, 1); s.light(5, 4.2, -5, "#ffc884", 2.2, 12); s.light(0, 4.2, 3, "#ffc884", 2.2, 12); s.light(-9, 2.4, 14, "#ffb070", 1., 8)
    s.mark("in", -9, 6, 180).mark("window", 0, -14.2, 180).mark("ethan", -8.6, -15.3, 120).mark("marcus", -7.0, -14.8, -120).mark("stage", 1.5, -14.3, 0).mark("g1", -3.4, -8.2, 60).mark("g2", 6.4, -8, -60).mark("g3", -5.4, -1.2, 120).mark("g4", 5.2, -1.4, 200).mark("g5", 2.2, 1.4, 90).mark("g6", -1.6, -10.4, 30).mark("guard", 9.6, -9.4, -90).mark("guard2", -9.8, 1.8, 90).mark("bar", 9.2, 3.5, 90).mark("t1", -6.4, -8.2, 120).mark("t2", 7, -.6, 180).mark("t3", -1.2, 4.6, 150).mark("waiter", 3.2, -6.5, 150).mark("exit", -9, 7.2, 0).mark("stairs", -9, 20.5, 0).mark("stairs2", -8, 19.6, 180); return s


@place
def planet():  # the Orrery Planetarium
    s = Set("planet", 17, amb="#6a6fa8", amb_e=1.5, exp=1.6, bg="#04050c"); N = 24; R = 10.5; H = 2.6; s.at(0, 0); c = lin("#6a5a50"); s.solid.append([[-12, -1, -12], [12, 0, 12]])
    a = np.linspace(0, 2 * np.pi, N + 1)
    for p, q in zip(a, a[1:]):
        m = (p + q) / 2; A, C = np.array([np.cos(p) * R, 0, np.sin(p) * R]), np.array([np.cos(q) * R, 0, np.sin(q) * R]); s.quad("wood", [(0, 0, 0), tuple(C), tuple((A + C) / 2 * 1.0), tuple(A)], lin("#6b4a3a")); u = np.array([0, H, 0])
        if not (abs(m - np.pi / 2) < .14): s.quad("wood", [A, C, C + u, A + u], lin("#7a5644")); s.quad("cloth", [A * .995 + u * .4, C * .995 + u * .4, C * .995 + u * .9, A * .995 + u * .9], lin("#3a2f5a")); 
        mid = (A + C) / 2
        if not (abs(m - np.pi / 2) < .14): L = .75 + abs(np.sin(2 * m)) * .6; s.solid.append([[min(A[0], C[0]) - .15, 0, min(A[2], C[2]) - .15], [max(A[0], C[0]) + .15, 3, max(A[2], C[2]) + .15]])
        for i in range(7):  # the dome
            e, f = i / 7 * np.pi / 2, (i + 1) / 7 * np.pi / 2; r0, r1, y0, y1 = R * np.cos(e), R * np.cos(f), H + 6.2 * np.sin(e), H + 6.2 * np.sin(f); s.quad("glow", [(np.cos(p) * r0, y0, np.sin(p) * r0), (np.cos(q) * r0, y0, np.sin(q) * r0), (np.cos(q) * r1, y1, np.sin(q) * r1), (np.cos(p) * r1, y1, np.sin(p) * r1)], lin("#1c2444") * (.25 - .02 * i))
    def star(x, z, r, col=CREAM, k=1.):  # a star painted on the dome, seen from below
        d = np.hypot(x, z) / R; y = H + 6.2 * np.sqrt(max(0, 1 - d * d)) - .25; P = np.array([x * .97, y, z * .97]); n = np.array([x / R / R, y / 6.2 / 6.2, z / R / R]); n /= np.linalg.norm(n); t = np.cross(n, [0, 0, 1.]); t /= np.linalg.norm(t); b = np.cross(n, t); s.at(0, 0); s.quad("glow", [P - t * r, P - b * r, P + t * r, P + b * r], col * k); s.quad("glow", [P + b * r, P + t * r, P - b * r, P - t * r], col * k); return P
    for i in range(120): t, r = s.R.uniform(0, 6.28), R * .93 * np.sqrt(s.R.random()); star(np.cos(t) * r, np.sin(t) * r, s.R.uniform(.02, .06), CREAM, s.R.uniform(.2, .8))
    p, q = star(-1.5, -3.2, .22, lin("#ffe6b8"), 1.4), star(1.7, -2.4, .22, lin("#ffe6b8"), 1.4); d = q - p; t = np.cross(d / np.linalg.norm(d), [0, .9, .4]); t /= np.linalg.norm(t); t *= .025; s.quad("glow", [p - t, q - t, q + t, p + t], lin("#ffe6b8") * .5); s.quad("glow", [p + t, q + t, q - t, p - t], lin("#ffe6b8") * .5)
    for ring, n, r in ((0, 14, 5.2), (1, 18, 6.9), (2, 22, 8.6)):
        for i in range(n):
            t = i / n * 2 * np.pi
            if min(abs((t - k + np.pi) % (2 * np.pi) - np.pi) for k in (np.pi / 2, -np.pi / 2, 0, np.pi)) < .24: continue
            s.at(np.cos(t) * r, np.sin(t) * r, np.degrees(np.arctan2(-np.cos(t), -np.sin(t)))); s.box("cloth", (-.27, .3, -.22), (.27, .46, .25), lin("#7a2a34")); s.box("cloth", (-.27, .46, -.28), (.27, 1.05, -.18), lin("#7a2a34") * .9); s.box("metal", (-.3, 0, -.15), (-.27, .6, .2), DARK); s.box("metal", (.27, 0, -.15), (.3, .6, .2), DARK); s.wall((-.24, 0, -.2), (.24, .8, .2))
    s.at(0, 0); s.cyl("metal", (0, 0, 0), 1.0, .9, .9, lin("#3a3f4a"), 20); s.cyl("metal", (0, .9, 0), .28, .2, .5, BRASS, 14); s.cyl("metal", (-.9, 1.55, 0), .26, .26, 1.8, lin("#2f343e"), 16, axis="x"); [s.cyl("metal", (x - .2, 1.55, 0), .42, .42, .4, lin("#2f343e"), 18, axis="x") for x in (-1, 1)]; s.box("metal", (-.2, 1.4, .3), (.2, 1.7, .6), BRASS); s.cyl("glow", (0, 1.55, .6), .09, .11, .05, lin("#fff0d0"), 12, axis="z"); s.cyl("metal", (.55, 1.95, .1), .34, .34, .05, STEEL, 20, axis="z"); s.wall((-.95, 0, -.95), (.95, 1.6, .95))
    s.room(-3, 10.4, 3, 15, 2.8, ("wood", "#6b4a3a"), ("wood", "#7a5644"), "#4a4050", open=[("n", 0, 2.7, 2.6)], skirt=None); s.solid = [b for b in s.solid if not (b[0][2] > 10 and b[1][2] < 10.5 and b[1][1] > 1 and b[0][0] < 1.2 and b[1][0] > -1.2)]; s.door(0, 15, 180, "#4f3524", 1.6); s.table(-4.2, 2.8, 1.6, .9, .76, 20, "#6a4a30"); s.crate(3.8, 3.2, .7, .5, .5, 10)
    s.light(0, 3.2, 2.2, "#ffc890", 1.7, 10, 1); s.light(0, 4.5, -5, "#7f8cff", 1.5, 11); s.light(-4, 1.6, 3.4, "#ff9a50", 1.1, 5); s.light(0, 2.2, 12.5, "#8a9ae0", 1., 6)
    s.mark("in", 0, 13.6, 180).mark("lamp", -.6, 1.7, 180).mark("reel", 1.3, 1.2, -130).mark("seat", 3.6, -1.9, 120).mark("bench", -3.9, 1.7, 160).mark("a", -1.4, 3.2, 170).mark("b", 1.4, 3.2, 190).mark("maya", -2.8, 3.9, 130).mark("owen", -3.6, .2, 100).mark("daniel", 2.9, 2.0, -110).mark("vic", .9, 8.6, 190).mark("mid", 0, 3.4, 180).mark("mid2", 1.2, 4.6, 190).mark("lie_a", -.5, -2.3, 180).mark("lie_b", .5, -2.3, 180).mark("door", 0, 12.8, 0).mark("scarf", -3.6, -2.2, -120).mark("screen", 0, -6, 180).mark("fa", -.7, 2.4, 180).mark("fb", .7, 2.4, 180); return s


@place
def corran():  # Corran Court: a hall, three flats, and the water
    s = Set("corran", 18, amb="#5f6f92", amb_e=.5, exp=1.7, fog=.014); f, w = ("slab", "#7a766c"), ("plaster", "#8d9a90")
    s.room(-3, -20, 3, 6, 3., f, w, "#a8a498", open=[("w", -5, 1.2, 2.3), ("e", -9, 1.2, 2.3), ("w", -15, 1.2, 2.3), ("s", 0, 1.8, 2.4)], skirt="#4a5048")
    for side, z, c in ((-1, -5, "#b0785c"), (1, -9, "#7a8fa0"), (-1, -15, "#a89a6a")):
        x0, x1 = (-10, -3.16) if side < 0 else (3.16, 10); s.room(x0, z - 3, x1, z + 3, 2.9, ("wood", "#7a5f48"), ("stone", c), "#c0b8a4", open=[("e" if side < 0 else "w", z, 1.2, 2.3)], win=[("w" if side < 0 else "e", z, 2.4, .9, 2.2)], view="night"); m = (x0 + x1) / 2
        s.sofa(m, z - 2.4, 0, 1.9, ["#6a4a5a", "#4f6a5a"][z % 2]); s.table(m + .2, z + 1.2, 1.1, .8, .74, 0); s.chair(m - .7, z + 1.2, 90); s.shelf(m + side * 1.9, z + 2.75, 180, 1.2, 1.9, .3); s.rug(m, z - .8, 2.2, 1.5, "#6a3f2f"); s.pic(m - 1.6, 1.7, z - 2.98, 0, .6, .45, "#8a9a5a")
    s.at(6.4, -6.6); s.table(6.9, -11.2, 1.1, .5, .8, 0); s.at(6.9, -11.2, 0, .8); s.box("metal", (-.4, 0, -.18), (.4, .38, .18), lin("#9ab8c0") * .6); s.box("glow", (-.38, .03, -.17), (.38, .34, .185), lin("#5aa0c0") * .25); s.y = 0
    s.at(-5.9, -13.8); s.table(-7.9, -16.8, .7, .5, .7, 0); s.at(-7.9, -16.8, 0, .7); s.box("wood", (-.25, 0, -.12), (.25, .3, .12), WOOD); s.box("glow", (-.18, .08, .12), (.06, .22, .13), lin("#ffb765") * .7); s.cyl("metal", (.15, .15, .12), .04, .04, .03, BRASS, 8, axis="z"); s.y = 0
    s.at(2.9, 3.4, -90); s.box("metal", (-.5, .5, 0), (.5, 1.9, .2), lin("#6b7276")); s.box("metal", (-.4, .6, .2), (.4, 1.8, .22), DARK); [s.box("glow", (-.3, .8 + i * .22, .22), (-.22, .86 + i * .22, .235), lin("#ffb765")) for i in range(4)]; s.door(2.99, -16, -90, "#7a3a2c"); s.at(0, -19.9); s.box("metal", (-1., 0, 0), (1., 2.3, .08), STEEL * .8); s.box("metal", (-.02, 0, .08), (.02, 2.3, .1), BLACK); [s.strip(0, z, 2.9, 1.4, "#ffe8c8", 90, .6) for z in (2, -6, -13)]
    s.room(-6, 6.16, 6, 14, 3.4, ("slab", "#6a6c70"), ("brick", "#7f6a60"), None, open=[("n", 0, 1.8, 2.4)], skirt=None, win=[("s", 0, 6, .8, 2.8)], view="night"); s.crate(4.6, 8, 1, .9, .9); s.crate(-4.8, 12, 1, .7, .9, 8)
    s.light(0, 2.6, .5, "#ffd0a0", 1.5, 8, 1); s.light(0, 2.6, -12, "#ffd0a0", 1.4, 9); s.light(-6.4, 2.3, -10, "#8ab0e8", 1.2, 9); s.light(0, 2.8, 10, "#8aa8f0", 1.3, 9)
    s.mark("in", 0, 12, 180).mark("hall", 0, 2, 180).mark("fuse", 2.1, 3.4, 90).mark("f1", -6.4, -4.6, -90).mark("f2", 6.2, -8.9, 90).mark("f3", -7, -15.2, -90).mark("lift", 0, -19, 180).mark("valve", 2.2, -16, 90).mark("safe", 0, 10.6, 0).mark("safe2", -2.4, 11, 20).mark("safe3", 2.4, 11, -20).mark("safe4", -3.6, 9.4, 60).mark("door3", -2.2, -15, -90); return s


@place
def tunnel():  # the harbour tunnel, and the service tunnels under Central Exchange
    s = Set("tunnel", 19, amb="#6f6a72", amb_e=.45, exp=1.6, fog=.02); s.at(0, 0); W = 6.; s.quad("slab", [(-W, 0, 8), (W, 0, 8), (W, 0, -60), (-W, 0, -60)], lin("#5a5c60")); s.solid += [[[-W, -1, -60], [W, 0, 8]], [[-W - 1, 0, -60], [-W + .4, 6, 8]], [[W - .4, 0, -60], [W + 1, 6, 8]], [[-W, 0, 8], [W, 6, 9]], [[-W, 0, -61], [W, 6, -60]]]
    t = np.linspace(0, np.pi, 11); P = [(np.cos(a) * W, 1.1 + np.sin(a) * 3.9) for a in t]
    for z in np.arange(8, -60, -4.):
        for s_ in (-1, 1): s.quad("stone", [(s_ * W, 0, z if s_ < 0 else z - 4), (s_ * W, 0, z - 4 if s_ < 0 else z), (s_ * W, 1.1, z - 4 if s_ < 0 else z), (s_ * W, 1.1, z if s_ < 0 else z - 4)], lin("#a8a698"))
        for (x, y), (u, v) in zip(P, P[1:]): s.quad("stone", [(u, v, z), (u, v, z - 4), (x, y, z - 4), (x, y, z)], lin("#98968a"))
    for z in np.arange(4, -60, -8.): [s.box("glow", (x - .12, 3.55, z - .9), (x + .12, 3.62, z + .9), lin("#ffb060")) for x in (-4.4, 4.4)]
    [s.box("glow", (-.07, .004, z), (.07, .012, z + 1.6), lin("#ffe2a0") * .16, skip="Y") for z in np.arange(-58, 6, 4)]; s.at(0, 0); s.box("stone", (-W, 0, -60), (W, 5.2, -59.7), lin("#55534c")); s.box("stone", (-W, 0, 7.7), (W, 5.2, 8), lin("#55534c")); s.door(3., -59.7, 0, "#8a7a3a", 1.2, 2.3); s.door(-5.6, -24, 90, "#7a3a2c"); s.at(-5.5, -30, 90); s.box("metal", (-.5, .5, 0), (.5, 1.8, .25), lin("#c7922f")); s.at(5.5, -44, -90); s.box("metal", (-.5, .5, 0), (.5, 1.8, .25), lin("#c7922f"))
    s.light(0, 3.9, -4, "#ffb870", 2., 12, 1); s.light(0, 3.9, -20, "#ffb870", 1.9, 12); s.light(0, 3.9, -36, "#ffb870", 1.9, 12); s.light(0, 3.9, -52, "#ffb870", 1.9, 12)
    s.mark("in", 0, 5, 180).mark("van", 0, -20, 0).mark("car", 1.2, -12.6, 180).mark("bike", -.6, -27.6, 0).mark("ethan", 2.4, -17.6, 200).mark("noah", -2.2, -22.5, 60).mark("cab", -1.7, -18.6, 120).mark("plate", .4, -23.6, 0).mark("back", -1.9, -21.6, 90).mark("hood", 0, -15.9, 180).mark("v1", -4.7, -30, -90).mark("v2", 4.7, -44, 90).mark("end", 3., -58.6, 180).mark("end2", 1.4, -58, 180).mark("mid", 0, -30, 180).mark("mid2", 1.4, -31, 180); return s


@place
def deck():  # the Halo Line: a station, then the open track to the mast at Vesper Street
    s = Set("deck", 20, sky=1., wet=.5, amb="#56608c", amb_e=1.05, exp=1.6, fog=.0012); s.at(0, 0); L = -240
    s.solid += [[[-6.5, -1, -14], [6.5, 0, 14]], [[-3.4, -1, L], [3.4, 0, -14]], [[-7, 0, L], [-3.3, 3, -14]], [[3.3, 0, L], [7, 3, -14]], [[-7, 0, 14], [7, 3, 15]], [[-7, 0, -14], [-6.3, 3, 14]], [[6.3, 0, -14], [7, 3, 14]], [[-7, 0, L - 1], [7, 3, L]]]
    for z in np.arange(-14, L, -8.): s.quad("slab", [(-3.4, 0, z), (3.4, 0, z), (3.4, 0, z - 8), (-3.4, 0, z - 8)], lin("#62666c"))
    s.quad("stone", [(-6.5, 0, 14), (6.5, 0, 14), (6.5, 0, -14), (-6.5, 0, -14)], lin("#a8a498"))
    for x in (-1.9, -.5, .5, 1.9): s.box("metal", (x - .05, .0, L), (x + .05, .09, 14), STEEL * 1.2, skip="Yz")
    for z in np.arange(13, L, -1.6): s.box("stone", (-2.5, 0, z), (2.5, .035, z + .35), lin("#55534c"), skip="Y")
    for x in (-3.3, 3.3):
        s.box("metal", (x - .06, 0, L), (x + .06, .7, -14), lin("#4a545c"), skip="Y"); s.box("glow", (x * .975 - .01, .5, L), (x * .975 + .01, .56, -14), lin("#cfe6ff") * .5)
    for z in np.arange(-24, L, -24.): s.at(0, z); [s.box("metal", (x - .08, 0, -.08), (x + .08, 5, .08), lin("#4a545c"), skip="yY") for x in (-3.3, 3.3)]; s.box("metal", (-3.4, 4.9, -.1), (3.4, 5.1, .1), lin("#4a545c")); s.box("glow", (-.5, 4.85, -.06), (.5, 4.9, .06), lin("#ffcf8a"))
    for i, z in enumerate((-60, -110, -160)): x = 2.75 if i % 2 == 0 else -2.75; s.at(x, z, -90 if x > 0 else 90); s.box("metal", (-.4, 0, -.3), (.4, 1.3, .2), lin("#c7922f"), solid=True); s.box("glow", (-.25, 1., .2), (.25, 1.15, .215), ORACLE * .6); s.mark(f"r{i + 1}", x * .55, z, 90 if x > 0 else -90)
    # station roof, seats
    s.at(0, 0); [s.box("metal", (x - .1, 0, z - .1), (x + .1, 3.6, z + .1), lin("#5a666e"), solid=True) for x in (-5.6, 5.6) for z in (-11, 0, 11)]; [s.box("metal", (x - 1.9, 3.6, -14), (x + 1.9, 3.75, 14), lin("#39424a")) for x in (-5, 5)]; [s.box("glow", (x - .1, 3.55, z - 2), (x + .1, 3.6, z + 2), lin("#ffe2b8")) for x in (-5, 5) for z in (-8, 0, 8)]; [s.booth(x, z, t, 2.2, "#3f6a7a") for x, z, t in ((-5.9, -5, 90), (-5.9, 5, 90), (5.9, 5, -90))]; s.sign(0, 4.2, -13.5, 0, 3.4, .6, "#8fd0ff"); [s.box("metal", (-6.5, 1.0, z - .03), (-3.4, 1.05, z + .03), STEEL) for z in (-14, 14)]; [s.box("metal", (3.4, 1.0, z - .03), (6.5, 1.05, z + .03), STEEL) for z in (-14, 14)]; s.solid += [[[-6.5, 0, -14.2], [-3.3, 2, -13.9]], [[3.3, 0, -14.2], [6.5, 2, -13.9]]]; s.rail(-6.5, -14, -6.5, 14); s.rail(6.5, -14, 6.5, 14)
    # the mast
    s.at(0, L + 8); [s.box("metal", (x - .07, 0, z - .07), (x + .07, 12, z + .07), lin("#a33a22") if 1 else 0, skip="yY") for x in (-.8, .8) for z in (-.8, .8)]; [s.box("metal", (-.85, y, -.85), (.85, y + .07, .85), lin("#d9d2c2")) for y in np.arange(1.8, 12, 1.7)]; s.wall((-.8, 0, -.8), (.8, 4, .8)); s.cyl("glow", (0, 12, 0), .12, .12, .2, lin("#ff3a30") * 1.5, 8); s.box("metal", (-.5, .6, .8), (.5, 1.7, 1.05), lin("#55626c")); s.show(0, 1.2, 1.06, .8, .7, "text", ORACLE)
    # the city far below and around
    R = s.R
    for i in range(150):
        side = -1 if R.random() < .5 else 1; x = side * R.uniform(16, 95); z = R.uniform(L - 70, 60); w, d = R.uniform(5, 12), R.uniform(5, 12); t = R.uniform(-9, 16) * (1 if abs(x) > 26 else .2); s.box("glow", (x - w / 2, -18, z - d / 2), (x + w / 2, t, z + d / 2), lin("#1a2036") * R.uniform(.25, .5), skip="Y", mesh=s.far)
        fx = x - side * (w / 2 + .05)
        for _ in range(int(R.integers(5, 16))): y, q = R.uniform(-14, t - .8), z + R.uniform(-d / 2 + .5, d / 2 - .9); P = [(fx, y, q), (fx, y, q + .55), (fx, y + .7, q + .55), (fx, y + .7, q)]; s.quad("glow", P[::-1] if side < 0 else P, [lin("#ffc27a"), lin("#ffe0b0"), lin("#a8c8ff"), lin("#ff7ab0")][int(R.integers(4))] * .45, s.far)
    for i in range(40): x = R.uniform(-60, 60); z = L - R.uniform(30, 90); w = R.uniform(5, 11); t = R.uniform(-4, 18); s.box("glow", (x - w / 2, -18, z - 4), (x + w / 2, t, z + 4), lin("#1a2036") * .35, skip="YZ", mesh=s.far); [s.quad("glow", [(x + a, b, z + 4.05), (x + a + .6, b, z + 4.05), (x + a + .6, b + .7, z + 4.05), (x + a, b + .7, z + 4.05)], lin("#ffc27a") * .45, s.far) for a, b in zip(R.uniform(-w / 2 + .3, w / 2 - .9, 9), R.uniform(-10, t - 1, 9))]
    s.light(-5, 3.2, 0, "#ffdcae", 1.7, 9, 1); s.light(5, 3.2, 0, "#ffdcae", 1.5, 9); s.light(0, 4.4, -24, "#ffcf9a", 1.2, 10); s.light(0, 3.4, L + 10, "#7affc0", 1.5, 9)
    s.mark("in", -4.6, 9, 180).mark("seat", -5., -5, 90).mark("seat2", -5., -4.1, 90).mark("edge", -3.9, 0, 90).mark("edge2", -3.9, 1.3, 90).mark("track", 0, -17, 180).mark("mast", 0, L + 9.9, 180).mark("start", 0, -20, 180).mark("m1", 0, -50, 0).mark("m2", 0, -95, 0).mark("m3", 0, -140, 0).mark("m4", 0, -200, 0).mark("end", 0, L + 14, 180).mark("stairs", 4.8, 10, 0).mark("engine", 0, 6, 180).mark("car1", 0, -40, 180).mark("car2", 0, -75, 180); return s


@place
def hut():  # Owen's hut on the salt flats
    s = Set("hut", 21, amb="#8a7c74", amb_e=.5); s.room(-3.6, -4, 3.6, 3.4, 2.7, ("wood", "#7a6248"), ("wood", "#8a7358"), "#6a5642", win=[("n", -1, 1.8, .9, 2.), ("e", -.6, 1.6, .9, 2.)], view="night"); s.table(.2, -1.2, 1.5, .9, .75, 0, "#6a4a30"); s.chair(-.9, -1.2, 90); s.chair(1.3, -1.2, -90); s.chair(.2, -2.2, 0); s.at(-3., -2.9); s.cyl("metal", (0, 0, 0), .34, .34, .8, BLACK, 14); s.cyl("metal", (0, .8, -.1), .07, .07, 1.9, BLACK, 8); s.box("glow", (-.15, .3, .33), (.15, .5, .345), lin("#ff8a3a")); s.cyl("metal", (.05, .81, .05), .11, .09, .16, lin("#5f7f86"), 12); s.wall((-.34, 0, -.34), (.34, 1, .34)); s.bed(2.9, 2.1, 180, 1., "#5a6a50"); s.shelf(-3.4, .8, 90, 1.6, 1.9, .3, "#5a4634", k=.5); s.door(-1.2, 3.4, 180, "#5a4634"); s.papers(1.6, 1.6, -3.98, 0, 1.6, 1.1, 12); s.pic(3.58, 1.9, 1.3, -90, 1., .7, "#7fa0a8"); s.at(.2, -1.2, 0, .75)
    s.cyl("metal", (0, 0, -.2), .08, .06, .12, BRASS, 10); s.cyl("glow", (0, .12, -.2), .05, .045, .16, lin("#ffc06a"), 10); s.cyl("metal", (0, .28, -.2), .06, .03, .05, BRASS, 8); [s.cyl("stone", (a, 0, b), .035, .045, .08, CREAM, 8) for a, b in ((-.5, .1), (.5, .1), (.1, .25))]; s.y = 0; s.crate(1.6, 2.9, .7, .5, .5); s.rug(-.2, .9, 1.8, 1.2, "#6a4a3a")
    s.light(.2, 1.5, -1.4, "#ffae5c", 2.4, 6, 1); s.light(-2.7, .9, -2.2, "#ff7a30", 1.2, 4); s.light(-1, 1.8, -3.6, "#7a94e0", .7, 4)
    s.mark("in", -1.2, 2.4, 180).mark("owen", -.2, .6, -20).mark("maya", .2, -2.3, 0).mark("seat", 1.1, -.2, 180).mark("map", 1.5, -3.2, 180).mark("door", -1.2, 2.6, 0).mark("stove", -2.3, -2.3, -120).mark("table", -.5, -.3, 160); return s


@place
def flats():  # salt, water and sky outside the city; the boatyard, the hut, the wagon
    s = Set("flats", 22, sky=.55, wet=0, amb="#8f8aa8", amb_e=.8, exp=1.45, fog=.002); s.at(0, 0); R = s.R; G = 130; s.solid += [[[-G, -1, -G], [G, 0, G]]] + [[[a, 0, c], [b, 4, d]] for a, c, b, d in ((-G, -G, G, -G + 1), (-G, G - 1, G, G), (-G, -G, -G + 1, G), (G - 1, -G, G, G))]
    for x in range(-G * 2, G * 2, 20):
        for z in range(-G * 2, G * 2, 20): s.quad("sand", [(x, 0, z + 20), (x + 20, 0, z + 20), (x + 20, 0, z), (x, 0, z)], lin("#c9c2b4") * R.uniform(.85, 1.05), s.far)
    for i in range(46):  # shallow pools, lying mirror-dark on the salt
        x, z, a, b = R.uniform(-G, G), R.uniform(-G, G), R.uniform(3, 11), R.uniform(2, 6)
        if min(np.hypot(x - u, z - v) for u, v in ((0, 90), (40, 40), (-45, 10), (20, -40), (-10, -90), (60, 70))) < 13: continue
        t = np.linspace(0, 6.283, 13); P = [(x + np.cos(k) * a, .01, z - np.sin(k) * b) for k in t]; [s.quad("metal", [(x, .01, z), P[j], P[j + 1], P[j + 2]], lin("#5f7f9a") * .8) for j in range(0, 12, 2)]
    for i in range(170): x, z = R.uniform(-G, G), R.uniform(-G, G); k = R.uniform(.3, .8); s.at(x, z, R.uniform(0, 90)); [s.quad("cloth", [(a - .03, 0, 0), (a + .03, 0, 0), (a * 1.6 + .01, k, .05), (a * 1.6 - .01, k, .05)][::q], lin("#8a7f4f") * R.uniform(.6, 1)) for a in (-.16, -.05, .06, .17) for q in (1, -1)]
    def hull(x, z, t, L=4.6, c="#4f7f8a"): s.at(x, z, t); k = lin(c); [s.quad("wood", P[::q], k) for P in ([(-.8, .75, -L / 2), (-.8, .75, L / 4), (-.45, .05, L / 4), (-.45, .05, -L / 2)], [(.45, .05, -L / 2), (.45, .05, L / 4), (.8, .75, L / 4), (.8, .75, -L / 2)], [(-.8, .75, L / 4), (0, .85, L / 2), (0, .1, L / 2.6), (-.45, .05, L / 4)], [(.45, .05, L / 4), (0, .1, L / 2.6), (0, .85, L / 2), (.8, .75, L / 4)], [(-.45, .05, -L / 2), (.45, .05, -L / 2), (.8, .75, -L / 2), (-.8, .75, -L / 2)]) for q in (1, -1)]; s.box("wood", (-.45, .05, -L / 2), (.45, .1, L / 4), k * .6); s.box("wood", (-.7, .45, -.5), (.7, .5, -.2), WOOD); s.wall((-.8, 0, -L / 2), (.8, .8, L / 2)); return s
    # boatyard at the south
    s.at(-8, 96); s.box("wood", (-4, 0, -3), (4, 3.4, 3), lin("#7f8a84"), solid=True); [s.quad("ribs", P, lin("#5a4a42")) for P in ([(-4.3, 3.3, 3.3), (4.3, 3.3, 3.3), (4.3, 4.6, 0), (-4.3, 4.6, 0)], [(4.3, 3.3, -3.3), (-4.3, 3.3, -3.3), (-4.3, 4.6, 0), (4.3, 4.6, 0)])]; s.box("metal", (-1.2, 0, -3.05), (1.2, 2.6, -3), DARK); hull(3, 93, 20); hull(8, 96, -35, c="#a8553a"); s.crate(-1.8, 91.6, 1, .8, .9); s.at(1.4, 90.6); s.box("metal", (-.35, 0, -.25), (.35, .5, .25), lin("#c7922f"), solid=True); s.cyl("metal", (0, .5, 0), .16, .16, .25, STEEL, 12)
    # wreck, jetty, old pump, the hut
    hull(41, 38, 70, 8, "#6a5a50"); s.at(-45, 8); [s.box("wood", (-1.2, .3, z), (1.2, .38, z + .5), WOOD * .9) for z in np.arange(-6, 6, .6)]; [s.box("wood", (x - .1, 0, z - .1), (x + .1, 1.2, z + .1), WOOD2) for x in (-1.1, 1.1) for z in (-5.5, 0, 5.5)]; s.at(20, -42); [s.box("metal", (x - .08, 0, z - .08), (x + .08, 7, z + .08), STEEL * .6) for x in (-1, 1) for z in (-1, 1)]; s.cyl("metal", (0, 7, 0), 1.7, 1.7, 2.2, lin("#8a4a34"), 16); s.wall((-1, 0, -1), (1, 3, 1))
    s.at(-10, -96); s.box("wood", (-3.7, 0, -3.6), (3.7, 2.6, 3.6), lin("#6a5f50"), solid=True); [s.quad("ribs", P, lin("#4a4640")) for P in ([(-4, 2.5, 4), (4, 2.5, 4), (4, 4, 0), (-4, 4, 0)], [(4, 2.5, -4), (-4, 2.5, -4), (-4, 4, 0), (4, 4, 0)])]; [s.quad("wood", P, lin("#6a5f50")) for P in ([(3.7, 2.5, 3.6), (3.7, 2.5, -3.6), (3.7, 4, 0), (3.7, 4, 0.01)], [(-3.7, 2.5, -3.6), (-3.7, 2.5, 3.6), (-3.7, 4, 0.01), (-3.7, 4, 0)])]; s.box("metal", (-.5, 0, 3.6), (.5, 2.05, 3.65), WOOD2); s.box("glow", (1.4, 1.1, 3.6), (2.5, 1.9, 3.64), lin("#ffb060") * .9); s.cyl("metal", (-2.6, 3, -1), .12, .12, 2.2, BLACK, 8); hull(-4, -91, 120)
    # a small fire beside the wagon
    s.at(62, 66); [s.cyl("stone", (np.cos(a) * .55, 0, np.sin(a) * .55), .13, .1, .15, lin("#8a867a"), 6) for a in np.linspace(0, 6.28, 9, False)]; [s.box("wood", (-.35, .05 + i * .06, -.05), (.35, .12 + i * .06, .05), WOOD2) for i in range(2)]; [s.quad("glow", [(a - .12, .1, b), (a + .12, .1, b), (a + .02, k, b), (a - .02, k, b)][::q], lin(c) * 1.2) for a, b, k, c in ((0, 0, .6, "#ffb040"), (-.12, .05, .45, "#ff7a2a"), (.13, -.04, .5, "#ff8a30")) for q in (1, -1)]; s.crate(60.6, 66.4, .5, .4, 1.2, 20, "#8a6a48", m="wood"); s.crate(63.3, 66.6, .5, .4, 1.2, -20, "#8a6a48", m="wood")
    # the city on the horizon, and hills
    for i in range(70): x = R.uniform(-130, 90); w = R.uniform(3, 8); t = R.uniform(4, 22) * np.exp(-((x + 20) / 75) ** 2) + 2; s.at(0, 0); s.quad("glow", [(x, 0, 268), (x - w, 0, 268), (x - w, t, 268), (x, t, 268)], lin("#4a4a6a") * .35, s.far); [s.quad("glow", [(x - a, b, 267.8), (x - a - .6, b, 267.8), (x - a - .6, b + .6, 267.8), (x - a, b + .6, 267.8)], lin("#ffc27a") * .6, s.far) for a, b in zip(R.uniform(.3, w - .8, 6), R.uniform(1, max(t - 1, 1.2), 6))]
    for i in range(16): x = -260 + i * 34; h = R.uniform(8, 22); s.at(0, 0); s.quad("glow", [(x - 40, 0, -262), (x + 40, 0, -262), (x + 12, h, -262), (x - 9, h * .9, -262)], lin("#5f5a7c") * .3, s.far)
    s.light(61.9, .9, 66, "#ff9a40", 2.6, 8, 1); s.light(-8, 1.9, -91, "#ffb060", 1.6, 7); s.light(-8, 3., 91, "#ffcf9a", 1.2, 9)
    s.mark("yard", 0, 88, 180).mark("pump", 1.4, 89.7, 0).mark("wreck", 41, 34.6, 0).mark("jetty", -45, 4, 90).mark("tower", 20, -39.6, 180).mark("hut", -10, -90.8, 180).mark("wagon", 60, 71, 100).mark("fire_a", 61., 65.5, 60).mark("fire_b", 63., 65.7, -60).mark("fire_c", 62, 69, 180).mark("skiff", -42, 12, 180).mark("skiff2", -43.4, 14, 160).mark("far", -30, 60, 180).mark("look", 52, 78, 0).mark("look2", 54, 78.6, 0).mark("car", 66, 84, 250); return s


@place
def house():  # the old Lowe house: every wall opened and closed again; the workshop behind it
    s = Set("house", 23, amb="#6a6f98", amb_e=.48, exp=1.65); f, w = ("wood", "#7a5840"), ("plaster", "#a89a80")
    s.room(-6, -6, 1, 4, 2.9, f, w, "#c0b8a4", open=[("e", -3, 1.3, 2.3), ("n", -3.5, 1.2, 2.3)], win=[("s", -3, 3, .8, 2.3), ("w", -1, 2.4, .8, 2.3)], view="night")  # living room
    s.room(1.16, -6, 7, 1, 2.9, ("tile", "#a8a08c"), ("plaster", "#a3ad98"), "#c8c0ac", open=[("w", -3, 1.3, 2.3)], win=[("e", -3, 2.2, 1., 2.2)], view="night")  # kitchen
    s.room(-7, -15, 3, -6.16, 3.1, ("slab", "#7a766c"), ("wood", "#8a7358"), None, open=[("s", -3.5, 1.2, 2.3)], win=[("w", -11, 3, 1., 2.3)], view="night"); s.at(0, 0); s.quad("wood", [(-7, 3.1, -15), (3, 3.1, -15), (3, 3.1, -6.16), (-7, 3.1, -6.16)], lin("#4f4a5c"))  # workshop and its painted ceiling
    def dot(x, z, r, k=1.): t = np.linspace(0, 6.283, 9); [s.quad("glow", [(x, 3.085, z), (x + np.cos(t[i]) * r, 3.085, z + np.sin(t[i]) * r), (x + np.cos(t[i + 1]) * r, 3.085, z + np.sin(t[i + 1]) * r), (x + np.cos(t[i + 2]) * r, 3.085, z + np.sin(t[i + 2]) * r)], lin("#fff6e0") * .35 * k) for i in range(0, 8, 2)]
    A, C = (-3.4, -11.6), (-.9, -10.5); dot(*A, .16, 1.6); dot(*C, .16, 1.6); d = np.array(C) - A; n = np.array([-d[1], d[0]]) / np.linalg.norm(d) * .025; s.quad("glow", [(A[0] - n[0], 3.087, A[1] - n[1]), (C[0] - n[0], 3.087, C[1] - n[1]), (C[0] + n[0], 3.087, C[1] + n[1]), (A[0] + n[0], 3.087, A[1] + n[1])], lin("#fff6e0") * .35)
    for cx, cz, n in ((-4.9, -12.6, 4), (-3.4, -10, 1), (-1.2, -12.2, 1), (.3, -9.8, 7)): [dot(cx + np.cos(i * 2.4) * .16 * np.sqrt(i + .2) * 1.3, cz + np.sin(i * 2.4) * .16 * np.sqrt(i + .2) * 1.3, .045) for i in range(n)]
    for x, y, z, t, a, b in ((-5.97, 1.5, 2.4, 90, .9, 1.1), (-5.2, 1.4, -5.97, 0, .8, 1.2), (.97, 1.6, 1.8, -90, 1.2, .9), (6.97, 1.4, -5, -90, .8, 1.1), (2.4, 1.6, -5.97, 0, 1., 1.), (4, 1.5, .97, 180, 1.2, 1.)): s.at(x, z, t, y); s.box("stone", (-a / 2, -b / 2, 0), (a / 2, b / 2, .012), lin("#dcd4c2")); s.y = 0  # fresh plaster
    s.sofa(-3, 3., 180, 2., "#6a5a7a"); s.rug(-3, .6, 3., 2.2, "#7a3f2f"); s.table(-3, .8, 1.1, .6, .42); s.shelf(-5.7, -4.4, 90, 1.8, 2.2, .34, k=.4); s.crate(-.2, 3.2, .7, .5, .5); s.door(-.6, 4, 180, "#4a5a72"); s.counter(4., -5.65, 3.6, 0, col="#7f9078"); s.stove(6.5, -5.5); s.fridge(6.6, .5, 180); s.table(3.6, -1.8, 1.4, .9, .75); s.chair(2.6, -1.8, 90); s.chair(4.6, -1.8, -90); s.at(3.6, -1.8, 0, .75); s.box("cloth", (-.3, 0, -.2), (0, .03, .2), lin("#8c6a3a")); s.box("cloth", (.1, 0, -.1), (.32, .01, .2), PAPER); s.y = 0
    s.table(-4.5, -14.4, 3.8, .9, .9, 0, "#7a5a3a"); s.at(-4.5, -14.9, 0, 1.4); s.box("wood", (-1.8, 0, 0), (1.8, 1., .03), lin("#6a5a44")); [s.box("metal", (-1.6 + i * .3, .2 + .2 * (i % 2), .03), (-1.54 + i * .3, .6 + .2 * (i % 2), .05), STEEL) for i in range(11)]; s.y = 0; s.shelf(2.7, -12, -90, 2.4, 2.2, .4, "#5a4634", "boxes", k=.4); s.at(1.2, -7.2); s.cyl("metal", (0, .35, 0), .33, .33, .05, BLACK, 18, axis="z"); s.cyl("metal", (1, .35, 0), .33, .33, .05, BLACK, 18, axis="z"); s.box("metal", (0, .55, -.0), (1., .6, .04), lin("#c0503a")); s.door(-7, -8, 90, "#5a4634")
    s.light(-2.6, 2.3, -.4, "#8a9ce8", 1.5, 7.5, 1); s.light(3.6, 2.2, -2.2, "#ffc68a", 1.5, 6); s.light(-3, 2.2, -10.8, "#ffcf9a", 1.7, 8); s.light(0, 2.3, -13.4, "#8a9ce8", .9, 6)
    s.mark("in", -.8, 2.7, 200).mark("wall", -5.2, 2.2, -90).mark("shelf", -4.9, -4.4, -90).mark("kitchen", 2.4, -1, 150).mark("papers", 3.4, -.9, 180).mark("note", 4.4, -2.7, 0).mark("shop", -3.5, -7.4, 180).mark("lie", -2.1, -10.9, 180).mark("bench", -4.5, -13.5, 180).mark("den", 1.9, -13.6, 120).mark("g1", -3, -2, 90).mark("g2", 2.2, -3, -90).mark("g3", -3.5, -8, 180).mark("door", -.6, 3.2, 0).mark("hide", -5.1, -2.6, -90); return s


@place
def shed():  # Daniel's garden behind the old fire station, the yards, and the boat shed
    s = Set("shed", 24, sky=.95, wet=.4, amb="#5f6a94", amb_e=1.0, exp=1.7, fog=.01); s.at(0, 0); s.solid += [[[-12, -1, -60], [12, 0, 12]], [[-13, 0, -60], [-11.8, 4, 12]], [[11.8, 0, -60], [13, 4, 12]], [[-12, 0, 11.8], [12, 4, 13]], [[-12, 0, -61], [12, 4, -59.8]]]
    for z in range(-60, 12, 8): s.quad("slab" if z < -12 else "sand", [(-12, 0, z + 8), (12, 0, z + 8), (12, 0, z), (-12, 0, z)], lin("#5f6266") if z < -12 else lin("#5a4a3a"))
    for z in range(-60, 12, 6): [s.box("brick", (x - .2, 0, z), (x + .2, 3.4, z + 6), lin("#8a5f4c"), skip="YzZ") for x in (-12, 12)]
    for i in range(5): z = 7 - i * 3; [s.at(x, z) and s.box("wood", (-3.4, 0, -.7), (3.4, .35, .7), lin("#6a4a34")) and s.box("sand", (-3.3, .35, -.6), (3.3, .37, .6), lin("#3a2c22")) and s.wall((-3.4, 0, -.7), (3.4, .6, .7)) for x in (-6.6, 6.6)]; [s.at(x + u, z + v) and [s.quad("cloth", P[::q], lin("#5f7f56") * s.R.uniform(.7, 1.2)) for P in ([(-.05, .37, 0), (.05, .37, 0), (.16, .85, .05), (.1, .9, .05)], [(-.05, .37, .02), (.05, .37, .02), (-.1, .9, -.04), (-.16, .85, -.04)], [(-.03, .37, 0), (.03, .37, 0), (.03, .6, 0), (-.03, .6, 0)]) for q in (1, -1)] for x in (-6.6, 6.6) for u in np.arange(-3, 3.1, .6) for v in (-.3, .3)]
    s.chair(-.9, 1.4, 60, "#3f6a8f"); s.chair(.9, 1.4, -60, "#3f6a8f"); s.at(-9.5, -9.5); s.box("wood", (-1.6, 0, -1.3), (1.6, 2.4, 1.3), lin("#6a7a5a"), solid=True)
    s.at(0, -14); [s.box("brick", (a, 0, -.2), (b, 3.4, .2), lin("#8a5f4c"), solid=True) for a, b in ((-12, -5.2), (-3.6, 12))]; s.at(6.5, -18); s.box("brick", (-2.4, 0, -2.4), (2.4, 11, 2.4), lin("#9a5f4a"), solid=True); [s.box("glow", (-.5, y, 2.4), (.5, y + 1, 2.42), lin("#ffb060") * .12) for y in (3, 6, 9)]  # drill tower
    cols = [lin(c) for c in ("#a8482f", "#2f5a73", "#b0863e", "#6d7579")]
    for x, z, t, c in ((-6.5, -21, 0, 0), (1.2, -25, 90, 1), (8.2, -27, 90, 2), (-6.8, -30, 0, 3), (3.4, -33.5, 0, 1), (-1.6, -38.6, 0, 0), (9, -37, 90, 3)): s.at(x, z, t); s.box("ribs", (-3, 0, -1.2), (3, 2.6, 1.2), cols[c], solid=True)
    # boat shed
    s.room(-5, -58, 5, -45, 3.6, ("wood", "#5f4c3a"), ("wood", "#7a6450"), "#4a3f34", open=[("s", 0, 1.6, 2.4)], skirt=None); s.at(-2.6, -52); [s.quad("wood", P[::q], lin("#4f7f8a")) for P in ([(-.9, 1.2, -2.6), (-.9, 1.2, 1.4), (-.5, .5, 1.4), (-.5, .5, -2.6)], [(.5, .5, -2.6), (.5, .5, 1.4), (.9, 1.2, 1.4), (.9, 1.2, -2.6)], [(-.9, 1.2, 1.4), (0, 1.35, 3), (0, .6, 2.3), (-.5, .5, 1.4)], [(.5, .5, 1.4), (0, .6, 2.3), (0, 1.35, 3), (.9, 1.2, 1.4)], [(-.5, .5, -2.6), (.5, .5, -2.6), (.9, 1.2, -2.6), (-.9, 1.2, -2.6)]) for q in (1, -1)]; [s.box("wood", (-1, 0, z), (1, .5, z + .2), WOOD2) for z in (-2, .8)]; s.wall((-1, 0, -2.6), (1, 1.3, 2.9)); s.shelf(4.7, -52, -90, 3, 2.2, .4, "#5a4634", "boxes", k=.6); s.crate(2.2, -56.6, .6, .5, .6); s.crate(3.6, -56.4, .6, .5, .6, 15); [s.box("glow", (0, 0, 0), (0, 0, 0), BLACK)]; s.at(-4.98, -49, 90); [s.box("glow", (a, .9, 0), (a + .025, 2.9, .01), lin("#cfe0ff") * .5) for a in (-1.4, -.6, .3, 1.2)]
    s.light(0, 2.4, 2, "#ffc88a", 1.9, 9, 1); s.light(-1, 3.2, -24, "#8fa8f0", 1.6, 13); s.light(1.5, 2.4, -52.5, "#ffb070", 1.5, 7); s.light(0, 3.2, -38, "#8fa8f0", 1.5, 12)
    s.mark("in", 0, 10, 180).mark("dan", -.5, -.2, 0).mark("eth", .5, 1.9, 180).mark("gate", -4.4, -13, 180).mark("y1", -2.4, -17.5, 180).mark("y2", -2.6, -27.5, 180).mark("y3", 6, -30.5, 90).mark("y4", 4.4, -41, 200).mark("door", 0, -43.6, 180).mark("sit_d", 2.3, -55.6, -30).mark("sit_e", 1.2, -54, 150).mark("hide", 1.6, -52.4, 180).mark("g1", -9.6, -25.5, 90).mark("g2", 4.6, -30.3, -90).mark("g3", 9.6, -41.5, -90).mark("g4", -7, -41.5, 90).mark("g5", -9, -17, 90); return s


@place
def greywater():  # two halves of one station, a glass wall between them, and the archive
    s = Set("greywater", 25, amb="#5f8098", amb_e=.75, exp=1.7, fog=.016); w, f = ("plaster", "#7f8a8c"), ("slab", "#6a7072")
    s.room(-12, -24, -2.2, 6, 3.6, f, w, "#55605f", skirt=None, open=[("e", -20, 1.4, 2.4)]); s.room(2.2, -24, 12, 6, 3.6, f, w, "#55605f", skirt=None, open=[("w", -20, 1.4, 2.4)]); s.room(-2.04, -24, 2.04, -9, 3.6, f, w, "#55605f", skirt=None, open=[("w", -20, 1.4, 2.4), ("e", -20, 1.4, 2.4), ("s", 0, 1.6, 2.4), ("n", 0, 1.4, 2.4)]); s.room(-6, -36, 6, -24.16, 3.8, ("metal", "#55606a"), ("plaster", "#8a9496"), "#4a5456", skirt=None, open=[("s", 0, 1.4, 2.4)])
    s.solid = [b for b in s.solid if not (b[0][2] < -19.3 and b[1][2] > -20.7 and b[1][1] > 1 and b[1][0] - b[0][0] < .3 and abs(b[0][0]) < 2.5 and b[1][2] - b[0][2] < 1.5)]
    for z0, z1 in ((-9, -24),): pass
    # dividing walls with doors that open by switches: d1..d4 are added in the game
    for x0, x1, z, gap in ((-12, -2.2, -2, -7), (-12, -2.2, -11, -9), (2.2, 12, -2, 7), (2.2, 12, -11, 5)): s.at(0, 0); s.box("stone", (x0, 0, z - .15), (gap - .8, 3.6, z + .15), lin(w[1]), solid=True); s.box("stone", (gap + .8, 0, z - .15), (x1, 3.6, z + .15), lin(w[1]), solid=True); s.box("stone", (gap - .8, 2.4, z - .15), (gap + .8, 3.6, z + .15), lin(w[1]), solid=True)
    # the glass: a low wall, a frame and a faint edge of light, x = 0 in the room between
    s.at(0, 0); [s.box("metal", (-.06, y, -24), (.06, y + .08, -9), lin("#3a464c")) for y in (0, 3.52)]; [s.box("metal", (-.06, 0, z - .06), (.06, 3.6, z + .06), lin("#3a464c")) for z in np.arange(-24, -8.9, 3.)]; s.wall((-.05, 0, -19), (.05, 3.6, -9)); [s.quad("glow", [(0, 0.1, z), (0, .1, z + .05), (0, 3.5, z + .65), (0, 3.5, z + .6)][::q], lin("#8fc8e0") * .12) for z in (-17.6, -14.8, -11.9) for q in (1, -1)]
    for x in (-11.4, 11.4):
        for y, r, c in ((.5, .22, "#7d4a33"), (1.2, .16, "#5f6a63"), (2.9, .12, "#6b7276")): s.cyl("metal", (x, y, -24), r, r, 30, lin(c), 10, axis="z", cap=False)
    for x, z, t in ((-8.6, -6.4, 90), (-8.6, -5.4, 90), (7.4, -7.2, -90), (7.4, -6.2, -90), (-6.8, -16, 0), (-5.8, -16, 0), (8.6, -15, 180), (9.6, -15, 180)): s.rack(x, z, t, "#ffb765", .2)
    s.crate(-4, 3.4, 1, .8, .9); s.crate(9.6, 3, 1, .8, .9); s.crate(10, -21, 1, 1., .9)
    for x, z, t in ((-3., 1.6, -90), (-11.2, -8, 90), (3., 1.2, 90), (11.2, -9.4, -90), (1.2, -23.8, 0), (-1.2, -23.8, 0)): s.at(x, z, t); s.box("metal", (-.25, .9, 0), (.25, 1.6, .12), lin("#c7922f")); s.box("metal", (-.04, 1.1, .12), (.04, 1.45, .2), lin("#d23b2e"))
    for i, x in enumerate((-4.6, -2.3, 2.3, 4.6)): s.rack(x, -35.4, 0, "#9ad0ff", .5, 2.4, 1.2, oracle=True)
    s.at(0, -35.9, 0, 1.9); s.box("metal", (-1., -.7, 0), (1., .7, .08), BLACK); s.show(0, 0, .085, 1.9, 1.3, "text", ORACLE); s.y = 0; s.desk(0, -32.4, 0, 2., "#4a5864", 2, "text", "#35ff9a", None); s.shelf(-5.7, -29, 90, 3, 2.3, .4, "#6b7276", "boxes"); s.shelf(5.7, -29, -90, 3, 2.3, .4, "#6b7276", "boxes"); s.door(-5.99, -33.2, 90, "#7a3a2c"); s.door(-7, 6, 180, "#3a464c"); s.door(7, 6, 180, "#3a464c")
    for x, z in ((-7, 1), (7, 1), (-7, -7), (7, -7), (-7, -17), (7, -17)): s.strip(x, z, 3.5, 1.6, "#cfe6f0", 90, .5)
    s.light(-7, 2.8, -3, "#a8cfe8", 1.6, 10); s.light(7, 2.8, -3, "#ffcf9a", 1.5, 10); s.light(0, 2.9, -18, "#a8cfe8", 1.5, 11, 1); s.light(0, 2.8, -31, "#6affb0", 1.7, 9)
    s.mark("e_in", -7, 4.6, 180).mark("n_in", 7, 4.6, 180).mark("e1", -3.8, 1.6, 90).mark("e2", -10.5, -8, -90).mark("n1", 3.8, 1.2, -90).mark("n2", 10.5, -9.4, 90).mark("d_e1", -7, -2, 180).mark("d_e2", -9, -11, 180).mark("d_n1", 7, -2, 180).mark("d_n2", 5, -11, 180).mark("e_glass", -.95, -14.5, 90).mark("n_glass", .95, -14.5, -90).mark("e_lever", -1.2, -23, 180).mark("n_lever", 1.2, -23, 180).mark("d_arc", 0, -24, 180).mark("arc", 0, -31.2, 180).mark("arc2", 1.3, -30.8, 200).mark("arc_e", -1.3, -30.8, 160).mark("exit", -5.2, -33.2, -90).mark("e_hall", -3.2, -20, 90).mark("n_hall", 3.2, -20, -90).mark("g1", 4, -27, 90).mark("g2", -4.4, -26, 90).mark("g3", 0, -20.5, 0); return s


@place
def clinic():  # the Aster Clinic: bright, kind and locked
    s = Set("clinic", 26, amb="#b8bcc8", amb_e=.8, exp=1.3); f, w = ("tile", "#d8d2c4"), ("plaster", "#e2dccc")
    s.room(-7, -2, 7, 7, 3.3, f, w, "#f2eee4", open=[("n", 0, 1.8, 2.5)], win=[("s", -3.5, 5, .5, 2.8), ("w", 3, 5, .5, 2.8)], skirt="#8fa8a4", view="day"); s.room(-1.6, -20, 1.6, -2.16, 3., f, w, "#f2eee4", open=[("s", 0, 1.8, 2.5), ("w", -14, 1.2, 2.3), ("e", -8, 1.2, 2.3), ("n", 0, 1.8, 2.5)], skirt="#8fa8a4"); s.room(-9, -18, -1.76, -10, 3.1, ("wood", "#b08a62"), ("plaster", "#e8d8b8"), "#f4eee0", open=[("e", -14, 1.2, 2.3)], win=[("w", -14, 6, .5, 2.7), ("n", -5.5, 4, .6, 2.6)], view="day"); s.room(1.76, -11, 7, -5, 3., f, ("stone", "#cfdcd8"), "#f2eee4", open=[("w", -8, 1.2, 2.3)], win=[("e", -8, 3, .9, 2.4)], view="day")
    s.room(-5, -26, 5, -20.16, 3., ("slab", "#c8c0ac"), ("plaster", "#d8d0bc"), None, open=[("s", 0, 1.8, 2.5)], win=[("n", 0, 8.5, 1.05, 2.9), ("w", -23, 4, 1.05, 2.9)], skirt=None, view="day")
    s.counter(3.4, 2.4, 3.4, -90, .7, 1.05, "#8fb0aa", "#f0ead8"); s.sofa(-5.4, 4, 90, 2.2, "#7fa39c"); s.sofa(-2.4, 6.3, 180, 2.2, "#7fa39c"); s.plant(-6.2, 6.2, 1.7); s.plant(6.2, 6.1, 1.8); s.plant(-6.2, -1.2, 1.4); s.rug(-3.2, 3.6, 2.8, 2.2, "#a8603f"); s.door(5.8, 7, 180, "#8fb0aa", glass=True); [s.door(-1.6, z, 90, "#a8c0ba") for z in (-5, -18)]; [s.door(1.6, z, -90, "#a8c0ba") for z in (-13, -17)]
    s.bed(-7.9, -11.6, 90, 1.1, "#e0a860"); s.table(-5.2, -15, .9, .9, .72, 0, "#8a5a3a"); s.chair(-6.2, -15, 90); s.chair(-4.2, -15, -90); s.at(-5.2, -15, 0, .72); [s.box("wood", (-.28 + i * .07, 0, -.28 + j * .07), (-.21 + i * .07, .02, -.21 + j * .07), CREAM if (i + j) % 2 else WOOD2) for i in range(8) for j in range(8)]; [s.cyl("wood", (-.245 + (i * 3 % 8) * .07, .02, -.245 + (i * 5 % 8) * .07), .022, .012, .07 + .03 * (i % 3), CREAM if i % 2 else BLACK, 7) for i in range(11)]; s.y = 0; s.plant(-8.3, -17.2, 1.4); s.shelf(-3, -10.25, 180, 1.4, 1.7, .3, "#b08a62"); s.pic(-4.6, 1.8, -17.97, 0, .0 + .6, .45, "#d9a050"); s.rug(-5.4, -13.6, 3.2, 2.4, "#4f7f86")
    s.rack(6.3, -9.6, -90, "#9ad0ff", .5); s.rack(6.3, -6.4, -90, "#9ad0ff", .5); s.desk(3.6, -10.3, 0, 1.6, "#a8b4b0", 2, "graph", "#35ff9a"); s.booth(-2.5, -25.2, 0, 2., "#7fa39c"); s.plant(4.2, -25.2, 1.6); s.plant(-4.2, -25.3, 1.2)
    for z in (-5, -11, -17): s.strip(0, z, 2.95, 1.6, "#fff4e0", 90)
    s.light(0, 2.8, 3, "#fff0d4", 2., 10, 1); s.light(0, 2.6, -10, "#fff0d4", 1.6, 9); s.light(-6, 2.3, -14, "#ffd898", 1.9, 8); s.light(4, 2.3, -8, "#bfe0e8", 1.3, 6)
    s.mark("in", 5.6, 5.8, 200).mark("front", 2.1, 2.4, 90).mark("staff", 4.2, 2.4, -90).mark("lounge", -3.2, 2.2, 150).mark("hall", 0, -4, 180).mark("seven", -2.6, -14, -90).mark("sit", -4.3, -14.4, -110).mark("jul", -6.2, -14.9, 90).mark("rec", 3.6, -9.5, 180).mark("nurse", .4, -11, 0).mark("terrace", 0, -23.6, 180).mark("rail", 1.2, -24.9, 180).mark("g1", 0, -3, 180).mark("g2", 0, -18.6, 0).mark("g3", 4.6, .2, 180).mark("quiet", .6, -17.4, 180).mark("e2", -1.2, 1.2, 200); return s


@place
def roof():  # outside the fortieth floor: ledges, a cradle, and the wind
    s = Set("roof", 27, sky=1., wet=.6, amb="#56608c", amb_e=1.0, exp=1.6, fog=.0008); s.at(0, 0); R = s.R; c = lin("#55646f")
    def slab(x0, z0, x1, z1, y=0.): s.at(0, 0); s.box("metal", (x0, y - .3, z0), (x1, y, z1), lin("#6a747c"), solid=True); s.solid[-1][0][1] = y - 1.2
    # a ledge 2.2 wide along the face of the tower, turning a corner, with gaps bridged by planks
    slab(-2.4, -46, 0, 2); slab(-2.4, -48.4, 26, -46); slab(23.6, -46, 26, -20); s.solid += [[[0, 0, -46], [.5, 6, 2]], [[-3, 0, -49], [-2.35, 3, 2]], [[-3, 0, -49.2], [27, 3, -48.35]], [[0, 0, -46], [23.6, 6, -45.6]], [[23, 0, -46], [23.65, 6, -20]], [[25.95, 0, -49], [26.6, 3, -20]], [[-3, 0, 1.9], [1, 3, 2.5]], [[23, 0, -20.1], [27, 3, -19.5]]]
    def face(x, z, t, n):  # windows of the tower
        s.at(x, z, t); s.box("metal", (0, -14, -.5), (n * 2., 14, 0), c * .8, skip="ZY")
        for i in range(n):
            for y in (-11.4, -7.8, -4.2, -.6 + .9, 3.9, 7.5): s.box("glow", (i * 2 + .15, y, 0), (i * 2 + 1.85, y + 2.3, .03), [lin("#26364a"), lin("#ffcf9a"), lin("#bcd8f0")][int(R.choice([0, 0, 0, 0, 1, 2]))] * .09, skip="Z")
            s.box("metal", (i * 2 - .06, -14, 0), (i * 2 + .06, 14, .1), c)
    face(0, -46, -90, 24); face(0, -46, 0, 1); s.at(0, 0); [s.box("glow", (x + .15, y, -46.02), (x + 1.85, y + 2.3, -45.98), [lin("#26364a"), lin("#ffcf9a")][int(R.random() < .2)] * .09) for x in range(0, 24, 2) for y in (.3, 3.9, -4.2)]; s.box("metal", (0, -14, -45.98), (23.6, 14, -45), c * .8, skip="Y"); s.box("metal", (22.6, -14, -46), (23.6, 14, -20), c * .8, skip="Y"); [s.box("glow", (23.58, y, z + .15), (23.63, y + 2.3, z + 1.85), [lin("#26364a"), lin("#ffcf9a")][int(R.random() < .2)] * .09) for z in range(-46, -20, 2) for y in (.3, 3.9, -4.2)]
    s.at(0, 0); [s.box("metal", a, b, lin("#c7922f"), skip="") for a, b in (((-2.4, .0, -46), (-2.3, .25, 2)), ((-2.4, 0, -48.4), (26, .25, -48.3)), ((25.9, 0, -48.4), (26, .25, -20)))]; [s.box("metal", (-2.38, 0, z), (-2.32, 1.1, z + .05), STEEL) for z in range(-46, 2, 4)]; s.box("metal", (-2.37, 1.05, -46), (-2.33, 1.1, 2), STEEL)
    for x, z in ((-1.2, -14), (-1.3, -30), (10, -47.2), (24.8, -34)): s.crate(x + (.7 if x < 5 else 0), z, .7, .8, .9, 0, "#8a929a", m="metal")
    s.at(24.8, -21.2); s.box("metal", (-.9, .0, -.9), (.9, .06, .9), lin("#c7922f")); [s.box("metal", (a - .03, 0, b - .03), (a + .03, 2.3, b + .03), lin("#c7922f")) for a in (-.9, .9) for b in (-.9, .9)]; [s.box("metal", (a - .01, 2.3, -.01), (a + .01, 14, .01), BLACK) for a in (-.9, .9)]; s.box("metal", (-.95, 1., -.95), (.95, 1.06, -.9), lin("#c7922f")); s.at(-.35, -45.2); s.box("metal", (-.3, .6, -.3), (.3, 1.5, 0), lin("#55626c")); s.box("glow", (-.2, 1., 0), (.2, 1.3, .012), lin("#ffb765"))
    for i in range(210): a = R.uniform(0, 6.283); r = R.uniform(40, 170); x, z = np.cos(a) * r + 5, np.sin(a) * r - 24; w = R.uniform(6, 15); t = R.uniform(-48, -12) + r * .07; s.at(0, 0); s.box("glow", (x - w / 2, -60, z - w / 2), (x + w / 2, t, z + w / 2), lin("#1a2036") * R.uniform(.25, .5), skip="Y", mesh=s.far); [s.quad("glow", P, [lin("#ffc27a"), lin("#a8c8ff"), lin("#ff7ab0")][int(R.integers(3))] * .5, s.far) for P in [[(x + u, v, z + sg * (w / 2 + .06)), (x + u + sg * .9, v, z + sg * (w / 2 + .06)), (x + u + sg * .9, v + 1.1, z + sg * (w / 2 + .06)), (x + u, v + 1.1, z + sg * (w / 2 + .06))] for sg in (1, -1) for u, v in zip(R.uniform(-w / 2 + 1, w / 2 - 1, 5), R.uniform(t - 20, t - 2, 5))] + [[(x + sg * (w / 2 + .06), v, z + u), (x + sg * (w / 2 + .06), v, z + u - sg * .9), (x + sg * (w / 2 + .06), v + 1.1, z + u - sg * .9), (x + sg * (w / 2 + .06), v + 1.1, z + u)] for sg in (1, -1) for u, v in zip(R.uniform(-w / 2 + 1, w / 2 - 1, 5), R.uniform(t - 20, t - 2, 5))]]
    s.light(-1.2, 2.6, -2, "#ffcf9a", 1.5, 9, 1); s.light(-1.2, 2.6, -26, "#8fb0ff", 1.4, 12); s.light(12, 2.6, -47, "#ffb070", 1.3, 12); s.light(24.8, 2.8, -26, "#8fb0ff", 1.5, 11)
    s.mark("in", -1.3, .8, 180).mark("l1", -1.5, -20, 180).mark("l2", -1.4, -45, 180).mark("box", -.9, -44.6, 180).mark("l3", 14, -47.2, 90).mark("l4", 24.8, -45.5, 0).mark("cradle", 24.8, -21.6, 0).mark("w1", -1.3, -10, 180); return s


@place
def core():  # THE CORE: two galleries forty metres apart, Samuel's room, and the well of light
    s = Set("core", 28, amb="#5a7390", amb_e=.8, exp=1.65, fog=.01, bg="#03070c"); f, w = ("metal", "#4a5660"), ("plaster", "#6f7a82")
    s.room(-22, -6, -16, 12, 3.4, f, w, "#3a444c", open=[("n", -19, 1.5, 2.5)], skirt=None); s.room(16, -6, 22, 12, 3.4, f, w, "#3a444c", open=[("n", 19, 1.5, 2.5)], skirt=None)  # consoles
    s.room(-22, -12, 22, -6.16, 3.4, f, w, "#3a444c", open=[("s", -19, 1.5, 2.5), ("s", 19, 1.5, 2.5), ("n", 0, 2., 2.6)], skirt=None)  # the hall behind them
    s.solid = [b for b in s.solid if not (b[1][1] > 1 and b[0][2] > -6.3 and b[1][2] < -5.7 and any(b[0][0] < x + .6 and b[1][0] > x - .6 for x in (-19, 19)) and b[0][1] < 2)]
    s.room(-4.5, -19, 4.5, -12.16, 2.7, ("wood", "#6a4e38"), ("plaster", "#a89a80"), "#8a8070", open=[("s", 0, 2., 2.6), ("n", 0, 1.6, 2.4)])  # Samuel's room
    s.solid = [b for b in s.solid if not (b[1][1] > 1 and b[0][1] < 2 and -12.4 < b[0][2] and b[1][2] < -11.8 and b[0][0] < .9 and b[1][0] > -.9)]
    for x, t in ((-19, 180), (19, 180)): s.at(x, 10.6, t); s.box("metal", (-1.3, 0, -.5), (1.3, 1., .3), lin("#55626c"), solid=True); s.at(x, 11.2, t, 1.5); s.box("metal", (-1.2, -.45, 0), (1.2, .5, .1), BLACK); s.show(0, 0, .11, 2.2, .8, "text", ORACLE); s.y = 0
    s.bed(-3.9, -17.4, 0, .95, "#4f6a7a"); s.table(1.6, -15.6, 1.4, .9, .75, 0, "#7c5536"); s.chair(.5, -15.6, 90); s.chair(2.7, -15.6, -90); s.chair(1.6, -14.7, 180); s.counter(3.6, -18.6, 1.4, 0, .6, .9, "#6f7a6a"); s.at(3.4, -18.6, 0, .9); s.cyl("metal", (0, 0, 0), .11, .08, .16, lin("#a8482f"), 12); s.y = 0; s.shelf(4.25, -14, -90, 1.6, 2., .3, k=.8); s.rug(0, -15.4, 2.8, 2., "#7a3f2f"); s.clock(-2, 2., -18.97); s.at(1.6, -15.6, 0, .75); [s.cyl("stone", (a, 0, b), .035, .045, .08, lin(c), 8) for a, b, c in ((-.4, 0, "#b5543c"), (.4, 0, "#3f6a8f"), (0, .25, "#e9e0cc"))]; s.y = 0
    s.at(-4.48, -15, 90, 1.4); [s.box("cloth", (-1.6 + i * .055 + (i // 5) * .05, .7 - j * .2, 0), (-1.59 + i * .055 + (i // 5) * .05, .84 - j * .2, .004), lin("#3a3a40")) for i in range(44) for j in range(8)]; s.y = 0  # twelve years of pencil marks
    # the central layer: a ring around a well of slow light
    s.at(0, -32); N = 20; a = np.linspace(0, 2 * np.pi, N + 1); R0, R1, H = 3.4, 12., 8.
    s.solid.append([[-13, -1, -45], [13, 0, -19.16]])
    for p, q in zip(a, a[1:]):
        P = lambda r, t, y: (np.cos(t) * r, y, np.sin(t) * r); m = (p + q) / 2; s.at(0, -32); s.quad("metal", [P(R0, p, 0), P(R1, p, 0), P(R1, q, 0), P(R0, q, 0)][::-1], lin("#4a5660")); gate = abs(m - np.pi / 2) < .16
        if not gate: s.quad("stone", [P(R1, p, 0), P(R1, q, 0), P(R1, q, H), P(R1, p, H)], lin("#5f6a72")); A, C = np.array(P(R1, p, 0)) + [0, 0, -32], np.array(P(R1, q, 0)) + [0, 0, -32]; s.solid.append([[min(A[0], C[0]) - .1, 0, min(A[2], C[2]) - .1], [max(A[0], C[0]) + .1, 4, max(A[2], C[2]) + .1]])
        else: s.quad("stone", [P(R1, p, 2.5), P(R1, q, 2.5), P(R1, q, H), P(R1, p, H)], lin("#5f6a72"))
        s.quad("metal", [P(R0, p, 0), P(R0, q, 0), P(R0, q, -12), P(R0, p, -12)][::-1], lin("#2a343c")); s.quad("glow", [P(R0 + .02, p, .9), P(R0 + .02, q, .9), P(R0 + .02, q, .96), P(R0 + .02, p, .96)][::-1], ORACLE * .5); s.quad("metal", [P(R0 + .03, p, 0), P(R0 + .03, q, 0), P(R0 + .03, q, .9), P(R0 + .03, p, .9)][::-1], lin("#3a464e")); s.quad("metal", [P(R0 - .06, p, 0), P(R0 - .06, q, 0), P(R0 - .06, q, .96), P(R0 - .06, p, .96)], lin("#3a464e")); s.quad("metal", [P(R0 + .05, p, .96), P(R0 + .05, q, .96), P(R0 - .1, q, .96), P(R0 - .1, p, .96)][::1], STEEL * .6); s.quad("metal", [P(R0 + .05, p, .96), P(R0 + .05, q, .96), P(R0 - .1, q, .96), P(R0 - .1, p, .96)][::-1], STEEL * .6); s.quad("stone", [P(R1, q, H), P(R1, p, H), P(.01, p, H), P(.01, q, H)][::-1], lin("#2a343c"))
        for y in (1.5, 3.4, 5.3): s.quad("glow", [P(R1 - .05, p + .05, y), P(R1 - .05, q - .05, y), P(R1 - .05, q - .05, y + .05), P(R1 - .05, p + .05, y + .05)], ORACLE * .28)
    for r, k in ((1.5, .35), (.9, .7)): s.cyl("glow", (0, -12, 0), r, r * .5, 20, ORACLE * k, 20, cap=False)
    s.wall((-3.2, 0, -3.2), (3.2, 3, 3.2)); s.room(-.8, -20.2, .8, -19.16, 2.4, f, w, "#3a444c", open=[("s", 0, 1.6, 2.4), ("n", 0, 1.6, 2.4)], skirt=None)
    for x in (-1.5, 1.5): s.at(x, -26.4, 180); s.box("metal", (-.7, 0, -.35), (.7, .95, .2), lin("#55626c"), solid=True); s.at(x, -26.6, 180, 1.15); s.show(0, 0, .0, 1.1, .4, "text", ORACLE); s.y = 0; s.office_chair(x, -25.3, 180, "#2b3440")
    for i, t in enumerate((.3, 1.2, 1.94, 2.84, 3.9, 5.5)): x, z = np.cos(t) * 9.6, -32 + np.sin(t) * 9.6; s.rack(round(x, 2), round(z, 2), {0: -90, 1: -90, 2: 90, 3: 90, 4: 90, 5: -90}[i], "#9ad0ff", .5, 2.2, 1., oracle=True)
    for i, t in enumerate((0, np.pi, 4.71)): x, z = np.cos(t) * 11.3, -32 + np.sin(t) * 11.3; s.at(x, z, [-90, 90, 0][i]); s.box("metal", (-.5, .5, 0), (.5, 1.7, .3), lin("#c7922f"), solid=True); s.box("glow", (-.3, 1.2, .3), (.3, 1.4, .315), lin("#ff8a5a"))
    s.door(-12, -12, 0, "#7a3a2c"); [s.strip(x, -9, 3.3, 1.8, "#bfe0f0", 0, .6) for x in (-16, -8, 0, 8, 16)]; [s.strip(x, 4, 3.3, 2., "#bfe0f0", 90, .6) for x in (-19, 19)]
    s.light(-19, 2.8, 6, "#9ad0e8", 1.7, 10); s.light(19, 2.8, 6, "#9ad0e8", 1.7, 10); s.light(.8, 2.1, -15.6, "#ffb86a", 2.3, 7.5, 1); s.light(0, 3.4, -30, "#4affa0", 2.4, 15)
    s.mark("e_in", -19, 3, 0).mark("n_in", 19, 3, 0).mark("e_con", -19, 9.7, 0).mark("n_con", 19, 9.7, 0).mark("e_hall", -18, -9, 90).mark("n_hall", 18, -9, -90).mark("door_e", -1., -11, 180).mark("door_n", 1., -11, 180).mark("sam", .2, -14.1, 0).mark("room_e", -.9, -12.9, 180).mark("room_n", .9, -13, 180).mark("tea", 1.6, -14.2, 180).mark("marks", -3.6, -15, -90).mark("well", 0, -24, 180).mark("c_e", -1.5, -25.2, 180).mark("c_n", 1.5, -25.2, 180).mark("c_sam", 0, -23.4, 180).mark("marcus", 0, -22.2, 180).mark("vic", 1.6, -21.6, 200).mark("fe", -2.2, -24.2, 30).mark("fn", 2.3, -24, -20).mark("k1", 10.3, -32, 90).mark("k2", -10.3, -32, -90).mark("k3", 0, -42.3, 180).mark("g1", 7, -28, -45).mark("g2", -7, -36, 120).mark("g3", 6.6, -37, 30).mark("g4", -7, -28, 60).mark("g5", 2, -40.5, 90).mark("vdoor", 0, -21.2, 180).mark("mdesk", 0, -25.2, 180); return s


if __name__ == "__main__":
    for n in sys.argv[1:] or ALL: ALL[n]().write()
