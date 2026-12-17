# Kitchen, bathroom, laundry, electronics, lights, plants, decor, pets and small things.
import math
import random

from kit import *


def open_shelves():
    for z in (0.0, 0.34, 0.68):
        box("oak", 0, 0, z, 1.15, 0.28, 0.035, 0.006)
    for s in (-1, 1):
        tube("black", [(s * 0.5, 0.13, -0.02), (s * 0.5, 0.13, 0.72)], 0.012)
    for x in (-0.4, -0.22):
        for i in range(4):
            lathe("ceramic", x, 0, 0.035 + i * 0.018, [(0.06, 0), (0.085, 0.015)])
    for i in range(4):
        x = 0.02 + i * 0.14
        lathe(random.choice(["cork", "rust", "pine", "cream"]), x, 0, 0.375, [(0.048, 0), (0.048, 0.15)])
        lathe("walnut", x, 0, 0.525, [(0.044, 0), (0.044, 0.028)])
    for i, c in enumerate(["glaze_blue", "white", "glaze_green", "white", "glaze_blue"]):
        lathe(c, -0.42 + i * 0.13, -0.02, 0.715, [(0.032, 0), (0.046, 0.09)])


def range_hood():
    box("steel", 0, -0.02, 0, 0.9, 0.5, 0.09, 0.012)
    lathe("steel", 0, 0.02, 0.09, [(0.34, 0), (0.15, 0.3)], 4, False)
    box("steel", 0, 0.08, 0.36, 0.24, 0.2, 0.77, 0.008)


def dishwasher():
    box("steel", 0, 0, 0.09, 0.6, 0.62, 0.77, 0.012)
    box("black", 0, 0.02, 0, 0.54, 0.54, 0.09)
    box("black", 0, -0.315, 0.74, 0.58, 0.012, 0.1, 0.004)
    tube("chrome", [(-0.22, -0.36, 0.7), (0.22, -0.36, 0.7)], 0.016)
    box("marble", 0, -0.01, 0.86, 0.63, 0.66, 0.04, 0.008)


def pantry():
    cabinet(0.9, 0.55, 2.05, "sage", 2, 2)


def bar_counter():
    box("walnut", 0, 0.05, 0, 1.55, 0.42, 1.02, 0.015)
    for i in range(14):
        box("oak", -0.71 + i * 0.109, -0.165, 0.06, 0.06, 0.03, 0.9, 0.01)
    box("black_marble", 0, 0, 1.02, 1.68, 0.6, 0.05, 0.012)
    tube("brass", [(-0.75, -0.25, 0.17), (0.75, -0.25, 0.17)], 0.018)


def wine_rack():
    for s in (-1, 1):
        box("cherry", s * 0.38, 0, 0, 0.03, 0.3, 1.15)
    for k in range(5):
        z = 0.06 + k * 0.26
        box("cherry", 0, 0, z, 0.76, 0.3, 0.022)
        if k < 4:
            for i in range(5):
                x = -0.29 + i * 0.145
                c = random.choice(["leaf3", "leaf3", "ebony", "glaze_green"])
                cyl(c, x, 0.04, z + 0.03, 0.042, 0.2, turn=(math.pi / 2, 0, 0), sides=14)
                cyl("red", x, -0.11, z + 0.03, 0.017, 0.11, turn=(math.pi / 2, 0, 0), sides=10)


def washer(front="screen"):
    box("white", 0, 0, 0.02, 0.66, 0.66, 0.86, 0.03)
    tube("chrome", [(math.cos(a / 32 * math.tau) * 0.2, -0.34, 0.43 + math.sin(a / 32 * math.tau) * 0.2) for a in range(33)], 0.025)
    ball(front, 0, -0.325, 0.43, 0.18, 0.04, 0.18)
    box("black", 0.18, -0.332, 0.75, 0.2, 0.012, 0.07, 0.004)
    ball("chrome", -0.18, -0.34, 0.785, 0.035)


def laundry_basket():
    lathe("wicker", 0, 0, 0, [(0.19, 0), (0.23, 0.45), (0.245, 0.47), (0.22, 0.47)], 32)
    for x, y, c, s in ((-0.05, 0.03, "white", 0.24), (0.07, -0.03, "denim", 0.2), (0.0, -0.07, "blush", 0.17)):
        cushion(c, x, y, 0.4, s, s, 0.11, 0.6, (0.2, 0.15, x * 9))


def ironing_board():
    cushion("sky", 0, 0, 0.84, 1.15, 0.36, 0.06, 0.02)
    for s in (-1, 1):
        for y in (-0.12, 0.12):
            tube("chrome", [(s * 0.35, y, 0), (-s * 0.25, 0, 0.84)], 0.014)
    cushion("chrome", 0.3, 0, 0.9, 0.24, 0.12, 0.08, 0.3)
    tube("black", [(0.22, 0, 0.97), (0.3, 0, 1.03), (0.39, 0, 0.97)], 0.014)


def towel_rail():
    for z in (0.0, 0.3):
        tube("chrome", [(-0.36, -0.05, z), (0.36, -0.05, z)], 0.013)
        for s in (-1, 1):
            tube("chrome", [(s * 0.36, -0.05, z), (s * 0.36, 0.05, z)], 0.013)
    cushion("ivory_boucle", -0.14, -0.07, -0.22, 0.3, 0.05, 0.54, 0.4)
    cushion("teal", 0.19, -0.07, 0.04, 0.24, 0.05, 0.28, 0.4)


def double_vanity():
    cabinet(1.55, 0.55, 0.8, "walnut", 2, 3, 0.1, "black_marble")
    for x in (-0.4, 0.4):
        lathe("ceramic", x, -0.03, 0.84, [(0.1, 0), (0.19, 0.11), (0.175, 0.11), (0.09, 0.03)], 36)
        lathe("chrome", x, 0.2, 0.84, [(0.018, 0), (0.016, 0.22)])
        tube("chrome", [(x, 0.2, 1.05), (x, 0.08, 1.05)], 0.012)


def clawfoot_tub():
    shell = lathe("ceramic", 0, 0, 0, [(0.3, 0.12), (0.4, 0.2), (0.44, 0.58), (0.47, 0.62), (0.42, 0.62), (0.38, 0.55)], 40)
    shell.scale = (1.9, 0.92, 1)
    water = lathe("water", 0, 0, 0.53, [(0.39, 0), (0.39, 0.015)], 40)
    water.scale = (1.9, 0.92, 1)
    for x in (-0.55, 0.55):
        for y in (-0.25, 0.25):
            tube("brass", [(x, y * 1.15, 0.02), (x, y, 0.22)], 0.04)
    tube("brass", [(0.93, 0, 0), (0.93, 0, 0.8), (0.76, 0, 0.82), (0.74, 0, 0.74)], 0.022)
    for i in range(30):
        ball("white", random.uniform(-0.55, 0.2), random.uniform(-0.2, 0.2), 0.55, random.uniform(0.025, 0.06))


def bath_mat():
    cushion("ivory_boucle", 0, 0, 0, 0.75, 0.48, 0.035, 0.1)


def toilet_roll():
    tube("chrome", [(-0.09, -0.05, 0.05), (0.07, -0.05, 0.05), (0.07, 0.03, 0.05)], 0.008)
    cyl("paper", -0.01, -0.05, 0.0, 0.055, 0.1, turn=(0, math.pi / 2, 0))


