# Budget bits and show-off luxuries. Items with a premium price are bought with client money.
import math
import random

from kit import *

SM, K, BA, F, E, H, O, DC, BD, G, LT = ("Small props", "Kitchen", "Bathroom", "Furniture", "Electronics",
        "Hobbies", "Outdoor", "Decor", "Bedroom", "Garden", "Lighting")


# ---------------------------------------------------------------- budget

def milk_crate():
    s = 0.17
    for x in (-s, s):
        for y in (-s, s):
            box("sky", x, y, 0, 0.04, 0.04, 0.28, 0.006)
    for z in (0.0, 0.1, 0.2):
        for side in (-1, 1):
            box("sky", 0, side * s, z, 0.34, 0.03, 0.045, 0.004)
            box("sky", side * s, 0, z, 0.03, 0.34, 0.045, 0.004)
    box("sky", 0, 0, 0.0, 0.32, 0.32, 0.025, 0.004)


def cardboard_boxes():
    box("cork", -0.05, 0, 0, 0.34, 0.3, 0.22, 0.01)
    box("paper", -0.05, 0, 0.215, 0.05, 0.3, 0.008, 0.002)
    box("cork", 0.04, 0.02, 0.22, 0.26, 0.24, 0.16, 0.01, (0, 0, 0.2))
    box("paper", 0.04, 0.02, 0.38, 0.04, 0.24, 0.006, 0.002, (0, 0, 0.2))
    box("cork", 0.09, -0.12, 0.0, 0.18, 0.16, 0.12, 0.008, (0, 0, -0.15))


def folding_chair():
    for s in (-1, 1):
        tube("steel", [(s * 0.17, -0.17, 0.0), (s * 0.17, -0.13, 0.44)], 0.012)
        tube("steel", [(s * 0.17, 0.17, 0.0), (s * 0.17, 0.12, 0.44), (s * 0.17, 0.14, 0.88)], 0.012)
    tube("steel", [(-0.17, -0.15, 0.2), (0.17, -0.15, 0.2)], 0.01)
    box("grey_cloth", 0, -0.01, 0.43, 0.4, 0.36, 0.03, 0.01)
    box("grey_cloth", 0, 0.14, 0.58, 0.36, 0.025, 0.24, 0.01)


def mop_bucket():
    cyl("yellow", 0, 0, 0, 0.11, 0.28, 0.15)
    cyl("water", 0, 0, 0.2, 0.14, 0.02)
    tube("steel", [(0.12, 0, 0.26), (0.0, 0, 0.34), (-0.12, 0, 0.26)], 0.008)
    tube("pine", [(0.03, 0.03, 0.18), (0.1, 0.13, 1.05)], 0.013)
    ball("cream", 0.03, 0.03, 0.17, 0.075, 0.075, 0.09)


def floor_cushion():
    cushion("mustard", 0, 0, 0, 0.72, 0.72, 0.12, 0.35)
    cushion("blush", 0.05, 0.03, 0.115, 0.6, 0.6, 0.1, 0.4, (0, 0, 0.5))


def mattress():
    cushion("denim", 0, 0, 0.0, 0.78, 1.9, 0.17, 0.2)
    for y in (-0.5, 0.1, 0.7):
        box("white", 0, y, 0.168, 0.74, 0.012, 0.004, 0.001)
    cushion("white", 0, 0.7, 0.16, 0.5, 0.3, 0.1, 0.5)


def clothes_rack():
    for s in (-1, 1):
        tube("steel", [(s * 0.55, 0, 0.04), (s * 0.55, 0, 1.5)], 0.012)
        box("steel", s * 0.55, 0, 0.0, 0.05, 0.4, 0.035, 0.008)
        for y in (-0.15, 0.15):
            cyl("black", s * 0.55, y, 0.0, 0.025, 0.03)
    tube("steel", [(-0.56, 0, 1.45), (0.56, 0, 1.45)], 0.014)
    random.seed(5)
    for i, color in enumerate(("rust", "navy", "sage", "mustard", "blush", "denim", "teal", "cream", "grey_cloth")):
        x = -0.47 + i * 0.118
        box(color, x, 0, 0.72 + random.uniform(-0.04, 0.05), 0.05, 0.34, 0.7, 0.02)
        box("steel", x, 0, 1.42, 0.01, 0.02, 0.05, 0.003)


def plastic_drawers():
    cabinet(0.72, 0.38, 0.85, "sky", 3, 1, 0.03)


