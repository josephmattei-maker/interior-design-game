# Living, dining, bedroom, office and hobby pieces.
import math
import random

from kit import *

BOOKS = ["teal", "rust", "cream", "navy", "sage", "mustard", "white", "blush", "emerald", "red"]


def soft_sofa(w, d, cover, seats, leg="walnut", accent="mustard"):
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe(leg, sx * (w / 2 - 0.09), sy * (d / 2 - 0.09), 0, [(0.018, 0), (0.034, 0.11)])
    cushion(cover, 0, 0, 0.1, w, d, 0.2, 0.05)
    cushion(cover, 0, d / 2 - 0.11, 0.24, w - 0.02, 0.22, 0.56, 0.1)
    arm = 0.19
    for s in (-1, 1):
        cushion(cover, s * (w / 2 - arm / 2), -0.02, 0.25, arm, d - 0.03, 0.37, 0.2)
    inner = (w - arm * 2) / seats
    for i in range(seats):
        x = -(w / 2 - arm) + inner * (i + 0.5)
        cushion(cover, x, -0.11, 0.29, inner - 0.008, d - 0.22, 0.17, 0.35)
        cushion(cover, x, d / 2 - 0.29, 0.44, inner - 0.012, 0.19, 0.42, 0.3, (math.radians(-11), 0, 0))
    if accent:
        cushion(accent, -w / 2 + arm + 0.19, d / 2 - 0.43, 0.47, 0.34, 0.11, 0.32, 0.9, (math.radians(-16), 0, 0.24))


def chesterfield(w, d):
    soft_sofa(w, d, "leather_tan", 3, "ebony", "")
    for row in range(2):
        for i in range(9 - row):
            ball("brass", -w / 2 + 0.34 + i * (w - 0.68) / 8 + row * 0.09, d / 2 - 0.385 + row * 0.022, 0.62 + row * 0.11, 0.012)


def sectional(w, d):
    soft_sofa(w, 0.95, "ivory_boucle", 3, "oak", "rust")
    chaise = w / 2 - 0.55
    cushion("ivory_boucle", chaise, -0.93, 0.1, 0.9, 0.98, 0.2, 0.05)
    cushion("ivory_boucle", chaise, -0.93, 0.29, 0.86, 0.95, 0.17, 0.3)
    for sx in (-1, 1):
        lathe("oak", chaise + sx * 0.36, -1.33, 0, [(0.018, 0), (0.034, 0.11)])


def lounge_chair():
    for s in (-1, 1):
        tube("oak", [(s * 0.34, -0.36, 0), (s * 0.34, -0.3, 0.52), (s * 0.34, 0.3, 0.55), (s * 0.34, 0.4, 0)], 0.026)
    cushion("leather_black", 0, -0.03, 0.27, 0.62, 0.6, 0.15, 0.4)
    cushion("leather_black", 0, 0.28, 0.36, 0.62, 0.16, 0.56, 0.45, (math.radians(-18), 0, 0))


def beanbag(color):
    ball(color, 0, 0.02, 0.19, 0.42, 0.42, 0.22)
    cushion(color, 0, 0.14, 0.2, 0.55, 0.3, 0.42, 0.8, (math.radians(-22), 0, 0))


def pouf(color):
    lathe(color, 0, 0, 0, [(0.2, 0), (0.29, 0.05), (0.3, 0.18), (0.27, 0.28), (0.18, 0.33), (0.02, 0.34)])
    ball("brass", 0, 0, 0.34, 0.015)


def ottoman_bench(w, d, cover):
    legs(w, d, 0.3, "walnut", 0.022, 0.06)
    cushion(cover, 0, 0, 0.29, w, d, 0.17, 0.45)


def round_table(r, h, top_mat, stem):
    lathe(top_mat, 0, 0, h - 0.04, [(r - 0.02, 0), (r, 0.012), (r, 0.028), (r - 0.012, 0.04)], 48)
    lathe(stem, 0, 0, 0, [(r * 0.55, 0), (r * 0.56, 0.02), (r * 0.12, 0.07), (r * 0.08, h * 0.5), (r * 0.16, h - 0.04)], 32)


