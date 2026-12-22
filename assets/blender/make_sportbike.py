# The motorbike (road sport bike). Run: blender --background --python assets/blender/make_sportbike.py
# Add "-- render <folder>" for pictures. Same node layout as the dirt bike: frame, fork (turns
# with the bars), wheel_front, wheel_rear. Original design after docs/refs/vehicles/sportbike.jpg
# for shape and proportion only: no badges, no brand shapes. Side-view points are (forward, up).
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import box, tube
from make_vehicles import OUT, at, between, disc, linear, part, picture, ring, rod, round_profile
from make_dirtbike import slab, loft

kit.paint("bike_sport", linear("d0300f"), 0.22, "", metal=0.15)
kit.paint("styre", linear("1d1d20"), 0.8, "")
kit.paint("salloy", linear("5c5f66"), 0.35, "", metal=0.85)
kit.paint("sblack", linear("26272b"), 0.5, "", metal=0.3)
kit.paint("sengine", linear("3b3d43"), 0.5, "", metal=0.6)
kit.paint("ssteel", linear("b9bcc3"), 0.3, "", metal=0.85)
kit.paint("sscreen", linear("c9d3da"), 0.15, "", alpha=0.4)
kit.paint("slamp", linear("f1eed8"), 0.2, "")
kit.paint("sindicator", linear("e08a1a"), 0.3, "")
kit.paint("stail", linear("a31212"), 0.3, "")
kit.paint("sseat", linear("18181b"), 0.8, "")

REAR = (-0.72, 0.31)
FRONT = (0.73, 0.30)
REAR_R = 0.31
FRONT_R = 0.30
CROWN = (0.50, 0.80)
TOP = (0.465, 0.865)
SWING = (-0.30, 0.38)
GRIP = (0.455, 0.955)
GRIP_SIDE = 0.31


def along(t):
    d = (FRONT[0] - CROWN[0], FRONT[1] - CROWN[1])
    n = math.hypot(*d)
    return (CROWN[0] + d[0] / n * t, CROWN[1] + d[1] / n * t)


def wheel(centre, radius, width, sprocket):
    ring("styre", centre, radius - 0.05, round_profile(width, 0.10))
    ring("salloy", centre, radius - 0.10, [(-0.035, -0.02), (0.035, -0.02), (0.04, 0.02), (-0.04, 0.02)])
    disc("salloy", centre, 0.05, width * 0.6)
    for i in range(5):
        a = math.tau * i / 5 + 0.3
        for side in (-0.012, 0.012):
            # Each spoke is tapered: wide at the hub, narrow at the rim, and bent a little.
            box("salloy", side, -centre[0] + math.cos(a) * 0.13, centre[1] + math.sin(a) * 0.13,
                0.012, 0.17, 0.034, 0.004, turn=(a, 0, 0))
            box("salloy", side, -centre[0] + math.cos(a + 0.12) * 0.19, centre[1] + math.sin(a + 0.12) * 0.19,
                0.012, 0.06, 0.016, 0.003, turn=(a + 0.12, 0, 0))
    if sprocket:
        disc("ssteel", centre, 0.075, 0.005, -0.065)
    else:
        for s in (-1, 1):
            disc("ssteel", centre, 0.165, 0.004, 0.058 * s)
            disc("salloy", centre, 0.12, 0.006, 0.058 * s)
            disc("ssteel", centre, 0.08, 0.008, 0.058 * s)