def lawn_chair():
    for s in (-1, 1):
        tube("steel", [(s * 0.27, -0.3, 0.0), (s * 0.27, 0.0, 0.42)], 0.012)
        tube("steel", [(s * 0.27, 0.3, 0.0), (s * 0.27, 0.0, 0.42), (s * 0.27, 0.32, 0.86)], 0.012)
        tube("steel", [(s * 0.27, -0.28, 0.62), (s * 0.27, 0.1, 0.62)], 0.012)
    for i, color in enumerate(("white", "sky", "white", "sky", "white")):
        box(color, -0.2 + i * 0.1, -0.05, 0.42, 0.1, 0.46, 0.02, 0.004)
        box(color, -0.2 + i * 0.1, 0.27, 0.5, 0.1, 0.02, 0.38, 0.004, (-0.12, 0, 0))


def cooler():
    box("sky", 0, 0, 0.0, 0.6, 0.38, 0.36, 0.03)
    box("white", 0, 0, 0.36, 0.62, 0.4, 0.06, 0.02)
    for s in (-1, 1):
        box("white", s * 0.33, 0, 0.18, 0.04, 0.16, 0.05, 0.012)


def hot_plate():
    box("steel", 0, 0, 0, 0.36, 0.26, 0.05, 0.015)
    for x in (-0.085, 0.09):
        cyl("black", x, 0.02, 0.05, 0.065, 0.014)
        cyl("copper", x, 0.02, 0.062, 0.035, 0.008)
    for x in (-0.1, 0.1):
        ball("black", x, -0.125, 0.025, 0.02, 0.01, 0.02)


def sleeping_bag():
    cushion("navy", 0, -0.12, 0.0, 0.7, 1.6, 0.09, 0.2)
    cushion("denim", 0, -0.2, 0.06, 0.66, 1.2, 0.05, 0.25)
    cushion("cream", 0, 0.74, 0.0, 0.5, 0.3, 0.13, 0.5)


def dish_rack():
    box("steel", 0, 0, 0.0, 0.4, 0.28, 0.02, 0.005)
    for x in (-0.18, 0.18):
        for y in (-0.12, 0.12):
            box("steel", x, y, 0.0, 0.014, 0.014, 0.1, 0.003)
    for i in range(5):
        cyl("ceramic", -0.14 + i * 0.07, 0, 0.1, 0.09, 0.01, turn=(math.pi / 2, 0, 0))
    cyl("glass", 0.17, 0.08, 0.02, 0.03, 0.1)


# ---------------------------------------------------------------- luxuries

def espresso_station():
    box("black", 0, 0, 0, 0.52, 0.4, 0.035, 0.01)
    box("steel", 0, 0.03, 0.035, 0.5, 0.34, 0.36, 0.03)
    box("copper", 0, 0.03, 0.395, 0.5, 0.34, 0.025, 0.01)
    for s in (-1, 1):
        box("chrome", s * 0.12, -0.15, 0.17, 0.1, 0.07, 0.08, 0.01)
        cyl("steel", s * 0.12, -0.17, 0.15, 0.035, 0.05)
        box("black", s * 0.12, -0.24, 0.18, 0.025, 0.1, 0.025, 0.008)
        cyl("ceramic", s * 0.12, -0.19, 0.04, 0.032, 0.06, 0.04)
    for x in (-0.19, 0.19):
        cyl("chrome", x, -0.15, 0.3, 0.015, 0.04, turn=(math.pi / 2, 0, 0))
    cyl("chrome", 0, -0.145, 0.31, 0.04, 0.02, turn=(math.pi / 2, 0, 0))
    box("screen_on", 0, -0.146, 0.26, 0.07, 0.006, 0.02, 0.002)
    tube("brass", [(0.2, 0.0, 0.4), (0.23, 0.0, 0.5), (0.2, 0.0, 0.56)], 0.008)