def nest_tables():
    for x, y, r, h in ((-0.13, 0.04, 0.29, 0.52), (0.19, -0.1, 0.21, 0.38)):
        lathe("marble" if r > 0.25 else "black_marble", x, y, h - 0.03, [(r, 0), (r, 0.03)], 40)
        for i in range(3):
            a = i * math.tau / 3 + 0.4
            tube("brass", [(x + math.cos(a) * r * 0.8, y + math.sin(a) * r * 0.8, 0),
                           (x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.55, h - 0.03)], 0.012)


def console_table(w, d):
    box("black_marble", 0, 0, 0.78, w, d, 0.035, 0.008)
    for s in (-1, 1):
        x = s * (w / 2 - 0.06)
        for y in (-d / 2 + 0.04, d / 2 - 0.04):
            tube("brass", [(x, y, 0), (x, y, 0.78)], 0.016)
        tube("brass", [(x, -d / 2 + 0.04, 0.1), (x, d / 2 - 0.04, 0.1)], 0.012)
    box("walnut", 0, 0, 0.12, w - 0.1, d - 0.06, 0.025, 0.006)


def shell_chair():
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube("oak", [(sx * 0.22, sy * 0.21, 0), (sx * 0.13, sy * 0.12, 0.43)], 0.018)
    cushion("white", 0, 0, 0.42, 0.45, 0.43, 0.07, 0.1)
    cushion("white", 0, 0.2, 0.47, 0.43, 0.06, 0.41, 0.1, (math.radians(-10), 0, 0))


def windsor_chair():
    legs(0.46, 0.46, 0.44, "walnut", 0.022, 0.05)
    lathe("walnut", 0, 0, 0.43, [(0.22, 0), (0.24, 0.02), (0.23, 0.045)], 32)
    bow = [(math.cos(math.radians(a)) * 0.2, 0.17, 0.66 + math.sin(math.radians(a)) * 0.3) for a in range(0, 181, 12)]
    tube("walnut", [(0.2, 0.17, 0.46)] + bow + [(-0.2, 0.17, 0.46)], 0.018)
    for i in range(-3, 4):
        x = i * 0.05
        tube("walnut", [(x, 0.17, 0.46), (x, 0.17, 0.66 + math.sqrt(max(0, 1 - (x / 0.2) ** 2)) * 0.3)], 0.008, 6)


def bar_stool(seat):
    lathe("black", 0, 0, 0, [(0.2, 0), (0.2, 0.015), (0.03, 0.04), (0.028, 0.6)])
    lathe("chrome", 0, 0, 0.6, [(0.028, 0), (0.028, 0.08)])
    ring = [(math.cos(a / 24 * math.tau) * 0.15, math.sin(a / 24 * math.tau) * 0.15, 0.25) for a in range(25)]
    tube("chrome", ring, 0.01)
    cushion(seat, 0, 0, 0.68, 0.36, 0.36, 0.1, 0.5)


def office_chair():
    for i in range(5):
        a = i * math.tau / 5
        tube("black", [(0, 0, 0.1), (math.cos(a) * 0.3, math.sin(a) * 0.3, 0.06)], 0.022)
        ball("rubber", math.cos(a) * 0.3, math.sin(a) * 0.3, 0.035, 0.035)
    lathe("chrome", 0, 0, 0.1, [(0.03, 0), (0.03, 0.32)])
    cushion("grey_cloth", 0, -0.02, 0.42, 0.5, 0.48, 0.1, 0.4)
    cushion("grey_cloth", 0, 0.23, 0.6, 0.46, 0.09, 0.58, 0.35, (math.radians(-9), 0, 0))
    for s in (-1, 1):
        tube("black", [(s * 0.25, 0.14, 0.47), (s * 0.29, 0.08, 0.66), (s * 0.29, -0.14, 0.66)], 0.022)


def bench_seat(w, d):
    legs(w, d, 0.44, "oak", 0.03, 0.08)
    box("oak", 0, 0, 0.43, w, d, 0.05, 0.015)