# ---------------------------------------------------------------- electronics

def tv(w, h):
    box("black", 0, 0, 0.11, w, 0.05, h, 0.012)
    box("screen_on", 0, -0.028, 0.125, w - 0.03, 0.006, h - 0.03, 0.001)
    for s in (-1, 1):
        for y in (-0.12, 0.1):
            tube("black", [(s * w * 0.3, y, 0.012), (s * w * 0.28, 0, 0.12)], 0.012)


def wall_tv():
    box("black", 0, 0, 0, 1.5, 0.05, 0.86, 0.012)
    box("screen_on", 0, -0.028, 0.015, 1.47, 0.006, 0.83, 0.001)


def computer():
    box("black", 0, 0.08, 0.13, 0.6, 0.03, 0.36, 0.008)
    box("screen_on", 0, 0.062, 0.145, 0.57, 0.004, 0.33, 0.001)
    lathe("steel", 0, 0.12, 0, [(0.11, 0), (0.11, 0.012), (0.018, 0.02), (0.016, 0.2)])
    box("white", -0.04, -0.14, 0, 0.36, 0.13, 0.018, 0.006)
    cushion("white", 0.21, -0.13, 0, 0.06, 0.1, 0.035, 0.5)


def speaker():
    box("walnut", 0, 0, 0.06, 0.26, 0.28, 0.92, 0.02)
    lathe("black", 0, 0, 0, [(0.12, 0), (0.1, 0.06)])
    for z, r in ((0.35, 0.09), (0.57, 0.09), (0.8, 0.045)):
        ball("chrome", 0, -0.14, z, r + 0.012, 0.01, r + 0.012)
        ball("rubber", 0, -0.147, z, r, 0.012, r)


def record_player():
    cabinet(1.0, 0.42, 0.55, "walnut", 1, 2, 0.14)
    box("walnut", -0.2, 0, 0.55, 0.42, 0.35, 0.07, 0.012)
    lathe("black", -0.22, 0, 0.62, [(0.14, 0), (0.14, 0.012)], 40)
    lathe("rust", -0.22, 0, 0.632, [(0.045, 0), (0.045, 0.003)])
    tube("chrome", [(-0.04, 0.12, 0.62), (-0.04, 0.12, 0.67), (-0.14, -0.02, 0.645)], 0.007)
    for i in range(14):
        box(random.choice(["teal", "rust", "cream", "navy", "mustard"]), 0.15 + i * 0.022, 0, 0.55, 0.017, 0.31, 0.31, 0.002)


def game_console():
    box("white", -0.08, 0.02, 0, 0.3, 0.24, 0.07, 0.03)
    box("black", -0.08, -0.1, 0.02, 0.24, 0.006, 0.02, 0.002)
    for x in (0.16, 0.2):
        cushion("black", x, -0.08 + (x - 0.16) * 3, 0, 0.14, 0.09, 0.045, 0.6)


def arcade():
    box("navy", 0, 0.05, 0, 0.66, 0.62, 1.75, 0.03)
    box("black", 0, -0.27, 1.08, 0.56, 0.06, 0.48, 0.01, (-0.16, 0, 0))
    box("screen_on", 0, -0.305, 1.11, 0.48, 0.008, 0.4, 0.001, (-0.16, 0, 0))
    box("black", 0, -0.33, 0.93, 0.62, 0.24, 0.07, 0.02)
    tube("chrome", [(-0.15, -0.34, 0.99), (-0.15, -0.34, 1.07)], 0.009)
    ball("red", -0.15, -0.34, 1.09, 0.028)
    for i, c in enumerate(["red", "yellow", "green", "sky"]):
        cyl(c, 0.04 + i * 0.065, -0.34 - (i % 2) * 0.04, 1.0, 0.022, 0.018)
    box("yellow", 0, -0.27, 1.6, 0.58, 0.02, 0.13, 0.006)


# ---------------------------------------------------------------- lights

def arc_lamp():
    lathe("black_marble", 0.55, 0, 0, [(0.17, 0), (0.17, 0.07)])
    tube("brass", [(0.55, 0, 0.07), (0.55, 0, 1.3)] + arc(0.0, 1.3, 0.55, 0, 150, 14), 0.016)
    end = (math.cos(math.radians(150)) * 0.55, 0, 1.3 + math.sin(math.radians(150)) * 0.55)
    lathe("brass", end[0], 0, end[2] - 0.15, [(0.17, 0), (0.14, 0.08), (0.03, 0.15)])
    ball("bulb", end[0], 0, end[2] - 0.12, 0.06)


def tripod_lamp():
    for i in range(3):
        a = i * math.tau / 3
        tube("oak", [(math.cos(a) * 0.3, math.sin(a) * 0.3, 0), (0, 0, 1.15)], 0.018)
    lathe("shade", 0, 0, 1.1, [(0.24, 0), (0.24, 0.34)])


def paper_lantern():
    for i in range(3):
        a = i * math.tau / 3
        tube("walnut", [(math.cos(a) * 0.14, math.sin(a) * 0.14, 0), (math.cos(a) * 0.1, math.sin(a) * 0.1, 0.14)], 0.01)
    lathe("shade", 0, 0, 0.12, [(0.1, 0), (0.2, 0.1), (0.24, 0.3), (0.2, 0.5), (0.08, 0.6)])


def chandelier():
    tube("brass", [(0, 0, 0.3), (0, 0, 0.78)], 0.012)
    ball("brass", 0, 0, 0.3, 0.06)
    for i in range(8):
        a = i * math.tau / 8
        c, s = math.cos(a), math.sin(a)
        tube("brass", [(0, 0, 0.3), (c * 0.18, s * 0.18, 0.2), (c * 0.34, s * 0.34, 0.24), (c * 0.38, s * 0.38, 0.33)], 0.01)
        lathe("brass", c * 0.38, s * 0.38, 0.33, [(0.012, 0), (0.035, 0.02)], 10)
        lathe("cream", c * 0.38, s * 0.38, 0.35, [(0.012, 0), (0.012, 0.08)], 8)
        ball("bulb", c * 0.38, s * 0.38, 0.45, 0.018, 0.018, 0.028)
        for j in range(3):
            ball("glass", c * (0.1 + j * 0.09), s * (0.1 + j * 0.09), 0.16 - 0.03 * (j == 1), 0.018, 0.018, 0.035)


def globe_pendant():
    tube("black", [(0, 0, 0.3), (0, 0, 0.78)], 0.006)
    lathe("brass", 0, 0, 0.28, [(0.06, 0), (0.02, 0.05)])
    ball("shade", 0, 0, 0.14, 0.16)


def rattan_pendant():
    tube("black", [(0, 0, 0.4), (0, 0, 0.78)], 0.006)
    lathe("wicker", 0, 0, 0.1, [(0.34, 0), (0.3, 0.09), (0.19, 0.22), (0.05, 0.31)], 36)
    ball("bulb", 0, 0, 0.17, 0.07)


def desk_lamp():
    lathe("emerald", 0, 0, 0, [(0.085, 0), (0.085, 0.02), (0.015, 0.035)])
    tube("brass", [(0, 0, 0.02), (0, 0.07, 0.22), (0, -0.03, 0.38)], 0.009)
    lathe("emerald", 0, -0.06, 0.32, [(0.09, 0), (0.06, 0.06), (0.015, 0.09)])
    ball("bulb", 0, -0.06, 0.335, 0.03)


