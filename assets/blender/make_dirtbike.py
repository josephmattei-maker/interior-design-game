# The dirt bike. Run: blender --background --python assets/blender/make_dirtbike.py
# Add "-- render <folder>" to also take a picture like the reference.
# Built the way the mountain bike is: each moving part is its own node with its origin where it
# turns (fork, two wheels), side-view points are (forward, up) in meters, Blender's -Y is forward.
# Original design after docs/refs/vehicles/dirtbike.jpg for shape and proportion only: no badges,
# no brand shapes. The first side given is built on the left, then mirrored like the bicycle.
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import box, tube
from make_vehicles import OUT, at, between, disc, linear, part, picture, ring, rod, round_profile

kit.paint("bike_dirt", linear("1f5fbf"), 0.3, "", metal=0.1)
kit.paint("dtyre", linear("262727"), 0.9, "")
kit.paint("drim", linear("b9bdc4"), 0.3, "", metal=0.85)
kit.paint("dseat", linear("1a1a1e"), 0.7, "")
kit.paint("steel", linear("b4b8bf"), 0.35, "", metal=0.8)
kit.paint("black_steel", linear("3a3c41"), 0.4, "", metal=0.6)
kit.paint("engine", linear("6b6e75"), 0.45, "", metal=0.7)
kit.paint("pipe", linear("9da1a8"), 0.35, "", metal=0.85)

REAR = (-0.72, 0.315)
FRONT = (0.78, 0.335)
REAR_R = 0.315
FRONT_R = 0.335
# Steering axis: crown, top clamp, and the unit step down the fork.
CROWN = (0.505, 0.88)
TOP = (0.442, 1.005)
DOWN = ((FRONT[0] - CROWN[0]), (FRONT[1] - CROWN[1]))
DOWN_LEN = math.hypot(*DOWN)
DOWN = (DOWN[0] / DOWN_LEN, DOWN[1] / DOWN_LEN)
SWING = (-0.27, 0.36)
BAR = (0.40, 1.12)
GRIP = (0.35, 1.11)
GRIP_SIDE = 0.405


def along(a, t):
    return (CROWN[0] + DOWN[0] * t, CROWN[1] + DOWN[1] * t)


def slab(mat, outline, side, thick):
    """A flat panel with a side view outline, thick across."""
    verts, faces = [], []
    n = len(outline)
    for s in (-0.5, 0.5):
        for p in outline:
            verts.append(at(p, side + s * thick))
    faces.append(tuple(range(n)))
    faces.append(tuple(reversed(range(n, 2 * n))))
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    return kit.mesh_part(mat, verts, faces)


def loft(mat, cuts, sides=16):
    """One smooth shape: cuts of (forward, half width, half height, middle height)."""
    verts, faces = [], []
    for forward, wide, high, up in cuts:
        for i in range(sides):
            a = math.tau * i / sides
            verts.append((math.cos(a) * wide, -forward, up + math.sin(a) * high))
    for i in range(len(cuts) - 1):
        for j in range(sides):
            a, b = i * sides + j, i * sides + (j + 1) % sides
            faces.append((a, a + sides, b + sides, b))
    faces.append(tuple(range(sides)))
    faces.append(tuple(reversed(range(len(verts) - sides, len(verts)))))
    return kit.mesh_part(mat, verts, faces)


def shell(mat, centre, radius, thick, start, end, width, steps=14, flare=0.0):
    """A curved guard over a wheel: angles in degrees from straight ahead, going up and back."""
    verts, faces = [], []
    layers = []
    for i in range(steps + 1):
        a = math.radians(start + (end - start) * i / steps)
        lift = flare * max(0.0, 1.0 - i / (steps * 0.35))
        for r in (radius + lift, radius + lift + thick):
            for across in (-width / 2, width / 2):
                verts.append((across, -(centre[0] + math.cos(a) * r), centre[1] + math.sin(a) * r))
        layers.append(i * 4)
    for k in range(steps):
        b = layers[k]
        c = layers[k + 1]
        faces.append((b + 2, b + 3, c + 3, c + 2))   # outer
        faces.append((b + 1, b, c, c + 1))           # inner
        faces.append((b, b + 2, c + 2, c))           # one edge
        faces.append((b + 3, b + 1, c + 1, c + 3))   # other edge
    faces.append((0, 1, 3, 2))
    last = layers[-1]
    faces.append((last + 2, last + 3, last + 1, last))
    return kit.mesh_part(mat, verts, faces)