def range_oven():
    box("black", 0, 0, 0, 1.12, 0.66, 0.07, 0.01)
    box("steel", 0, 0, 0.07, 1.16, 0.7, 0.83, 0.02)
    box("black", 0, 0, 0.9, 1.16, 0.7, 0.025, 0.008)
    for x in (-0.38, 0.0, 0.38):
        for y in (-0.16, 0.16):
            cyl("steel", x, y, 0.925, 0.09, 0.02)
            cyl("black", x, y, 0.945, 0.05, 0.03)
    for y in (-0.16, 0.16):
        box("black", 0, y, 0.945, 1.1, 0.02, 0.015, 0.004)
    for x in (-0.38, 0.0, 0.38):
        box("black", x, 0, 0.945, 0.02, 0.6, 0.015, 0.004)
    box("steel", 0, 0.33, 0.925, 1.16, 0.04, 0.32, 0.01)
    for s in (-1, 1):
        box("black", s * 0.29, -0.356, 0.14, 0.52, 0.015, 0.62, 0.01)
        box("glass", s * 0.29, -0.366, 0.24, 0.36, 0.008, 0.36, 0.004)
        box("chrome", s * 0.29, -0.4, 0.68, 0.46, 0.03, 0.03, 0.008)
    for i in range(6):
        cyl("chrome", -0.5 + i * 0.2, -0.36, 0.79, 0.025, 0.04, turn=(math.pi / 2, 0, 0))


def french_fridge():
    box("black", 0, 0, 0, 1.0, 0.66, 0.07, 0.01)
    box("steel", 0, 0.02, 0.07, 1.08, 0.72, 1.82, 0.03)
    for s in (-1, 1):
        box("steel", s * 0.27, -0.35, 0.62, 0.52, 0.05, 1.22, 0.025)
        box("chrome", s * 0.035, -0.395, 0.95, 0.02, 0.03, 0.7, 0.008)
    box("steel", 0, -0.35, 0.09, 1.04, 0.05, 0.5, 0.025)
    box("chrome", 0, -0.395, 0.54, 0.8, 0.03, 0.025, 0.008)
    box("black", -0.27, -0.376, 1.12, 0.26, 0.01, 0.34, 0.008)
    box("screen_on", -0.27, -0.384, 1.17, 0.22, 0.006, 0.24, 0.004)
    box("black", 0.27, -0.378, 1.3, 0.16, 0.012, 0.3, 0.006)


def wine_fridge():
    box("black", 0, 0, 0, 0.62, 0.6, 1.5, 0.02)
    box("glass", 0, -0.3, 0.08, 0.5, 0.01, 1.34, 0.004)
    colors = ("glaze_green", "ebony", "cherry", "glaze_green", "ebony")
    for k, z in enumerate((0.15, 0.42, 0.69, 0.96, 1.22)):
        box("walnut", 0, -0.04, z, 0.5, 0.46, 0.02, 0.004)
        for i in range(5):
            cyl(colors[(i + k) % 5], -0.19 + i * 0.095, -0.04, z + 0.02, 0.035, 0.3, turn=(math.pi / 2, 0, 0))
    box("screen_on", 0.2, -0.305, 1.42, 0.1, 0.006, 0.03, 0.002)
    box("chrome", 0.25, -0.32, 0.5, 0.02, 0.03, 0.6, 0.008)


def crystal_chandelier():
    tube("brass", [(0, 0, 0.3), (0, 0, 0.78)], 0.012)
    for i, (r, z) in enumerate(((0.5, 0.3), (0.34, 0.45), (0.2, 0.6))):
        ring = [(math.cos(a * math.tau / 24) * r, math.sin(a * math.tau / 24) * r, z) for a in range(25)]
        tube("brass", ring, 0.008)
        for k in range(12):
            a = k * math.tau / 12
            ball("bulb", math.cos(a) * r, math.sin(a) * r, z + 0.05, 0.014, 0.014, 0.024)
        for k in range(24):
            a = (k + 0.5) * math.tau / 24
            drop = 0.1 + 0.05 * (k % 3)
            ball("glass", math.cos(a) * r, math.sin(a) * r, z - drop, 0.012, 0.012, 0.03)
            tube("brass", [(math.cos(a) * r, math.sin(a) * r, z), (math.cos(a) * r, math.sin(a) * r, z - drop + 0.03)], 0.002, 4)
    for k in range(6):
        a = k * math.tau / 6
        tube("brass", [(0, 0, 0.75), (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.65), (math.cos(a) * 0.5, math.sin(a) * 0.5, 0.32)], 0.006, 6)
    ball("glass", 0, 0, 0.18, 0.06, 0.06, 0.1)


def designer_lounge():
    for k in range(5):
        a = k * math.tau / 5
        tube("chrome", [(0, 0, 0.1), (math.cos(a) * 0.34, math.sin(a) * 0.34, 0.02)], 0.018)
    cyl("chrome", 0, 0.15, 0.06, 0.045, 0.3)
    box("walnut", 0, 0.14, 0.36, 0.86, 0.66, 0.045, 0.02)
    box("walnut", 0, 0.38, 0.5, 0.86, 0.05, 0.62, 0.02, (-0.3, 0, 0))
    cushion("leather_black", 0, 0.12, 0.4, 0.78, 0.6, 0.17, 0.35)
    cushion("leather_black", 0, 0.34, 0.5, 0.76, 0.2, 0.55, 0.3, (-0.3, 0, 0))
    cyl("chrome", 0, -0.62, 0.0, 0.05, 0.28, 0.2)
    cushion("leather_black", 0, -0.62, 0.28, 0.6, 0.5, 0.17, 0.35)


