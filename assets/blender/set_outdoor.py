# Garden and yard pieces.
import math
import random

from kit import *


def pine_tree():
    cyl("bark", 0, 0, 0, 0.15, 1.2, 0.09)
    for i in range(7):
        z, r = 0.7 + i * 0.42, 1.05 - i * 0.13
        for k in range(int(46 - i * 4)):
            a = k * 2.4
            reach = r * random.uniform(0.25, 0.7)
            blade("leaf3" if k % 3 else "leaf", math.cos(a) * reach, math.sin(a) * reach, z + random.uniform(0, 0.2),
                  a, 1.75, r * random.uniform(0.35, 0.55), 0.14, 0.1, 4)
    lathe("leaf3", 0, 0, 3.5, [(0.2, 0), (0.01, 0.5)], 10)


def round_tree(crown, fallen):
    cyl("bark", 0, 0, 0, 0.17, 1.6, 0.09)
    for a, z in ((0.3, 1.3), (2.4, 1.5), (4.3, 1.4)):
        tube("bark", [(0, 0, z - 0.2), (math.cos(a) * 0.4, math.sin(a) * 0.4, z + 0.4)], 0.05)
    for x, y, z, r in ((0, 0, 2.5, 0.85), (0.55, 0.2, 2.05, 0.55), (-0.5, -0.25, 2.2, 0.6), (0.05, 0.1, 3.1, 0.55), (-0.15, 0.55, 2.3, 0.45)):
        leaves(x, y, z, r, 620, 0.14, crown)
    for i in range(110):
        a, r = random.uniform(0, math.tau), math.sqrt(random.random()) * 1.15
        x, y = math.cos(a) * r, math.sin(a) * r
        turn = random.uniform(0, math.tau)
        c, s = math.cos(turn) * 0.04, math.sin(turn) * 0.04
        mesh_part(fallen, [(x - c, y - s, 0.008), (x + s * 0.5, y - c * 0.5, 0.012), (x + c, y + s, 0.008), (x - s * 0.5, y + c * 0.5, 0.012)], [(0, 1, 2, 3)], False)


def birch():
    for x, y, h, lean in ((0, 0, 2.6, 0.0), (0.22, 0.1, 2.1, 0.18)):
        tube("paper", [(x, y, 0), (x + lean * 0.4, y, h * 0.55), (x + lean, y, h)], 0.05)
        for i in range(9):
            z = 0.2 + i * h / 11
            box("slate", x + lean * z / h, y - 0.048, z, 0.05, 0.006, 0.016, 0.002)
        leaves(x + lean, y, h + 0.15, 0.55, 700, 0.09, "leaf2")
        leaves(x + lean * 1.4, y + 0.15, h - 0.35, 0.35, 250, 0.09, "leaf2")


def shrub(mat, flower):
    for x, y, z, r in ((0, 0, 0.32, 0.36), (0.22, 0.06, 0.24, 0.26), (-0.22, -0.05, 0.25, 0.27)):
        ball("leaf3", x, y, z - 0.04, r * 0.62)
        leaves(x, y, z, r, 330, 0.075, mat)
        if flower:
            for i in range(26):
                out = Vector((random.gauss(0, 1), random.gauss(0, 1), abs(random.gauss(0, 1)))).normalized()
                p = Vector((x, y, z)) + out * r
                ball(flower, p.x, p.y, p.z, 0.028, 0.028, 0.022)


def topiary():
    pot(0.22, 0.38, "slate")
    lathe("bark", 0, 0, 0.36, [(0.025, 0), (0.022, 0.9)])
    for z, r in ((0.72, 0.24), (1.25, 0.17)):
        ball("leaf3", 0, 0, z, r * 0.85)
        leaves(0, 0, z, r, 420, 0.05, "leaf")


