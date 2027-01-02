"""The clips each character gets. Ethan is square and steady, Noah is loose and quick."""
from anim import *


def sway(t, T, a=1.):
    w = 2 * pi * t / T
    return dict(ox=.012 * a * sin(w), hz=-1.6 * a * sin(w), sz=1.2 * a * sin(w), cz=.6 * a * sin(w), sy=1.2 * a * sin(w + 1), dy=2.5 * a * sin(w + 2))


# which recorded person each character moves like: walk, run, sprint
MOVES = {
    "ethan": (dict(take=("08_02", .9, 1.2), arms=5, curl=32), dict(take=("35_20", .62, .85), half=True, air=True, arms=6, curl=46), dict(take=("127_08", .5, .61), half=True, air=True, arms=4, curl=40, big=1.14, lean=-6)),
    "noah": (dict(take=("39_01", .9, 1.2), arms=4), dict(take=("16_45", .6, .85), half=True, air=True, arms=4, curl=44), dict(take=("127_07", .5, .72), half=True, air=True, arms=3, curl=30, big=1.16, lean=-14)),
    "luis": (dict(take=("16_15", .9, 1.3), arms=6),), "teen": (dict(take=("07_01", .9, 1.3), arms=3),),
    "walker_a": (dict(take=("35_02", .9, 1.3), arms=3),), "walker_b": (dict(take=("02_01", .9, 1.3), arms=6),),
    "walker_c": (dict(take=("07_02", .9, 1.3), arms=3),), "walker_d": (dict(take=("37_01", 1., 1.4), arms=5),),
}
# the people of the story move like one of the people above
LIKE = dict(marcus="walker_b", victoria="walker_c", daniel="luis", maya="walker_a", samuel="walker_d", samuel49="luis", ethan17="teen", julian="teen", owen="luis", isla="walker_a", oyelaran="walker_b", adeyemi="walker_c", nurse="walker_c", guard="walker_b")
STEADY = lambda **k: lambda: recorded("18_08", 4.5, 6.5, 284, 1060, kind="standing", arms=5, curl=32, **k)
EASY = lambda **k: lambda: recorded("77_02", 4, 7, kind="standing", arms=4, curl=32, **k)
PLAIN = lambda **k: lambda: recorded("82_08", 3, 5, kind="standing", arms=4, curl=32, **k)
STAND = dict(ethan=STEADY(), noah=EASY(), luis=STEADY(flip=True), teen=EASY(flip=True), walker_a=PLAIN(), walker_b=STEADY(), walker_c=PLAIN(flip=True), walker_d=STEADY(flip=True))