def crib():
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe("white", sx * 0.34, sy * 0.62, 0, [(0.025, 0), (0.025, 0.95), (0.038, 0.98), (0.005, 1.02)])
    box("white", 0, 0, 0.3, 0.66, 1.22, 0.05)
    cushion("cream", 0, 0, 0.33, 0.62, 1.18, 0.14, 0.15)
    cushion("blush", 0, -0.22, 0.45, 0.6, 0.66, 0.05, 0.4)
    for z in (0.34, 0.88):
        for s in (-1, 1):
            box("white", s * 0.34, 0, z, 0.035, 1.24, 0.045)
            box("white", 0, s * 0.62, z, 0.68, 0.035, 0.045)
    for i in range(1, 12):
        for sx in (-1, 1):
            cyl("white", sx * 0.34, -0.62 + i * 1.24 / 12, 0.36, 0.012, 0.54, sides=8)


def bunk_bed():
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("pine", sx * 0.52, sy * 1.06, 0, 0.09, 0.09, 1.75, 0.012)
    for z, cover in ((0.22, "denim"), (1.18, "rust")):
        box("pine", 0, 0, z, 1.05, 2.14, 0.12, 0.015)
        cushion("white", 0, 0, z + 0.1, 0.96, 2.04, 0.17, 0.1)
        cushion(cover, 0, -0.22, z + 0.2, 0.99, 1.55, 0.13, 0.3)
        cushion("white", 0, 0.76, z + 0.26, 0.6, 0.34, 0.14, 0.9)
    for s in (-1, 1):
        box("pine", s * 0.52, 0, 1.52, 0.035, 2.1, 0.08)
    for y in (-0.62, -0.3):
        box("pine", 0.56, y, 0, 0.04, 0.05, 1.55)
    for i in range(5):
        box("pine", 0.56, -0.46, 0.22 + i * 0.27, 0.04, 0.33, 0.035)


def four_poster():
    w, d = 1.75, 2.2
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe("cherry", sx * (w / 2 - 0.05), sy * (d / 2 - 0.05), 0,
                  [(0.06, 0), (0.06, 0.45), (0.038, 0.5), (0.052, 0.6), (0.03, 0.8), (0.026, 1.9), (0.05, 1.95), (0.008, 2.05)])
    box("cherry", 0, 0, 0.14, w - 0.06, d - 0.06, 0.2, 0.02)
    box("cherry", 0, d / 2 - 0.06, 0.3, w - 0.1, 0.07, 0.75, 0.035)
    cushion("white", 0, -0.02, 0.3, w - 0.1, d - 0.14, 0.24, 0.1)
    cushion("emerald", 0, -0.28, 0.44, w - 0.05, d - 0.66, 0.14, 0.3)
    for s in (-1, 1):
        cushion("white", s * 0.4, d / 2 - 0.34, 0.52, 0.66, 0.38, 0.17, 0.9, (math.radians(14), 0, 0))
        box("cherry", s * (w / 2 - 0.05), 0, 1.84, 0.04, d - 0.1, 0.05)
        box("cherry", 0, s * (d / 2 - 0.05), 1.84, w - 0.1, 0.04, 0.05)


def dressing_table():
    table(1.0, 0.45, 0.74, "white", "white", 0.035)
    box("white", 0, 0, 0.6, 0.86, 0.41, 0.11, 0.008)
    for x in (-0.22, 0.22):
        handle(x, -0.22, 0.65)
    lathe("brass", 0, 0.17, 0.74, [(0.1, 0), (0.012, 0.025), (0.012, 0.18)])
    ball("brass", 0, 0.17, 1.18, 0.25, 0.02, 0.3)
    ball("chrome", 0, 0.155, 1.18, 0.22, 0.012, 0.27)
    for x, c in ((-0.32, "blush"), (-0.22, "glass"), (0.3, "glaze_green")):
        lathe(c, x, 0.02, 0.74, [(0.03, 0), (0.035, 0.07), (0.012, 0.09), (0.014, 0.13)])


def coat_rack():
    for i in range(3):
        a = i * math.tau / 3
        tube("walnut", [(math.cos(a) * 0.26, math.sin(a) * 0.26, 0), (0, 0, 0.22)], 0.024)
    lathe("walnut", 0, 0, 0.18, [(0.025, 0), (0.022, 1.55), (0.04, 1.58), (0.005, 1.63)])
    for i in range(6):
        a = i * math.tau / 6
        z = 1.48 + (i % 2) * 0.13
        tube("brass", [(0, 0, z), (math.cos(a) * 0.12, math.sin(a) * 0.12, z + 0.02), (math.cos(a) * 0.15, math.sin(a) * 0.15, z + 0.08)], 0.01)
    cushion("denim", 0.13, 0.02, 0.95, 0.12, 0.3, 0.55, 0.6)