def boulders():
    for x, y, r, h in ((0, 0, 0.34, 0.25), (0.34, -0.12, 0.2, 0.15), (-0.3, -0.17, 0.15, 0.11), (-0.22, 0.2, 0.22, 0.18)):
        part = cushion("stone", x, y, -0.02, r * 2, r * 1.7, h * 1.6, 0.7, (random.uniform(-0.1, 0.1), random.uniform(-0.1, 0.1), random.uniform(0, 3)))
    leaves(0.05, 0.3, 0.06, 0.14, 80, 0.07, "leaf2")


def grass_clump():
    for i in range(130):
        a = i * 2.4
        r = 0.18 * math.sqrt(random.random())
        blade("grass_tuft" if i % 3 else "leaf2", math.cos(a) * r, math.sin(a) * r, 0, a,
              random.uniform(0.05, 0.4), random.uniform(0.25, 0.55), 0.014, 0.3, 5)
    for i in range(12):
        a, r = i * 2.4, 0.1 * random.random()
        tube("cork", [(math.cos(a) * r, math.sin(a) * r, 0), (math.cos(a) * (r + 0.08), math.sin(a) * (r + 0.08), 0.55)], 0.003, 5)
        ball("cream", math.cos(a) * (r + 0.08), math.sin(a) * (r + 0.08), 0.57, 0.014, 0.014, 0.045)


def lavender():
    for i in range(70):
        a = i * 2.4
        r = 0.22 * math.sqrt((i + 0.5) / 70)
        x, y = math.cos(a) * r, math.sin(a) * r
        h = 0.42 - r * 0.6 + random.uniform(-0.03, 0.03)
        tube("leaf2", [(x * 0.3, y * 0.3, 0), (x, y, h)], 0.004, 5)
        for k in range(4):
            ball("glaze_blue" if k % 2 else "blush", x, y, h + k * 0.022, 0.013, 0.013, 0.014)
    leaves(0, 0, 0.1, 0.2, 200, 0.05, "leaf")


def sunflowers():
    for i, (x, y, h) in enumerate(((-0.18, 0, 1.25), (0.12, 0.08, 1.55), (0.22, -0.12, 1.0))):
        tube("leaf2", [(x, y, 0), (x * 1.05, y, h * 0.6), (x, y - 0.04, h)], 0.015)
        for k in range(5):
            blade("leaf2", x, y, h * (0.2 + k * 0.13), k * 2.4 + i, 1.0, 0.2, 0.13, 0.2)
        for p in range(18):
            a = p * math.tau / 18
            ball("yellow", x + math.cos(a) * 0.09, y - 0.06, h + math.sin(a) * 0.09, 0.028, 0.008, 0.028)
        ball("walnut", x, y - 0.065, h, 0.062, 0.022, 0.062)


def vegetable_bed(w, d):
    for s in (-1, 1):
        box("pine", 0, s * (d / 2 - 0.025), 0, w, 0.05, 0.24, 0.01)
        box("pine", s * (w / 2 - 0.025), 0, 0, 0.05, d - 0.1, 0.24, 0.01)
    box("soil", 0, 0, 0.0, w - 0.08, d - 0.08, 0.19, 0.01)
    for i in range(5):
        x = -w / 2 + 0.22 + i * (w - 0.44) / 4
        for k in range(3):
            y = -d / 2 + 0.22 + k * (d - 0.44) / 2
            if i < 2:
                for j in range(9):
                    blade("leaf2", x, y, 0.19, j * 2.4, 0.8 - j * 0.06, 0.14, 0.1, 0.25, 4)
            elif i < 4:
                leaves(x, y, 0.33, 0.12, 110, 0.07, "leaf")
                for j in range(5):
                    a = j * 2.4
                    ball("red", x + math.cos(a) * 0.09, y + math.sin(a) * 0.09, 0.3 + j * 0.02, 0.03)
            else:
                ball("orange", x, y, 0.24, 0.09, 0.09, 0.07)
                tube("leaf", [(x, y, 0.3), (x + 0.02, y, 0.35)], 0.012)
                blade("leaf", x, y, 0.19, k * 2.0, 1.2, 0.2, 0.15, 0.2)