def cinema_seats():
    for i in range(3):
        x = (i - 1) * 0.92
        box("ebony", x, 0.05, 0.0, 0.78, 0.9, 0.12, 0.02)
        cushion("leather_black", x, 0.0, 0.12, 0.62, 0.6, 0.2, 0.3)
        cushion("leather_black", x, 0.33, 0.3, 0.6, 0.2, 0.6, 0.3, (-0.2, 0, 0))
        cushion("leather_black", x, -0.5, 0.15, 0.5, 0.3, 0.1, 0.3, (0.15, 0, 0))
        cushion("leather_black", x - 0.36, 0.0, 0.3, 0.12, 0.6, 0.18, 0.2)
        cushion("leather_black", x + 0.36, 0.0, 0.3, 0.12, 0.6, 0.18, 0.2)
        cyl("steel", x + 0.36, -0.15, 0.45, 0.035, 0.03)
    box("black", 0, 0.5, 0.0, 2.9, 0.06, 0.05, 0.01)


def massage_chair():
    box("black", 0, 0.05, 0.0, 0.78, 1.0, 0.1, 0.02)
    cushion("white", 0, 0.0, 0.1, 0.62, 0.62, 0.22, 0.3)
    cushion("leather_black", 0, 0.38, 0.28, 0.6, 0.24, 0.82, 0.25, (-0.28, 0, 0))
    cushion("leather_black", 0, -0.66, 0.22, 0.46, 0.5, 0.14, 0.25, (0.12, 0, 0))
    cushion("white", 0, 0.3, 0.85, 0.44, 0.15, 0.16, 0.4, (-0.28, 0, 0))
    for s in (-1, 1):
        cushion("white", s * 0.4, -0.02, 0.34, 0.15, 0.7, 0.18, 0.2)
        box("black", s * 0.4, -0.2, 0.52, 0.12, 0.1, 0.03, 0.01)
    box("screen_on", 0.4, -0.2, 0.55, 0.06, 0.04, 0.006, 0.002)


def harp():
    box("walnut", 0, 0, 0, 0.5, 0.4, 0.05, 0.015)
    tube("cherry", [(-0.3, 0, 0.05), (-0.3, 0, 1.5)], 0.032)
    neck = [(-0.3 + 0.62 * t, 0, 1.5 - 0.5 * t * t - 0.3 * t) for t in [i / 10 for i in range(11)]]
    tube("cherry", neck, 0.03)
    tube("cherry", [(-0.28, 0, 0.12), (0.32, 0, 0.5)], 0.08)
    box("cherry", 0.32, 0, 0.1, 0.1, 0.22, 0.9, 0.03, (0, -0.04, 0))
    for i in range(14):
        x = -0.26 + i * 0.04
        t = (x + 0.3) / 0.62
        top = 1.5 - 0.5 * t * t - 0.3 * t
        low = 0.15 + (x + 0.28) * 0.58
        box("brass" if i % 3 else "white", x, 0, low, 0.005, 0.005, top - low, 0.001)


def gaming_rig():
    box("black", 0, 0.06, 0.0, 0.2, 0.12, 0.012, 0.004)
    cyl("black", 0, 0.08, 0.0, 0.015, 0.14)
    for x, yaw in ((-0.27, 0.55), (0.0, 0.0), (0.27, -0.55)):
        box("black", x, 0.03 + (0.04 if yaw else 0), 0.12, 0.3, 0.02, 0.18, 0.006, (0, 0, yaw))
        box("screen_on", x, 0.016 + (0.04 if yaw else 0), 0.125, 0.28, 0.004, 0.17, 0.003, (0, 0, yaw))
        if yaw:
            cyl("black", x, 0.07, 0.0, 0.012, 0.13)
    box("black", 0, -0.12, 0.0, 0.34, 0.11, 0.02, 0.006)
    box("screen_on", 0, -0.12, 0.021, 0.3, 0.07, 0.003, 0.001)
    box("black", 0.17, -0.12, 0.0, 0.06, 0.09, 0.025, 0.008)
    box("sky", 0, 0.16, 0.0, 0.7, 0.01, 0.01, 0.003)