def shoe_rack():
    for z in (0.08, 0.3):
        for y in (-0.1, 0.02, 0.14):
            tube("oak", [(-0.45, y, z), (0.45, y, z)], 0.012)
    for s in (-1, 1):
        box("walnut", s * 0.46, 0.02, 0, 0.03, 0.32, 0.42)
    for i, c in enumerate(["white", "leather_black", "leather_tan", "red"]):
        x = -0.3 + i * 0.2
        for dx in (-0.045, 0.045):
            cushion(c, x + dx, 0.0, 0.31 if i % 2 == 0 else 0.09, 0.075, 0.23, 0.08, 0.5)


def cube_shelf():
    for i in range(4):
        box("white", -0.6 + i * 0.4, 0, 0, 0.03, 0.34, 1.23)
    for k in range(4):
        box("white", 0, 0, k * 0.4, 1.23, 0.34, 0.03)
    for i in range(3):
        for k in range(3):
            x, z = -0.4 + i * 0.4, 0.03 + k * 0.4
            pick = (i * 2 + k) % 4
            if pick == 0:
                cushion("wicker", x, -0.02, z, 0.34, 0.3, 0.29, 0.02)
            elif pick == 1:
                at = x - 0.15
                while at < x + 0.12:
                    t = random.uniform(0.025, 0.05)
                    box(random.choice(BOOKS), at, 0, z, t, 0.24, random.uniform(0.2, 0.3), 0.004)
                    at += t + 0.004
            elif pick == 2:
                lathe(random.choice(["glaze_blue", "terracotta", "ceramic"]), x, 0, z,
                      [(0.05, 0), (0.1, 0.09), (0.04, 0.2), (0.055, 0.26)])
            else:
                lathe("ceramic", x, 0, z, [(0.05, 0), (0.07, 0.11)])
                leaves(x, 0, z + 0.19, 0.1, 70, 0.06, "leaf2")


def wall_shelf():
    box("oak", 0, 0, 0.0, 1.15, 0.24, 0.04, 0.008)
    for s in (-1, 1):
        tube("black", [(s * 0.45, 0.11, -0.16), (s * 0.45, 0.11, 0.0), (s * 0.45, -0.08, 0.0)], 0.012)
    x = -0.5
    while x < -0.1:
        t = random.uniform(0.025, 0.05)
        box(random.choice(BOOKS), x, 0, 0.04, t, 0.18, random.uniform(0.16, 0.26), 0.004)
        x += t + 0.004
    lathe("terracotta", 0.18, 0, 0.04, [(0.045, 0), (0.065, 0.1)])
    leaves(0.18, 0, 0.19, 0.11, 80, 0.06, "leaf2")
    lathe("glaze_green", 0.42, 0, 0.04, [(0.04, 0), (0.08, 0.07), (0.03, 0.17), (0.035, 0.2)])


def filing_cabinet():
    cabinet(0.45, 0.55, 1.05, "steel", 3, 1, 0.04)


def trunk():
    cushion("leather_tan", 0, 0, 0.02, 0.9, 0.48, 0.42, 0.06)
    box("walnut", 0, 0, 0.33, 0.93, 0.5, 0.035, 0.006)
    for x in (-0.3, 0.3):
        box("brass", x, 0, 0.01, 0.05, 0.505, 0.45, 0.004)
    box("brass", 0, -0.255, 0.28, 0.09, 0.02, 0.1, 0.006)