def pond():
    for i in range(30):
        a = i * math.tau / 30
        x, y = math.cos(a) * 0.92, math.sin(a) * 0.68
        cushion("stone", x, y, -0.02, random.uniform(0.2, 0.3), random.uniform(0.18, 0.26), random.uniform(0.1, 0.17), 0.7, (0, 0, a))
    water = lathe("water", 0, 0, 0.02, [(0.9, 0), (0.9, 0.03)], 48)
    water.scale = (1, 0.73, 1)
    for x, y, r in ((-0.35, 0.1, 0.13), (-0.14, 0.24, 0.09), (0.36, -0.2, 0.11), (0.45, 0.12, 0.08)):
        lathe("leaf2", x, y, 0.052, [(r, 0), (r - 0.005, 0.006)], 18)
    for x, y in ((-0.35, 0.1), (0.36, -0.2)):
        for p in range(7):
            a = p * math.tau / 7
            blade("blossom", x, y, 0.06, a, 1.0, 0.07, 0.035, -0.2, 4)
        ball("yellow", x, y, 0.08, 0.018)
    for x, y, a in ((0.1, -0.05, 0.7), (-0.05, -0.3, 2.6)):
        ball("orange", x, y, 0.052, 0.085, 0.032, 0.012)
        box("orange", x - 0.1, y, 0.047, 0.04, 0.05, 0.006, 0.002)


def bird_bath():
    lathe("stone", 0, 0, 0, [(0.2, 0), (0.18, 0.06), (0.07, 0.14), (0.06, 0.6), (0.11, 0.68), (0.34, 0.78), (0.36, 0.84), (0.31, 0.84), (0.28, 0.79)])
    lathe("water", 0, 0, 0.79, [(0.29, 0), (0.29, 0.025)], 36)
    ball("sky", 0.3, 0, 0.9, 0.055, 0.035, 0.04)
    ball("sky", 0.34, 0, 0.945, 0.028)
    ball("orange", 0.372, 0, 0.945, 0.014, 0.006, 0.006)
    ball("black", 0.352, -0.023, 0.953, 0.005)


def patio_set():
    lathe("stone", 0, 0, 0.72, [(0.45, 0), (0.45, 0.035)], 40)
    lathe("black", 0, 0, 0, [(0.26, 0), (0.035, 0.05), (0.035, 0.72)])
    tube("black", [(0, 0, 0.75), (0, 0, 2.3)], 0.022)
    for i in range(8):
        a, b = i * math.tau / 8, (i + 1) * math.tau / 8
        mesh_part("rust" if i % 2 else "cream", [(0, 0, 2.38), (math.cos(a) * 1.0, math.sin(a) * 1.0, 1.98), (math.cos(b) * 1.0, math.sin(b) * 1.0, 1.98)], [(0, 1, 2)], False)
        tube("black", [(0, 0, 2.3), (math.cos(a) * 0.98, math.sin(a) * 0.98, 1.98)], 0.007, 5)
    ball("brass", 0, 0, 2.42, 0.035)
    for s in (-1, 1):
        x = s * 0.72
        for dx in (-0.17, 0.17):
            for dy in (-0.17, 0.17):
                tube("black", [(x + dx, dy, 0), (x + dx * 0.85, dy * 0.85, 0.45)], 0.014)
        cushion("teal", x, 0, 0.44, 0.42, 0.42, 0.07, 0.3)
        for dy in (-0.17, 0.17):
            tube("black", [(x + s * 0.15, dy, 0.45), (x + s * 0.21, dy, 0.9)], 0.014)
        cushion("teal", x + s * 0.2, 0, 0.64, 0.05, 0.38, 0.24, 0.3)


def lounger():
    for s in (-1, 1):
        tube("walnut", [(s * 0.31, -0.9, 0.28), (s * 0.31, 0.3, 0.28), (s * 0.31, 0.85, 0.68)], 0.026)
        for y in (-0.8, 0.2):
            tube("walnut", [(s * 0.31, y, 0), (s * 0.31, y, 0.28)], 0.026)
    cushion("cream", 0, -0.3, 0.28, 0.6, 1.18, 0.1, 0.15)
    cushion("cream", 0, 0.54, 0.38, 0.6, 0.66, 0.1, 0.15, (math.radians(36), 0, 0))
    cushion("teal", 0, 0.66, 0.6, 0.42, 0.14, 0.18, 0.8, (math.radians(36), 0, 0))