def barrel_sauna():
    cyl("pine", 0, 0, 0.55, 1.0, 2.4, turn=(math.pi / 2, 0, 0), sides=32)
    for y in (-0.9, -0.3, 0.3, 0.9):
        cyl("steel", 0, y, 0.55, 1.02, 0.05, turn=(math.pi / 2, 0, 0), sides=32)
    box("pine", 0, 0, 0.0, 1.5, 2.4, 0.2, 0.02)
    box("black", 0, -1.2, 0.2, 0.9, 0.06, 1.6, 0.02)
    box("glass", 0, -1.235, 0.3, 0.7, 0.012, 1.3, 0.004)
    box("steel", 0.3, -1.26, 0.8, 0.025, 0.04, 0.4, 0.008)
    tube("steel", [(0, 0.6, 1.4), (0, 0.6, 2.0)], 0.07)
    cyl("steel", 0, 0.6, 2.0, 0.09, 0.05, 0.11)
    box("pine", 0, -1.55, 0.0, 1.2, 0.5, 0.1, 0.02)


def walk_in_shower():
    box("ceramic", 0, 0, 0, 1.5, 1.5, 0.06, 0.01)
    box("marble", 0, 0.72, 0.06, 1.5, 0.06, 2.1, 0.01)
    box("glass", 0.74, 0, 0.06, 0.02, 1.48, 2.0, 0.003)
    box("glass", -0.74, 0.0, 0.06, 0.02, 1.48, 2.0, 0.003)
    box("glass", 0.38, -0.74, 0.06, 0.7, 0.02, 2.0, 0.003)
    for y in (-0.74, 0.0):
        box("chrome", 0.74, y, 0.06, 0.03, 0.03, 2.0, 0.005)
    box("chrome", 0.1, -0.74, 0.9, 0.03, 0.05, 0.3, 0.008)
    tube("chrome", [(0.0, 0.68, 1.4), (0.0, 0.5, 2.1), (0.0, 0.2, 2.1)], 0.015)
    cyl("chrome", 0.0, 0.2, 2.06, 0.2, 0.03)
    tube("chrome", [(-0.4, 0.69, 1.1), (-0.4, 0.69, 1.7)], 0.012)
    cyl("chrome", -0.4, 0.67, 1.1, 0.02, 0.2)
    box("black", 0.3, 0.68, 1.15, 0.1, 0.03, 0.1, 0.01)
    for z in (0.0, 0.05):
        box("terrazzo", 0.0, 0.0, 0.06 + z, 1.4, 1.4, 0.005, 0.002)


def library_ladder():
    random.seed(11)
    w = 2.8
    for s in (-1, 1):
        box("walnut", s * (w / 2 - 0.03), 0, 0, 0.06, 0.4, 2.4, 0.01)
    box("walnut", 0, 0.17, 0.0, w, 0.04, 2.4, 0.008)
    box("walnut", 0, 0, 0.0, w, 0.4, 0.08, 0.01)
    box("walnut", 0, 0, 2.34, w, 0.42, 0.08, 0.012)
    colors = ("rust", "navy", "sage", "mustard", "cherry", "teal", "cream", "leather_tan", "emerald", "blush")
    for z in (0.08, 0.52, 0.96, 1.4, 1.84):
        box("walnut", 0, 0, z + 0.4, w - 0.1, 0.38, 0.03, 0.006)
        x = -w / 2 + 0.1
        while x < w / 2 - 0.15:
            bw, bh = random.uniform(0.03, 0.06), random.uniform(0.26, 0.38)
            box(random.choice(colors), x + bw / 2, -0.01, z + 0.03, bw, 0.24, bh, 0.004)
            x += bw + 0.004
    tube("brass", [(-w / 2 + 0.02, -0.24, 2.2), (w / 2 - 0.02, -0.24, 2.2)], 0.014)
    for s in (-1, 1):
        tube("brass", [(s * (w / 2 - 0.02), -0.2, 2.2), (s * (w / 2 - 0.02), -0.24, 2.2)], 0.012)
    for s in (-0.3, 0.3):
        tube("oak", [(0.9 + s * 0.0 + (0.06 if s > 0 else -0.06), -0.24, 2.2), (0.9 + (0.06 if s > 0 else -0.06), -0.7, 0.0)], 0.02)
    for z in (0.5, 0.9, 1.3, 1.7):
        box("oak", 0.9, -0.24 - (2.2 - z) * 0.21, z, 0.2, 0.14, 0.03, 0.006)