def lava_lamp():
    lathe("chrome", 0, 0, 0, [(0.07, 0), (0.045, 0.1)])
    lathe("glass", 0, 0, 0.1, [(0.045, 0), (0.062, 0.1), (0.035, 0.27)])
    for z, r in ((0.13, 0.03), (0.2, 0.022), (0.27, 0.016), (0.32, 0.012)):
        ball("flame", 0.008, 0, z, r, r, r * 1.3)
    lathe("chrome", 0, 0, 0.37, [(0.036, 0), (0.01, 0.06)])


def string_lights():
    pts = [(-0.95 + i * 0.1, 0, 0.16 - math.sin(i / 19 * math.pi * 2) ** 2 * 0.16) for i in range(20)]
    tube("black", pts, 0.005, 6)
    for i in range(1, 19, 2):
        x, y, z = pts[i]
        cyl("black", x, y, z - 0.035, 0.012, 0.03, sides=8)
        ball("bulb", x, y, z - 0.06, 0.028, 0.028, 0.034)


def neon_sign():
    box("ebony", 0, 0, 0, 0.9, 0.025, 0.5, 0.008)
    heart = []
    for i in range(33):
        t = i / 32 * math.tau
        heart.append((16 * math.sin(t) ** 3 * 0.011, -0.03,
                      0.27 + (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) * 0.011))
    tube("flame", heart, 0.014, 8)


# ---------------------------------------------------------------- plants

def monstera():
    pot(0.22, 0.34, "cream")
    for i in range(13):
        a = i * 2.4
        reach, z = random.uniform(0.14, 0.34), random.uniform(0.55, 1.15)
        x, y = math.cos(a) * reach, math.sin(a) * reach
        tube("leaf2", [(0, 0, 0.32), (x * 0.4, y * 0.4, z * 0.8), (x, y, z)], 0.007, 6)
        blade("leaf3" if i % 3 else "leaf", x, y, z, a, 1.0, random.uniform(0.24, 0.34), random.uniform(0.2, 0.28), 0.25)


def snake_plant():
    pot(0.16, 0.28, "slate")
    for i in range(16):
        a = i * 2.4
        r = 0.09 * math.sqrt(i / 16)
        blade("leaf" if i % 2 else "leaf2", math.cos(a) * r, math.sin(a) * r, 0.27, a,
              random.uniform(0.03, 0.2), random.uniform(0.35, 0.68), 0.065, 0.05)


def fiddle_fig():
    pot(0.2, 0.36, "wicker")
    tube("bark", [(0, 0, 0.34), (0.02, 0, 0.8), (-0.01, 0.01, 1.2), (0.01, 0, 1.45)], 0.022)
    for i in range(34):
        a = i * 2.4
        z = 0.82 + i * 0.022
        blade("leaf" if i % 4 else "leaf2", math.cos(a) * 0.02, math.sin(a) * 0.02, z, a,
              random.uniform(0.7, 1.2), random.uniform(0.17, 0.27), random.uniform(0.11, 0.17), 0.2)


def palm():
    pot(0.24, 0.38, "terracotta")
    for i in range(3):
        tube("bark", [(0, 0, 0.36), (i * 0.04 - 0.04, 0.02 * i, 0.75 + i * 0.14)], 0.02)
    for i in range(11):
        a = i * math.tau / 11
        z = 0.8 + (i % 3) * 0.14
        path = [(math.cos(a) * t * 0.62, math.sin(a) * t * 0.62, z + math.sin(t * 2.4) * 0.34) for t in [k / 8 for k in range(9)]]
        tube("leaf2", path, 0.006, 6)
        for k in range(1, 9):
            for turn in (-1.0, 1.0):
                x, y, h = path[k]
                blade("leaf" if i % 2 else "leaf2", x, y, h, a + turn, 1.35, 0.2 - k * 0.012, 0.03, 0.35, 4)


def cactus():
    pot(0.13, 0.22, "terracotta")
    for x, z, r, h in ((0, 0.21, 0.07, 0.55), (0.13, 0.42, 0.038, 0.16), (-0.12, 0.34, 0.034, 0.2)):
        lathe("cactus", x, 0, z, [(r * 0.8, 0), (r, h * 0.3), (r, h * 0.8), (r * 0.7, h * 0.95), (0.005, h)], 16)
        if x:
            tube("cactus", [(0, 0, z), (x * 0.9, 0, z), (x, 0, z + 0.05)], r * 0.8)
    ball("pink", 0, 0, 0.775, 0.022)


def succulent():
    pot(0.08, 0.07, "glaze_blue")
    for i in range(34):
        a = i * 2.4
        t = i / 34
        blade("cactus" if i % 3 else "leaf2", 0, 0, 0.075 + t * 0.02, a, 1.35 - t * 1.0, 0.09 - t * 0.04, 0.035, 0.05, 4)


def bonsai():
    box("glaze_blue", 0, 0, 0, 0.34, 0.2, 0.07, 0.02)
    box("soil", 0, 0, 0.065, 0.3, 0.16, 0.012)
    tube("bark", [(0.04, 0, 0.07), (-0.03, 0, 0.14), (0.04, 0.02, 0.21), (-0.04, 0, 0.27)], 0.018)
    tube("bark", [(0.03, 0.01, 0.2), (0.13, 0, 0.23)], 0.009)
    for x, y, z, r in ((-0.06, 0, 0.3, 0.09), (0.14, 0, 0.25, 0.07), (0.02, 0.03, 0.33, 0.06)):
        leaves(x, y, z, r, 150, 0.035, "leaf3")


def herb_planter():
    box("wicker", 0, 0, 0, 0.5, 0.17, 0.13, 0.02)
    box("soil", 0, 0, 0.125, 0.46, 0.13, 0.012)
    for i, c in enumerate(["leaf2", "leaf", "leaf2"]):
        leaves(-0.15 + i * 0.15, 0, 0.19, 0.075, 90, 0.045, c)


def flower_vase():
    lathe("ceramic", 0, 0, 0, [(0.07, 0), (0.12, 0.12), (0.05, 0.28), (0.07, 0.33)])
    for i in range(16):
        a = i * 2.4
        r = 0.16 * math.sqrt((i + 0.5) / 16)
        x, y, z = math.cos(a) * r, math.sin(a) * r, 0.62 - r * 0.7 + random.uniform(-0.04, 0.04)
        tube("leaf2", [(0, 0, 0.3), (x * 0.5, y * 0.5, z * 0.82), (x, y, z)], 0.004, 5)
        head = random.choice(["pink", "blush", "white", "yellow", "red"])
        for p in range(6):
            b = p * math.tau / 6
            ball(head, x + math.cos(b) * 0.028, y + math.sin(b) * 0.028, z, 0.026, 0.026, 0.012)
        ball("yellow", x, y, z + 0.008, 0.015)
    leaves(0, 0, 0.42, 0.12, 40, 0.09, "leaf")


# ---------------------------------------------------------------- decor