def hammock():
    for s in (-1, 1):
        tube("walnut", [(s * 1.3, 0, 0), (s * 0.95, 0, 0.08), (s * 1.28, 0, 1.0)], 0.05)
        for k in (-1, 0, 1):
            tube("cork", [(s * 1.27, 0, 0.98), (s * 0.82, k * 0.3, 0.6)], 0.006, 5)
    tube("walnut", [(-0.95, 0, 0.08), (0.95, 0, 0.08)], 0.045)
    verts, faces = [], []
    nx, ny = 20, 8
    for i in range(nx + 1):
        x = -0.82 + 1.64 * i / nx
        for k in range(ny + 1):
            y = -0.34 + 0.68 * k / ny
            z = 0.33 + (x / 0.82) ** 2 * 0.27 + (y / 0.34) ** 2 * 0.1
            verts.append((x, y, z))
    for i in range(nx):
        for k in range(ny):
            a = i * (ny + 1) + k
            faces.append((a, a + ny + 1, a + ny + 2, a + 1))
    mesh_part("ivory_boucle", verts, faces)
    cushion("rust", -0.52, 0, 0.47, 0.22, 0.4, 0.1, 0.9, (0, -0.35, 0))


def bbq():
    for x in (-0.36, 0.36):
        for y in (-0.2, 0.2):
            tube("black", [(x, y, 0), (x, y, 0.72)], 0.022)
    box("black", 0, 0, 0.3, 0.72, 0.4, 0.025)
    box("black", 0, 0, 0.72, 0.84, 0.52, 0.2, 0.06)
    cyl("steel", 0, 0, 0.66, 0.27, 0.8, turn=(0, math.pi / 2, 0), sides=32)
    tube("chrome", [(-0.25, -0.3, 1.12), (0.25, -0.3, 1.12)], 0.016)
    for x in (-0.55, 0.55):
        box("pine", x, 0, 0.86, 0.24, 0.48, 0.035)
    for i in range(3):
        cyl("chrome", -0.2 + i * 0.2, -0.27, 0.79, 0.028, 0.03, turn=(math.pi / 2, 0, 0))
    cyl("black", 0.22, 0.1, 1.15, 0.05, 0.3)


def fire_pit():
    for i in range(16):
        a = i * math.tau / 16
        cushion("stone", math.cos(a) * 0.5, math.sin(a) * 0.5, 0, 0.22, 0.14, 0.24, 0.4, (0, 0, a + math.pi / 2))
    lathe("slate", 0, 0, 0, [(0.45, 0), (0.45, 0.04)], 32)
    for i in range(5):
        a = i * math.tau / 5
        tube("bark", [(math.cos(a) * 0.34, math.sin(a) * 0.34, 0.07), (math.cos(a) * -0.05, math.sin(a) * -0.05, 0.28)], 0.045)
    for i in range(34):
        a, r = i * 2.4, 0.2 * math.sqrt(random.random())
        lathe("flame", math.cos(a) * r, math.sin(a) * r, 0.1, [(0.045, 0), (0.002, random.uniform(0.18, 0.55) * (1 - r * 2.5))], 6)
    for i in range(20):
        a, r = i * 2.4, 0.3 * math.sqrt(random.random())
        ball("ember", math.cos(a) * r, math.sin(a) * r, 0.05, 0.04, 0.04, 0.025)


