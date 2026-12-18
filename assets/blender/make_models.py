# Builds every catalog model in Blender and writes its item file for the game.
# Run from the project folder:
#   blender --background --python assets/blender/make_models.py
import math
import os
import random
import sys

import bpy
from mathutils import Vector

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import make_textures
import set_decor
import set_extra
import set_home
import set_build
import set_outdoor
from kit import *


# ---------------------------------------------------------------- furniture

def sofa(w, d, fabric, seats):
    legs(w, d, 0.1, "walnut", 0.035)
    box(fabric, 0, 0, 0.1, w, d, 0.2, 0.05)
    box(fabric, 0, d / 2 - 0.12, 0.28, w, 0.24, 0.55, 0.09)
    for s in (-1, 1):
        box(fabric, s * (w / 2 - 0.1), -0.03, 0.28, 0.2, d - 0.06, 0.34, 0.09)
    inner = w - 0.4
    for i in range(seats):
        x = -inner / 2 + inner / seats * (i + 0.5)
        box(fabric, x, -0.12, 0.3, inner / seats - 0.012, d - 0.26, 0.17, 0.07)
        box(fabric, x, d / 2 - 0.29, 0.44, inner / seats - 0.02, 0.2, 0.4, 0.09, (math.radians(-10), 0, 0))
    box("mustard", -inner / 2 + 0.2, d / 2 - 0.44, 0.47, 0.34, 0.12, 0.32, 0.055, (math.radians(-18), 0, 0.2))
    if seats > 1:
        box("cream", inner / 2 - 0.2, d / 2 - 0.44, 0.47, 0.34, 0.12, 0.32, 0.055, (math.radians(-18), 0, -0.2))


def bed(w, d, cover):
    legs(w, d, 0.12, "walnut", 0.04)
    box("oak", 0, 0, 0.12, w, d, 0.16, 0.02)
    box("oak", 0, d / 2 - 0.04, 0.12, w, 0.09, 0.9, 0.035)
    box("white", 0, -0.02, 0.28, w - 0.08, d - 0.12, 0.2, 0.08)
    box(cover, 0, -0.27, 0.34, w - 0.04, d - 0.6, 0.17, 0.075)
    box("cream", 0, d / 2 - 0.62, 0.45, w - 0.035, 0.22, 0.07, 0.03)
    box("mustard", 0, -d / 2 + 0.36, 0.49, w - 0.02, 0.34, 0.04, 0.018)
    pillows = 2 if w > 1.2 else 1
    for i in range(pillows):
        x = 0 if pillows == 1 else (i - 0.5) * w * 0.47
        box("white", x, d / 2 - 0.28, 0.46, min(0.62, w / pillows - 0.14), 0.34, 0.15, 0.072,
            (math.radians(12), 0, random.uniform(-0.05, 0.05)))


def bookshelf(w, d, h):
    box("walnut", 0, d / 2 - 0.015, 0, w, 0.03, h)
    for s in (-1, 1):
        box("walnut", s * (w / 2 - 0.018), 0, 0, 0.036, d, h)
    shelves = 5
    for i in range(shelves):
        z = i * (h - 0.04) / (shelves - 1)
        box("walnut", 0, 0, z, w, d, 0.036)
        if i == shelves - 1:
            break
        x = -w / 2 + 0.07
        while x < w / 2 - 0.12:
            if random.random() < 0.15:
                x += random.uniform(0.08, 0.2)
                continue
            t, tall = random.uniform(0.025, 0.055), random.uniform(0.18, 0.3)
            color = random.choice(["teal", "rust", "cream", "navy", "sage", "mustard", "white"])
            box(color, x, -0.01, z + 0.036, t, d * random.uniform(0.6, 0.75), tall, 0.004)
            x += t + 0.004


def wardrobe(w, d, h):
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe("walnut", sx * (w / 2 - 0.07), sy * (d / 2 - 0.07), 0, [(0.022, 0), (0.045, 0.1)], 16)
    box("oak", 0, 0, 0.1, w, d, h - 0.18, 0.012)
    box("walnut", 0, -0.01, h - 0.09, w + 0.09, d + 0.07, 0.045, 0.012)
    box("walnut", 0, -0.01, h - 0.045, w + 0.04, d + 0.03, 0.045, 0.018)
    box("walnut", 0, -0.005, 0.1, w + 0.03, d + 0.02, 0.05, 0.012)
    leaf = (w - 0.07) / 2
    for s in (-1, 1):
        x = s * (leaf / 2 + 0.004)
        box("oak", x, -d / 2 - 0.006, 0.46, leaf, 0.03, h - 0.6, 0.008)
        for z, tall in ((0.53, 0.52), (1.14, h - 1.36)):
            box("oak", x, -d / 2 - 0.024, z, leaf - 0.15, 0.018, tall, 0.022)
        ball("brass", s * 0.055, -d / 2 - 0.05, 1.08, 0.022)
        box("brass", s * 0.055, -d / 2 - 0.03, 1.05, 0.026, 0.012, 0.075, 0.004)
    box("oak", 0, -d / 2 - 0.008, 0.18, w - 0.07, 0.03, 0.25, 0.008)
    handle(0, -d / 2 - 0.036, 0.29)


# ---------------------------------------------------------------- kitchen and bath

def counter(w, d, corner=False):
    cabinet(w, d, 0.86, "sage", 1, max(1, round(w / 0.45)), 0.1, "marble")


def island(w, d):
    cabinet(w, d * 0.75, 0.86, "navy", 1, 3, 0.1)
    box("marble", 0, -0.03, 0.86, w + 0.06, d + 0.04, 0.05, 0.012)


def fridge():
    box("black", 0, 0.02, 0, 0.72, 0.64, 0.06, 0.008)
    box("steel", 0, 0.02, 0.05, 0.77, 0.68, 1.8, 0.02)
    for s in (-1, 1):
        box("steel", s * 0.192, -0.345, 0.66, 0.376, 0.06, 1.17, 0.022)
        tube("chrome", [(s * 0.04, -0.38, 0.86), (s * 0.04, -0.425, 0.92), (s * 0.04, -0.425, 1.56), (s * 0.04, -0.38, 1.62)], 0.014)
    box("steel", 0, -0.345, 0.09, 0.76, 0.06, 0.55, 0.022)
    tube("chrome", [(-0.27, -0.38, 0.55), (-0.23, -0.425, 0.55), (0.23, -0.425, 0.55), (0.27, -0.38, 0.55)], 0.014)
    box("black", -0.2, -0.378, 1.08, 0.2, 0.012, 0.32, 0.012)
    box("screen_on", -0.2, -0.386, 1.32, 0.13, 0.006, 0.05, 0.002)
    box("chrome", -0.2, -0.39, 1.09, 0.14, 0.03, 0.018, 0.004)
    for x, z, c in ((0.14, 1.5, "yellow"), (0.27, 1.36, "red"), (0.18, 1.18, "sky")):
        box(c, x, -0.378, z, 0.06, 0.012, 0.06, 0.004, (0, 0.2, 0))
    box("paper", 0.22, -0.379, 1.44, 0.12, 0.006, 0.16, 0.001, (0, -0.08, 0))


def stove():
    box("steel", 0, 0, 0, 0.76, 0.62, 0.88, 0.015)
    box("black", 0, 0, 0.88, 0.76, 0.62, 0.02, 0.004)
    for x in (-0.19, 0.19):
        for y in (-0.14, 0.15):
            cyl("steel", x, y, 0.9, 0.11, 0.008)
            cyl("black", x, y, 0.903, 0.085, 0.01)
    box("screen", 0, -0.315, 0.18, 0.6, 0.015, 0.42, 0.006)
    box("black", 0, -0.35, 0.66, 0.6, 0.03, 0.025, 0.01)
    for i in range(5):
        cyl("black", -0.26 + i * 0.13, -0.31, 0.76, 0.026, 0.035, turn=(math.pi / 2, 0, 0))