def round_rug(r, main, border):
    lathe(border, 0, 0, 0.002, [(r, 0), (r - 0.004, 0.012)], 64)
    lathe(main, 0, 0, 0.004, [(r - 0.14, 0), (r - 0.145, 0.012)], 64)
    lathe(border, 0, 0, 0.006, [(r * 0.42, 0), (r * 0.415, 0.012)], 48)
    lathe(main, 0, 0, 0.008, [(r * 0.34, 0), (r * 0.335, 0.012)], 48)


def checker_rug(w, d):
    for i in range(int(w / 0.3)):
        for k in range(int(d / 0.3)):
            box("cream" if (i + k) % 2 else "black", -w / 2 + 0.15 + i * 0.3, -d / 2 + 0.15 + k * 0.3, 0.002, 0.3, 0.3, 0.014, 0.001)


def runner():
    box("rust", 0, 0, 0.002, 2.35, 0.7, 0.014, 0.004)
    for i in range(9):
        box("cream", -0.96 + i * 0.24, 0, 0.004, 0.13, 0.13, 0.014, 0.001, (0, 0, math.pi / 4))
    for s in (-1, 1):
        box("navy", 0, s * 0.27, 0.004, 2.25, 0.05, 0.014, 0.001)


def wall_clock():
    cyl("walnut", 0, 0, 0, 0.24, 0.05, turn=(math.pi / 2, 0, 0), sides=48)
    cyl("paper", 0, -0.028, 0.03, 0.21, 0.006, turn=(math.pi / 2, 0, 0), sides=48)
    for i in range(12):
        a = i * math.tau / 12
        ball("black", math.sin(a) * 0.175, -0.034, 0.24 + math.cos(a) * 0.175, 0.008)
    tube("black", [(0, -0.04, 0.24), (-0.08, -0.04, 0.3)], 0.008, 6)
    tube("black", [(0, -0.045, 0.24), (0.11, -0.045, 0.33)], 0.005, 6)


def round_mirror():
    ball("brass", 0, 0, 0.4, 0.41, 0.022, 0.41)
    ball("chrome", 0, -0.02, 0.4, 0.37, 0.014, 0.37)


def floor_mirror():
    box("oak", 0, 0.02, 0.02, 0.62, 0.045, 1.7, 0.25, (-0.08, 0, 0))
    box("chrome", 0, -0.01, 0.07, 0.54, 0.008, 1.6, 0.22, (-0.08, 0, 0))


def gallery_wall():
    frames = [(-0.42, 0.34, 0.3, 0.4, "black"), (-0.04, 0.44, 0.34, 0.26, "oak"), (-0.04, 0.12, 0.34, 0.26, "brass"),
              (0.34, 0.26, 0.32, 0.44, "black"), (-0.42, 0.0, 0.3, 0.22, "brass"), (0.34, -0.06, 0.32, 0.22, "oak")]
    for x, z, w, h, c in frames:
        z += 0.06
        box(c, x, 0, z, w, 0.03, h, 0.006)
        box("paper", x, -0.017, z + 0.02, w - 0.04, 0.004, h - 0.04, 0.001)
        for color in random.sample(["teal", "rust", "mustard", "navy", "sage", "blush"], 3):
            r = random.uniform(0.02, min(w, h) * 0.22)
            cyl(color, x + random.uniform(-w / 5, w / 5), -0.022 - random.random() * 0.002,
                z + h / 2 + random.uniform(-h / 6, h / 6) - r, r, 0.003, turn=(math.pi / 2, 0, 0))


def big_art():
    box("oak", 0, 0, 0, 1.3, 0.045, 0.9, 0.006)
    box("paper", 0, -0.026, 0.03, 1.24, 0.006, 0.84, 0.001)
    for i, c in enumerate(["sky", "blush", "mustard", "rust"]):
        box(c, 0, -0.031 - i * 0.001, 0.05 + i * 0.001, 1.2, 0.003, 0.8 - i * 0.18, 0.001)
    cyl("cream", 0.3, -0.037, 0.55, 0.11, 0.003, turn=(math.pi / 2, 0, 0))


def macrame():
    tube("walnut", [(-0.35, -0.02, 0.75), (0.35, -0.02, 0.75)], 0.016)
    for i in range(25):
        x = -0.3 + i * 0.025
        end = 0.12 + abs(x) * 1.1
        tube("cream", [(x, -0.02, 0.75), (x + math.sin(i) * 0.012, -0.03, (0.75 + end) / 2), (x, -0.02, end)], 0.006, 5)
    for z in (0.62, 0.5):
        tube("cream", [(-0.3, -0.035, z + 0.06), (0, -0.04, z - 0.06), (0.3, -0.035, z + 0.06)], 0.012, 6)


def globe():
    lathe("walnut", 0, 0, 0, [(0.11, 0), (0.1, 0.02), (0.015, 0.05), (0.015, 0.1)])
    tube("brass", arc(0, 0.27, 0.165, -90, 90, 14), 0.008)
    ball("sky", 0, 0, 0.27, 0.15)
    for i in range(34):
        z = random.uniform(-0.8, 0.8)
        a = random.uniform(0, math.tau)
        r = math.sqrt(1 - z * z)
        ball("sage", math.cos(a) * r * 0.14, math.sin(a) * r * 0.14, 0.27 + z * 0.14, random.uniform(0.014, 0.036))


def aquarium():
    cabinet(1.0, 0.42, 0.65, "ebony", 1, 2)
    box("black", 0, 0, 0.65, 1.02, 0.44, 0.03)
    box("water", 0, 0, 0.68, 0.96, 0.38, 0.4, 0.004)
    box("black", 0, 0, 1.12, 1.02, 0.44, 0.04)
    box("terracotta", 0, 0, 0.681, 0.95, 0.37, 0.035, 0.001)
    for x in (-0.35, 0.3):
        for i in range(7):
            blade("leaf2", x + random.uniform(-0.06, 0.06), random.uniform(-0.1, 0.1), 0.71, i * 2.4, 0.1, random.uniform(0.15, 0.3), 0.02, 0.1)
    for x, y, z, c in ((-0.15, -0.19, 0.9, "orange"), (0.12, -0.195, 0.82, "yellow"), (0.02, -0.19, 0.98, "red"), (0.28, -0.19, 0.94, "orange")):
        ball(c, x, y, z, 0.04, 0.012, 0.024)
        box(c, x - 0.047, y, z - 0.018, 0.02, 0.006, 0.036, 0.002)


def sculpture():
    box("marble", 0, 0, 0, 0.14, 0.14, 0.05, 0.006)
    ring = [(math.cos(a / 40 * math.tau) * 0.12, math.sin(a / 40 * math.tau * 2) * 0.05, 0.19 + math.sin(a / 40 * math.tau) * 0.13) for a in range(41)]
    tube("brass", ring, 0.025)


def snow_globe():
    lathe("cherry", 0, 0, 0, [(0.065, 0), (0.05, 0.04)])
    lathe("white", 0, 0, 0.04, [(0.045, 0), (0.02, 0.012)])
    for z, r in ((0.05, 0.028), (0.075, 0.022), (0.1, 0.015)):
        lathe("leaf", 0, 0, z, [(r, 0), (0.002, 0.04)], 12)
    ball("glass", 0, 0, 0.1, 0.066)