def pool():
    w, d = 3.2, 2.0
    for s in (-1, 1):
        box("terrazzo", 0, s * (d / 2 - 0.12), 0, w, 0.24, 0.34, 0.03)
        box("terrazzo", s * (w / 2 - 0.12), 0, 0, 0.24, d - 0.48, 0.34, 0.03)
    box("sky", 0, 0, 0.0, w - 0.48, d - 0.48, 0.06, 0.001)
    box("water", 0, 0, 0.07, w - 0.48, d - 0.48, 0.21, 0.001)
    for x in (w / 2 - 0.34,):
        for y in (-0.2, 0.2):
            tube("chrome", [(x - 0.06, y, 0.08), (x - 0.04, y, 0.72), (x + 0.14, y, 0.72), (x + 0.16, y, 0.34)], 0.022)
    lathe("pink", -0.55, 0.2, 0.28, [(0.16, 0), (0.24, 0.05), (0.16, 0.1), (0.1, 0.05), (0.16, 0)], 24)
    ball("pink", -0.35, 0.2, 0.46, 0.05)
    tube("pink", [(-0.38, 0.2, 0.34), (-0.34, 0.2, 0.44)], 0.022)
    ball("red", 0.4, -0.3, 0.34, 0.09)


def hot_tub():
    lathe("walnut", 0, 0, 0, [(0.92, 0), (0.95, 0.72)], 8, False)
    lathe("white", 0, 0, 0.72, [(0.98, 0), (0.96, 0.07), (0.78, 0.07), (0.72, -0.14)], 40)
    lathe("water", 0, 0, 0.66, [(0.76, 0), (0.76, 0.06)], 40)
    for i in range(130):
        a, r = i * 2.4, 0.68 * math.sqrt(random.random())
        ball("white", math.cos(a) * r, math.sin(a) * r, 0.722, random.uniform(0.012, 0.045), None, 0.012)


def swing():
    for s in (-1, 1):
        for y in (-0.6, 0.6):
            tube("walnut", [(s * 1.1, y, 0), (s * 0.95, 0, 2.05)], 0.055)
    tube("walnut", [(-1.05, 0, 2.05), (1.05, 0, 2.05)], 0.06)
    for x in (-0.55, 0.55):
        tube("chrome", [(x, 0, 2.02), (x, -0.1, 0.55)], 0.012)
    box("pine", 0, -0.1, 0.5, 1.3, 0.45, 0.05, 0.012)
    box("pine", 0, 0.14, 0.68, 1.3, 0.04, 0.4, 0.012, (-0.15, 0, 0))
    cushion("rust", 0, -0.1, 0.55, 1.2, 0.4, 0.09, 0.2)


def pergola():
    for x in (-1.35, 1.35):
        for y in (-0.95, 0.95):
            box("pine", x, y, 0, 0.13, 0.13, 2.35, 0.012)
            box("stone", x, y, 0, 0.22, 0.22, 0.12, 0.015)
    for y in (-0.95, 0.95):
        box("pine", 0, y, 2.3, 3.0, 0.08, 0.14, 0.012)
    for i in range(9):
        box("pine", -1.4 + i * 0.35, 0, 2.44, 0.07, 2.25, 0.09, 0.01)
    for x, y in ((-1.35, 0.95), (-0.8, 0.95), (-1.35, 0.3), (1.35, -0.95)):
        leaves(x, y, 2.45, 0.34, 240, 0.09, "leaf")
        for i in range(30):
            ball("blossom", x + random.uniform(-0.3, 0.3), y + random.uniform(-0.3, 0.3), 2.45 + random.uniform(0, 0.25), 0.028)
    for k in range(14):
        leaves(-1.35, 0.95, 0.3 + k * 0.15, 0.13, 30, 0.07, "leaf2")


def gazebo():
    lathe("pine", 0, 0, 0, [(1.55, 0), (1.55, 0.14)], 8, False)
    for i in range(8):
        a = (i + 0.0) * math.tau / 8
        x, y = math.cos(a) * 1.4, math.sin(a) * 1.4
        lathe("white", x, y, 0.14, [(0.07, 0), (0.05, 0.1), (0.045, 2.1), (0.07, 2.2)], 12)
        b = a + math.tau / 8
        if i != 5:
            for z in (0.4, 0.85):
                tube("white", [(x, y, z), (math.cos(b) * 1.4, math.sin(b) * 1.4, z)], 0.028)
    lathe("white", 0, 0, 2.34, [(1.52, 0), (1.52, 0.1)], 8, False)
    lathe("teal", 0, 0, 2.44, [(1.78, 0), (0.9, 0.5), (0.16, 0.82)], 8, False)
    ball("brass", 0, 0, 3.36, 0.09)