def suit_of_armor():
    box("walnut", 0, 0, 0, 0.36, 0.36, 0.06, 0.01)
    for s in (-1, 1):
        cyl("steel", s * 0.07, 0, 0.1, 0.04, 0.38, 0.05)
        box("steel", s * 0.07, -0.03, 0.06, 0.08, 0.15, 0.06, 0.012)
    cyl("steel", 0, 0, 0.46, 0.11, 0.1, 0.13)
    cyl("steel", 0, 0, 0.56, 0.17, 0.3, 0.13)
    for s in (-1, 1):
        ball("steel", s * 0.17, 0, 0.84, 0.065)
        tube("steel", [(s * 0.19, 0, 0.8), (s * 0.23, -0.03, 0.58), (s * 0.15, -0.14, 0.56)], 0.03)
    ball("steel", 0, 0, 0.98, 0.11, 0.11, 0.13)
    box("ebony", 0, -0.1, 0.96, 0.12, 0.02, 0.025, 0.004)
    ball("red", 0, 0.02, 1.13, 0.03, 0.03, 0.09)
    box("chrome", 0.15, -0.16, 0.3, 0.02, 0.012, 0.6, 0.004)
    box("brass", 0.15, -0.16, 0.56, 0.12, 0.02, 0.02, 0.004)


def motorbike():
    for y in (-0.7, 0.7):
        cyl("rubber", 0, y, 0.28, 0.33, 0.1, turn=(0, math.pi / 2, 0), sides=32)
        cyl("chrome", 0, y, 0.28, 0.14, 0.12, turn=(0, math.pi / 2, 0))
    box("steel", 0, 0.05, 0.28, 0.3, 0.4, 0.28, 0.04)
    box("black", 0, 0.2, 0.3, 0.2, 0.2, 0.2, 0.03)
    tube("red", [(0, 0.2, 0.6), (0, -0.1, 0.75), (0, -0.4, 0.62), (0, -0.7, 0.3)], 0.03)
    ball("red", 0, -0.1, 0.82, 0.14, 0.3, 0.13)
    box("black", 0, 0.28, 0.76, 0.18, 0.5, 0.09, 0.04)
    tube("chrome", [(0, -0.45, 0.8), (0, -0.62, 1.1)], 0.02)
    tube("chrome", [(-0.35, -0.62, 1.1), (0.35, -0.62, 1.1)], 0.014)
    ball("bulb", 0, -0.7, 0.98, 0.08, 0.04, 0.08)
    for s in (-1, 1):
        tube("chrome", [(s * 0.18, -0.2, 0.3), (s * 0.2, 0.2, 0.22), (s * 0.2, 0.9, 0.3)], 0.035)
        tube("steel", [(s * 0.07, -0.7, 0.28), (s * 0.07, -0.62, 1.05)], 0.018)
    box("red", 0, 0.7, 0.58, 0.14, 0.5, 0.025, 0.01)
    box("red", 0, -0.7, 0.62, 0.14, 0.5, 0.025, 0.01)


def outdoor_kitchen():
    box("stone", 0, 0, 0, 3.4, 0.7, 0.88, 0.02)
    box("black_marble", 0, -0.01, 0.88, 3.46, 0.76, 0.05, 0.01)
    for x in (-0.8, 0.0, 0.8, 1.2):
        box("steel", x, -0.355, 0.1, 0.5, 0.02, 0.62, 0.01)
        box("chrome", x + 0.18, -0.372, 0.6, 0.02, 0.02, 0.15, 0.005)
    box("steel", -1.05, -0.02, 0.93, 1.0, 0.56, 0.2, 0.03)
    ball("steel", -1.05, -0.02, 1.13, 0.5, 0.28, 0.14)
    for i in range(5):
        cyl("chrome", -1.35 + i * 0.15, -0.31, 0.64, 0.02, 0.04, turn=(math.pi / 2, 0, 0))
    box("steel", 0.0, 0.0, 0.93, 0.4, 0.4, 0.02, 0.006)
    tube("chrome", [(0.0, 0.2, 0.95), (0.0, 0.25, 1.2), (0.12, 0.25, 1.28)], 0.015)
    box("steel", 1.1, 0.0, 0.93, 0.5, 0.4, 0.02, 0.006)
    cyl("terracotta", 1.5, 0.1, 0.93, 0.07, 0.1, 0.09)
    ball("leaf2", 1.5, 0.1, 1.07, 0.09, 0.09, 0.07)