def alarm_clock():
    cyl("red", 0, 0, 0.015, 0.055, 0.05, turn=(math.pi / 2, 0, 0), sides=32)
    cyl("paper", 0, -0.028, 0.025, 0.045, 0.004, turn=(math.pi / 2, 0, 0), sides=32)
    tube("black", [(0, -0.032, 0.07), (0.025, -0.032, 0.085)], 0.003, 6)
    tube("black", [(0, -0.032, 0.07), (0, -0.032, 0.105)], 0.0025, 6)
    for x in (-0.04, 0.04):
        ball("brass", x, 0, 0.13, 0.024, 0.024, 0.016)
        tube("chrome", [(x * 0.7, 0, 0), (x * 0.5, 0, 0.03)], 0.006, 6)


def trophy():
    box("walnut", 0, 0, 0, 0.11, 0.11, 0.05, 0.008)
    lathe("brass", 0, 0, 0.05, [(0.035, 0), (0.008, 0.02), (0.008, 0.07), (0.05, 0.11), (0.07, 0.2), (0.062, 0.2), (0.04, 0.12)])
    for s in (-1, 1):
        tube("brass", [(s * 0.06, 0, 0.2), (s * 0.11, 0, 0.22), (s * 0.05, 0, 0.14)], 0.008)


# ---------------------------------------------------------------- pets and kids

def cat(x, y, z, coat="orange", belly="cream"):
    cushion(coat, x, y, z, 0.3, 0.22, 0.12, 0.8)
    ball(coat, x - 0.13, y - 0.05, z + 0.09, 0.07, 0.062, 0.058)
    ball(belly, x - 0.165, y - 0.095, z + 0.075, 0.03, 0.022, 0.02)
    for s in (-1, 1):
        lathe(coat, x - 0.13 + s * 0.038, y - 0.04, z + 0.13, [(0.024, 0), (0.002, 0.045)], 8)
        tube("black", [(x - 0.147 + s * 0.028, y - 0.108, z + 0.1), (x - 0.13 + s * 0.028, y - 0.112, z + 0.096)], 0.004, 5)
    tube(coat, [(x + 0.13, y + 0.02, z + 0.04), (x + 0.1, y - 0.12, z + 0.035), (x - 0.02, y - 0.13, z + 0.03)], 0.024)


def cat_bed():
    lathe("wicker", 0, 0, 0, [(0.24, 0), (0.29, 0.06), (0.27, 0.14), (0.21, 0.13), (0.19, 0.05)], 36)
    lathe("blush", 0, 0, 0.03, [(0.21, 0), (0.19, 0.04)], 32)
    cat(0.0, 0.01, 0.07)


def dog_bed():
    cushion("denim", 0, 0, 0, 0.75, 0.55, 0.13, 0.15)
    cushion("ivory_boucle", 0, -0.02, 0.09, 0.58, 0.4, 0.07, 0.2)
    coat = "leather_tan"
    cushion(coat, 0.06, 0.02, 0.13, 0.42, 0.24, 0.17, 0.7)
    ball(coat, -0.19, -0.06, 0.23, 0.095, 0.09, 0.08)
    cushion("cream", -0.24, -0.13, 0.17, 0.09, 0.1, 0.07, 0.5)
    ball("black", -0.265, -0.18, 0.212, 0.018)
    for s in (-1, 1):
        cushion("walnut", -0.19 + s * 0.085, -0.04, 0.2, 0.045, 0.08, 0.12, 0.5, (0, s * 0.35, 0))
        cushion(coat, -0.1 + s * 0.05, -0.17, 0.13, 0.07, 0.15, 0.055, 0.5)
    tube(coat, [(0.26, 0.03, 0.2), (0.31, -0.06, 0.18), (0.27, -0.14, 0.17)], 0.028)


def cat_tree():
    for x, h in ((-0.18, 1.25), (0.2, 0.65)):
        lathe("cork", x, 0, 0.05, [(0.055, 0), (0.055, h)])
        cushion("ivory_boucle", x, 0, h + 0.04, 0.4, 0.38, 0.07, 0.2)
    cushion("ivory_boucle", 0, 0, 0, 0.8, 0.5, 0.07, 0.05)
    cat(-0.18, 0, 1.36, "grey_cloth", "white")
    tube("black", [(0.34, -0.1, 0.72), (0.36, -0.12, 0.48)], 0.003, 5)
    ball("red", 0.36, -0.12, 0.45, 0.032)


def teddy_bear():
    fur = "leather_tan"
    ball(fur, 0, 0, 0.12, 0.1, 0.085, 0.12)
    ball(fur, 0, 0, 0.29, 0.085)
    ball("cream", 0, -0.07, 0.275, 0.038, 0.03, 0.03)
    ball("black", 0, -0.098, 0.285, 0.012)
    for s in (-1, 1):
        ball(fur, s * 0.065, 0, 0.365, 0.033, 0.022, 0.033)
        ball("black", s * 0.032, -0.077, 0.31, 0.009)
        ball(fur, s * 0.11, -0.03, 0.16, 0.038, 0.06, 0.038)
        ball(fur, s * 0.07, -0.09, 0.035, 0.048, 0.075, 0.038)
        ball("cream", s * 0.07, -0.16, 0.038, 0.028, 0.01, 0.028)
    box("red", 0, -0.08, 0.205, 0.09, 0.02, 0.028, 0.008)


def toy_blocks():
    for x, y, z, c, a in ((-0.07, 0, 0, "red", 0.1), (0.06, 0.02, 0, "sky", -0.3), (-0.005, 0.01, 0.1, "yellow", 0.45), (0.1, -0.1, 0, "green", 0.7)):
        box(c, x, y, z, 0.095, 0.095, 0.095, 0.012, (0, 0, a))


def toy_train():
    for i, c in enumerate(["red", "sky", "yellow"]):
        x = -0.17 + i * 0.17
        box("oak", x, 0, 0.035, 0.14, 0.085, 0.025, 0.006)
        box(c, x + (0.02 if i == 0 else 0), 0, 0.06, 0.08 if i == 0 else 0.11, 0.07, 0.085 if i == 0 else 0.05, 0.012)
        for dx in (-0.04, 0.04):
            for y in (-0.052, 0.052):
                cyl("walnut", x + dx, y, 0.0, 0.028, 0.014, turn=(math.pi / 2, 0, 0))
    cyl("black", -0.21, 0, 0.11, 0.018, 0.07)


def rocking_horse():
    for y in (-0.14, 0.14):
        tube("cherry", [(x / 10, y, 0.02 + (x / 10) ** 2 * 0.45) for x in range(-5, 6)], 0.026)
        for x in (-0.18, 0.18):
            tube("cherry", [(x * 1.3, y, 0.05), (x, y * 0.5, 0.34)], 0.022)
    cushion("pine", 0, 0, 0.32, 0.52, 0.2, 0.2, 0.4)
    tube("pine", [(-0.22, 0, 0.45), (-0.33, 0, 0.66)], 0.062)
    cushion("pine", -0.39, 0, 0.62, 0.21, 0.13, 0.12, 0.4, (0, -0.45, 0))
    for s in (-1, 1):
        lathe("pine", -0.34, s * 0.045, 0.73, [(0.022, 0), (0.002, 0.06)], 8)
        ball("black", -0.43, s * 0.064, 0.7, 0.012)
    cushion("red", 0.03, 0, 0.5, 0.2, 0.22, 0.05, 0.3)
    tube("walnut", [(-0.26, 0, 0.66), (-0.2, 0, 0.58), (-0.19, 0, 0.5)], 0.03)
    tube("walnut", [(0.25, 0, 0.45), (0.36, 0, 0.3)], 0.035)