def clips(style, who):
    who = LIKE.get(who, who)
    e = style == "ethan"; n = style == "noah"
    stand = dict(ethan=dict(legl=(-1, 5, 9, 2, 0, 0), legr=(1, 5, 9, 2, 0, 0), arml=(-1, 6, 0, 17, 10, 0), armr=(-2, 6, 0, 15, 10, 0), cx=-2, curl=32),
                 noah=dict(legl=(3, 4, 12, 9, 3, 0), legr=(-3, 3, 4, 1, 1, 0), hz=-3, sz=3, cx=5, sx=2, nx=6, dx=-8, arml=(4, 5, 0, 20, 12, 0), armr=(8, 8, 10, 34, 20, 0), curl=30)).get(style,
                 dict(legl=(1, 3, 7, 3, 0, 0), legr=(-1, 3, 7, 2, 0, 0), arml=(2, 4, 0, 18, 8, 0), armr=(4, 4, 0, 22, 8, 0), curl=26))
    S = lambda **k: {**stand, **k}
    c = {}
    def moving(take, **how): return recorded(*take, **how)
    for k, m in zip(("walk", "run", "sprint"), (*MOVES[who], dict(take=("35_17", .65, .85), half=True, air=True, arms=5, curl=44))[:3 if e or n else 2]):
        c[k] = moving(**m)
    for k, fl in (("turn_l", False), ("turn_r", True)):
        c[k] = recorded("69_16", 222, 372, kind="turning", flip=fl, arms=4)
    c["idle"] = STAND[who]()

    c["talk"] = recorded("18_08", 7, 14, 284, 2086, kind="standing", arms=4, flip=n)
    c["radio"] = (4., True, lambda t: add(S(armr=(34, 16, 34, 138, 40, 0), curlr=(20, 16, 20, 62, 66), dz=-6, dy=-8, dx=5), breathe(t)))

    steer = lambda t: dict(ground=False, oy=-.43, hx=-8, legl=(82, 7, 4, 68, 4, 0), legr=(80, 5, 2, 60, 6, 0), cx=4, sx=3, dx=2,
                           arml=(52, 10, 8, 52, 46, 0), armr=(52, 10, 8, 52, 46, 0), curl=62)
    c["drive"] = (4., True, lambda t: add(steer(t), breathe(t)))

    c["reach"] = (1.4, False, keys([(0, S()), (.45, S(armr=(68, 6, 4, 26, 20, 0), cx=6, cy=12)), (.95, S(armr=(66, 6, 4, 30, 20, 0), cx=6, cy=12)), (1.4, S())]))

    if e or n:
        # hit by a car: thrown back, flat on the ground towards -Z with the feet where they were, then up again
        flat = dict(ground=0., hx=-89, oy=-.84, oz=-.9, cx=-2, dx=4, dy=14, legl=(3, 12, 14, 8, -20, 0), legr=(20, 9, 10, 34, -10, 0), arml=(8, 58, 0, 34, 20, 0), armr=(14, 42, 0, 58, 20, 0), curl=30)
        c["fall"] = (1., False, keys([(0, S()), (.14, dict(ground=1., hx=-10, sx=10, cx=14, dx=16, oz=-.08, legl=(22, 6, 6, 16, 0, 0), legr=(8, 6, 6, 24, 0, 0), arml=(46, 30, 0, 40, 0, 0), armr=(52, 34, 0, 46, 0, 0), curl=12)),
                                      (.42, dict(ground=0., hx=-48, oy=-.4, oz=-.5, sx=8, cx=12, dx=22, legl=(52, 8, 6, 44, 0, 0), legr=(38, 8, 6, 30, 0, 0), arml=(40, 62, 0, 30, 0, 0), armr=(30, 66, 0, 34, 0, 0), curl=10)),
                                      (.66, dict(flat, hx=-84, oy=-.82, dx=20, legl=(30, 12, 10, 26, -10, 0), legr=(36, 9, 10, 44, -10, 0), arml=(16, 66, 0, 20, 20, 0), armr=(20, 58, 0, 30, 20, 0))), (.8, dict(flat, dx=-4)), (1., flat)]))
        c["getup"] = (1.5, False, keys([(0, flat), (.5, dict(ground=0., hx=-22, oy=-.82, oz=-.62, sx=22, cx=18, dx=-6, legl=(74, 12, 8, 96, 10, 0), legr=(52, 12, 8, 62, 0, 0), arml=(-38, 22, 0, 24, 0, 0), armr=(-30, 24, 0, 30, 0, 0), curl=8)),
                                        (.95, dict(ground=1., hx=34, oz=-.2, sx=14, cx=8, dx=-20, legl=(104, 10, 10, 112, 14, 0), legr=(66, 8, 8, 104, 4, 20), arml=(40, 16, 10, 40, 30, 0), armr=(62, 10, 14, 34, 40, 0), curl=26)), (1.5, S())]))
    if e or style == "npc":
        c["stop"] = (4., True, lambda t: add(S(armr=(88, 14, 0, 12, -90, 0, 74), curlr=(14, 2, 2, 2, 2), arml=(6, 26, 0, 26, 10, 0), cx=-2, cy=10, dy=-6, legl=(9, 6, 6, 6, 2, 0), legr=(-7, 6, 12, 2, 2, 0)), breathe(t)))
        w1 = S(arml=(64, 44, 10, 20, 70, 0), armr=(56, 22, 20, 48, 70, 0), cy=-12, dy=14, curl=10, legl=(6, 7, 8, 5, 2, 0), legr=(-5, 7, 12, 2, 2, 0))
        w2 = S(arml=(70, 30, 30, 104, 90, 0), armr=(56, 22, 20, 40, 70, 0), cy=-6, dy=14, curl=14, legl=(6, 7, 8, 5, 2, 0), legr=(-5, 7, 12, 2, 2, 0))
        c["wave"] = (1.1, True, keys([(0, w1), (.55, w2), (1.1, w1)]))
        p1 = dict(hx=14, sx=12, cx=8, dx=-16, legl=(46, 10, 10, 52, 4, 0), legr=(-14, 8, 16, 26, 12, 0), arml=(62, 10, 12, 44, 40, 0), armr=(54, 10, 12, 52, 40, 0), curl=70)
        p2 = dict(hx=-4, sx=-4, cx=-6, dx=4, legl=(34, 10, 10, 44, 8, 0), legr=(-20, 8, 16, 34, 14, 0), arml=(40, 12, 14, 76, 40, 0), armr=(34, 12, 14, 82, 40, 0), curl=74, clav=7)
        c["pry"] = (1.5, True, keys([(0, p1), (.95, p2), (1.2, p2), (1.5, p1)]))
        kn = dict(hx=6, sx=10, cx=8, dx=8, legl=(84, 12, 10, 88, 2, 0), legr=(2, 8, 4, 92, -40, 40), arml=(48, 14, 20, 60, 40, 0), armr=(58, 4, 6, 34, 40, 0), curl=24)
        c["kneel"] = (4., True, lambda t: add(kn, breathe(t)))
    if n:
        tr = S(armr=(58, 8, 10, 46, 30, 0), curlr=60, cx=3)
        c["torch"] = (6., True, lambda t: add(add(tr, breathe(t)), dict(cy=4 * sin(2*pi*t/6))))
        b1 = S(arml=(74, 8, 6, 46, -30, 0), armr=(60, 10, 10, 64, -30, 0), cx=8, nx=6, curl=34)
        b2 = S(arml=(64, 12, 12, 64, -30, 0), armr=(82, 8, 4, 36, -30, 0), cx=9, cy=-6, nx=4, dy=8, curl=40)
        b3 = S(arml=(86, 10, 2, 28, -30, 0), armr=(58, 14, 12, 70, -30, 0), cx=7, cy=7, nx=4, dy=-8, curl=30)
        c["board"] = (3.2, True, keys([(0, b1), (.8, b2), (1.5, b1), (2.4, b3), (3.2, b1)]))
        q = lambda t: dict(hy=0, legl=(6, 9 + 8 * sin(2*pi*t), 6, 14, 6, 0), legr=(6, 9 - 8 * sin(2*pi*t), 6, 14, 6, 0), cx=-4, sx=-3, dy=46, arml=(2, 38, 0, 30, 0, 0), armr=(2, 30, 0, 22, 0, 0), curl=6, hz=3 * sin(2*pi*t))
        c["squeeze"] = (1., True, q)
        c["back"] = (4., True, lambda t: add(S(cx=-3, dx=6, dy=-10, arml=(30, 12, 26, 100, 60, 0), armr=(20, 14, 30, 96, 60, 0), curl=30), breathe(t)))
    if style == "npc":
        c["sit"] = (5., True, lambda t: add(dict(oy=0, legl=(74, 8, 8, 84, 8, 0), legr=(66, 6, 4, 62, -2, 0), hx=-6, sx=14, cx=12, dx=-4, arml=(34, 4, 30, 58, 20, 0), armr=(44, 4, 20, 40, 20, 0), curl=30), breathe(t, 2.5)))
        c["phone"] = (5., True, lambda t: add(S(armr=(40, 4, 24, 96, 70, 0), curlr=(30, 50, 56, 60, 60), nx=12, dx=14), breathe(t)))
        c["cold"] = (3., True, lambda t: add(S(arml=(32, -4, 44, 112, 20, 0), armr=(36, -4, 44, 108, 20, 0), cx=8, clav=8, nx=6, curl=40), add(breathe(t, 3.), dict(hz=1.2 * sin(4*pi*t/3)))))
    return c