def mailbox():
    box("walnut", 0, 0, 0, 0.09, 0.09, 1.0, 0.01)
    box("navy", 0, -0.02, 1.0, 0.24, 0.44, 0.14, 0.01)
    cyl("navy", 0, -0.02, 1.02, 0.12, 0.44, turn=(math.pi / 2, 0, 0), sides=28)
    box("red", 0.135, 0.02, 1.1, 0.012, 0.03, 0.22, 0.003)
    box("red", 0.135, -0.03, 1.28, 0.012, 0.11, 0.07, 0.003)


def wheel(x, y, z, r):
    tube("rubber", [(x + math.cos(a / 32 * math.tau) * r, y, z + math.sin(a / 32 * math.tau) * r) for a in range(33)], 0.028)
    for i in range(10):
        a = i * math.tau / 10
        tube("chrome", [(x, y, z), (x + math.cos(a) * r, y, z + math.sin(a) * r)], 0.003, 5)


def bicycle():
    wheel(-0.55, 0, 0.34, 0.31)
    wheel(0.55, 0, 0.34, 0.31)
    for a, b in (((-0.55, 0.34), (-0.05, 0.3)), ((-0.05, 0.3), (-0.2, 0.75)), ((-0.55, 0.34), (-0.2, 0.75)), ((-0.05, 0.3), (0.38, 0.72)),
                 ((-0.2, 0.75), (0.38, 0.72)), ((0.55, 0.34), (0.36, 0.86))):
        tube("teal", [(a[0], 0, a[1]), (b[0], 0, b[1])], 0.022)
    tube("chrome", [(0.36, -0.22, 0.92), (0.36, 0, 0.86), (0.36, 0.22, 0.92)], 0.014)
    cushion("leather_tan", -0.22, 0, 0.78, 0.22, 0.11, 0.06, 0.4)
    box("wicker", 0.62, 0, 0.68, 0.22, 0.28, 0.17, 0.02)
    for i in range(6):
        ball(random.choice(["pink", "yellow", "white"]), 0.62 + random.uniform(-0.08, 0.08), random.uniform(-0.1, 0.1), 0.87, 0.035)
    tube("black", [(-0.05, -0.1, 0.3), (-0.05, 0.1, 0.3)], 0.012)


def car(paint_mat):
    cushion(paint_mat, 0, 0, 0.26, 1.75, 3.7, 0.55, 0.05)
    cushion(paint_mat, 0, 0.3, 0.72, 1.6, 2.0, 0.62, 0.2)
    cushion("screen", 0, 0.3, 0.86, 1.625, 1.7, 0.36, 0.1)
    cushion("screen", 0, 0.3, 0.86, 1.4, 2.02, 0.36, 0.1)
    for x in (-0.8, 0.8):
        for y in (-1.25, 1.2):
            cyl("rubber", x, y, 0.0, 0.34, 0.26, turn=(0, math.pi / 2, 0), sides=32)
            cyl("chrome", x * 1.02, y, 0.15, 0.19, 0.27, turn=(0, math.pi / 2, 0), sides=24)
    for x in (-0.56, 0.56):
        ball("bulb", x, -1.82, 0.62, 0.13, 0.04, 0.07)
        box("red", x, 1.84, 0.6, 0.3, 0.03, 0.09, 0.01)
    box("chrome", 0, -1.85, 0.4, 0.8, 0.04, 0.1, 0.02)
    for x in (-0.92, 0.92):
        cushion(paint_mat, x, -0.55, 0.85, 0.16, 0.1, 0.1, 0.3)