def doll_house():
    box("white", 0, 0.05, 0, 0.6, 0.26, 0.5, 0.008)
    for s in (-1, 1):
        box("red", s * 0.155, 0.05, 0.56, 0.42, 0.3, 0.035, 0.006, (0, s * 0.62, 0))
    box("teal", 0, -0.085, 0.0, 0.11, 0.012, 0.2, 0.003)
    for x in (-0.19, 0.19):
        for z in (0.07, 0.31):
            box("sky", x, -0.085, z, 0.11, 0.012, 0.11, 0.003)
    box("sky", 0, -0.085, 0.31, 0.11, 0.012, 0.11, 0.003)


def ball_pit():
    lathe("sky", 0, 0, 0, [(0.55, 0), (0.58, 0.18), (0.55, 0.26), (0.5, 0.24), (0.48, 0.04)], 40)
    for i in range(160):
        a, r = i * 2.4, 0.45 * math.sqrt((i + 0.5) / 160)
        ball(random.choice(["red", "yellow", "green", "sky", "pink", "white"]), math.cos(a) * r, math.sin(a) * r,
             0.09 + random.random() * 0.09, 0.045)


# ---------------------------------------------------------------- small things for tables

def microwave():
    box("steel", 0, 0, 0.012, 0.5, 0.36, 0.28, 0.025)
    box("screen", -0.06, -0.182, 0.05, 0.33, 0.006, 0.2, 0.001)
    box("black", 0.18, -0.182, 0.04, 0.09, 0.006, 0.22, 0.001)
    box("screen_on", 0.18, -0.186, 0.21, 0.07, 0.004, 0.035, 0.001)


def coffee_machine():
    box("black", 0, 0.05, 0, 0.28, 0.28, 0.36, 0.04)
    box("chrome", 0, -0.1, 0, 0.22, 0.14, 0.025, 0.006)
    box("chrome", 0, -0.11, 0.24, 0.16, 0.09, 0.07, 0.02)
    lathe("ceramic", 0, -0.11, 0.025, [(0.032, 0), (0.045, 0.08)])
    ball("red", 0.08, -0.09, 0.32, 0.015)


def stand_mixer():
    cushion("red", 0, 0.04, 0, 0.2, 0.3, 0.06, 0.3)
    box("red", 0, 0.12, 0.05, 0.08, 0.08, 0.22, 0.03)
    cushion("red", 0, 0, 0.24, 0.13, 0.33, 0.12, 0.35)
    lathe("chrome", 0, -0.06, 0.06, [(0.05, 0), (0.1, 0.05), (0.11, 0.12)])
    lathe("chrome", 0, -0.06, 0.18, [(0.012, 0), (0.012, 0.07)])


def cutting_board():
    box("pine", 0, 0, 0, 0.4, 0.27, 0.025, 0.008)
    lathe("yellow", -0.1, 0.03, 0.025, [(0.005, 0), (0.04, 0.02), (0.044, 0.045), (0.004, 0.075)])
    for i in range(3):
        ball("red", 0.03 + i * 0.055, -0.04 + i * 0.02, 0.055, 0.031)
    box("steel", 0.06, 0.08, 0.025, 0.22, 0.035, 0.006, 0.002, (0, 0, 0.1))
    box("ebony", -0.1, 0.064, 0.025, 0.11, 0.028, 0.018, 0.006, (0, 0, 0.1))
    leaves(0.13, -0.07, 0.035, 0.05, 30, 0.04, "leaf2")


def cooking_pots():
    for x, y, r, h, c in ((-0.11, 0.0, 0.11, 0.11, "copper"), (0.12, -0.04, 0.085, 0.075, "black")):
        lathe(c, x, y, 0, [(r * 0.9, 0), (r, h * 0.2), (r, h)], 32)
        lathe(c, x, y, h, [(r * 1.04, 0), (r * 0.6, 0.025), (r * 0.12, 0.032)], 32)
        ball("brass", x, y, h + 0.045, 0.018)
        for s in (-1, 1):
            tube(c, [(x + s * r, y, h * 0.75), (x + s * (r + 0.045), y, h * 0.75)], 0.009)


def knife_block():
    box("walnut", 0, 0, 0, 0.11, 0.18, 0.22, 0.02, (0.25, 0, 0))
    for i in range(5):
        box("ebony", -0.035 + i * 0.0175, -0.07, 0.2, 0.014, 0.022, 0.1, 0.004, (0.4, 0, 0))


def bread():
    box("pine", 0, 0, 0, 0.34, 0.2, 0.02, 0.008)
    cushion("cork", -0.03, 0, 0.02, 0.2, 0.12, 0.1, 0.6)
    for x in (0.09, 0.115):
        cushion("cream", x, 0, 0.022, 0.018, 0.11, 0.09, 0.2, (0, 0.2, 0))


def pizza():
    lathe("pine", 0, 0, 0, [(0.19, 0), (0.19, 0.015)], 40)
    lathe("cork", 0, 0, 0.015, [(0.165, 0), (0.17, 0.018), (0.15, 0.02)], 40)
    lathe("yellow", 0, 0, 0.026, [(0.146, 0), (0.146, 0.01)], 40)
    for i in range(11):
        a, r = i * 2.4, 0.11 * math.sqrt((i + 0.5) / 11)
        lathe("red", math.cos(a) * r, math.sin(a) * r, 0.036, [(0.022, 0), (0.02, 0.004)], 12)
        leaves(math.cos(a + 1) * r, math.sin(a + 1) * r, 0.042, 0.015, 2, 0.022, "leaf2")


def cake():
    lathe("ceramic", 0, 0, 0, [(0.08, 0), (0.02, 0.02), (0.02, 0.07), (0.17, 0.085), (0.17, 0.095)], 36)
    lathe("blush", 0, 0, 0.095, [(0.13, 0), (0.135, 0.09), (0.125, 0.105)], 36)
    lathe("cream", 0, 0, 0.198, [(0.128, 0), (0.05, 0.01)], 36)
    for i in range(10):
        a = i * math.tau / 10
        ball("red", math.cos(a) * 0.095, math.sin(a) * 0.095, 0.215, 0.018)
    cyl("sky", 0, 0, 0.205, 0.006, 0.08, sides=8)
    ball("flame", 0, 0, 0.3, 0.008, 0.008, 0.018)


def tea_set():
    lathe("wicker", 0, 0, 0, [(0.19, 0), (0.21, 0.025), (0.2, 0.025), (0.19, 0.012)], 36)
    lathe("glaze_blue", -0.05, 0.03, 0.012, [(0.045, 0), (0.078, 0.045), (0.065, 0.095), (0.035, 0.11), (0.012, 0.125)], 30)
    ball("brass", -0.05, 0.03, 0.142, 0.013)
    tube("glaze_blue", [(0.01, 0.03, 0.05), (0.07, 0.03, 0.085), (0.085, 0.03, 0.115)], 0.012)
    tube("glaze_blue", [(-0.12, 0.03, 0.095), (-0.16, 0.03, 0.07), (-0.115, 0.03, 0.035)], 0.009)
    for x, y in ((0.08, -0.08), (-0.06, -0.11)):
        lathe("ceramic", x, y, 0.012, [(0.022, 0), (0.035, 0.05)])