def greenhouse():
    w, d, h, ridge = 3.4, 2.6, 1.9, 2.8
    for x in (-w / 2, 0.0, w / 2):
        for y in (-d / 2, d / 2):
            box("white", x, y, 0, 0.06, 0.06, h, 0.01)
    for y in (0.0,):
        for x in (-w / 2, w / 2):
            box("white", x, y, 0, 0.05, 0.05, h, 0.01)
    box("white", 0, -d / 2, h - 0.04, w, 0.06, 0.06, 0.01)
    box("white", 0, d / 2, h - 0.04, w, 0.06, 0.06, 0.01)
    for x in (-w / 2, w / 2):
        box("white", x, 0, h - 0.04, 0.06, d, 0.06, 0.01)
    box("brick_red", 0, d / 2, 0.0, w, 0.06, 0.4, 0.01)
    box("brick_red", -w / 2, 0, 0.0, 0.06, d, 0.4, 0.01)
    box("brick_red", w / 2, 0, 0.0, 0.06, d, 0.4, 0.01)
    box("brick_red", -w / 2 + 0.6, -d / 2, 0.0, 1.2, 0.06, 0.4, 0.01)
    box("brick_red", w / 2 - 0.6, -d / 2, 0.0, 1.2, 0.06, 0.4, 0.01)
    box("glass", 0, d / 2, 0.4, w, 0.012, h - 0.45, 0.002)
    for s in (-1, 1):
        box("glass", s * w / 2, 0, 0.4, 0.012, d, h - 0.45, 0.002)
        box("glass", s * (w / 2 - 0.6), -d / 2, 0.4, 1.2, 0.012, h - 0.45, 0.002)
    box("glass", 0, -d / 2, 1.2, 0.9, 0.012, 0.65, 0.002)
    for s in (-1, 1):
        box("white", s * 0.46, -d / 2, 0.0, 0.05, 0.05, h, 0.01)
    box("white", 0, -d / 2, 0.0, 0.9, 0.05, 0.05, 0.01)
    angle = math.atan((ridge - h) / (w / 2))
    length = (w / 2) / math.cos(angle)
    for s in (-1, 1):
        box("glass", s * w / 4, 0, (h + ridge) / 2 - 0.0, length, d, 0.012, 0.002, (0, -s * angle, 0))
        for y in (-d / 2, -d / 4, 0, d / 4, d / 2):
            box("white", s * w / 4, y, (h + ridge) / 2 + 0.0, length, 0.04, 0.03, 0.005, (0, -s * angle, 0))
    box("white", 0, 0, ridge - 0.02, 0.1, d, 0.05, 0.01)
    # a gable end and some plants
    for s in (-1, 1):
        for y in (-d / 2, d / 2):
            tube("white", [(s * 0.0, y, ridge), (s * w / 2, y, h)], 0.02)
    box("pine", -1.2, 0.8, 0.0, 0.8, 0.7, 0.75, 0.02)
    box("pine", 1.2, 0.8, 0.0, 0.8, 0.7, 0.75, 0.02)
    for x, y in ((-1.4, 0.7), (-1.1, 0.9), (1.1, 0.7), (1.4, 0.95)):
        cyl("terracotta", x, y, 0.75, 0.07, 0.1, 0.09)
        ball("leaf2", x, y, 0.9, 0.1, 0.1, 0.09)
    box("pine", 0, 0, 0.0, 0.4, 1.4, 0.015, 0.004)


def globe_bar():
    for k in range(3):
        a = k * math.tau / 3 + 0.5
        tube("walnut", [(math.cos(a) * 0.38, math.sin(a) * 0.38, 0.02), (0, 0, 0.82)], 0.03)
    cyl("brass", 0, 0, 0.78, 0.07, 0.04)
    ball("sky", 0, 0, 1.12, 0.3)
    for x, y, z, rx, ry, rz in ((0.1, -0.14, 1.2, 0.16, 0.12, 0.2), (-0.12, 0.1, 1.05, 0.14, 0.14, 0.14),
                                (0.02, 0.2, 1.3, 0.1, 0.06, 0.1)):
        ball("green", x * 1.05, y * 1.05, z, rx, ry, rz)
    ring = [(0.32 * math.cos(a * math.pi / 16 - math.pi / 2), 0.0, 1.12 + 0.32 * math.sin(a * math.pi / 16 - math.pi / 2)) for a in range(33)]
    ring = [(p[0] * 0.0 + math.cos(a * math.pi / 16 + 0.2) * 0.33, 0.0, 1.12 + math.sin(a * math.pi / 16 + 0.2) * 0.33) for a, p in enumerate(ring)]
    tube("brass", ring, 0.012)
    ball("brass", 0, 0, 1.45, 0.025)


