# The mid-tier 70s cars. Run: blender --background --python assets/blender/make_midtier.py -- <name>
# Names: sedan (more to come). Add "render <folder>" for pictures. Built on the hatchback's body
# tools (make_cars.py): the shell with wheel wells, interior, steering wheel and wheel tyres are
# shared; each car has its own stations, greenhouse, face and trims. Original designs after
# docs/refs/vehicles/cars_70s_*.jpg for shape and proportion only: no badges, no plates.
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
import make_cars as mc
from kit import box, cyl, paint, tube
from make_cars import OUT, lamp_disc, part, roof, slab, v
from make_vehicles import linear, picture

ROOF = mc.ROOF


def greenhouse(g):
    """Side glass, pillars, roof and windscreen for a car whose numbers are in g."""
    base_z, base_f, base_hw = g["base_z"], g["base_f"], g["base_hw"]
    top_f, top_hw, back_f = g["top_f"], g["top_hw"], g["back_f"]
    tail_f, tail_z = g["tail_f"], g["tail_z"]
    roof(top_f + 0.04, back_f - 0.04, top_hw + 0.015)
    for s in (-1, 1):
        def at_side(f, z):
            t = (z - base_z) / (ROOF - base_z)
            return (f, s * (base_hw + (top_hw - base_hw) * t), z)

        def pane(mat, outline, thick, bevel=0.0):
            slab(mat, [at_side(f, z) for f, z in outline], thick, bevel)

        pane("car_yellow", [(base_f + 0.04, base_z), (top_f + 0.04, ROOF), (top_f - 0.07, ROOF),
                          (base_f - 0.10, base_z)], 0.05, 0.015)
        for f in g["b_pillars"]:
            pane("car_yellow", [(f, base_z), (f - 0.05, ROOF), (f - 0.14, ROOF), (f - 0.11, base_z)], 0.045, 0.01)
        if g["c_start"] is not None:
            pane("car_yellow", [(g["c_start"], base_z), (back_f + 0.32, ROOF), (back_f, ROOF), (tail_f, tail_z),
                              (tail_f, base_z)], 0.05)
        pane("car_yellow", [(top_f, ROOF), (back_f, ROOF), (back_f, ROOF - 0.075), (top_f - 0.02, ROOF - 0.07)],
             0.048, 0.012)
        pane("car_yellow", [(base_f, base_z + 0.035), (tail_f - 0.2, base_z + 0.04), (tail_f - 0.2, base_z - 0.02),
                          (base_f, base_z - 0.02)], 0.05, 0.01)
        for outline in g["windows"]:
            pane("car_glass", outline, 0.008)
            loop = [v(*at_side(f, z)) for f, z in outline + outline[:1]]
            tube("car_trim", loop, 0.011, 6)
    screen = [(base_f - 0.03, -(base_hw - 0.075), base_z + 0.035), (base_f - 0.03, base_hw - 0.075, base_z + 0.035),
              (top_f + 0.005, top_hw - 0.09, ROOF - 0.045), (top_f + 0.005, -(top_hw - 0.09), ROOF - 0.045)]
    hatch = [(back_f - 0.05, -(top_hw - 0.12), ROOF - 0.07), (back_f - 0.05, top_hw - 0.12, ROOF - 0.07),
             (tail_f + 0.12, top_hw - 0.01, tail_z + 0.06), (tail_f + 0.12, -(top_hw - 0.01), tail_z + 0.06)]
    for corners in (screen, hatch):
        slab("car_glass", corners, 0.008)
        tube("car_trim", [v(*c) for c in corners + corners[:1]], 0.015, 8)
    slab("car_yellow", [(top_f + 0.045, -(top_hw - 0.04), ROOF - 0.012), (top_f + 0.045, top_hw - 0.04, ROOF - 0.012),
                      (top_f - 0.05, top_hw - 0.04, ROOF + 0.004), (top_f - 0.05, -(top_hw - 0.04), ROOF + 0.004)],
         0.035, 0.012)
    slab("car_yellow", [(back_f, -(top_hw - 0.04), ROOF - 0.01), (back_f, top_hw - 0.04, ROOF - 0.01),
                      (back_f - 0.08, top_hw - 0.08, ROOF - 0.075), (back_f - 0.08, -(top_hw - 0.08), ROOF - 0.075)],
         0.035, 0.01)
    for s in (-1, 1):
        slab("car_yellow", [(back_f, s * top_hw, ROOF - 0.004), (back_f - 0.06, s * (top_hw - 0.125), ROOF - 0.06),
                          (tail_f + 0.12, s * (top_hw - 0.01), tail_z + 0.05), (tail_f, s * base_hw, tail_z)], 0.04)