def faucet(y, z):
    cyl("steel", 0, y, z, 0.018, 0.24)
    box("steel", 0, y - 0.07, z + 0.22, 0.03, 0.17, 0.025, 0.012)


def sink_counter(w, d):
    cabinet(w, d, 0.86, "sage", 1, 2, 0.1, "marble")
    box("steel", 0, -0.04, 0.895, 0.5, 0.36, 0.008, 0.02)
    box("screen", 0, -0.04, 0.9, 0.42, 0.28, 0.006, 0.02)
    faucet(0.2, 0.9)


def upper_cabinet(w, d):
    cabinet(w, d, 0.72, "sage", 1, 2, 0.0)


def toilet():
    box("ceramic", 0, 0.2, 0.0, 0.34, 0.2, 0.4, 0.07)
    box("ceramic", 0, 0.24, 0.4, 0.42, 0.18, 0.36, 0.04)
    cyl("ceramic", 0, -0.06, 0.0, 0.13, 0.34, 0.19)
    ball("ceramic", 0, -0.06, 0.36, 0.2, 0.25, 0.08)
    ball("white", 0, -0.07, 0.43, 0.19, 0.23, 0.025)
    cyl("steel", 0, 0.24, 0.76, 0.03, 0.015)


def vanity(w, d):
    cabinet(w, d, 0.8, "oak", 2, 2, 0.1, "marble")
    cyl("ceramic", 0, -0.04, 0.84, 0.17, 0.11, 0.21)
    cyl("water", 0, -0.04, 0.948, 0.18, 0.004)
    faucet(0.19, 0.84)


def bathtub(w, d):
    box("ceramic", 0, 0, 0.05, w, d, 0.5, 0.2)
    box("water", 0, 0, 0.53, w - 0.18, d - 0.18, 0.024, 0.012)
    for s in (-1, 1):
        for t in (-1, 1):
            ball("brass", s * (w / 2 - 0.18), t * (d / 2 - 0.14), 0.05, 0.05)
    cyl("brass", w / 2 - 0.08, 0, 0.55, 0.02, 0.2)
    box("brass", w / 2 - 0.15, 0, 0.73, 0.16, 0.03, 0.03, 0.012)


def shower(w, d):
    box("ceramic", 0, 0, 0, w, d, 0.09, 0.025)
    for y in (-d / 2 + 0.012,):
        box("glass", 0.0, y, 0.09, w - 0.03, 0.014, 1.9, 0.002)
    box("glass", -w / 2 + 0.012, 0, 0.09, 0.014, d - 0.03, 1.9, 0.002)
    for x in (-w / 2 + 0.015, w / 2 - 0.015):
        box("steel", x, -d / 2 + 0.015, 0.09, 0.028, 0.028, 1.92)
    box("steel", w / 2 - 0.05, d / 2 - 0.05, 0.09, 0.025, 0.025, 2.0)
    cyl("steel", w / 2 - 0.18, d / 2 - 0.18, 2.03, 0.11, 0.025)
    cyl("black", 0, 0, 0.09, 0.05, 0.005)


def mirror():
    box("brass", 0, 0, 0, 0.62, 0.035, 0.82, 0.09)
    box("black", 0, -0.016, 0.022, 0.576, 0.008, 0.776, 0.08)
    box("chrome", 0, -0.022, 0.03, 0.56, 0.008, 0.76, 0.075)


# ---------------------------------------------------------------- doors and windows
# Origin in the middle of the wall, at the bottom of the hole. Width matches the hole.

def frame(w, h, mat="white", t=0.07, depth=0.22, sill=False):
    for s in (-1, 1):
        box(mat, s * (w / 2 - t / 2), 0, 0, t, depth, h, 0.01)
    box(mat, 0, 0, h - t, w, depth, t, 0.01)
    if sill:
        box(mat, 0, 0, 0, w + 0.08, depth + 0.08, 0.05, 0.012)


def door_leaf(x, w, h, mat="teal", knob=1):
    """A door with a proper border, raised panels, a knob on a back plate and hinges."""
    box(mat, x, 0, 0.0, w, 0.04, h, 0.004)
    rail = 0.11
    for y in (-0.028, 0.028):
        for s in (-1, 1):
            box(mat, x + s * (w / 2 - rail / 2), y, 0, rail, 0.02, h, 0.006)
        for z, tall in ((0, 0.19), (0.9, 0.13), (h - 0.12, 0.12)):
            box(mat, x, y, z, w - rail * 2, 0.02, tall, 0.006)
        for z, tall in ((0.23, 0.63), (1.07, h - 1.23)):
            for s in (-1, 1):
                wide = (w - rail * 2 - 0.07) / 2
                box(mat, x + s * (wide / 2 + 0.018), y * 0.85, z, wide, 0.02, tall, 0.018)
    for y in (-0.047, 0.047):
        box("brass", x + knob * (w / 2 - 0.065), y * 0.9, 0.93, 0.045, 0.012, 0.19, 0.006)
        ball("brass", x + knob * (w / 2 - 0.065), y * 1.6, 1.03, 0.032)
    for z in (0.22, h / 2, h - 0.25):
        box("brass", x - knob * (w / 2 - 0.004), 0, z, 0.012, 0.07, 0.11, 0.003)


def door(w, h):
    frame(w, h)
    door_leaf(0, w - 0.14, h - 0.07)


def glass_door(w, h):
    frame(w, h, "black", 0.06, 0.2)
    wide, tall = w - 0.12, h - 0.065
    for s in (-1, 1):
        box("black", s * (wide / 2 - 0.035), 0, 0.0, 0.07, 0.045, tall, 0.006)
    box("black", 0, 0, 0.0, wide, 0.045, 0.1, 0.006)
    box("black", 0, 0, tall - 0.07, wide, 0.045, 0.07, 0.006)
    box("black", 0, 0, 0.95, wide - 0.1, 0.04, 0.04, 0.004)
    box("glass", 0, 0, 0.1, wide - 0.14, 0.012, tall - 0.17, 0.002)
    for s in (-1, 1):
        box("steel", wide / 2 - 0.1, s * 0.05, 0.8, 0.022, 0.02, 0.42, 0.006)
        for z in (0.82, 1.16):
            box("steel", wide / 2 - 0.1, s * 0.03, z, 0.02, 0.04, 0.02, 0.004)
    for z in (0.25, h / 2, h - 0.3):
        box("black", -wide / 2 + 0.005, 0, z, 0.012, 0.07, 0.11, 0.003)


def garage_door(w, h):
    frame(w, h)
    wide = w - 0.14
    rows = 5
    tall = (h - 0.07) / rows
    for i in range(rows):
        box("white", 0, 0, i * tall, wide, 0.05, tall - 0.012, 0.012)
        for j in (-1, 1):
            box("white", j * wide / 4, -0.028, i * tall + 0.07, wide / 2 - 0.16, 0.014, tall - 0.15, 0.008)
    for j in (-1, 1):
        box("glass", j * wide / 4, -0.04, (rows - 1) * tall + 0.09, wide / 2 - 0.3, 0.012, tall - 0.2, 0.004)
    box("black", 0, -0.045, 0.75, 0.22, 0.02, 0.035, 0.006)