def fireplace():
    box("stone", 0, -0.06, 0, 1.7, 0.6, 0.09, 0.012)
    for s in (-1, 1):
        box("marble", s * 0.62, 0.06, 0.09, 0.24, 0.34, 0.95, 0.02)
    box("marble", 0, 0.06, 0.92, 1.1, 0.34, 0.2, 0.015)
    box("walnut", 0, 0.03, 1.12, 1.68, 0.46, 0.08, 0.016)
    box("brick_red", 0, 0.19, 0.09, 1.0, 0.08, 0.83, 0.004)
    box("slate", 0, 0.06, 0.09, 1.0, 0.34, 0.02, 0.002)
    box("brick_red", 0, 0.14, 1.2, 1.0, 0.2, 1.55, 0.008)
    for i, (x, turn) in enumerate(((-0.12, 0.35), (0.12, -0.3), (0.0, 1.45))):
        cyl("bark", x, 0.04, 0.11 + (i == 2) * 0.09, 0.055, 0.45, turn=(0, math.pi / 2, turn), sides=12)
    for i in range(16):
        x = random.uniform(-0.2, 0.2)
        h = random.uniform(0.1, 0.34) * (1 - abs(x) * 2)
        cyl("flame", x, random.uniform(-0.02, 0.1), 0.18, 0.035, h, 0.002, sides=7)
    for i in range(14):
        ball("ember", random.uniform(-0.28, 0.28), random.uniform(-0.06, 0.14), 0.125, 0.035, 0.035, 0.022)


def keyboard(y, z):
    for i in range(36):
        box("white", -0.66 + i * 0.0377, y - 0.02, z, 0.034, 0.14, 0.016, 0.002)
        if i % 7 not in (2, 6):
            box("black", -0.641 + i * 0.0377, y + 0.01, z + 0.015, 0.022, 0.085, 0.022, 0.002)