def frame():
    # Engine block, the cylinders and the round cover.
    box("sengine", 0.0, -0.01, 0.30, 0.16, 0.32, 0.22, 0.03)
    box("sengine", 0.0, -0.2, 0.46, 0.16, 0.22, 0.15, 0.03, turn=(0.5, 0, 0))
    for s in (-1, 1):
        disc("sengine", (0.0, 0.42), 0.095, 0.03, 0.095 * s)
        disc("sblack", (0.0, 0.42), 0.045, 0.034, 0.095 * s)
        # Frame beams from the head to the swingarm pivot.
        tube("salloy", [at((0.43, 0.84), 0.11 * s), at((0.15, 0.78), 0.12 * s), at((-0.12, 0.66), 0.115 * s),
                        at(SWING, 0.1 * s)], 0.027, 10)
        # Swingarm to the rear axle.
        tube("salloy", [at(SWING, 0.095 * s), at((-0.5, 0.36), 0.1 * s), at(REAR, 0.09 * s)], 0.028, 10)
        # Foot pegs and their hangers.
        tube("sblack", [at((-0.12, 0.52), 0.1 * s), at((-0.3, 0.42), 0.2 * s)], 0.014, 8)
        box("ssteel", 0.22 * s, 0.3, 0.405, 0.07, 0.03, 0.02, 0.004)
        # Rear sets, subframe rail under the seat.
        tube("sblack", [at((-0.2, 0.68), 0.075 * s), at((-0.7, 0.76), 0.06 * s)], 0.015, 8)
    # Rear shock and linkage.
    rod("sblack", (-0.22, 0.7), (-0.35, 0.42), 0.016)
    # Chain on the left side.
    for i in range(30):
        p = between((-0.17, 0.38), (REAR[0], REAR[1] + 0.075), (i + 0.5) / 30)
        box("sblack", 0.065, -p[0], p[1] - 0.005, 0.008, 0.012, 0.01, 0.002)
    # Exhaust: three pipes down the right under the engine to a big silver can pointing up and back.
    tube("ssteel", [at((0.20, 0.3), -0.115), at((0.0, 0.22), -0.115), at((-0.25, 0.24), -0.13)], 0.03, 12)
    tube("ssteel", [at((-0.22, 0.26), -0.14), at((-0.45, 0.31), -0.16), at((-0.78, 0.5), -0.17)], 0.07, 18)
    disc("sblack", (-0.8, 0.51), 0.055, 0.01, -0.17)
    # Fairing in flat panels with sharp edges, as the reference has: a faceted nose, two side
    # panels reaching down to the belly pan, and the pan itself.
    loft("bike_sport", [(0.88, 0.012, 0.03, 0.74), (0.80, 0.06, 0.09, 0.78), (0.64, 0.095, 0.13, 0.86),
                        (0.40, 0.105, 0.10, 0.90)], sides=6)
    for s in (-1, 1):
        slab("bike_sport", [(0.86, 0.72), (0.74, 0.90), (0.56, 0.985), (0.22, 0.99), (0.0, 0.93), (0.10, 0.80),
                            (0.40, 0.62), (0.66, 0.60)], 0.105 * s, 0.03)
        slab("bike_sport", [(0.66, 0.60), (0.40, 0.62), (0.22, 0.44), (0.02, 0.38), (-0.02, 0.20), (0.18, 0.16),
                            (0.46, 0.17), (0.56, 0.40)], 0.095 * s, 0.03)
        # A vent cut in the side panel, dark.
        slab("sblack", [(0.30, 0.78), (0.12, 0.66), (0.14, 0.52), (0.30, 0.60)], 0.107 * s, 0.032)
    box("bike_sport", 0.0, -0.20, 0.155, 0.19, 0.64, 0.02, 0.01)
    # Tank over the frame and the seat behind it, the tail rising to a point.
    loft("bike_sport", [(0.46, 0.07, 0.05, 0.90), (0.32, 0.125, 0.11, 0.86), (0.08, 0.14, 0.13, 0.84),
                        (-0.14, 0.11, 0.09, 0.82)])
    for s in (-1, 1):
        slab("sblack", [(0.2, 0.78), (-0.1, 0.8), (-0.38, 0.82), (-0.34, 0.68), (-0.05, 0.58), (0.2, 0.6)], 0.09 * s, 0.03)
    loft("sseat", [(-0.1, 0.1, 0.04, 0.80), (-0.3, 0.14, 0.045, 0.805), (-0.5, 0.11, 0.04, 0.82)])
    loft("bike_sport", [(-0.12, 0.1, 0.05, 0.80), (-0.4, 0.095, 0.06, 0.80), (-0.6, 0.095, 0.06, 0.84), (-0.8, 0.045, 0.05, 0.89),
                        (-0.95, 0.015, 0.03, 0.925)])
    # Number plate hanger and lamp at the back.
    tube("sblack", [at((-0.55, 0.62)), at((-0.82, 0.55)), at((-0.9, 0.5))], 0.012, 8)
    box("stail", 0.0, 0.94, 0.78, 0.12, 0.03, 0.04, 0.008)
    box("sindicator", 0.1, 0.9, 0.55, 0.035, 0.035, 0.03, 0.01)
    box("sindicator", -0.1, 0.9, 0.55, 0.035, 0.035, 0.03, 0.01)
    # Windscreen: a clear plate swept up from the nose.
    slab("sscreen", [(0.62, 0.95), (0.50, 1.20), (0.46, 1.20), (0.52, 0.95)], 0.0, 0.2)
    # Headlamp lens in the nose, indicators on the sides.
    box("slamp", 0.0, -0.765, 0.775, 0.1, 0.03, 0.045, 0.01)
    for s in (-1, 1):
        box("sindicator", 0.075 * s, -0.73, 0.805, 0.04, 0.03, 0.025, 0.008)