def wheel(centre, radius, width):
    ring("dtyre", centre, radius - 0.045, round_profile(width, 0.09))
    # Deep knobs: two staggered rows, the outer ones leaning out.
    for i in range(54):
        a = math.tau * i / 54
        out = radius - 0.004
        side = width * 0.25 * (1 if i % 2 else -1)
        kit.box("dtyre", side, -centre[0] + math.cos(a) * out, centre[1] + math.sin(a) * out - 0.009,
                width * 0.34, 0.036, 0.022, 0.004, turn=(a - math.pi / 2, 0, 0))
    ring("drim", centre, radius - 0.09, [(-0.015, -0.012), (0.015, -0.012), (0.017, 0.014), (-0.017, 0.014)])
    disc("steel", centre, 0.042, 0.12)
    disc("steel", centre, 0.016, 0.16)
    for i in range(36):
        a = math.tau * i / 36
        side = 0.04 if i % 2 else -0.04
        start = a + (0.9 if i % 4 < 2 else -0.9)
        tube("drim", [(side, -centre[0] + math.cos(start) * 0.034, centre[1] + math.sin(start) * 0.034),
                      (0.0, -centre[0] + math.cos(a) * (radius - 0.085), centre[1] + math.sin(a) * (radius - 0.085))],
             0.0016, 5)
    # A reflector on each side of each wheel would be wrong on a dirt bike: a valve instead, so
    # the spin can still be seen.
    box("steel", 0.0, -centre[0], centre[1] + radius - 0.1, 0.014, 0.014, 0.05, 0.003)


def front_wheel_parts():
    wheel(FRONT, FRONT_R, 0.09)
    disc("steel", FRONT, 0.115, 0.004, 0.05)
    disc("black_steel", FRONT, 0.03, 0.018, 0.058)


def rear_wheel_parts():
    wheel(REAR, REAR_R, 0.115)
    # Sprocket on the chain side, and the rear brake disc on the other.
    disc("steel", REAR, 0.105, 0.006, -0.075)
    disc("steel", REAR, 0.085, 0.004, 0.05)