def wine_set():
    lathe("leaf3", -0.07, 0, 0, [(0.042, 0), (0.042, 0.19), (0.016, 0.24), (0.016, 0.31)])
    lathe("red", -0.07, 0, 0.31, [(0.019, 0), (0.019, 0.02)])
    lathe("paper", -0.07, 0, 0.06, [(0.043, 0), (0.043, 0.08)])
    for x, y in ((0.05, 0.04), (0.09, -0.06)):
        lathe("glass", x, y, 0, [(0.036, 0), (0.005, 0.008), (0.005, 0.09), (0.04, 0.125), (0.036, 0.185)])
        lathe("red", x, y, 0.1, [(0.012, 0), (0.034, 0.03)])


def toiletries():
    box("marble", 0, 0, 0, 0.26, 0.14, 0.016, 0.004)
    for x, y, c, h in ((-0.08, 0.01, "glaze_green", 0.14), (-0.01, -0.02, "cream", 0.11), (0.06, 0.02, "glaze_blue", 0.17)):
        lathe(c, x, y, 0.016, [(0.027, 0), (0.03, h * 0.75), (0.012, h * 0.85), (0.014, h)])
        lathe("chrome", x, y, 0.016 + h, [(0.008, 0), (0.008, 0.025)])
    lathe("white", 0.095, -0.03, 0.016, [(0.022, 0), (0.022, 0.07)])
    tube("blush", [(0.095, -0.03, 0.04), (0.11, -0.04, 0.17)], 0.005)


def rubber_duck():
    ball("yellow", 0, 0, 0.045, 0.055, 0.07, 0.045)
    ball("yellow", 0, -0.035, 0.11, 0.038)
    ball("orange", 0, -0.075, 0.105, 0.018, 0.022, 0.009)
    for s in (-1, 1):
        ball("black", s * 0.022, -0.063, 0.122, 0.006)


def magazines():
    for i, c in enumerate(["white", "blush", "sky", "paper"]):
        a = (i - 1.5) * 0.16
        box(c, i * 0.006, 0, i * 0.007, 0.22, 0.29, 0.006, 0.001, (0, 0, a))
    box("red", 0.02, 0.05, 0.029, 0.16, 0.05, 0.002, 0.0005, (0, 0, 0.22))


def sunglasses():
    for x in (-0.042, 0.042):
        ball("screen", x, 0, 0.022, 0.032, 0.006, 0.022)
        tube("brass", [(math.cos(a / 20 * math.tau) * 0.034 + x, 0, 0.022 + math.sin(a / 20 * math.tau) * 0.024) for a in range(21)], 0.003, 6)
        tube("brass", [(x * 1.8, 0, 0.026), (x * 1.9, 0.11, 0.008)], 0.003, 6)
    tube("brass", [(-0.01, 0, 0.035), (0.01, 0, 0.035)], 0.003, 6)


def chess_set():
    box("walnut", 0, 0, 0, 0.36, 0.36, 0.025, 0.006)
    for i in range(8):
        for k in range(8):
            if (i + k) % 2:
                box("cream", -0.14 + i * 0.04, -0.14 + k * 0.04, 0.0255, 0.04, 0.04, 0.002, 0)
    for k, c in ((0, "ivory_boucle"), (1, "ivory_boucle"), (6, "ebony"), (7, "ebony")):
        for i in range(8):
            h = 0.035 if k in (1, 6) else 0.05 + (i in (3, 4)) * 0.015
            lathe(c, -0.14 + i * 0.04, -0.14 + k * 0.04, 0.027, [(0.012, 0), (0.005, h * 0.6), (0.01, h * 0.8), (0.002, h)], 10)


K, BA, E, LT, PL, DC, PK, SM = ("Kitchen", "Bathroom", "Electronics", "Lighting", "Plants", "Decor", "Pets and kids", "Small props")
KIT, BTH = ["kitchen"], ["bathroom"]