def fence_gate(w):
    for i in range(6):
        x = -w / 2 + 0.14 + i * (w - 0.28) / 5
        box("white", x, 0, 0.1, 0.085, 0.035, 0.74 + 0.16 * math.sin(math.pi * i / 5), 0.012)
    for z in (0.3, 0.72):
        box("white", 0, 0.028, z, w - 0.14, 0.03, 0.07, 0.006)
    box("black", w / 2 - 0.17, -0.03, 0.62, 0.12, 0.018, 0.03, 0.004)


def stairs(w, d, h):
    steps = 14
    run = d / steps
    rise = h / steps
    for i in range(steps):
        y = d / 2 - (i + 0.5) * run
        box("white", 0, y, 0, w - 0.14, run, (i + 1) * rise - 0.045, 0.004)
        box("oak", 0, y + 0.015, (i + 1) * rise - 0.045, w - 0.08, run + 0.03, 0.045, 0.008)
    for s in (-1, 1):
        x = s * (w / 2 - 0.04)
        for i in range(0, steps, 2):
            y = d / 2 - (i + 0.5) * run
            box("white", x, y, (i + 1) * rise, 0.035, 0.035, 0.9, 0.006)
        tube("walnut", [(x, d / 2, rise + 0.9), (x, -d / 2 + run, h + 0.9)], 0.033)


def double_door(w, h):
    frame(w, h)
    leaf = (w - 0.14) / 2
    door_leaf(-leaf / 2, leaf - 0.006, h - 0.07, "walnut", 1)
    door_leaf(leaf / 2, leaf - 0.006, h - 0.07, "walnut", -1)


def archway(w, h):
    radius = w / 2 - 0.08
    spring = h - radius - 0.08
    n = 28
    for s in (-1, 1):
        box("white", s * (w / 2 - 0.05), 0, 0, 0.1, 0.24, spring, 0.012)
        box("stone", s * (w / 2 - 0.05), 0, 0, 0.13, 0.27, 0.12, 0.012)
        box("stone", s * (w / 2 - 0.05), 0, spring - 0.07, 0.14, 0.28, 0.07, 0.012)
    # One smooth curved band, so there are no steps in the arch.
    verts, faces = [], []
    for i in range(n + 1):
        a = math.pi * i / n
        for r in (radius, radius + 0.1):
            for y in (-0.12, 0.12):
                verts.append((math.cos(a) * r, y, spring + math.sin(a) * r))
    for i in range(n):
        k = i * 4
        for a, b in ((0, 1), (3, 2), (1, 3), (2, 0)):
            faces.append((k + a, k + b, k + b + 4, k + a + 4))
    mesh_part("white", verts, faces, False)
    box("stone", 0, 0, h - 0.13, 0.13, 0.28, 0.15, 0.02)


def window(w, h, panes):
    frame(w, h, "white", 0.06, 0.22, True)
    box("white", 0, 0, 0.05, w - 0.1, 0.07, 0.05)
    box("glass", 0, 0, 0.06, w - 0.1, 0.014, h - 0.1, 0.002)
    for i in range(1, panes):
        box("white", -w / 2 + w / panes * i, 0, 0.05, 0.035, 0.05, h - 0.1)
    box("white", 0, 0, h * 0.62, w - 0.1, 0.045, 0.028)


def sliding_door(w, h):
    frame(w, h, "black", 0.05, 0.2)
    box("black", 0, 0, 0, w, 0.2, 0.035)
    for s in (-1, 1):
        x = s * (w / 4 - 0.015)
        box("glass", x, s * 0.025, 0.05, w / 2 - 0.07, 0.012, h - 0.12, 0.002)
        for dx in (-1, 1):
            box("black", x + dx * (w / 4 - 0.04), s * 0.025, 0.035, 0.035, 0.035, h - 0.09)
        box("steel", s * 0.06, s * 0.06, 0.9, 0.02, 0.02, 0.3)


# ---------------------------------------------------------------- lights, plants, decor

def floor_lamp():
    cyl("black", 0, 0, 0, 0.17, 0.025)
    cyl("brass", 0, 0, 0.02, 0.014, 1.45)
    cyl("shade", 0, 0, 1.32, 0.22, 0.3, 0.14)


def table_lamp():
    ball("terracotta", 0, 0, 0.12, 0.1, 0.1, 0.12)
    cyl("brass", 0, 0, 0.22, 0.012, 0.1)
    cyl("shade", 0, 0, 0.28, 0.15, 0.2, 0.09)


def wall_sconce():
    box("brass", 0, 0.05, 0.05, 0.09, 0.025, 0.18, 0.01)
    box("brass", 0, 0.0, 0.12, 0.025, 0.1, 0.02)
    cyl("shade", 0, -0.04, 0.1, 0.085, 0.14, 0.06)


def ceiling_light():
    cyl("black", 0, 0, 0.42, 0.008, 0.35)
    cyl("brass", 0, 0, 0.4, 0.04, 0.04)
    cyl("black", 0, 0, 0.18, 0.26, 0.24, 0.07)
    ball("shade", 0, 0, 0.2, 0.09)


def plant_small():
    pot(0.09, 0.13, "white")
    leaves(0, 0, 0.24, 0.12, 110, 0.055, "leaf2")


def plant_medium():
    pot(0.17, 0.3)
    cyl("walnut", 0, 0, 0.3, 0.018, 0.3)
    leaves(0, 0, 0.72, 0.28, 260, 0.11)


def plant_large():
    pot(0.24, 0.42, "cream")
    cyl("walnut", 0, 0, 0.4, 0.035, 0.9, 0.022)
    for x, y, z, r in ((0, 0, 1.55, 0.36), (0.18, 0.05, 1.22, 0.24), (-0.17, -0.08, 1.33, 0.25)):
        leaves(x, y, z, r, 240, 0.14)


def hanging_plant():
    cyl("black", 0, 0, 0.5, 0.004, 0.6)
    pot(0.13, 0.16, "white")
    leaves(0, 0, 0.19, 0.2, 180, 0.07, "leaf2")
    for i in range(7):
        a = i * math.tau / 7
        for j in range(6):
            leaves(math.cos(a) * (0.14 + j * 0.006), math.sin(a) * (0.14 + j * 0.006),
                   0.12 - j * 0.085, 0.035, 9, 0.05, "leaf2")


def rug(w, d, main, border):
    box(border, 0, 0, 0.002, w, d, 0.014, 0.004)
    box(main, 0, 0, 0.004, w - 0.18, d - 0.18, 0.016, 0.004)
    box(border, 0, 0, 0.006, w - 0.42, d - 0.42, 0.017, 0.004)
    box(main, 0, 0, 0.008, w - 0.5, d - 0.5, 0.018, 0.004)


def wall_art(w, h):
    box("walnut", 0, 0, 0, w, 0.04, h, 0.008)
    box("white", 0, -0.022, 0.035, w - 0.07, 0.006, h - 0.07, 0.001)
    box("navy", -w * 0.1, -0.027, h * 0.18, w * 0.38, 0.004, h * 0.42, 0.001)
    box("rust", w * 0.16, -0.03, h * 0.35, w * 0.3, 0.004, h * 0.45, 0.001)
    cyl("mustard", -w * 0.08, -0.033, h * 0.62 - w * 0.13, w * 0.13, 0.004, turn=(math.pi / 2, 0, 0))


def curtains():
    box("brass", 0, 0.0, 2.32, 1.62, 0.025, 0.025, 0.01)
    for s in (-1, 1):
        ball("brass", s * 0.83, 0, 2.333, 0.03)
        for i in range(6):
            cyl("cream", s * (0.42 + i * 0.065), 0.015 * (i % 2), 0.02, 0.05, 2.3, 0.035, sides=12)


# ---------------------------------------------------------------- small props