def wheel_steel():
    """A plain steel wheel with a chrome hub cap and a narrow tyre, as on a 70s car."""
    k = mc.WHEEL / 0.30
    profile = [(-0.09, -0.075), (-0.095, -0.03), (-0.075, -0.004), (-0.03, 0.0), (0.03, 0.0),
               (0.075, -0.004), (0.095, -0.03), (0.09, -0.075)]
    sides = 48
    verts, faces = [], []
    for i in range(sides):
        a = math.tau * i / sides
        for across, out in profile:
            r = mc.WHEEL + out
            verts.append((across, math.cos(a) * r, math.sin(a) * r))
    n = len(profile)
    for i in range(sides):
        for j in range(n - 1):
            a, b = i * n + j, ((i + 1) % sides) * n + j
            faces.append((a, b, b + 1, a + 1))
    kit.mesh_part("car_tyre", verts, faces)
    flat = (0, math.pi / 2, 0)
    cyl("car_dark", -0.02, 0, -0.04, 0.215 * k, 0.08, turn=flat, sides=40)
    cyl("car_wheel", 0.045, 0, -0.045, 0.20 * k, 0.012, turn=flat, sides=40)
    for i in range(8):
        a = math.tau * i / 8
        cyl("car_dark", 0.054, math.cos(a) * 0.15 * k, math.sin(a) * 0.15 * k - 0.0125, 0.02, 0.01, turn=flat, sides=10)
    cyl("car_chrome", 0.058, 0, -0.08, 0.085 * k, 0.04, turn=flat, sides=28)


def sedan_face(g):
    f = g["nose"]
    # Chrome bumpers across both ends, a wide chrome grille with round lamps beside it.
    box("car_chrome", 0, -(f + 0.04), 0.30, 1.50, 0.06, 0.10, 0.02)
    box("car_chrome", 0, -g["tail"] + 0.04, 0.34, 1.50, 0.06, 0.10, 0.02)
    box("car_dark", 0, -(f - 0.02), 0.47, 0.80, 0.04, 0.17, 0.012)
    for i in range(5):
        box("car_chrome", 0, -(f + 0.0), 0.415 + i * 0.038, 0.78, 0.012, 0.012, 0.004)
    for s in (-1, 1):
        lamp_disc("car_chrome", f - 0.0, s * 0.60, 0.56, 0.095, 0.04)
        lamp_disc("car_headlamp", f + 0.012, s * 0.60, 0.56, 0.078, 0.03)
        box("car_amber", s * 0.60, -(f + 0.0), 0.42, 0.16, 0.03, 0.045, 0.012)
        box("car_taillamp", s * 0.56, -g["tail"] - 0.0, 0.72, 0.28, 0.03, 0.12, 0.018)
        box("car_amber", s * 0.35, -g["tail"] - 0.0, 0.72, 0.07, 0.028, 0.12, 0.01)
        # Side trim: a chrome strip along the belt, door gaps, handles, mirrors.
        side = s * (g["hw"] + 0.005)
        box("car_chrome", side, 0.55, g["belt"] - 0.04, 0.006, 2.9, 0.012, 0.002)
        for line in g["door_lines"]:
            tube("car_dark", [v(fz[0], s * (g["hw"] + 0.003), fz[1]) for fz in line], 0.0045, 5)
        for hf in g["handles"]:
            box("car_chrome", s * (g["hw"] + 0.012), -hf, g["belt"] - 0.07, 0.014, 0.12, 0.028, 0.008)
        tube("car_trim", [v(g["mirror_f"], s * (g["hw"] - 0.07), g["belt"] - 0.05),
                          v(g["mirror_f"] - 0.02, s * (g["hw"] + 0.0), g["belt"] + 0.02)], 0.014, 8)
        box("car_trim", s * (g["hw"] + 0.06), -(g["mirror_f"] - 0.02), g["belt"] + 0.01, 0.11, 0.07, 0.09, 0.03)
        for fx in (mc.FRONT_AXLE, mc.REAR_AXLE):
            lip = [v(fx + math.cos(a) * (mc.ARCH + 0.008), s * (g["hw"] - 0.01), mc.WHEEL + math.sin(a) * (mc.ARCH + 0.008))
                   for a in (math.pi * i / 24 for i in range(25))]
            tube("car_yellow", lip, 0.014, 8)