def fork():
    """Everything that turns with the bars. Origin at the crown."""
    for s in (-1, 1):
        tube("ssteel", [at(TOP, 0.095 * s), at(along(0.2), 0.095 * s)], 0.022, 12)
        tube("sblack", [at(along(0.19), 0.095 * s), at(FRONT, 0.095 * s)], 0.029, 12)
        disc("salloy", FRONT, 0.024, 0.02, 0.1 * s)
        # Brake caliper behind each leg.
        box("sblack", 0.083 * s, -(FRONT[0] - 0.12), FRONT[1] + 0.06, 0.04, 0.06, 0.1, 0.01)
        # Clip-on bar and its grip, pointing out and a little forward.
        tube("ssteel", [at((TOP[0] + 0.01, TOP[1] + 0.02), 0.1 * s), at((GRIP[0], GRIP[1]), 0.2 * s),
                        at((GRIP[0] - 0.01, GRIP[1] - 0.005), 0.26 * s)], 0.011, 10)
        tube("sblack", [at((GRIP[0] - 0.01, GRIP[1] - 0.005), 0.25 * s), at((GRIP[0] - 0.015, GRIP[1] - 0.008), GRIP_SIDE * s)],
             0.0185, 14)
        # Levers and mirrors.
        tube("ssteel", [at((GRIP[0] + 0.01, GRIP[1]), 0.26 * s), at((GRIP[0] + 0.13, GRIP[1] - 0.03), 0.27 * s)], 0.005, 6)
        rod("sblack", (GRIP[0] + 0.04, GRIP[1] + 0.07), (GRIP[0] + 0.02, GRIP[1] + 0.02), 0.006, 0.11 * s, 0.11 * s)
        box("sblack", 0.15 * s, -(GRIP[0] + 0.04), GRIP[1] + 0.08, 0.075, 0.04, 0.04, 0.012)
    box("ssteel", 0.0, -CROWN[0], CROWN[1] - 0.02, 0.21, 0.06, 0.05, 0.012)
    box("ssteel", 0.0, -TOP[0], TOP[1] - 0.02, 0.2, 0.05, 0.04, 0.012)
    rod("ssteel", (0.48, 0.86), CROWN, 0.034)
    # Front guard: a low curve close over the tyre, black.
    from make_dirtbike import shell
    shell("sblack", FRONT, FRONT_R + 0.02, 0.012, 15, 105, 0.15, flare=0.03)


def part_front():
    wheel(FRONT, FRONT_R, 0.12, False)


def part_rear():
    wheel(REAR, REAR_R, 0.18, True)


def sportbike():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    made = [
        part("frame", (0, 0, 0), frame),
        part("fork", at(CROWN), fork),
        part("wheel_front", at(FRONT), part_front),
        part("wheel_rear", at(REAR), part_rear),
    ]
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "sportbike.glb"), export_format="GLB",
                              use_selection=True, export_apply=True, export_animations=False)
    print("MADE sportbike", sum(len(o.data.polygons) for o in made), "faces")


def main():
    sportbike()
    if "render" in sys.argv:
        folder = sys.argv[sys.argv.index("render") + 1]
        picture(os.path.join(folder, "sportbike_side.png"), (-4.2, 0.0, 0.62), (0.0, 0.0, 0.55), 45, (1400, 880))
        picture(os.path.join(folder, "sportbike_3q.png"), (-2.6, -3.1, 0.95), (0.0, -0.1, 0.52), 45, (1400, 880))


if __name__ == "__main__":
    main()
