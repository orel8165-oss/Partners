"""Draws the small shapes of the HUD and the map into one picture, game/assets/ui/marks.png. The cells are listed in game/ui/marks.gd.
One picture means the whole HUD is a few draws. Shapes drawn from code would each be sent to the graphics card again in every frame."""
import math, pathlib
from PIL import Image, ImageDraw
C, S = 128, 8          # cell size, and how much finer it is drawn before it is made smaller
W = C * S
def cell(f):
    m = Image.new("L", (W, W), 0)
    f(ImageDraw.Draw(m))
    a = m.resize((C, C), Image.LANCZOS)
    im = Image.new("RGBA", (C, C), (255, 255, 255, 0))
    im.putalpha(a)
    return im
M, R = W / 2, W / 2 * 0.92    # shapes reach 92% of the cell, so neighbours never bleed in
def poly(pts): return lambda d: d.polygon([(M + x * R, M + y * R) for x, y in pts], fill=255)
def ring(w): return lambda d: (d.ellipse([M - R, M - R, M + R, M + R], fill=255), d.ellipse([M - R * (1 - w), M - R * (1 - w), M + R * (1 - w), M + R * (1 - w)], fill=0))
star = [(math.sin(i * math.pi / 5) * (1 if i % 2 == 0 else 0.444), -math.cos(i * math.pi / 5) * (1 if i % 2 == 0 else 0.444)) for i in range(10)]
cells = [
    lambda d: d.ellipse([M - R, M - R, M + R, M + R], fill=255),             # disc
    ring(0.035), ring(0.1),                                                    # ring, thick ring
    poly([(0, -1), (1, 0), (0, 1), (-1, 0)]),                                 # diamond
    poly([(0, -1), (0.739, 0.783), (0, 0.435), (-0.739, 0.783)]),              # arrow: 1.15 long in front, scaled to the cell
    poly(star),
    lambda d: d.rectangle([0, 0, W, W], fill=255),                             # plain
    lambda d: d.rectangle([0, M - R, W, M + R], fill=255),                     # bar, soft along its long sides
]
out = Image.new("RGBA", (C * 4, C * 2), (255, 255, 255, 0))
for i, f in enumerate(cells):
    out.paste(cell(f), (i % 4 * C, i // 4 * C))
out.save(pathlib.Path(__file__).resolve().parent.parent / "game/assets/ui/marks.png")