def books():
    z = 0
    for color in ("teal", "rust", "cream"):
        turn = (0, 0, random.uniform(-0.25, 0.25))
        box(color, 0, 0, z, 0.26, 0.19, 0.038, 0.004, turn)
        box("white", 0.006, 0, z + 0.006, 0.252, 0.18, 0.026, 0.002, turn)
        z += 0.04


def cup():
    cyl("ceramic", 0, 0, 0, 0.038, 0.09, 0.046)
    cyl("walnut", 0, 0, 0.082, 0.04, 0.01)
    for z, x in ((0.025, 0.055), (0.065, 0.058)):
        box("ceramic", x, 0, z, 0.03, 0.012, 0.012, 0.005)
    box("ceramic", 0.072, 0, 0.025, 0.012, 0.012, 0.052, 0.005)


def plates():
    for i in range(4):
        lathe("ceramic", -0.03, 0.02, i * 0.016, [(0.055, 0), (0.09, 0.006), (0.135, 0.022), (0.128, 0.024), (0.088, 0.012)], 36)
    lathe("glaze_blue", -0.03, 0.02, 0.066, [(0.04, 0), (0.07, 0.02), (0.095, 0.065), (0.085, 0.065), (0.06, 0.02)], 32)
    for x, c in ((0.13, "chrome"), (0.165, "chrome")):
        tube(c, [(x, -0.1, 0.006), (x, 0.06, 0.006)], 0.006, 8)
    ball("chrome", 0.13, 0.085, 0.008, 0.018, 0.032, 0.006)
    for i in (-1, 0, 1):
        tube("chrome", [(0.165 + i * 0.008, 0.055, 0.006), (0.165 + i * 0.008, 0.11, 0.008)], 0.0025, 5)
    box("sage", 0.147, -0.01, 0, 0.09, 0.21, 0.004, 0.001)


def fruit_bowl():
    cyl("walnut", 0, 0, 0, 0.08, 0.075, 0.17)
    for i in range(9):
        a = i * 2.4
        r = 0.09 if i < 6 else 0.035
        ball(random.choice(["red", "orange", "green"]), math.cos(a) * r, math.sin(a) * r,
             0.085 + (0.045 if i >= 6 else 0), 0.043)


def laptop():
    box("steel", 0, 0, 0, 0.34, 0.24, 0.016, 0.006)
    box("black", 0, -0.005, 0.016, 0.29, 0.13, 0.003, 0.001)
    box("steel", 0, 0.155, 0.008, 0.34, 0.012, 0.23, 0.005, (math.radians(-14), 0, 0))
    box("screen", 0, 0.147, 0.02, 0.31, 0.004, 0.205, 0.001, (math.radians(-14), 0, 0))


def vase():
    cyl("teal", 0, 0, 0, 0.055, 0.14, 0.085)
    cyl("teal", 0, 0, 0.14, 0.085, 0.08, 0.035)
    cyl("teal", 0, 0, 0.22, 0.035, 0.06, 0.045)
    for i in range(7):
        a = i * 2.3
        x, y = math.cos(a) * 0.07, math.sin(a) * 0.07
        z = 0.42 + random.uniform(-0.05, 0.07)
        cyl("leaf2", x / 2, y / 2, 0.26, 0.004, z - 0.25, turn=(-y * 3, x * 3, 0), sides=6)
        ball(random.choice(["pink", "mustard", "white"]), x, y, z, 0.033, 0.033, 0.02)


def candles():
    cyl("brass", 0, 0, 0, 0.11, 0.012)
    for x, y, h in ((-0.05, 0.0, 0.16), (0.035, 0.04, 0.11), (0.03, -0.045, 0.07)):
        cyl("cream", x, y, 0.012, 0.028, h)
        ball("flame", x, y, 0.012 + h + 0.022, 0.008, 0.008, 0.02)


def pillows():
    box("mustard", -0.05, 0.02, 0, 0.36, 0.34, 0.12, 0.058, (0, 0, 0.2))
    box("teal", 0.05, -0.02, 0.1, 0.32, 0.3, 0.11, 0.053, (0, 0, -0.25))


def throw_blanket():
    for i in range(3):
        box("rust", 0, 0, i * 0.028, 0.48 - i * 0.02, 0.34 - i * 0.015, 0.03, 0.014)
    for i in range(14):
        box("cream", -0.22 + i * 0.034, -0.18, 0.004, 0.008, 0.05, 0.006, 0.002)


def bottles():
    for x, y, h, color in ((-0.07, 0, 0.24, "leaf"), (0.04, 0.04, 0.2, "walnut"), (0.06, -0.06, 0.17, "glass")):
        cyl(color, x, y, 0, 0.038, h * 0.7)
        cyl(color, x, y, h * 0.7, 0.038, h * 0.15, 0.014)
        cyl(color, x, y, h * 0.85, 0.014, h * 0.25)


def toaster():
    box("steel", 0, 0, 0.01, 0.3, 0.18, 0.19, 0.06)
    for y in (-0.035, 0.035):
        box("black", 0, y, 0.195, 0.2, 0.03, 0.008, 0.003)
        box("oak", 0, y, 0.17, 0.14, 0.02, 0.08, 0.01)
    box("black", 0.16, 0, 0.11, 0.035, 0.05, 0.025, 0.008)


def kettle():
    cyl("black", 0, 0, 0, 0.1, 0.02)
    cyl("steel", 0, 0, 0.02, 0.095, 0.17, 0.065)
    ball("black", 0, 0, 0.21, 0.02)
    box("black", 0.115, 0, 0.07, 0.025, 0.03, 0.15, 0.01)
    box("black", 0.085, 0, 0.19, 0.08, 0.03, 0.025, 0.01)
    box("steel", -0.1, 0, 0.14, 0.07, 0.025, 0.025, 0.01, (0, 0.6, 0))


def mini_fridge():
    box("black", 0, 0, 0, 0.32, 0.32, 0.035, 0.006)
    box("white", 0, 0, 0.03, 0.38, 0.37, 0.8, 0.03)
    box("white", 0, -0.188, 0.58, 0.36, 0.012, 0.24, 0.01)
    box("white", 0, -0.188, 0.06, 0.36, 0.012, 0.5, 0.01)
    box("black", 0, -0.192, 0.555, 0.36, 0.008, 0.012, 0.002)
    box("chrome", 0.15, -0.2, 0.62, 0.014, 0.022, 0.12, 0.005)
    box("chrome", 0.15, -0.2, 0.32, 0.014, 0.022, 0.2, 0.005)
    box("steel", -0.12, -0.19, 0.72, 0.05, 0.008, 0.016, 0.003)


def microwave():
    for x, y in ((-0.17, -0.11), (0.17, -0.11), (-0.17, 0.11), (0.17, 0.11)):
        box("black", x, y, 0, 0.04, 0.04, 0.015, 0.004)
    box("steel", 0, 0, 0.015, 0.4, 0.31, 0.24, 0.02)
    box("black", -0.045, -0.158, 0.04, 0.27, 0.008, 0.19, 0.01)
    box("screen", -0.05, -0.163, 0.055, 0.22, 0.004, 0.16, 0.006)
    box("black", 0.155, -0.158, 0.04, 0.075, 0.008, 0.19, 0.008)
    box("screen_on", 0.155, -0.163, 0.17, 0.05, 0.004, 0.022, 0.002)
    for z in (0.07, 0.1, 0.13):
        box("chrome", 0.155, -0.163, z, 0.05, 0.006, 0.018, 0.003)
    box("chrome", 0.098, -0.167, 0.055, 0.012, 0.016, 0.16, 0.005)