def frame():
    spar = [(0.47, 0.935), (0.30, 0.875), (0.05, 0.80), (-0.12, 0.76), (-0.30, 0.70)]
    for s in (-1, 1):
        tube("steel", [at(p, 0.1 * s) for p in spar], 0.021, 10)
        cradle = [(0.46, 0.88), (0.38, 0.62), (0.26, 0.40), (0.08, 0.29), (-0.2, 0.29), (SWING[0], SWING[1])]
        tube("steel", [at(p, 0.095 * s) for p in cradle], 0.019, 10)
        # Seat rails and their braces.
        tube("steel", [at(p, 0.075 * s) for p in [(-0.12, 0.79), (-0.40, 0.85), (-0.66, 0.90)]], 0.016, 8)
        tube("steel", [at(p, 0.075 * s) for p in [(-0.30, 0.46), (-0.48, 0.66), (-0.62, 0.88)]], 0.014, 8)
        # Swingarm: pivot to the rear axle, with the chain side a little wider.
        tube("steel", [at(SWING, 0.085 * s), at((-0.45, 0.35), 0.09 * s), at(REAR, 0.075 * s)], 0.024, 10)
        disc("steel", REAR, 0.03, 0.02, 0.078 * s)
        # Foot pegs.
        box("steel", 0.215 * s, -(-0.03), 0.345, 0.075, 0.03, 0.022, 0.004)
        box("steel", 0.172 * s, 0.03, 0.34, 0.03, 0.05, 0.03, 0.004)
    box("steel", 0.0, 0.3, 0.33, 0.19, 0.03, 0.04, 0.008)
    box("steel", 0.0, 0.02, 0.4, 0.18, 0.04, 0.04, 0.008)
    # Head tube and the steering bearing.
    rod("steel", (0.46, 0.969), CROWN, 0.034)
    # Engine: case, cylinder, clutch cover and the sprocket.
    box("engine", 0.0, -0.01, 0.27, 0.16, 0.36, 0.27, 0.03)
    box("engine", 0.0, -0.15, 0.49, 0.13, 0.17, 0.22, 0.03, turn=(0.45, 0, 0))
    disc("engine", (-0.02, 0.4), 0.092, 0.03, 0.1)
    disc("steel", (-0.02, 0.4), 0.04, 0.036, 0.1)
    disc("steel", (-0.17, 0.36), 0.04, 0.006, -0.075)
    # Chain along the left side to the rear sprocket.
    top_a, top_b = (-0.17, 0.4), (REAR[0], REAR[1] + 0.105)
    low_a, low_b = (-0.17, 0.32), (REAR[0], REAR[1] - 0.105)
    for a, b in ((top_a, top_b), (low_a, low_b)):
        for i in range(44):
            p = between(a, b, (i + 0.5) / 44)
            box("black_steel", -0.075, -p[0], p[1] - 0.005, 0.008, 0.012, 0.01, 0.002)
    # Skid plate and radiators.
    box("steel", 0.0, 0.0, 0.245, 0.17, 0.46, 0.014, 0.004)
    for s in (-1, 1):
        box("steel", 0.098 * s, -0.37, 0.56, 0.05, 0.13, 0.27, 0.008, turn=(-0.3, 0, 0))
    # Exhaust: down the front, round the engine and back under the seat on the right.
    pipe = [(0.30, 0.64), (0.40, 0.52), (0.32, 0.38), (0.10, 0.31), (-0.12, 0.40), (-0.34, 0.62),
            (-0.5, 0.78), (-0.74, 0.88)]
    tube("pipe", [at(p, 0.15) for p in pipe], 0.025, 12)
    tube("pipe", [at((-0.46, 0.76), 0.165), at((-0.80, 0.9), 0.165)], 0.05, 16)
    disc("black_steel", (-0.8, 0.9), 0.045, 0.01, 0.165)
    # Rear shock with its spring, and the linkage under it.
    a, b = (-0.26, 0.80), (-0.33, 0.42)
    rod("black_steel", a, b, 0.016)
    turns, steps = 9, 12
    points = []
    for i in range(turns * steps + 1):
        t = i / (turns * steps)
        p = between(between(a, b, 0.12), between(a, b, 0.8), t)
        angle = math.tau * i / steps
        points.append((math.cos(angle) * 0.032, -p[0] + math.sin(angle) * 0.0, p[1] + math.sin(angle) * 0.032))
    tube("pipe", points, 0.0055, 6)
    rod("steel", b, (-0.38, 0.34), 0.012)
    box("steel", 0.0, 0.33, 0.33, 0.08, 0.05, 0.03, 0.006)


def plastics():
    for s in (-1, 1):
        # Radiator shrouds and the sides of the tank.
        slab("bike_dirt", [(0.45, 0.99), (0.30, 0.95), (0.08, 0.89), (-0.10, 0.85), (-0.14, 0.74),
                           (0.02, 0.64), (0.22, 0.60), (0.40, 0.66), (0.45, 0.80)], 0.122 * s, 0.03)
        # Number plates at the back, and the sides of the seat base.
        slab("bike_dirt", [(-0.18, 0.84), (-0.46, 0.91), (-0.72, 1.0), (-0.76, 0.96), (-0.72, 0.84),
                           (-0.45, 0.72), (-0.2, 0.7)], 0.1 * s, 0.025)
    # Tank cover between the shrouds.
    loft("bike_dirt", [(0.43, 0.075, 0.04, 1.0), (0.32, 0.11, 0.06, 0.975), (0.12, 0.12, 0.07, 0.93),
                       (-0.06, 0.105, 0.055, 0.905)])
    # The seat: long and flat, stepped at the front.
    loft("dseat", [(0.20, 0.05, 0.024, 0.905), (0.14, 0.09, 0.035, 0.91), (-0.05, 0.115, 0.04, 0.92),
                   (-0.35, 0.12, 0.04, 0.93), (-0.6, 0.1, 0.035, 0.94), (-0.7, 0.07, 0.03, 0.945)])
    # Rear guard behind the wheel.
    slab("bike_dirt", [(-0.55, 0.64), (-0.84, 0.8), (-0.9, 0.78), (-0.66, 0.58)], 0.0, 0.11)


