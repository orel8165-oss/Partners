"""Paints every city texture from noise. Everything here is original."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/city/")
os.makedirs(OUT, exist_ok=True)
R = np.random.default_rng(2042)
N = 1024


def fbm(n, lo, hi, p=1.6, seed=0):
    """Tileable noise between two frequencies."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.standard_normal((n, n))); k = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n))
    f *= np.where((k >= lo) & (k <= hi), 1 / np.maximum(k, 1) ** p, 0)
    a = np.fft.ifft2(f).real
    a = (a - a.mean()) / a.std()
    return np.clip(.5 + a * .2, 0, 1)


def normal(h, s):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * s; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * s
    n = np.stack([-dx, dy, np.ones_like(h)], 2); n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * .5 + .5


IMPORT = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/city/%s"\n\n[params]\n\ncompress/mode=2\ncompress/normal_map=%d\nmipmaps/generate=true\ndetect_3d/compress_to=0\n'


def save(name, a, nm=0):
    im = a if isinstance(a, Image.Image) else Image.fromarray((np.clip(a, 0, 1) * 255).astype("u1"))
    im.save(OUT + name); open(OUT + name + ".import", "w").write(IMPORT % (name, nm)); print(name)


def rgb(g, c):
    return g[..., None] * np.array(c)


def asphalt():
    grit = fbm(N, 90, 500, .2, 1); big = fbm(N, 1, 14, 1.3, 2); mid = fbm(N, 10, 60, .9, 3)
    stones = np.clip((grit - .62) * 5, 0, 1)
    cr = np.abs(fbm(N, 2, 30, 1.5, 4) - .5); crack = np.clip(1 - cr * 130, 0, 1) * (fbm(N, 1, 6, 1, 5) > .56)
    g = .30 + .12 * (big - .5) + .1 * (mid - .5) + .1 * stones - .16 * crack
    save("asphalt.png", np.dstack([rgb(g, (1, .99, .98)), np.clip(big, 0, 1)]))
    save("asphalt_n.png", normal(grit * .8 + mid * 1.2 - crack * .8, 1.6), 1)


def paving():
    h = np.ones((N, N)); tone = np.zeros((N, N)); cell = 256
    y, x = np.mgrid[0:N, 0:N]
    for j in range(4):
        for i in range(4):
            tone[j*cell:(j+1)*cell, i*cell:(i+1)*cell] = R.uniform(-.06, .06)
    e = np.minimum(np.minimum(x % cell, cell - x % cell), np.minimum(y % cell, cell - y % cell))
    joint = np.clip(1 - e / 4., 0, 1); bev = np.clip(e / 9., 0, 1)
    f = fbm(N, 60, 400, .4, 11); b = fbm(N, 1, 16, 1.2, 12); gum = (fbm(N, 20, 60, .5, 13) > .83)
    g = .5 + tone + .16 * (b - .5) + .1 * (f - .5) - .25 * joint - .1 * gum
    save("paving.png", np.dstack([rgb(g, (1, .97, .93)), b]))
    save("paving_n.png", normal(bev * 3 + f * .7, 1.2), 1)


def stone():
    f = fbm(N, 30, 400, .6, 21); b = fbm(N, 1, 12, 1.2, 22)
    y, x = np.mgrid[0:N, 0:N]; h = 128
    row = y // h; xo = (x + (row % 2) * 128) % 256
    e = np.minimum(np.minimum(xo, 256 - xo), np.minimum(y % h, h - y % h)); joint = np.clip(1 - e / 2.5, 0, 1)
    streak = np.asarray(Image.fromarray((fbm(N, 8, 200, .5, 23) * 255).astype("u1")).resize((N, 8), Image.BOX).resize((N, N), Image.BICUBIC)) / 255.
    g = .78 + .16 * (b - .5) + .1 * (f - .5) - .14 * joint + .25 * (streak - .5)
    save("stone.png", np.dstack([rgb(g, (1, 1, 1)), b])); save("stone_n.png", normal(-joint * 2 + f * .5, 1.2), 1)