CATALOG = [
    item("open_shelves", "Open kitchen shelves", K, (3, 1), 120, open_shelves, place=WALL, mount=1.4, sound=CERAMIC, tags=KIT),
    item("range_hood", "Range hood", K, (3, 2), 240, range_hood, place=WALL, mount=1.55, sound=METAL, tags=KIT),
    item("dishwasher", "Dishwasher", K, (2, 2), 450, dishwasher, sound=METAL, tags=KIT, surfaces=[top(0.9, 0.55, 0.55)]),
    item("pantry", "Pantry cupboard", K, (3, 2), 420, pantry, tags=KIT),
    item("bar_counter", "Breakfast bar", K, (5, 2), 480, bar_counter, tags=KIT, surfaces=[top(1.07, 1.55, 0.5)]),
    item("wine_rack", "Wine rack", K, (2, 1), 140, wine_rack, tags=KIT),

    item("clawfoot_tub", "Clawfoot tub", BA, (5, 3), 880, clawfoot_tub, sound=CERAMIC, tags=BTH),
    item("double_vanity", "Double vanity", BA, (4, 2), 640, double_vanity, sound=CERAMIC, tags=BTH),
    item("washer", "Washing machine", BA, (2, 2), 520, washer, sound=METAL, surfaces=[top(0.88, 0.55, 0.55)]),
    item("dryer", "Dryer", BA, (2, 2), 480, washer, ("steel",), sound=METAL, surfaces=[top(0.88, 0.55, 0.55)]),
    item("laundry_basket", "Laundry basket", BA, (2, 2), 35, laundry_basket, sound=FABRIC),
    item("ironing_board", "Ironing board", BA, (3, 1), 45, ironing_board, sound=METAL),
    item("towel_rail", "Towel rail", BA, (2, 1), 55, towel_rail, place=WALL, mount=1.05, sound=METAL),
    item("bath_mat", "Bath mat", BA, (2, 2), 25, bath_mat, flat=True, sound=FABRIC),
    item("toilet_roll", "Toilet roll holder", BA, (1, 1), 12, toilet_roll, place=WALL, mount=0.65, sound=METAL),

    item("wall_tv", "Wall TV", E, (4, 1), 750, wall_tv, place=WALL, mount=0.95, sound=METAL, light=(0.3, (0, 0.4, 0.3))),
    item("tv", "Television", E, (3, 1), 600, tv, (1.15, 0.66), place=SURFACE, sound=METAL),
    item("computer", "Computer", E, (2, 1), 900, computer, place=SURFACE, sound=METAL),
    item("speaker", "Floor speaker", E, (1, 1), 220, speaker),
    item("record_player", "Record console", E, (3, 1), 390, record_player),
    item("game_console", "Game console", E, (1, 1), 400, game_console, place=SURFACE, sound=METAL),
    item("arcade", "Arcade cabinet", E, (2, 2), 850, arcade, sound=METAL, light=(0.4, (0, 1.3, 0.55))),

    item("arc_lamp", "Arc floor lamp", LT, (4, 1), 240, arc_lamp, sound=METAL, light=(1.6, (-0.48, 1.4, 0))),
    item("tripod_lamp", "Tripod lamp", LT, (2, 2), 140, tripod_lamp, light=(1.4, (0, 1.27, 0))),
    item("paper_lantern", "Paper lantern", LT, (1, 1), 55, paper_lantern, light=(1.0, (0, 0.42, 0))),
    item("chandelier", "Chandelier", LT, (2, 2), 680, chandelier, place=CEILING, mount=1.72, sound=METAL, light=(2.2, (0, 0.3, 0))),
    item("globe_pendant", "Globe pendant", LT, (1, 1), 120, globe_pendant, place=CEILING, mount=1.7, sound=CERAMIC, light=(1.8, (0, 0.14, 0))),
    item("rattan_pendant", "Rattan pendant", LT, (2, 2), 110, rattan_pendant, place=CEILING, mount=1.7, light=(1.8, (0, 0.1, 0))),
    item("desk_lamp", "Desk lamp", LT, (1, 1), 45, desk_lamp, place=SURFACE, sound=METAL, light=(0.7, (0, 0.33, 0.07))),
    item("lava_lamp", "Lava lamp", LT, (1, 1), 30, lava_lamp, place=SURFACE, sound=CERAMIC, light=(0.5, (0, 0.2, 0))),
    item("string_lights", "String lights", LT, (5, 1), 40, string_lights, place=WALL, mount=2.0, light=(0.7, (0, 0.1, 0.2))),
    item("neon_heart", "Neon heart", LT, (3, 1), 95, neon_sign, place=WALL, mount=1.35, sound=METAL, light=(0.8, (0, 0.27, 0.3))),

    item("monstera", "Monstera", PL, (2, 2), 70, monstera, sound=CERAMIC, outdoor=True),
    item("snake_plant", "Snake plant", PL, (1, 1), 45, snake_plant, sound=CERAMIC, outdoor=True),
    item("fiddle_fig", "Fiddle leaf fig", PL, (2, 2), 90, fiddle_fig, sound=CERAMIC, outdoor=True),
    item("palm", "Parlour palm", PL, (3, 3), 110, palm, sound=CERAMIC, outdoor=True),
    item("cactus", "Cactus", PL, (1, 1), 35, cactus, sound=CERAMIC, outdoor=True),
    item("succulent", "Succulent", SM, (1, 1), 12, succulent, place=SURFACE, sound=CERAMIC),
    item("bonsai", "Bonsai", SM, (1, 1), 85, bonsai, place=SURFACE, sound=CERAMIC),
    item("herb_planter", "Herb box", SM, (2, 1), 28, herb_planter, place=SURFACE),
    item("flower_vase", "Flower arrangement", SM, (1, 1), 45, flower_vase, place=SURFACE, sound=CERAMIC),

    item("round_rug", "Round rug", DC, (5, 5), 130, round_rug, (0.98, "cream", "teal"), flat=True, sound=FABRIC),
    item("blush_rug", "Blush round rug", DC, (4, 4), 90, round_rug, (0.78, "blush", "cream"), flat=True, sound=FABRIC),
    item("checker_rug", "Checker rug", DC, (5, 4), 140, checker_rug, (1.8, 1.2), flat=True, sound=FABRIC),
    item("runner_rug", "Hall runner", DC, (6, 2), 95, runner, flat=True, sound=FABRIC),
    item("wall_clock", "Wall clock", DC, (1, 1), 50, wall_clock, place=WALL, mount=1.55),
    item("round_mirror", "Round mirror", DC, (2, 1), 120, round_mirror, place=WALL, mount=1.05, sound=CERAMIC),
    item("floor_mirror", "Floor mirror", DC, (2, 1), 180, floor_mirror, sound=CERAMIC),
    item("gallery_wall", "Gallery wall", DC, (3, 1), 160, gallery_wall, place=WALL, mount=1.0),
    item("big_art", "Sunset painting", DC, (4, 1), 210, big_art, place=WALL, mount=1.1),
    item("macrame", "Macramé hanging", DC, (2, 1), 45, macrame, place=WALL, mount=0.95, sound=FABRIC),
    item("aquarium", "Aquarium", DC, (3, 2), 420, aquarium, sound=CERAMIC, light=(0.6, (0, 1.05, 0.3))),
    item("globe", "Globe", SM, (1, 1), 55, globe, place=SURFACE),
    item("sculpture", "Brass sculpture", SM, (1, 1), 140, sculpture, place=SURFACE, sound=METAL),
    item("snow_globe", "Snow globe", SM, (1, 1), 18, snow_globe, place=SURFACE, sound=CERAMIC),
    item("alarm_clock", "Alarm clock", SM, (1, 1), 16, alarm_clock, place=SURFACE, sound=METAL),
    item("trophy", "Trophy", SM, (1, 1), 75, trophy, place=SURFACE, sound=METAL),

    item("cat_bed", "Sleeping cat", PK, (2, 2), 40, cat_bed, sound=FABRIC),
    item("dog_bed", "Napping dog", PK, (2, 2), 60, dog_bed, sound=FABRIC),
    item("cat_tree", "Cat tree", PK, (2, 2), 110, cat_tree, sound=FABRIC),
    item("teddy_bear", "Teddy bear", PK, (1, 1), 28, teddy_bear, sound=FABRIC),
    item("toy_blocks", "Toy blocks", PK, (1, 1), 15, toy_blocks),
    item("toy_train", "Toy train", PK, (2, 1), 30, toy_train),
    item("rocking_horse", "Rocking horse", PK, (3, 1), 140, rocking_horse),
    item("doll_house", "Doll house", PK, (2, 1), 120, doll_house),
    item("ball_pit", "Ball pit", PK, (3, 3), 95, ball_pit),

    item("microwave", "Microwave", SM, (2, 1), 110, microwave, place=SURFACE, sound=METAL),
    item("coffee_machine", "Coffee machine", SM, (1, 1), 180, coffee_machine, place=SURFACE, sound=METAL),
    item("stand_mixer", "Stand mixer", SM, (1, 1), 160, stand_mixer, place=SURFACE, sound=METAL),
    item("cutting_board", "Cutting board", SM, (1, 1), 30, cutting_board, place=SURFACE),
    item("cooking_pots", "Cooking pots", SM, (1, 1), 75, cooking_pots, place=SURFACE, sound=METAL),
    item("knife_block", "Knife block", SM, (1, 1), 55, knife_block, place=SURFACE),
    item("bread", "Bread board", SM, (1, 1), 9, bread, place=SURFACE),
    item("pizza", "Pizza", SM, (1, 1), 14, pizza, place=SURFACE),
    item("cake", "Birthday cake", SM, (1, 1), 32, cake, place=SURFACE, sound=CERAMIC, light=(0.2, (0, 0.34, 0))),
    item("tea_set", "Tea set", SM, (1, 1), 48, tea_set, place=SURFACE, sound=CERAMIC),
    item("wine_set", "Wine and glasses", SM, (1, 1), 38, wine_set, place=SURFACE, sound=CERAMIC),
    item("toiletries", "Toiletries tray", SM, (1, 1), 24, toiletries, place=SURFACE, sound=CERAMIC),
    item("rubber_duck", "Rubber duck", SM, (1, 1), 4, rubber_duck, place=SURFACE),
    item("magazines", "Magazines", SM, (1, 1), 10, magazines, place=SURFACE),
    item("sunglasses", "Sunglasses", SM, (1, 1), 22, sunglasses, place=SURFACE, sound=METAL),
    item("chess_set", "Chess set", SM, (1, 1), 60, chess_set, place=SURFACE),
]