def gnome():
    lathe("denim", 0, 0, 0, [(0.085, 0), (0.095, 0.1), (0.06, 0.2)])
    ball("blush", 0, -0.01, 0.245, 0.06)
    lathe("white", 0, -0.035, 0.12, [(0.008, 0), (0.06, 0.08), (0.04, 0.13)], 16)
    ball("pink", 0, -0.068, 0.25, 0.02)
    lathe("red", 0, 0.008, 0.27, [(0.072, 0), (0.04, 0.09), (0.004, 0.22)])
    for s in (-1, 1):
        ball("walnut", s * 0.045, -0.06, 0.018, 0.035, 0.05, 0.025)


def flamingo():
    tube("black", [(0.02, 0, 0), (0.02, 0, 0.4)], 0.009)
    tube("black", [(-0.04, 0, 0), (-0.04, 0.04, 0.2), (0.0, 0, 0.4)], 0.009)
    ball("blossom", 0, 0, 0.47, 0.17, 0.09, 0.1)
    tube("blossom", [(-0.12, 0, 0.5), (-0.2, 0, 0.62), (-0.13, 0, 0.74), (-0.17, 0, 0.82)], 0.026)
    ball("blossom", -0.18, 0, 0.83, 0.045)
    tube("black", [(-0.21, 0, 0.83), (-0.27, 0, 0.79)], 0.014)


def deck_tile():
    for i in range(5):
        box("pine", 0, -0.32 + i * 0.16, 0, 0.8, 0.15, 0.035, 0.004)


def lawn_path():
    for x, y, r in ((-0.18, -0.2, 0.21), (0.19, 0.0, 0.17), (-0.1, 0.24, 0.16)):
        lathe("slate", x, y, 0, [(r, 0), (r - 0.012, 0.04)], 9, False)


def picnic_table():
    for y in (-0.62, 0.62):
        box("pine", 0, y, 0.42, 1.6, 0.26, 0.045, 0.01)
    box("pine", 0, 0, 0.73, 1.6, 0.75, 0.05, 0.012)
    for x in (-0.6, 0.6):
        for s in (-1, 1):
            tube("walnut", [(x, s * 0.7, 0), (x, s * 0.2, 0.73)], 0.035)
        box("walnut", x, 0, 0.37, 0.08, 1.45, 0.05)
    box("red", 0, 0, 0.781, 0.6, 0.76, 0.006, 0.001)


def lantern_post():
    lathe("black", 0, 0, 0, [(0.07, 0), (0.025, 0.06), (0.022, 0.5)])
    box("black", 0, 0, 0.5, 0.16, 0.16, 0.02)
    box("shade", 0, 0, 0.52, 0.11, 0.11, 0.17, 0.008)
    for x in (-0.06, 0.06):
        for y in (-0.06, 0.06):
            box("black", x, y, 0.52, 0.014, 0.014, 0.17, 0.002)
    lathe("black", 0, 0, 0.69, [(0.11, 0), (0.02, 0.09)], 4, False)


def dog_house():
    box("cream", 0, 0.02, 0, 0.8, 0.9, 0.55, 0.012)
    for s in (-1, 1):
        box("red", s * 0.22, 0.02, 0.69, 0.6, 1.02, 0.045, 0.006, (0, s * 0.62, 0))
    ball("black", 0, -0.43, 0.22, 0.19, 0.02, 0.26)
    box("walnut", 0, -0.45, 0.53, 0.26, 0.02, 0.09, 0.004)
    lathe("sky", 0.28, -0.55, 0, [(0.09, 0), (0.07, 0.06)])


O, G = "Outdoor", "Garden"