def inside_front(g):
    """Cabin with front seats only, for a pickup: the same seats and dash as the shared interior."""
    box("car_dark", 0, -0.42, 0.80, 1.34, 0.22, 0.13, 0.04)
    for s in (-1, 1):
        box("car_seat", s * 0.34, 0.22, 0.34, 0.46, 0.46, 0.14, 0.05)
        box("car_seat", s * 0.34, 0.47, 0.43, 0.44, 0.13, 0.48, 0.05, turn=(-0.17, 0, 0))
        box("car_seat", s * 0.34, 0.53, 0.88, 0.22, 0.09, 0.13, 0.035)
    tube("car_trim", [mc.HUB, v(0.34, 0.34, 0.86)], 0.022, 8)
    box("car_trim", 0.0, 0.05, 1.235, 0.16, 0.03, 0.05, 0.01)


def bed(g):
    """An open load bed behind the cab: dark floor, side walls, headboard and tailgate."""
    b = g["bed"]
    f0, f1, wall, deck = b["f0"], b["f1"], b["wall"], b["deck"]
    mid, length = (f0 + f1) / 2, abs(f0 - f1)
    box("car_dark", 0, -mid, deck - 0.02, 1.64, length, 0.04, 0.01)
    for s in (-1, 1):
        box("car_yellow", s * 0.87, -mid, deck - 0.02, 0.07, length, wall + 0.02, 0.02)
    box("car_yellow", 0, -f0, deck - 0.02, 1.8, 0.07, wall + 0.02, 0.02)
    box("car_yellow", 0, -f1, deck - 0.02, 1.8, 0.07, wall + 0.02, 0.02)
    box("car_trim", 0, -(f1 - 0.045), deck + wall - 0.06, 0.3, 0.02, 0.05, 0.01)
    # A spare wheel lying in the bed, as on the reference.
    cyl("car_tyre", 0.25, -(f0 - 0.55), deck, 0.32, 0.24, sides=32)
    cyl("car_wheel", 0.25, -(f0 - 0.55), deck + 0.245, 0.2, 0.02, sides=32)


def extras(g):
    """Things only some cars have: a roof rack, a load bed."""
    if g.get("bed"):
        bed(g)
    if g.get("rack"):
        for s in (-1, 1):
            x = s * (g["top_hw"] - 0.17)
            tube("car_chrome", [v(g["top_f"] - 0.15, x, ROOF + 0.075), v(g["back_f"] + 0.1, x, ROOF + 0.075)], 0.014, 8)
            for f in (g["top_f"] - 0.2, -0.7, -1.3, g["back_f"] + 0.15):
                tube("car_chrome", [v(f, x, ROOF + 0.01), v(f, x, ROOF + 0.075)], 0.011, 6)
        for f in (-0.1, -1.0, -1.7):
            tube("car_chrome", [v(f, -(g["top_hw"] - 0.17), ROOF + 0.075), v(f, g["top_hw"] - 0.17, ROOF + 0.075)], 0.011, 6)


def setup(g):
    global ROOF
    ROOF = g.get("roof", 1.37)
    mc.ROOF = ROOF
    mc.WHEEL, mc.FRONT_AXLE, mc.REAR_AXLE = g["wheel"], g["front"], g["rear"]
    mc.TRACK, mc.ARCH, mc.STATIONS = g["track"], g["arch"], g["stations"]
    paint("car_yellow", linear(g["colour"]), 0.35, "", metal=0.1)
    paint("car_wheel", linear("a9adb3"), 0.35, "", metal=0.8)