def fork():
    """Everything that turns with the handlebar. Origin at the crown, on the steering axis."""
    for s in (-1, 1):
        # Upper tubes up to the top clamp, then the lower legs down to the axle.
        tube("pipe", [at(TOP, 0.093 * s), at(along(0, 0.26), 0.093 * s)], 0.021, 12)
        tube("black_steel", [at(along(0, 0.24), 0.093 * s), at(FRONT, 0.093 * s)], 0.029, 12)
        disc("steel", FRONT, 0.026, 0.018, 0.098 * s)
        box("steel", 0.1 * s, -(along(0, 0.2)[0] + 0.01), along(0, 0.2)[1], 0.014, 0.05, 0.05, 0.004)
    box("steel", 0.0, -CROWN[0], CROWN[1] - 0.02, 0.2, 0.06, 0.05, 0.012)
    box("steel", 0.0, -TOP[0], TOP[1] - 0.02, 0.2, 0.05, 0.04, 0.012)
    # Brake caliper on the right leg.
    box("steel", -0.075 * -1, -(FRONT[0] - 0.08), FRONT[1] + 0.05, 0.03, 0.06, 0.08, 0.006)
    # Front guard high over the wheel, and the plate in front of the bars.
    shell("bike_dirt", FRONT, FRONT_R + 0.035, 0.014, 0, 118, 0.17, flare=0.12)
    for s in (-1, 1):
        rod("steel", along(0, 0.2), (FRONT[0] + 0.0, FRONT[1] + FRONT_R + 0.03), 0.006, 0.054 * s, 0.054 * s)
    box("bike_dirt", 0.0, -0.575, 0.93, 0.27, 0.03, 0.24, 0.014, turn=(0.0, 0, 0))
    # Stem and handlebar with a crossbar, grips, levers.
    rod("steel", TOP, BAR, 0.022)
    bar = [at((GRIP[0] - 0.02, GRIP[1] - 0.005), -GRIP_SIDE), at((BAR[0] - 0.02, BAR[1] + 0.005), -0.3),
           at((BAR[0], BAR[1] + 0.06), -0.1), at((BAR[0], BAR[1] + 0.06), 0.1),
           at((BAR[0] - 0.02, BAR[1] + 0.005), 0.3), at((GRIP[0] - 0.02, GRIP[1] - 0.005), GRIP_SIDE)]
    tube("steel", bar, 0.0115, 12)
    tube("steel", [at((BAR[0] - 0.02, BAR[1] + 0.03), -0.28), at((BAR[0] - 0.02, BAR[1] + 0.03), 0.28)], 0.008, 8)
    for s in (-1, 1):
        tube("dseat", [at((GRIP[0] - 0.02, GRIP[1] - 0.005), 0.28 * s), at((GRIP[0] - 0.02, GRIP[1] - 0.005), GRIP_SIDE * s)],
             0.019, 14)
        # Lever and its clamp, a thin blade running forward.
        box("steel", 0.25 * s, -(GRIP[0] + 0.0), GRIP[1] - 0.012, 0.04, 0.04, 0.03, 0.008)
        tube("steel", [at((GRIP[0] + 0.02, GRIP[1] - 0.01), 0.25 * s), at((GRIP[0] + 0.14, GRIP[1] - 0.03), 0.27 * s)],
             0.005, 6)
    # Brake line from the right lever down the leg.
    tube("dseat", [at((GRIP[0] + 0.0, GRIP[1] - 0.02), -0.25), at((0.5, 1.0), -0.2),
                   at((0.62, 0.72), -0.12), at((FRONT[0] - 0.05, FRONT[1] + 0.05), -0.083)], 0.0035, 5)


def dirtbike():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    made = [
        part("frame", (0, 0, 0), lambda: (frame(), plastics())),
        part("fork", at(CROWN), fork),
        part("wheel_front", at(FRONT), front_wheel_parts),
        part("wheel_rear", at(REAR), rear_wheel_parts),
    ]
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "dirtbike.glb"), export_format="GLB",
                              use_selection=True, export_apply=True, export_animations=False)
    print("MADE dirtbike", sum(len(o.data.polygons) for o in made), "faces")


def main():
    dirtbike()
    if "render" in sys.argv:
        folder = sys.argv[sys.argv.index("render") + 1]
        # From ahead and to the right, a little below the bars, as the reference is taken.
        picture(os.path.join(folder, "dirtbike_render.png"), (-2.6, -3.1, 0.95), (0.0, -0.1, 0.52), 45, (1400, 880))
        picture(os.path.join(folder, "dirtbike_side.png"), (-4.2, 0.0, 0.62), (0.0, 0.0, 0.55), 45, (1400, 880))


if __name__ == "__main__":
    main()