def coffee_maker():
    box("black", 0, 0.04, 0, 0.2, 0.2, 0.03, 0.01)
    box("black", 0, 0.1, 0.03, 0.2, 0.08, 0.3, 0.02)
    box("black", 0, 0.01, 0.27, 0.2, 0.2, 0.07, 0.02)
    cyl("glass", 0, 0.0, 0.035, 0.06, 0.17)
    cyl("walnut", 0, 0.0, 0.04, 0.055, 0.06)
    box("black", 0.075, 0.0, 0.09, 0.016, 0.02, 0.1, 0.006)
    box("screen_on", 0.06, -0.088, 0.29, 0.03, 0.004, 0.014, 0.002)


def desk_fan():
    cyl("black", 0, 0, 0, 0.09, 0.025, 0.08)
    cyl("steel", 0, 0, 0.025, 0.012, 0.14)
    ball("black", 0, 0, 0.17, 0.04, 0.05, 0.04)
    pts = [(0.11 * math.cos(a * math.tau / 24), -0.05, 0.27 + 0.11 * math.sin(a * math.tau / 24)) for a in range(25)]
    tube("steel", pts, 0.004)
    tube("steel", [(0, -0.05, 0.16), (0, -0.05, 0.38)], 0.003)
    tube("steel", [(-0.11, -0.05, 0.27), (0.11, -0.05, 0.27)], 0.003)
    ball("white", 0, -0.04, 0.27, 0.014, 0.014, 0.014)
    for ang in (0.4, 2.5, 4.6):
        x, z = 0.055 * math.cos(ang), 0.055 * math.sin(ang)
        ball("sky", x, -0.04, 0.27 + z, 0.03, 0.004, 0.012)


def trash_bin():
    cyl("steel", 0, 0, 0, 0.13, 0.34, 0.145)
    cyl("black", 0, 0, 0.34, 0.15, 0.03, 0.14)
    ball("black", 0, 0, 0.375, 0.03, 0.03, 0.015)
    box("black", 0, -0.14, 0.01, 0.07, 0.04, 0.02, 0.006)


def bean_bag():
    ball("teal", 0, -0.02, 0.24, 0.36, 0.34, 0.24)
    ball("teal", 0, 0.17, 0.36, 0.3, 0.17, 0.26)
    ball("teal", 0, -0.12, 0.43, 0.2, 0.17, 0.07)
    box("navy", 0, 0.0, 0.0, 0.2, 0.2, 0.02, 0.01)


def stool():
    for x, y in ((-0.12, -0.12), (0.12, -0.12), (-0.12, 0.12), (0.12, 0.12)):
        cyl("oak", x * 1.1, y * 1.1, 0, 0.018, 0.43, 0.012, turn=(0, 0, 0))
    cyl("oak", 0, 0, 0.42, 0.17, 0.04)
    cyl("cream", 0, 0, 0.46, 0.15, 0.03, 0.13)


def picture_frames():
    for x, w, h, color, a, view in ((-0.09, 0.15, 0.2, "brass", 0.25, ("sky", "sage", "yellow")),
                                    (0.09, 0.19, 0.14, "black", -0.2, ("blush", "teal", "white"))):
        turn = (-0.12, 0, a)
        box(color, x, 0, 0, w, 0.018, h, 0.004, turn)
        box("paper", x, -0.01, 0.016, w - 0.028, 0.004, h - 0.032, 0.001, turn)
        box(view[0], x, -0.013, 0.03, w - 0.055, 0.003, h - 0.06, 0.001, turn)
        box(view[1], x, -0.015, 0.031, w - 0.057, 0.002, (h - 0.06) * 0.42, 0.001, turn)
        ball(view[2], x + 0.02, -0.016, h - 0.06, 0.018, 0.003, 0.018)
        tube("black", [(x, 0.006, h * 0.6), (x, 0.07, 0.003)], 0.005, 6)


def coffee_table():
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe("walnut", sx * 0.47, sy * 0.23, 0, [(0.018, 0), (0.026, 0.06), (0.036, 0.4)], 18)
    box("oak", 0, 0, 0.405, 1.1, 0.6, 0.045, 0.022)
    box("walnut", 0, 0, 0.36, 0.96, 0.46, 0.045, 0.008)
    box("wicker", 0, 0, 0.13, 0.94, 0.44, 0.022, 0.006)
    for x, c, a in ((-0.25, "teal", 0.1), (-0.24, "cream", -0.15)):
        box(c, x, 0, 0.152 + (c == "cream") * 0.035, 0.24, 0.17, 0.034, 0.004, (0, 0, a))
    cushion("mustard", 0.24, 0, 0.152, 0.34, 0.26, 0.07, 0.4)


def dining_table():
    w, d = 1.85, 1.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (w / 2 - 0.11), sy * (d / 2 - 0.11)
            lathe("walnut", x, y, 0, [(0.028, 0), (0.034, 0.05), (0.024, 0.09), (0.05, 0.3), (0.028, 0.55), (0.046, 0.62), (0.046, 0.63)], 20)
            box("walnut", x, y, 0.62, 0.09, 0.09, 0.1, 0.008)
    for sy in (-1, 1):
        box("walnut", 0, sy * (d / 2 - 0.11), 0.63, w - 0.31, 0.03, 0.085, 0.006)
    for sx in (-1, 1):
        box("walnut", sx * (w / 2 - 0.11), 0, 0.63, 0.03, d - 0.31, 0.085, 0.006)
    for i in range(5):
        box("oak", 0, -d / 2 + d / 10 + i * d / 5, 0.718, w, d / 5 - 0.004, 0.042, 0.009)
    box("linen", 0, 0, 0.761, 0.5, d + 0.015, 0.005, 0.001)
    for s in (-1, 1):
        box("linen", 0, s * (d / 2 + 0.008), 0.62, 0.5, 0.006, 0.145, 0.001)


def desk():
    box("white", 0, 0, 0.71, 1.45, 0.7, 0.04, 0.012)
    for s in (-1, 1):
        tube("black", [(s * 0.66, -0.29, 0.71), (s * 0.68, -0.3, 0.012), (s * 0.68, 0.3, 0.012), (s * 0.66, 0.29, 0.71)], 0.02)
    box("oak", 0.4, 0.02, 0.53, 0.52, 0.6, 0.17, 0.01)
    box("white", 0.4, -0.29, 0.545, 0.49, 0.02, 0.14, 0.006)
    handle(0.4, -0.31, 0.61)
    box("black", -0.25, 0.29, 0.56, 0.7, 0.012, 0.13, 0.004)


# ---------------------------------------------------------------- outdoor

def fence(w):
    for x in (-w / 2 + 0.05, w / 2 - 0.05):
        box("white", x, 0, 0, 0.1, 0.1, 1.05, 0.015)
        ball("white", x, 0, 1.08, 0.055)
    for z in (0.28, 0.75):
        box("white", 0, 0, z, w, 0.035, 0.08)
    count = int(w / 0.16)
    for i in range(1, count):
        box("white", -w / 2 + i * w / count, -0.025, 0.08, 0.075, 0.022, 0.86, 0.008)


def gate(w):
    for x in (-w / 2 + 0.06, w / 2 - 0.06):
        box("walnut", x, 0, 0, 0.12, 0.12, 1.2, 0.015)
        ball("brass", x, 0, 1.24, 0.06)
    for i in range(7):
        x = -w / 2 + 0.2 + i * (w - 0.4) / 6
        box("oak", x, 0, 0.08, 0.11, 0.035, 0.92 + 0.14 * math.sin(math.pi * i / 6), 0.015)
    for z in (0.25, 0.75):
        box("black", 0, -0.028, z, w - 0.25, 0.015, 0.05)