SEDAN = dict(
    name="sedan", colour="5b4a47", wheel=0.31, front=1.32, rear=-1.30, track=0.735, arch=0.365,
    stations=[(2.27, 0.74, 0.28, 0.66), (2.23, 0.80, 0.24, 0.74), (2.10, 0.835, 0.24, 0.80), (1.4, 0.845, 0.25, 0.85),
              (0.8, 0.85, 0.25, 0.90), (0.0, 0.85, 0.25, 0.92), (-1.0, 0.85, 0.25, 0.93), (-1.8, 0.85, 0.26, 0.95),
              (-2.15, 0.83, 0.29, 0.94), (-2.27, 0.78, 0.35, 0.88)],
    base_z=0.93, base_f=0.74, base_hw=0.80, top_f=0.10, top_hw=0.66, back_f=-0.98, tail_f=-1.52, tail_z=0.96,
    c_start=-1.25, b_pillars=[-0.40],
    windows=[[(0.62, 0.97), (0.0, ROOF - 0.075), (-0.30, ROOF - 0.075), (-0.28, 0.97)],
             [(-0.52, 0.97), (-0.56, ROOF - 0.075), (-0.97, ROOF - 0.085), (-1.20, 0.975)]],
    nose=2.27, tail=-2.27, hw=0.85, belt=0.93,
    door_lines=[[(0.70, 0.92), (0.74, 0.62), (0.68, 0.32)], [(-0.45, 0.93), (-0.47, 0.32)], [(0.68, 0.32), (-0.47, 0.32)]],
    handles=[0.25, -0.75], mirror_f=0.78,
)
WAGON = dict(
    SEDAN, name="wagon", colour="d8d4c8", front=1.36, rear=-1.34,
    stations=[(2.35, 0.74, 0.28, 0.66), (2.31, 0.80, 0.24, 0.74), (2.18, 0.835, 0.24, 0.80), (1.5, 0.845, 0.25, 0.85),
              (0.8, 0.85, 0.25, 0.90), (0.0, 0.85, 0.25, 0.92), (-1.0, 0.85, 0.25, 0.95), (-1.9, 0.85, 0.26, 0.98),
              (-2.23, 0.83, 0.29, 0.98), (-2.35, 0.79, 0.35, 0.92)],
    back_f=-1.95, tail_f=-2.20, tail_z=1.0, c_start=-2.0, b_pillars=[-0.40, -1.25],
    windows=[[(0.62, 0.97), (0.0, ROOF - 0.075), (-0.30, ROOF - 0.075), (-0.28, 0.97)],
             [(-0.52, 0.97), (-0.54, ROOF - 0.075), (-1.12, ROOF - 0.075), (-1.12, 0.975)],
             [(-1.38, 0.975), (-1.38, ROOF - 0.075), (-1.93, ROOF - 0.08), (-2.03, 1.0)]],
    nose=2.35, tail=-2.35, rack=True, mirror_f=0.78,
    door_lines=[[(0.70, 0.92), (0.74, 0.62), (0.68, 0.32)], [(-0.45, 0.93), (-0.47, 0.32)], [(0.68, 0.32), (-0.47, 0.32)],
                [(-1.28, 0.93), (-1.30, 0.34)], [(-0.47, 0.32), (-1.30, 0.34)]],
    handles=[0.25, -0.75, -1.65],
)
R = 1.72
VAN = dict(
    SEDAN, name="van", colour="d39a3e", roof=R, front=1.25, rear=-1.28, track=0.745, arch=0.365,
    stations=[(2.16, 0.80, 0.30, 0.92), (2.12, 0.84, 0.25, 1.0), (2.0, 0.86, 0.25, 1.04), (1.6, 0.86, 0.25, 1.05),
              (0.9, 0.86, 0.25, 1.04), (0.0, 0.86, 0.25, 1.02), (-1.0, 0.86, 0.25, 1.04), (-1.7, 0.86, 0.26, 1.06),
              (-2.05, 0.85, 0.28, 1.06), (-2.16, 0.82, 0.33, 1.0)],
    base_z=1.05, base_f=1.55, base_hw=0.82, top_f=1.08, top_hw=0.78, back_f=-2.0, tail_f=-2.10, tail_z=1.06,
    c_start=-2.05, b_pillars=[-0.40, -1.00, -1.56],
    windows=[[(1.30, 1.10), (0.98, R - 0.075), (-0.30, R - 0.075), (-0.28, 1.10)],
             [(-0.52, 1.10), (-0.54, R - 0.075), (-0.93, R - 0.075), (-0.93, 1.10)],
             [(-1.07, 1.10), (-1.07, R - 0.075), (-1.49, R - 0.075), (-1.49, 1.10)],
             [(-1.63, 1.10), (-1.63, R - 0.075), (-1.97, R - 0.08), (-2.03, 1.10)]],
    nose=2.16, tail=-2.16, hw=0.86, belt=1.05, rack=True, mirror_f=1.58,
    door_lines=[[(1.45, 1.0), (1.47, 0.65), (1.43, 0.32)], [(-0.45, 1.03), (-0.47, 0.32)], [(1.43, 0.32), (-0.47, 0.32)],
                [(-1.0, 1.03), (-1.0, 0.32)]],
    handles=[0.25, -0.75],
)
PICKUP = dict(
    SEDAN, name="pickup", colour="9a6a3c", wheel=0.34, front=1.46, rear=-1.44, track=0.79, arch=0.395,
    stations=[(2.46, 0.80, 0.32, 0.72), (2.42, 0.86, 0.28, 0.80), (2.28, 0.89, 0.28, 0.87), (1.6, 0.90, 0.28, 0.93),
              (0.9, 0.90, 0.28, 0.97), (0.0, 0.90, 0.28, 1.0), (-1.0, 0.90, 0.28, 1.0), (-2.0, 0.90, 0.28, 1.0),
              (-2.36, 0.88, 0.30, 0.99), (-2.46, 0.84, 0.36, 0.95)],
    base_z=0.98, base_f=0.80, base_hw=0.84, top_f=0.20, top_hw=0.68, back_f=-0.62, tail_f=-0.75, tail_z=1.02,
    c_start=None, b_pillars=[-0.72],
    windows=[[(0.70, 1.02), (0.12, ROOF - 0.075), (-0.50, ROOF - 0.075), (-0.52, 1.02)]],
    nose=2.46, tail=-2.46, hw=0.9, belt=0.98, mirror_f=0.86, rack=False,
    bed=dict(f0=-0.82, f1=-2.40, wall=0.26, deck=1.0),
    door_lines=[[(0.76, 0.97), (0.80, 0.66), (0.74, 0.34)], [(-0.56, 0.98), (-0.58, 0.34)], [(0.74, 0.34), (-0.58, 0.34)]],
    handles=[0.25],
)
SUV = dict(
    SEDAN, name="suv", colour="8a9a86", roof=1.62, wheel=0.37, front=1.18, rear=-1.14, track=0.80, arch=0.43,
    stations=[(2.05, 0.74, 0.42, 0.78), (2.01, 0.80, 0.36, 0.88), (1.9, 0.83, 0.34, 0.95), (1.4, 0.85, 0.34, 1.0),
              (0.8, 0.86, 0.34, 1.04), (0.0, 0.86, 0.34, 1.07), (-0.9, 0.86, 0.34, 1.07), (-1.6, 0.86, 0.34, 1.07),
              (-1.97, 0.84, 0.36, 1.05), (-2.05, 0.80, 0.42, 1.0)],
    base_z=1.10, base_f=1.22, base_hw=0.84, top_f=0.84, top_hw=0.80, back_f=-1.92, tail_f=-2.0, tail_z=1.10,
    c_start=-1.95, b_pillars=[-0.30, -1.15],
    windows=[[(1.0, 1.12), (0.78, 1.545), (-0.22, 1.545), (-0.20, 1.12)],
             [(-0.44, 1.12), (-0.46, 1.545), (-1.05, 1.545), (-1.05, 1.12)],
             [(-1.25, 1.12), (-1.25, 1.545), (-1.86, 1.54), (-1.92, 1.12)]],
    nose=2.05, tail=-2.05, hw=0.9, belt=1.10, rack=True, mirror_f=1.20,
    door_lines=[[(1.12, 1.05), (1.14, 0.7), (1.10, 0.36)], [(-0.37, 1.07), (-0.39, 0.36)], [(1.10, 0.36), (-0.39, 0.36)],
                [(-1.20, 1.07), (-1.22, 0.38)], [(-0.39, 0.36), (-1.22, 0.38)]],
    handles=[0.35, -0.65, -1.55],
)
COUPE = dict(
    SEDAN, name="coupe70", colour="7d8fb5", roof=1.28, front=1.36, rear=-1.34, track=0.76,
    stations=[(2.40, 0.72, 0.26, 0.64), (2.36, 0.78, 0.22, 0.72), (2.22, 0.82, 0.22, 0.80), (1.5, 0.845, 0.23, 0.84),
              (0.8, 0.855, 0.23, 0.88), (0.0, 0.855, 0.23, 0.90), (-1.0, 0.855, 0.23, 0.92), (-1.9, 0.85, 0.24, 0.94),
              (-2.25, 0.82, 0.27, 0.93), (-2.38, 0.77, 0.33, 0.88)],
    base_z=0.90, base_f=0.55, base_hw=0.84, top_f=-0.02, top_hw=0.70, back_f=-1.55, tail_f=-1.85, tail_z=0.95,
    c_start=-1.52, b_pillars=[],
    windows=[[(0.58, 0.93), (0.0, 1.205), (-1.22, 1.205), (-1.52, 0.93)]],
    nose=2.40, tail=-2.38, belt=0.90, mirror_f=0.55, rack=False,
    door_lines=[[(0.56, 0.88), (0.60, 0.6), (0.54, 0.30)], [(-0.90, 0.9), (-0.93, 0.30)], [(0.54, 0.30), (-0.93, 0.30)]],
    handles=[-0.30],
)
SPECS = {"sedan": SEDAN, "wagon": WAGON, "van": VAN, "pickup": PICKUP, "suv": SUV, "coupe70": COUPE}