def brick():
    y, x = np.mgrid[0:N, 0:N]; h, w = 64, 128
    row = y // h; xo = (x + (row % 2) * (w // 2)) % N; col = xo // w
    t = R.uniform(-.16, .16, (N // h, N // w))[row, col]; r2 = R.uniform(0, 1, (N // h, N // w))[row, col]
    e = np.minimum(np.minimum(xo % w, w - xo % w), np.minimum(y % h, h - y % h)); m = np.clip(1 - (e - 2) / 3., 0, 1)
    f = fbm(N, 40, 400, .5, 31); b = fbm(N, 1, 10, 1.2, 32)
    g = .72 + t + .2 * (f - .5) + .2 * (b - .5)
    c = np.dstack([g * 1.06, g * (.92 + .08 * r2), g * (.84 + .1 * r2)]) * (1 - m[..., None]) + m[..., None] * .62 * (.9 + .2 * f[..., None])
    save("brick.png", np.dstack([c, b])); save("brick_n.png", normal((1 - m) * 2.2 + f * .6, 1.2), 1)


def metal():
    f = np.asarray(Image.fromarray((fbm(N, 60, 500, .2, 41) * 255).astype("u1")).resize((32, N), Image.BOX).resize((N, N), Image.BICUBIC)) / 255.
    b = fbm(N, 1, 20, 1.3, 42); s = np.clip((fbm(N, 3, 120, 1.1, 43) - .62) * 4, 0, 1)
    save("metal.png", np.dstack([rgb(.72 + .2 * (f - .5) + .18 * (b - .5) - .25 * s, (1, 1, 1)), b]))


def noise():
    # r: puddles, g: clouds, b: fine, a: streaks
    save("noise.png", np.dstack([fbm(512, 1, 12, 1.5, 51), fbm(512, 2, 90, 1.75, 52), fbm(512, 20, 200, .6, 53), fbm(512, 6, 60, 1., 54)]))


def rooms():
    """Back walls for the rooms seen through windows: 4 offices, 4 homes, 4 shops and 4 dark or curtained ones."""
    S = 256; A = Image.new("RGB", (S * 4, S * 4))
    rr = np.random.default_rng(7)
    def r(a, b): return int(rr.integers(a, b))
    for k in range(16):
        kind = k // 4
        wall = [(150, 158, 166), (196, 160, 116), (214, 190, 150), (52, 56, 66)][kind]; wall = tuple(int(c * rr.uniform(.85, 1.1)) for c in wall)
        im = Image.new("RGB", (S, S), wall); d = ImageDraw.Draw(im)
        if kind == 0:
            for i in range(4): d.rectangle((i * 64 + 4, 18, i * 64 + 58, 26), fill=(255, 252, 240))
            for i in range(3): d.rectangle((10 + i * 84, 150, 80 + i * 84, 156), fill=(70, 60, 55)); d.rectangle((26 + i * 84, 118, 62 + i * 84, 146), fill=(40, 46, 58)); d.rectangle((29 + i * 84, 121, 59 + i * 84, 142), fill=(150, 190, 220))
            for i in range(2): d.rectangle((r(0, 200), 60, r(200, 250), 100), outline=(110, 116, 124), width=3)
            d.rectangle((0, 200, S, S), fill=(88, 92, 100))
        elif kind == 1:
            d.rectangle((20, 50, 90, 110), fill=(120, 80, 60)); d.rectangle((26, 56, 84, 104), fill=(r(80, 190), r(90, 150), r(90, 160)))
            d.rectangle((120, 40, 220, 190), fill=(104, 70, 46))
            for j in range(4):
                x = 126
                while x < 210:
                    w = r(5, 13); d.rectangle((x, 48 + j * 36, x + w, 76 + j * 36), fill=(r(60, 210), r(50, 150), r(40, 140))); x += w + 2
            d.ellipse((30, 120, 66, 150), fill=(255, 236, 180)); d.rectangle((10, 170, 110, 215), fill=(90, 74, 88)); d.rectangle((0, 215, S, S), fill=(110, 76, 50))
        elif kind == 2:
            for j in range(4):
                d.rectangle((6, 50 + j * 42, 250, 55 + j * 42), fill=(96, 66, 42)); x = 10
                while x < 240:
                    w = r(6, 20); h = r(12, 32); d.rectangle((x, 50 + j * 42 - h, x + w, 49 + j * 42), fill=(r(90, 250), r(70, 210), r(50, 190))); x += w + r(2, 6)
            for i in range(5): d.ellipse((20 + i * 48, 4, 38 + i * 48, 22), fill=(255, 244, 214))
        else:
            for i in range(20): c = r(40, 74); d.rectangle((i * 13, 0, i * 13 + 11, S), fill=(c, c, c + 8))
        A.paste(im.filter(ImageFilter.GaussianBlur(1.2)), (k % 4 * S, kind * S))
    save("rooms.png", A)


SIGNS = [("KESTREL COFFEE", "#ffb45a", 0), ("ORBIT LAUNDRY", "#55cfff", 1), ("LUMEN BOOKS", "#ffe0a8", 0), ("TIDE NOODLES", "#ff5d4d", 1), ("MERIDIAN BANK", "#e8eef2", 0), ("CORAL HOTEL", "#ff6fa0", 1),
         ("NIGHT PHARMACY", "#7fb8ff", 0), ("SALT & RYE", "#ffc680", 1), ("PAPER LANTERN", "#ff8a4a", 1), ("HALO LINE", "#e6f0f5", 0), ("OLD PIER RECORDS", "#c59bff", 1), ("FENN & DAUGHTERS", "#f4d9a0", 0),
         ("CENTRAL EXCHANGE", "#f3e6c8", 0), ("LOTUS DENTAL", "#a8d8ff", 0), ("GULL STREET BAR", "#ff4f86", 1), ("VANTAGE", "#e6f0f5", 0)]


def signs():
    W, H = 1024, 128; A = Image.new("RGBA", (W * 2, H * 8)); fonts = "/usr/share/fonts/truetype/"
    import glob
    fb = [f for f in glob.glob(fonts + "**/*.ttf", recursive=True)]
    pick = lambda *k: next((f for w in k for f in fb if w in f), fb[0])
    F = [pick("LiberationSansNarrow-Bold", "DejaVuSansCondensed-Bold", "DejaVuSans-Bold"), pick("LiberationSerif-Bold", "DejaVuSerif-Bold", "DejaVuSans-Bold")]
    for i, (t, c, neon) in enumerate(SIGNS):
        im = Image.new("RGBA", (W, H), (10, 12, 16, 255) if neon else (24, 27, 32, 255)); d = ImageDraw.Draw(im)
        s = 92
        while True:
            f = ImageFont.truetype(F[(i // 3) % 2], s); b = d.textbbox((0, 0), t, font=f)
            if b[2] - b[0] < W - 120: break
            s -= 4
        p = ((W - b[2] + b[0]) / 2 - b[0], (H - b[3] + b[1]) / 2 - b[1])
        if neon:
            g = Image.new("RGBA", (W, H), (0, 0, 0, 0)); ImageDraw.Draw(g).text(p, t, font=f, fill=c, stroke_width=3, stroke_fill=c)
            im.alpha_composite(g.filter(ImageFilter.GaussianBlur(11))); im.alpha_composite(g.filter(ImageFilter.GaussianBlur(4)))
            d.text(p, t, font=f, fill="#fff6ee", stroke_width=1, stroke_fill=c); d.rectangle((8, 8, W - 9, H - 9), outline=c, width=3)
        else:
            d.text(p, t, font=f, fill=c)
        A.paste(im, (i % 2 * W, i // 2 * H))
    save("signs.png", A)


if __name__ == "__main__":
    for f in (asphalt, paving, stone, brick, metal, noise, rooms, signs): f()