def grand_piano():
    outline = [(-0.72, -0.45), (0.72, -0.45), (0.72, 0.05), (0.6, 0.35), (0.3, 0.5), (0.05, 0.62),
               (-0.1, 0.9), (-0.45, 1.0), (-0.72, 0.85)]
    n = len(outline)
    verts = [(x, y - 0.25, 0.68) for x, y in outline] + [(x, y - 0.25, 0.98) for x, y in outline]
    faces = [tuple(reversed(range(n))), tuple(range(n, n * 2))]
    faces += [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    mesh_part("ebony", verts, faces, False)
    box("ebony", 0, -0.78, 0.7, 1.44, 0.2, 0.08)
    keyboard(-0.78, 0.775)
    for x, y in ((-0.62, -0.6), (0.62, -0.6), (-0.3, 0.6)):
        lathe("ebony", x, y, 0, [(0.028, 0), (0.055, 0.69)])
        ball("brass", x, y, 0.03, 0.03)


def upright_piano():
    box("ebony", 0, 0.08, 0.1, 1.45, 0.4, 1.1, 0.015)
    box("ebony", 0, -0.2, 0.68, 1.45, 0.2, 0.08)
    keyboard(-0.2, 0.755)
    for s in (-1, 1):
        box("ebony", s * 0.69, -0.2, 0, 0.07, 0.2, 0.76)
    box("paper", 0, -0.14, 0.92, 0.45, 0.012, 0.24, 0.002, (-0.2, 0, 0))
    for x in (-0.08, 0.08):
        box("brass", x, -0.14, 0.12, 0.04, 0.1, 0.012)


def guitar():
    lathe("black", 0, 0, 0, [(0.14, 0), (0.14, 0.015), (0.012, 0.03), (0.012, 0.3)])
    for z, r in ((0.3, 0.19), (0.52, 0.14)):
        cyl("cherry", 0, 0.045, z - r, r, 0.09, turn=(math.pi / 2, 0, 0), sides=36)
    cyl("black", 0, -0.008, 0.36, 0.05, 0.09, turn=(math.pi / 2, 0, 0))
    box("walnut", 0, -0.01, 0.56, 0.055, 0.035, 0.5)
    box("ebony", 0, -0.01, 1.05, 0.085, 0.03, 0.15)
    for x in (-0.015, 0, 0.015):
        box("chrome", x, -0.04, 0.2, 0.002, 0.002, 0.86, 0)


def drum_kit():
    cyl("red", 0, 0.12, 0.13, 0.3, 0.34, turn=(math.pi / 2, 0, 0), sides=36)
    cyl("paper", 0, 0.12, 0.155, 0.275, 0.352, turn=(math.pi / 2, 0, 0), sides=36)
    for x, y, z, r, h in ((-0.36, -0.1, 0.55, 0.17, 0.13), (0.4, -0.02, 0.35, 0.2, 0.3), (0.05, -0.1, 0.62, 0.15, 0.2)):
        cyl("red", x, y, z, r, h, sides=32)
        cyl("paper", x, y, z + h, r - 0.01, 0.006, sides=32)
        tube("chrome", [(x, y, 0), (x, y, z)], 0.012)
    for x, y, z in ((-0.55, 0.15, 1.05), (0.55, 0.2, 1.12), (-0.55, -0.22, 0.85)):
        tube("chrome", [(x, y, 0), (x, y, z)], 0.01)
        lathe("brass", x, y, z, [(0.2, 0), (0.05, 0.025), (0.01, 0.045)], 36)
    cushion("leather_black", 0, 0.5, 0.45, 0.3, 0.3, 0.08, 0.3)
    tube("chrome", [(0, 0.5, 0), (0, 0.5, 0.45)], 0.02)


def pool_table():
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe("cherry", sx * 0.95, sy * 0.45, 0, [(0.07, 0), (0.05, 0.12), (0.085, 0.4), (0.06, 0.66)])
    box("cherry", 0, 0, 0.62, 2.2, 1.24, 0.18, 0.03)
    box("emerald", 0, 0, 0.8, 1.98, 1.02, 0.012, 0.002)
    for s in (-1, 1):
        box("cherry", 0, s * 0.57, 0.8, 2.2, 0.11, 0.055, 0.02)
        box("cherry", s * 1.05, 0, 0.8, 0.11, 1.1, 0.055, 0.02)
        for x in (-0.99, 0, 0.99):
            cyl("black", x, s * 0.51, 0.805, 0.055, 0.012)
    ball("white", -0.5, 0.05, 0.838, 0.028)
    colors = ["yellow", "navy", "red", "leaf3", "orange", "black"]
    n = 0
    for row in range(4):
        for i in range(row + 1):
            ball(colors[n % 6], 0.4 + row * 0.05, (i - row / 2) * 0.058, 0.838, 0.028)
            n += 1
    tube("pine", [(-0.95, -0.3, 0.85), (-0.55, 0.0, 0.84)], 0.009)


def easel():
    for x in (-0.3, 0.3):
        tube("pine", [(x, -0.2, 0), (0, 0.02, 1.7)], 0.018)
    tube("pine", [(0, 0.35, 0), (0, 0.04, 1.68)], 0.018)
    box("pine", 0, -0.14, 0.7, 0.66, 0.07, 0.035)
    box("paper", 0, -0.11, 0.73, 0.62, 0.025, 0.74, 0.004, (-0.12, 0, 0))
    for x, z, c, r in ((-0.12, 1.2, "yellow", 0.09), (0.08, 0.98, "teal", 0.15), (0.13, 1.28, "rust", 0.07), (-0.15, 0.9, "emerald", 0.08)):
        cyl(c, x, -0.135 + (z - 0.73) * 0.12, z - r, r, 0.004, turn=(math.pi / 2 - 0.12, 0, 0))


def telescope():
    for i in range(3):
        a = i * math.tau / 3
        tube("walnut", [(math.cos(a) * 0.3, math.sin(a) * 0.3, 0), (0, 0, 0.95)], 0.018)
    tube("brass", [(0, 0.28, 0.9), (0, -0.34, 1.3)], 0.055, 18)
    tube("black", [(0, -0.34, 1.3), (0, -0.42, 1.35)], 0.068, 18)


def sewing_table():
    table(1.1, 0.55, 0.75, "pine", "black")
    box("white", -0.05, 0, 0.75, 0.42, 0.18, 0.06, 0.02)
    box("white", 0.11, 0, 0.8, 0.09, 0.15, 0.22, 0.03)
    box("white", -0.06, 0, 0.98, 0.42, 0.14, 0.09, 0.035)
    lathe("chrome", -0.23, 0, 0.82, [(0.006, 0), (0.006, 0.17)])
    lathe("rust", 0.36, 0.1, 0.75, [(0.03, 0), (0.03, 0.08)])
    lathe("teal", 0.42, 0.0, 0.75, [(0.03, 0), (0.03, 0.08)])


def treadmill():
    box("black", 0, 0, 0.06, 0.72, 1.6, 0.14, 0.04)
    box("rubber", 0, -0.04, 0.19, 0.52, 1.4, 0.015, 0.004)
    for s in (-1, 1):
        tube("steel", [(s * 0.33, 0.66, 0.15), (s * 0.33, 0.72, 1.2), (s * 0.33, 0.35, 1.15)], 0.028)
    box("black", 0, 0.72, 1.15, 0.72, 0.1, 0.26, 0.03)
    box("screen_on", 0, 0.665, 1.19, 0.34, 0.006, 0.17, 0.001)


def exercise_bike():
    for y in (-0.42, 0.42):
        box("black", 0, y, 0, 0.48, 0.09, 0.06, 0.02)
    tube("red", [(0, -0.42, 0.05), (0, 0.0, 0.34), (0, 0.42, 0.05)], 0.04)
    cyl("black", 0, 0.3, 0.09, 0.23, 0.09, turn=(0, math.pi / 2, 0), sides=40)
    tube("chrome", [(0, -0.15, 0.25), (0, -0.28, 0.85)], 0.025)
    cushion("leather_black", 0, -0.3, 0.84, 0.18, 0.27, 0.08, 0.4)
    tube("chrome", [(0, 0.3, 0.35), (0, 0.42, 1.05), (-0.22, 0.36, 1.12)], 0.022)
    tube("chrome", [(0, 0.42, 1.05), (0.22, 0.36, 1.12)], 0.022)


def weights():
    box("black", 0, 0, 0.0, 0.9, 0.36, 0.04)
    for s in (-1, 1):
        box("black", s * 0.42, 0, 0, 0.04, 0.34, 0.5)
    box("black", 0, 0, 0.34, 0.88, 0.3, 0.035)
    for z in (0.11, 0.45):
        for i in range(3):
            x = -0.26 + i * 0.26
            r = 0.055 + i * 0.012
            tube("chrome", [(x, -0.11, z), (x, 0.11, z)], 0.015)
            for y in (-0.1, 0.1):
                cyl("rubber", x, y, z - 0.03, r, 0.06, turn=(math.pi / 2, 0, 0))


def yoga_mat():
    box("emerald", 0, -0.08, 0, 0.65, 1.75, 0.012, 0.004)
    cyl("blush", 0, 0.86, -0.25, 0.06, 0.62, turn=(0, math.pi / 2, 0))


C, B, H = "Furniture", "Bedroom", "Hobbies"
LIV, BED = ["living_room"], ["bedroom"]

CATALOG = [
    item("linen_sofa", "Linen sofa", C, (5, 3), 520, soft_sofa, (2.0, 0.95, "linen", 3), sound=FABRIC, tags=LIV, surfaces=[top(0.47, 1.4, 0.45, 0.1)]),
    item("velvet_sofa", "Velvet sofa", C, (5, 3), 640, soft_sofa, (1.95, 0.95, "emerald", 2, "brass", "blush"), sound=FABRIC, tags=LIV),
    item("blush_loveseat", "Blush loveseat", C, (4, 3), 430, soft_sofa, (1.5, 0.9, "blush", 2, "walnut", "teal"), sound=FABRIC, tags=LIV),
    item("chesterfield", "Chesterfield", C, (5, 3), 890, chesterfield, (2.05, 0.95), sound=FABRIC, tags=LIV),
    item("sectional", "Sectional sofa", C, (6, 5), 990, sectional, (2.3, 2.0), sound=FABRIC, tags=LIV),
    item("boucle_armchair", "Boucle armchair", C, (3, 3), 340, soft_sofa, (1.0, 0.92, "ivory_boucle", 1, "oak", "rust"), sound=FABRIC, tags=LIV),
    item("velvet_armchair", "Velvet armchair", C, (3, 3), 360, soft_sofa, (0.95, 0.9, "teal", 1, "brass", "mustard"), sound=FABRIC, tags=LIV),
    item("lounge_chair", "Leather lounger", C, (2, 2), 420, lounge_chair, (), sound=FABRIC, tags=LIV),
    item("beanbag", "Beanbag", C, (2, 2), 75, beanbag, ("mustard",), sound=FABRIC),
    item("pouf", "Pouf", C, (2, 2), 60, pouf, ("rust",), sound=FABRIC),
    item("ottoman_bench", "Upholstered bench", C, (3, 1), 150, ottoman_bench, (1.15, 0.4, "blush"), sound=FABRIC),
    item("round_table", "Round dining table", C, (3, 3), 340, round_table, (0.6, 0.76, "marble", "black"), surfaces=[top(0.76, 0.75, 0.75)]),
    item("side_table", "Side table", C, (1, 1), 70, round_table, (0.24, 0.55, "walnut", "brass"), surfaces=[top(0.55, 0.34, 0.34)]),
    item("nest_tables", "Nesting tables", C, (2, 2), 180, nest_tables),
    item("console_table", "Console table", C, (3, 1), 210, console_table, (1.2, 0.36), surfaces=[top(0.815, 1.1, 0.3)]),
    item("shell_chair", "Shell chair", C, (1, 1), 95, shell_chair),
    item("windsor_chair", "Windsor chair", C, (1, 1), 110, windsor_chair),
    item("velvet_chair", "Velvet dining chair", C, (1, 1), 120, chair, ("emerald", "ebony")),
    item("bench_seat", "Dining bench", C, (4, 1), 130, bench_seat, (1.5, 0.36)),
    item("bar_stool", "Bar stool", C, (1, 1), 85, bar_stool, ("leather_tan",)),
    item("office_chair", "Office chair", C, (2, 2), 160, office_chair, sound=FABRIC, tags=["office"]),
    item("walnut_desk", "Walnut desk", C, (4, 2), 330, table, (1.55, 0.75, 0.76, "walnut", "black"), tags=["office"], surfaces=[top(0.76, 1.45, 0.65)]),
    item("cube_shelf", "Cube shelf", C, (3, 1), 190, cube_shelf),
    item("tall_drawers", "Tall oak drawers", C, (2, 1), 210, cabinet, (0.75, 0.38, 1.3, "oak", 4, 2), surfaces=[top(1.3, 0.7, 0.34)]),
    item("filing_cabinet", "Filing cabinet", C, (1, 2), 120, filing_cabinet, sound=METAL, tags=["office"], surfaces=[top(1.05, 0.4, 0.45)]),
    item("sideboard", "Sideboard", C, (4, 1), 380, cabinet, (1.6, 0.42, 0.72, "cherry", 2, 4, 0.14), surfaces=[top(0.72, 1.5, 0.36)]),
    item("trunk", "Steamer trunk", C, (3, 2), 160, trunk, surfaces=[top(0.45, 0.8, 0.4)]),
    item("coat_rack", "Coat rack", C, (1, 1), 65, coat_rack),
    item("shoe_rack", "Shoe rack", C, (3, 1), 55, shoe_rack),
    item("wall_shelf", "Wall shelf", C, (3, 1), 60, wall_shelf, place=WALL, mount=1.45),
    item("fireplace", "Fireplace", C, (5, 2), 1200, fireplace, sound=STONE, tags=LIV, light=(1.8, (0, 0.4, 0.35))),

    item("bunk_bed", "Bunk bed", B, (3, 6), 420, bunk_bed, sound=FABRIC, tags=BED),
    item("four_poster", "Four poster bed", B, (5, 6), 1400, four_poster, sound=FABRIC, tags=BED),
    item("crib", "Crib", B, (2, 4), 260, crib, sound=FABRIC, tags=BED),
    item("dressing_table", "Dressing table", B, (3, 2), 290, dressing_table, tags=BED),

    item("grand_piano", "Grand piano", H, (4, 5), 3200, grand_piano),
    item("upright_piano", "Upright piano", H, (4, 2), 1400, upright_piano, surfaces=[top(1.2, 1.35, 0.34, -0.08)]),
    item("guitar", "Guitar", H, (1, 1), 220, guitar),
    item("drum_kit", "Drum kit", H, (4, 3), 780, drum_kit, sound=METAL),
    item("pool_table", "Pool table", H, (6, 4), 1500, pool_table),
    item("easel", "Painting easel", H, (2, 2), 90, easel),
    item("telescope", "Telescope", H, (2, 2), 320, telescope, sound=METAL),
    item("sewing_table", "Sewing table", H, (3, 2), 260, sewing_table),
    item("treadmill", "Treadmill", H, (2, 4), 900, treadmill, sound=METAL),
    item("exercise_bike", "Exercise bike", H, (2, 3), 420, exercise_bike, sound=METAL),
    item("weights", "Weight rack", H, (3, 1), 180, weights, sound=METAL),
    item("yoga_mat", "Yoga mat", H, (2, 5), 30, yoga_mat, flat=True, sound=FABRIC),
]