def hedge(w, d):
    """Square-ended and a little longer than its place, so hedges set side by side grow into one."""
    box("leaf", 0, 0, 0, w + 0.1, d - 0.12, 0.7, 0.02)
    count = int(w / 0.14) + 1
    for i in range(count):
        x = -w / 2 - 0.04 + i * (w + 0.08) / (count - 1)
        leaves(x, 0, 0.68, 0.17, 80, 0.07, "leaf2")
        leaves(x, -d / 2 + 0.14, 0.38, 0.14, 60, 0.06)
        leaves(x, d / 2 - 0.14, 0.38, 0.14, 60, 0.06)


def tree():
    cyl("walnut", 0, 0, 0, 0.17, 1.7, 0.09)
    for x, y, z, r in ((0, 0, 2.5, 0.85), (0.55, 0.2, 2.05, 0.55), (-0.5, -0.25, 2.2, 0.6), (0.05, 0.1, 3.15, 0.55)):
        leaves(x, y, z, r, 750, 0.16, random.choice(["leaf", "leaf2"]))


def flowers(w, d, z, count):
    for i in range(count):
        x, y = random.uniform(-w / 2, w / 2), random.uniform(-d / 2, d / 2)
        h = random.uniform(0.09, 0.2)
        cyl("leaf2", x, y, z, 0.006, h, sides=5)
        leaves(x, y, z + h * 0.4, 0.06, 8, 0.05)
        ball(random.choice(["pink", "mustard", "white", "red"]), x, y, z + h, 0.035, 0.035, 0.022)


def flower_bed(w, d):
    box("stone", 0, 0, 0, w, d, 0.1, 0.03)
    box("soil", 0, 0, 0.09, w - 0.12, d - 0.12, 0.03, 0.01)
    flowers(w - 0.24, d - 0.24, 0.11, 42)


def planter(w, d):
    box("walnut", 0, 0, 0, w, d, 0.4, 0.03)
    for z in (0.08, 0.24):
        box("oak", 0, -d / 2, z, w - 0.04, 0.02, 0.11, 0.006)
    box("soil", 0, 0, 0.39, w - 0.08, d - 0.08, 0.02)
    flowers(w - 0.2, d - 0.18, 0.4, 18)


def fountain():
    cyl("stone", 0, 0, 0, 0.95, 0.38, 1.0, sides=48)
    cyl("water", 0, 0, 0.34, 0.86, 0.06, sides=48)
    cyl("stone", 0, 0, 0.3, 0.16, 0.6, 0.11)
    cyl("stone", 0, 0, 0.88, 0.2, 0.14, 0.45)
    cyl("water", 0, 0, 0.99, 0.4, 0.035)
    cyl("stone", 0, 0, 1.0, 0.07, 0.34, 0.05)
    ball("stone", 0, 0, 1.38, 0.09)
    for i in range(10):
        a = i * math.tau / 10
        for t in range(6):
            r = 0.4 + t * 0.055
            ball("water", math.cos(a) * r, math.sin(a) * r, 1.0 - t * t * 0.022, 0.018)


def path_stones(w, d):
    for y in (-0.19, 0.2):
        box("stone", random.uniform(-0.03, 0.03), y, 0.0, w * 0.82, d * 0.42, 0.045, 0.02,
            (0, 0, random.uniform(-0.08, 0.08)))


def bench(w, d):
    for s in (-1, 1):
        x = s * (w / 2 - 0.08)
        box("black", x, 0.02, 0, 0.05, d - 0.08, 0.42, 0.012)
        box("black", x, d / 2 - 0.06, 0.4, 0.05, 0.05, 0.5, 0.012)
    for i in range(4):
        box("oak", 0, -d / 2 + 0.08 + i * 0.12, 0.42, w, 0.1, 0.035, 0.008)
    for z in (0.6, 0.75):
        box("oak", 0, d / 2 - 0.05, z, w, 0.035, 0.11, 0.008, (math.radians(-10), 0, 0))


def outdoor_lamp():
    cyl("black", 0, 0, 0, 0.1, 0.09)
    cyl("black", 0, 0, 0.08, 0.035, 1.7)
    cyl("black", 0, 0, 1.76, 0.07, 0.04, 0.13)
    cyl("shade", 0, 0, 1.8, 0.09, 0.22, 0.12)
    cyl("black", 0, 0, 2.02, 0.17, 0.09, 0.02)