CATALOG = [
    item("pine_tree", "Pine tree", G, (4, 4), 160, pine_tree, outdoor=True),
    item("blossom_tree", "Cherry blossom", G, (4, 4), 240, round_tree, ("blossom", "blossom"), outdoor=True),
    item("autumn_tree", "Autumn maple", G, (4, 4), 220, round_tree, ("autumn", "autumn"), outdoor=True),
    item("birch_tree", "Birch", G, (3, 3), 190, birch, outdoor=True),
    item("shrub", "Shrub", G, (2, 2), 30, shrub, ("leaf", ""), outdoor=True),
    item("rose_bush", "Rose bush", G, (2, 2), 45, shrub, ("leaf", "red"), outdoor=True),
    item("hydrangea", "Hydrangea", G, (2, 2), 50, shrub, ("leaf2", "sky"), outdoor=True),
    item("topiary", "Topiary", G, (1, 1), 75, topiary, outdoor=True, sound=CERAMIC),
    item("grass_clump", "Ornamental grass", G, (1, 1), 22, grass_clump, outdoor=True),
    item("lavender", "Lavender", G, (1, 1), 20, lavender, outdoor=True),
    item("sunflowers", "Sunflowers", G, (2, 1), 26, sunflowers, outdoor=True),
    item("vegetable_bed", "Vegetable bed", G, (5, 3), 130, vegetable_bed, (2.0, 1.2), outdoor=True),
    item("boulders", "Boulders", G, (3, 2), 55, boulders, outdoor=True, sound=STONE),

    item("pond", "Lily pond", O, (6, 4), 480, pond, outdoor=True, sound=STONE),
    item("bird_bath", "Bird bath", O, (2, 2), 95, bird_bath, outdoor=True, sound=STONE),
    item("patio_set", "Patio set with umbrella", O, (6, 5), 520, patio_set, outdoor=True, sound=METAL, surfaces=[top(0.755, 0.6, 0.6)]),
    item("lounger", "Sun lounger", O, (2, 5), 190, lounger, outdoor=True),
    item("hammock", "Hammock", O, (7, 2), 170, hammock, outdoor=True, sound=FABRIC),
    item("bbq", "Barbecue", O, (4, 2), 340, bbq, outdoor=True, sound=METAL),
    item("fire_pit", "Fire pit", O, (3, 3), 210, fire_pit, outdoor=True, sound=STONE, light=(1.8, (0, 0.55, 0))),
    item("pool", "Swimming pool", O, (8, 5), 3800, pool, outdoor=True, sound=STONE),
    item("hot_tub", "Hot tub", O, (5, 5), 2400, hot_tub, outdoor=True, sound=CERAMIC, light=(0.5, (0, 0.95, 0))),
    item("swing", "Garden swing", O, (6, 3), 310, swing, outdoor=True),
    item("pergola", "Pergola", O, (7, 5), 640, pergola, outdoor=True),
    item("gazebo", "Gazebo", O, (9, 9), 1600, gazebo, outdoor=True),
    item("picnic_table", "Picnic table", O, (4, 4), 180, picnic_table, outdoor=True, surfaces=[top(0.787, 1.5, 0.7)]),
    item("dog_house", "Dog house", O, (3, 3), 120, dog_house, outdoor=True),
    item("mailbox", "Mailbox", O, (1, 1), 60, mailbox, outdoor=True, sound=METAL),
    item("bicycle", "Bicycle", O, (4, 1), 240, bicycle, outdoor=True, sound=METAL),
    item("car", "Little red car", O, (5, 10), 8000, car, ("red",), outdoor=True, sound=METAL),
    item("blue_car", "Little blue car", O, (5, 10), 8000, car, ("glaze_blue",), outdoor=True, sound=METAL),
    item("garden_gnome", "Garden gnome", O, (1, 1), 14, gnome, outdoor=True, sound=CERAMIC),
    item("flamingo", "Lawn flamingo", O, (1, 1), 10, flamingo, outdoor=True),
    item("lantern_post", "Garden lantern", O, (1, 1), 45, lantern_post, outdoor=True, sound=METAL, light=(0.9, (0, 0.6, 0))),
    item("deck_tile", "Deck tile", O, (2, 2), 18, deck_tile, outdoor=True, flat=True),
    item("stepping_stones", "Stepping stones", O, (2, 2), 14, lawn_path, outdoor=True, flat=True, sound=STONE),
]