CATALOG = [
    item("milk_crate", "Milk crate", F, (1, 1), 5, milk_crate, sound=METAL),
    item("cardboard_boxes", "Cardboard boxes", SM, (1, 1), 4, cardboard_boxes, sound=FABRIC),
    item("folding_chair", "Folding chair", F, (1, 1), 18, folding_chair, sound=METAL),
    item("mop_bucket", "Mop and bucket", SM, (1, 1), 14, mop_bucket, sound=METAL),
    item("floor_cushion", "Floor cushion", F, (2, 2), 12, floor_cushion, sound=FABRIC),
    item("mattress", "Floor mattress", BD, (2, 5), 60, mattress, sound=FABRIC, tags=["bedroom"]),
    item("clothes_rack", "Clothes rack", BD, (3, 1), 28, clothes_rack, sound=METAL),
    item("plastic_drawers", "Plastic drawers", BD, (2, 1), 22, plastic_drawers),
    item("lawn_chair", "Lawn chair", O, (2, 2), 15, lawn_chair, outdoor=True, sound=METAL),
    item("cooler", "Cool box", O, (2, 1), 20, cooler, outdoor=True),
    item("sleeping_bag", "Sleeping bag", BD, (2, 5), 15, sleeping_bag, sound=FABRIC, tags=["bedroom"]),
    item("hot_plate", "Hot plate", SM, (1, 1), 20, hot_plate, place=SURFACE, sound=METAL),
    item("dish_rack", "Dish rack", K, (1, 1), 12, dish_rack, place=SURFACE, sound=METAL),

    item("espresso_station", "Pro espresso machine", SM, (2, 1), 1800, espresso_station, place=SURFACE, sound=METAL, premium=900),
    item("range_oven", "Double range oven", K, (3, 2), 3200, range_oven, sound=METAL, tags=["kitchen"], premium=1600),
    item("french_fridge", "French door fridge", K, (3, 2), 2800, french_fridge, sound=METAL, tags=["kitchen"], premium=1400),
    item("wine_fridge", "Wine fridge", K, (2, 2), 1400, wine_fridge, sound=METAL, premium=700),
    item("crystal_chandelier", "Crystal chandelier", LT, (3, 3), 4200, crystal_chandelier, place=CEILING, mount=1.72, sound=CERAMIC, light=(2.6, (0, 0.3, 0)), premium=2100),
    item("designer_lounge", "Designer lounge chair", F, (3, 4), 2200, designer_lounge, sound=FABRIC, premium=1100),
    item("cinema_seats", "Cinema seats", F, (7, 3), 3600, cinema_seats, sound=FABRIC, premium=1800),
    item("massage_chair", "Massage chair", F, (3, 4), 2600, massage_chair, sound=FABRIC, premium=1300),
    item("harp", "Concert harp", H, (3, 2), 3200, harp, sound=WOOD, premium=1600),
    item("gaming_rig", "Triple screen gaming rig", E, (2, 1), 2400, gaming_rig, place=SURFACE, sound=METAL, premium=1200),
    item("barrel_sauna", "Barrel sauna", O, (7, 5), 9000, barrel_sauna, outdoor=True, premium=4500),
    item("walk_in_shower", "Rain shower", BA, (4, 4), 3500, walk_in_shower, sound=CERAMIC, tags=["bathroom"], premium=1700),
    item("library_ladder", "Library wall and ladder", F, (7, 1), 2800, library_ladder, premium=1400),
    item("suit_of_armor", "Suit of armour", DC, (1, 1), 1500, suit_of_armor, sound=METAL, premium=750),
    item("motorbike", "Motorbike", O, (2, 5), 12000, motorbike, outdoor=True, sound=METAL, premium=6000),
    item("outdoor_kitchen", "Outdoor kitchen", O, (9, 2), 5200, outdoor_kitchen, outdoor=True, sound=STONE, surfaces=[top(0.93, 3.3, 0.6)], premium=2600),
    item("greenhouse", "Greenhouse", G, (9, 7), 4800, greenhouse, outdoor=True, sound=CERAMIC, premium=2400),
    item("globe_bar", "Antique globe bar", F, (2, 2), 1800, globe_bar, sound=WOOD, premium=900),
]