CATALOG = [
    item("sofa", "Sofa", "Furniture", (5, 3), 450, sofa, (1.95, 0.95, "sage", 3), sound=FABRIC, tags=["living_room"], surfaces=[top(0.47, 1.4, 0.45, 0.1)]),
    item("armchair", "Armchair", "Furniture", (3, 3), 280, sofa, (1.0, 0.95, "rust", 1), sound=FABRIC, tags=["living_room"], surfaces=[top(0.47, 0.5, 0.45, 0.1)]),
    item("coffee_table", "Coffee table", "Furniture", (3, 2), 140, coffee_table, (), surfaces=[top(0.45, 1.0, 0.5)]),
    item("tv_stand", "TV stand", "Furniture", (4, 1), 220, cabinet, (1.55, 0.4, 0.5, "walnut", 1, 3), surfaces=[top(0.5, 1.45, 0.35)]),
    item("bed_single", "Single bed", "Furniture", (3, 6), 320, bed, (1.05, 2.2, "teal"), sound=FABRIC, tags=["bedroom"], surfaces=[top(0.52, 0.8, 1.3, 0.2)]),
    item("bed_double", "Double bed", "Furniture", (5, 6), 620, bed, (1.75, 2.25, "navy"), sound=FABRIC, tags=["bedroom"], surfaces=[top(0.52, 1.5, 1.3, 0.2)]),
    item("nightstand", "Nightstand", "Furniture", (1, 1), 90, cabinet, (0.4, 0.38, 0.5, "oak", 2, 1), surfaces=[top(0.5, 0.36, 0.34)]),
    item("dresser", "Dresser", "Furniture", (3, 1), 240, cabinet, (1.15, 0.4, 0.85, "white", 3, 2), surfaces=[top(0.85, 1.1, 0.35)]),
    item("wardrobe", "Wardrobe", "Furniture", (3, 2), 380, wardrobe, (1.15, 0.6, 2.0)),
    item("dining_table", "Dining table", "Furniture", (5, 3), 360, dining_table, (), tags=["dining_room"], surfaces=[top(0.76, 1.7, 0.9)]),
    item("chair", "Chair", "Furniture", (1, 1), 80, chair, ()),
    item("stool", "Stool", "Furniture", (1, 1), 30, stool, (), surfaces=[top(0.49, 0.28, 0.28)]),
    item("bean_bag", "Bean bag", "Furniture", (2, 2), 45, bean_bag, (), sound=FABRIC, tags=["living_room"]),
    item("desk", "Desk", "Furniture", (4, 2), 210, desk, (), tags=["office"], surfaces=[top(0.75, 1.35, 0.6)]),
    item("bookshelf", "Bookshelf", "Furniture", (3, 1), 260, bookshelf, (1.1, 0.35, 1.9), surfaces=[top(1.9, 1.0, 0.3)]),

    item("counter", "Counter", "Kitchen", (3, 2), 200, counter, (1.2, 0.65), tags=["kitchen"], surfaces=[top(0.9, 1.1, 0.55)]),
    item("corner_counter", "Corner counter", "Kitchen", (2, 2), 180, counter, (0.8, 0.65, True), tags=["kitchen"], surfaces=[top(0.9, 0.7, 0.55)]),
    item("island", "Island", "Kitchen", (5, 2), 520, island, (1.9, 0.8), tags=["kitchen"], surfaces=[top(0.91, 1.8, 0.7)]),
    item("fridge", "Fridge", "Kitchen", (2, 2), 700, fridge, (), sound=METAL, tags=["kitchen"]),
    item("mini_fridge", "Mini fridge", "Kitchen", (1, 1), 160, mini_fridge, (), sound=METAL, tags=["kitchen"], surfaces=[top(0.83, 0.34, 0.34)]),
    item("trash_bin", "Trash bin", "Kitchen", (1, 1), 15, trash_bin, (), sound=METAL),
    item("stove", "Stove", "Kitchen", (2, 2), 480, stove, (), sound=METAL, tags=["kitchen"]),
    item("kitchen_sink", "Kitchen sink", "Kitchen", (3, 2), 320, sink_counter, (1.2, 0.65), sound=METAL, tags=["kitchen"]),
    item("upper_cabinet", "Upper cabinet", "Kitchen", (3, 1), 160, upper_cabinet, (1.15, 0.36), place=WALL, mount=1.45, surfaces=[top(0.72, 1.1, 0.3)]),

    item("toilet", "Toilet", "Bathroom", (1, 2), 190, toilet, (), sound=CERAMIC, tags=["bathroom"]),
    item("vanity", "Sink vanity", "Bathroom", (3, 2), 310, vanity, (1.1, 0.55), sound=CERAMIC, tags=["bathroom"], surfaces=[(0.25, 0.84, -0.2, 0.28, 0.0, 0.4)]),
    item("bathtub", "Bathtub", "Bathroom", (5, 2), 640, bathtub, (1.8, 0.8), sound=CERAMIC, tags=["bathroom"]),
    item("shower", "Shower", "Bathroom", (3, 3), 560, shower, (1.1, 1.1), sound=CERAMIC, tags=["bathroom"]),
    item("mirror", "Mirror", "Bathroom", (2, 1), 90, mirror, (), place=WALL, mount=1.15, sound=CERAMIC),

    item("door", "Door", "Doors and windows", (3, 1), 160, door, (1.2, 2.15), place=IN_WALL),
    item("glass_door", "Glass door", "Doors and windows", (3, 1), 210, glass_door, (1.2, 2.15), place=IN_WALL, sound=CERAMIC),
    item("double_door", "Double door", "Doors and windows", (5, 1), 340, double_door, (2.0, 2.2), place=IN_WALL),
    item("garage_door", "Garage door", "Doors and windows", (7, 1), 480, garage_door, (2.8, 2.3), place=IN_WALL, sound=METAL),
    item("stairs", "Stairs", "Doors and windows", (3, 9), 650, stairs, (1.2, 3.6, 2.9), stairs=True),
    item("fence_gate", "Fence gate", "Outdoor", (3, 1), 70, fence_gate, (1.2,), place=IN_WALL),
    item("archway", "Archway", "Doors and windows", (4, 1), 120, archway, (1.6, 2.35), place=IN_WALL, sound=STONE, arched=True),
    item("window", "Window", "Doors and windows", (3, 1), 150, window, (1.2, 1.25, 2), place=IN_WALL, mount=0.95, sound=CERAMIC),
    item("wide_window", "Wide window", "Doors and windows", (6, 1), 290, window, (2.4, 1.45, 3), place=IN_WALL, mount=0.8, sound=CERAMIC),
    item("sliding_door", "Sliding glass door", "Doors and windows", (6, 1), 420, sliding_door, (2.4, 2.2), place=IN_WALL, sound=METAL),

    item("floor_lamp", "Floor lamp", "Lighting", (1, 1), 110, floor_lamp, (), sound=METAL, light=(1.6, (0, 1.45, 0))),
    item("table_lamp", "Table lamp", "Lighting", (1, 1), 60, table_lamp, (), place=SURFACE, sound=CERAMIC, light=(0.9, (0, 0.38, 0))),
    item("wall_light", "Wall sconce", "Lighting", (1, 1), 75, wall_sconce, (), place=WALL, mount=1.6, sound=METAL, light=(0.9, (0, 0.18, 0.12))),
    item("ceiling_light", "Ceiling light", "Lighting", (2, 2), 130, ceiling_light, (), place=CEILING, mount=2.03, sound=METAL, light=(2.2, (0, 0.1, 0))),

    item("plant_small", "Small plant", "Plants", (1, 1), 25, plant_small, (), sound=CERAMIC, outdoor=True),
    item("plant_medium", "Potted plant", "Plants", (2, 2), 55, plant_medium, (), sound=CERAMIC, outdoor=True),
    item("plant_large", "Tall plant", "Plants", (2, 2), 95, plant_large, (), sound=CERAMIC, outdoor=True),
    item("hanging_plant", "Hanging plant", "Plants", (1, 1), 45, hanging_plant, (), place=CEILING, mount=1.7),
    item("rug_large", "Large rug", "Decor", (7, 5), 180, rug, (2.7, 1.9, "cream", "rust"), flat=True, sound=FABRIC),
    item("rug_medium", "Rug", "Decor", (5, 4), 120, rug, (1.9, 1.5, "teal", "cream"), flat=True, sound=FABRIC),
    item("rug_small", "Small rug", "Decor", (3, 2), 60, rug, (1.1, 0.7, "mustard", "walnut"), flat=True, sound=FABRIC),
    item("wall_art", "Wall art", "Decor", (2, 1), 70, wall_art, (0.72, 0.92), place=WALL, mount=1.15),
    item("curtains", "Curtains", "Decor", (4, 1), 85, curtains, (), place=WALL, mount=0.0, sound=FABRIC),

    item("books", "Books", "Small props", (1, 1), 12, books, (), place=SURFACE),
    item("cup", "Cup", "Small props", (1, 1), 6, cup, (), place=SURFACE, sound=CERAMIC),
    item("plates", "Plates", "Small props", (1, 1), 18, plates, (), place=SURFACE, sound=CERAMIC),
    item("fruit_bowl", "Fruit bowl", "Small props", (1, 1), 22, fruit_bowl, (), place=SURFACE),
    item("laptop", "Laptop", "Small props", (1, 1), 400, laptop, (), place=SURFACE, sound=METAL),
    item("vase", "Vase", "Small props", (1, 1), 35, vase, (), place=SURFACE, sound=CERAMIC),
    item("candles", "Candles", "Small props", (1, 1), 15, candles, (), place=SURFACE, light=(0.35, (0, 0.24, 0))),
    item("pillows", "Pillows", "Small props", (1, 1), 30, pillows, (), place=SURFACE, sound=FABRIC),
    item("throw_blanket", "Throw blanket", "Small props", (1, 1), 40, throw_blanket, (), place=SURFACE, sound=FABRIC),
    item("bottles", "Bottles", "Small props", (1, 1), 20, bottles, (), place=SURFACE, sound=CERAMIC),
    item("toaster", "Toaster", "Small props", (1, 1), 45, toaster, (), place=SURFACE, sound=METAL),
    item("kettle", "Kettle", "Small props", (1, 1), 40, kettle, (), place=SURFACE, sound=METAL),
    item("microwave", "Microwave", "Small props", (1, 1), 85, microwave, (), place=SURFACE, sound=METAL),
    item("coffee_maker", "Coffee maker", "Small props", (1, 1), 35, coffee_maker, (), place=SURFACE, sound=METAL),
    item("desk_fan", "Desk fan", "Small props", (1, 1), 25, desk_fan, (), place=SURFACE, sound=METAL),
    item("picture_frames", "Picture frames", "Small props", (1, 1), 28, picture_frames, (), place=SURFACE),

    item("fence", "Fence", "Outdoor", (5, 1), 60, fence, (2.0,), outdoor=True),
    item("gate", "Gate", "Outdoor", (4, 1), 110, gate, (1.6,), outdoor=True),
    item("hedge", "Hedge", "Outdoor", (4, 2), 70, hedge, (1.6, 0.6), outdoor=True),
    item("flower_bed", "Flower bed", "Outdoor", (5, 3), 90, flower_bed, (2.0, 1.2), outdoor=True, sound=STONE),
    item("planter", "Garden planter", "Outdoor", (3, 1), 75, planter, (1.2, 0.4), outdoor=True),
    item("fountain", "Fountain", "Outdoor", (5, 5), 900, fountain, (), outdoor=True, sound=STONE),
    item("path_stones", "Path stones", "Outdoor", (2, 2), 15, path_stones, (0.8, 0.8), outdoor=True, flat=True, sound=STONE),
    item("bench", "Bench", "Outdoor", (4, 2), 130, bench, (1.5, 0.6), outdoor=True),
    item("outdoor_lamp", "Lamp post", "Outdoor", (1, 1), 100, outdoor_lamp, (), outdoor=True, sound=METAL, light=(2.0, (0, 1.9, 0))),
]