def build(g):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    setup(g)
    made = [part("body", (0, 0, 0), lambda: (mc.shell(), greenhouse(g), inside_front(g) if g.get("bed") else mc.inside(), sedan_face(g), extras(g))),
            part("helm", mc.HUB, mc.steering_wheel)]
    for name, fa, s in (("wheel_fl", mc.FRONT_AXLE, 1), ("wheel_fr", mc.FRONT_AXLE, -1),
                        ("wheel_rl", mc.REAR_AXLE, 1), ("wheel_rr", mc.REAR_AXLE, -1)):
        model = part(name, (0, 0, 0), wheel_steel)
        if s < 0:
            model.rotation_euler = (0, 0, math.pi)
            bpy.ops.object.select_all(action="DESELECT")
            model.select_set(True)
            bpy.context.view_layer.objects.active = model
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        model.location = v(fa, s * mc.TRACK, mc.WHEEL)
        made.append(model)
    bpy.data.materials["car_yellow"].name = "car_body"
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, g["name"] + ".glb"), export_format="GLB",
                              use_selection=True, export_apply=True, export_animations=False)
    print("MADE", g["name"], sum(len(o.data.polygons) for o in made), "faces")


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    name = args[0] if args else "sedan"
    build(SPECS[name])
    if "render" in args:
        folder = args[args.index("render") + 1]
        bpy.ops.mesh.primitive_plane_add(size=60)
        ground = bpy.context.object
        floor = bpy.data.materials.new("floor")
        floor.use_nodes = True
        floor.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*linear("868d93"), 1)
        ground.data.materials.append(floor)
        for label, turn, rise, far, lens in (("ref", 38, 24, 9.6, 70), ("side", 90, 5, 13.0, 85), ("back", 145, 20, 12.0, 85)):
            a, e = math.radians(turn), math.radians(rise)
            target = Vector((0.0, 0.0, 0.55))
            eye = target + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * far
            picture(os.path.join(folder, "%s_%s.png" % (name, label)), tuple(eye), tuple(target), lens, (1500, 1060))


if __name__ == "__main__":
    main()