def set_up_studio():
    """A sun, a soft fill and an angled camera for the panel pictures."""
    scene = bpy.context.scene
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.type = "ORTHO"
    camera.rotation_euler = (math.radians(60), 0, math.radians(35))
    scene.collection.objects.link(camera)
    scene.camera = camera
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(45), 0, math.radians(-20))
    scene.collection.objects.link(sun)
    world = bpy.data.worlds.new("studio")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.8, 0.82, 0.88, 1)
    scene.world = world
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 160
    scene.view_settings.view_transform = "Standard"


def take_picture(model, name):
    camera = bpy.context.scene.camera
    corners = [model.matrix_world @ Vector(c) for c in model.bound_box]
    middle = sum(corners, Vector()) / 8
    turn = camera.rotation_euler.to_matrix()
    seen = [turn.transposed() @ (c - middle) for c in corners]
    camera.data.ortho_scale = 1.08 * max(max(p[i] for p in seen) - min(p[i] for p in seen) for i in (0, 1))
    camera.location = middle + turn @ Vector((0, 0, 30))
    bpy.context.scene.render.filepath = os.path.join(THUMBS, name + ".png")
    bpy.ops.render.render(write_still=True)


def write_item(data, size):
    lines = [
        '[gd_resource type="Resource" script_class="ItemDef" format=3]', "",
        '[ext_resource type="PackedScene" path="res://assets/models/%s.glb" id="1_model"]' % data["id"],
        '[ext_resource type="Script" path="res://scripts/data/item_def.gd" id="2_def"]',
        '[ext_resource type="Texture2D" path="res://assets/thumbnails/%s.png" id="3_thumb"]' % data["id"], "",
        "[resource]", 'script = ExtResource("2_def")', 'id = &"%s"' % data["id"],
        'display_name = "%s"' % data["label"], 'category = "%s"' % data["category"],
        'scene = ExtResource("1_model")', 'thumbnail = ExtResource("3_thumb")', "footprint = Vector2i(%d, %d)" % data["cells"],
        "size = Vector3(%.3f, %.3f, %.3f)" % size,
        "placement_type = %d" % data.get("place", FLOOR), "price = %d" % data["price"],
        "material_sound = %d" % data.get("sound", WOOD),
    ]
    if data.get("tags"):
        lines.append("room_type_tags = Array[StringName]([%s])" % ", ".join('&"%s"' % t for t in data["tags"]))
    for flag in ("flat", "outdoor", "arched", "stairs"):
        if data.get(flag):
            lines.append("%s = true" % flag)
    if data.get("exit"):
        lines.append("stairs_exit = Vector2i(%d, %d)" % data["exit"])
    if data.get("premium"):
        lines.append("premium = %d" % data["premium"])
    if data.get("mount"):
        lines.append("mount_height = %.2f" % data["mount"])
    if data.get("surfaces"):
        lines.append("surfaces = Array[AABB]([%s])" % ", ".join(
            "AABB(%.3f, %.3f, %.3f, %.3f, %.3f, %.3f)" % s for s in data["surfaces"]))
    if data.get("light"):
        energy, at = data["light"]
        lines.append("light_energy = %.2f" % energy)
        lines.append("light_offset = Vector3(%.2f, %.2f, %.2f)" % at)
    if data.get("collection"):
        # Named, not linked, so the game only loads what it shows.
        lines = [line for line in lines if 'id="1_model"' not in line and 'id="3_thumb"' not in line
                 and not line.startswith(("scene =", "thumbnail ="))]
        lines += ['model_path = "res://assets/models/%s.glb"' % data["id"],
                  'picture_path = "res://assets/thumbnails/%s.png"' % data["id"],
                  'collection = "%s"' % data["collection"], "level = %d" % data["level"]]
    with open(os.path.join(ITEMS, data["id"] + ".tres"), "w", newline="\n") as out:
        out.write("\n".join(lines) + "\n")


def write_looks():
    """Which texture each material wears, for the game."""
    rows = []
    for name, (color, rough, metal, alpha, glow, texture, tile, bump) in PALETTE.items():
        if texture:
            rows.append('&"%s": ["%s", %.2f, %.2f]' % (name, texture, tile, bump))
    with open(os.path.join(ROOT, "data", "surface_looks.tres"), "w", newline="\n") as out:
        out.write('[gd_resource type="Resource" script_class="SurfaceLooks" format=3]\n\n'
                  '[ext_resource type="Script" path="res://scripts/data/surface_looks.gd" id="1"]\n\n'
                  '[resource]\nscript = ExtResource("1")\nlooks = {\n%s\n}\n' % ",\n".join(rows))


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(MODELS, exist_ok=True)
    os.makedirs(THUMBS, exist_ok=True)
    make_textures.make()
    write_looks()
    set_up_studio()
    build(CATALOG + set_home.CATALOG + set_decor.CATALOG + set_outdoor.CATALOG + set_extra.CATALOG
            + set_build.CATALOG, "catalog.blend")


def build(catalog, blend_name, save=True):
    """Builds these catalog entries: a model, its picture and its item file each."""
    made = []
    for number, data in enumerate(catalog):
        parts.clear()
        data["build"](*data["args"])
        bpy.ops.object.select_all(action="DESELECT")
        for part in parts:
            part.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.convert(target="MESH")
        bpy.ops.object.join()
        model = bpy.context.view_layer.objects.active
        bpy.context.scene.cursor.location = (0, 0, 0)
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
        model.name = data["id"]
        bpy.context.view_layer.update()
        corners = [model.matrix_world @ Vector(c) for c in model.bound_box]
        spread = [max(c[i] for c in corners) - min(c[i] for c in corners) for i in range(3)]
        used = [slot.material for slot in model.material_slots]
        undress(used)
        bpy.ops.export_scene.gltf(
            filepath=os.path.join(MODELS, data["id"] + ".glb"), export_format="GLB",
            use_selection=True, export_apply=True, export_animations=False)
        write_item(data, (spread[0], spread[2], spread[1]))
        dress(used)
        take_picture(model, data["id"])
        made.append((model, ((number % 16) * 3.5, (number // 16) * 3.5, 0)))
        model.hide_render = True
    # Lay the finished models out in rows so the .blend is easy to browse.
    for model, place in made:
        model.location = place
        model.hide_render = False
    if save:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "assets", "blender", blend_name))
    print("MADE", len(catalog))


if __name__ == "__main__":
    main()
