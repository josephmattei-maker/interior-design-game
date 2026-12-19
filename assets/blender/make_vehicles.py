# The vehicles of the town. Run: blender --background --python assets/blender/make_vehicles.py
# Add "-- render <folder>" to also take a picture like each reference.
# Each moving part is its own node, with its origin where it turns. Blender's -Y is forward.
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import box, cyl, lathe, paint, tube

OUT = os.path.join(kit.ROOT, "assets", "models", "vehicles")


def linear(hex_colour):
    def one(v):
        v /= 255.0
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return tuple(one(int(hex_colour[i:i + 2], 16)) for i in (0, 2, 4))


paint("bike_red", linear("c40a08"), 0.28, "", metal=0.25)
paint("tyre", linear("454745"), 0.85, "")
paint("rim", linear("868d8e"), 0.3, "", metal=0.85)
paint("spoke", linear("6f7476"), 0.35, "", metal=0.9)
paint("alloy", linear("8a8d8f"), 0.35, "", metal=0.75)
paint("saddle", linear("3f413f"), 0.6, "")
paint("reflector", linear("ff9a14"), 0.25, "", glow=0.35)

WHEEL = 0.33
WHEELBASE = 1.07
# Forward and up of the points the frame hangs on.
REAR = (-0.53, WHEEL)
FRONT = (0.54, WHEEL)
CRANK = (-0.085, 0.31)
HEAD_TOP = (0.33, 0.93)
HEAD_LOW = (0.375, 0.79)
SEAT_TOP = (-0.245, 0.74)
PIVOT = (-0.13, 0.40)


def at(point, side=0.0):
    """(forward, up) in the bike's side view to Blender's axes."""
    return (side, -point[0], point[1])


def between(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def rod(mat, a, b, radius, side=0.0, side_b=None, sides=14):
    return tube(mat, [at(a, side), at(b, side if side_b is None else side_b)], radius, sides)


def disc(mat, centre, radius, thick, side=0.0, sides=36):
    """A flat round plate facing sideways."""
    return cyl(mat, side, -centre[0], centre[1] - thick / 2, radius, thick,
               turn=(0, math.pi / 2, 0), sides=sides)


def ring(mat, centre, radius, profile, side=0.0, sides=64):
    """Spins a cross-section of (across, out) round an axle that runs sideways."""
    verts, faces = [], []
    for i in range(sides):
        a = math.tau * i / sides
        for across, out in profile:
            r = radius + out
            verts.append((side + across, -centre[0] + math.cos(a) * r, centre[1] + math.sin(a) * r))
    n = len(profile)
    for i in range(sides):
        for j in range(n):
            a, b = i * n + j, i * n + (j + 1) % n
            c, d = ((i + 1) % sides) * n + j, ((i + 1) % sides) * n + (j + 1) % n
            faces.append((a, c, d, b))
    return kit.mesh_part(mat, verts, faces)


def round_profile(width, height, steps=12):
    return [(math.cos(math.tau * i / steps) * width / 2, math.sin(math.tau * i / steps) * height / 2)
            for i in range(steps)]


def wheel(centre):
    ring("tyre", centre, WHEEL - 0.026, round_profile(0.052, 0.05))
    # Knobs: two staggered rows.
    for i in range(72):
        a = math.tau * i / 72
        out = WHEEL - 0.004
        side = 0.012 if i % 2 else -0.012
        box("tyre", side, -centre[0] + math.cos(a) * out, centre[1] + math.sin(a) * out - 0.004,
            0.018, 0.014, 0.008, 0.002, turn=(a - math.pi / 2, 0, 0))
    ring("rim", centre, WHEEL - 0.06, [(-0.016, -0.012), (0.016, -0.012), (0.018, 0.014),
                                      (-0.018, 0.014)])
    disc("alloy", centre, 0.028, 0.11)
    disc("alloy", centre, 0.012, 0.14)
    for i in range(32):
        a = math.tau * i / 32
        side = 0.035 if i % 2 else -0.035
        # Spokes leave the hub at a slant and cross.
        start = a + (0.9 if i % 4 < 2 else -0.9)
        tube("spoke", [(side, -centre[0] + math.cos(start) * 0.025, centre[1] + math.sin(start) * 0.025),
                       (0.0, -centre[0] + math.cos(a) * (WHEEL - 0.07), centre[1] + math.sin(a) * (WHEEL - 0.07))],
             0.0016, 5)


def reflector(centre):
    """One on each wheel, so that you can see it going round."""
    for s in (-1, 1):
        box("reflector", 0.014 * s, -centre[0], centre[1] + 0.185, 0.008, 0.07, 0.034, 0.006)


def frame():
    # The two big tubes that cross, as on the reference.
    rod("bike_red", (CRANK[0] + 0.01, CRANK[1] + 0.01), HEAD_LOW, 0.038)
    rod("bike_red", PIVOT, HEAD_TOP, 0.022)
    rod("bike_red", HEAD_LOW, HEAD_TOP, 0.034)
    rod("bike_red", (-0.215, 0.66), between(CRANK, HEAD_LOW, 0.52), 0.028)
    rod("bike_red", (CRANK[0] - 0.02, CRANK[1] + 0.06), SEAT_TOP, 0.024)
    rod("bike_red", CRANK, PIVOT, 0.03)
    disc("bike_red", CRANK, 0.042, 0.085)
    # Swingarm, both sides of the wheel.
    for s in (-1, 1):
        rod("bike_red", CRANK, REAR, 0.016, 0.03 * s, 0.065 * s)
        rod("bike_red", (-0.215, 0.56), REAR, 0.012, 0.028 * s, 0.065 * s)
        disc("bike_red", REAR, 0.026, 0.012, 0.066 * s)
    rod("bike_red", (-0.205, 0.54), (-0.14, 0.34), 0.016)
    # Shock with its coil.
    a, b = (-0.2, 0.52), (0.02, 0.535)
    rod("alloy", a, b, 0.012)
    turns, steps = 8, 12
    points = []
    for i in range(turns * steps + 1):
        t = i / (turns * steps)
        p = between(between(a, b, 0.18), between(a, b, 0.82), t)
        angle = math.tau * i / steps
        points.append((math.cos(angle) * 0.026, -p[0], p[1] + math.sin(angle) * 0.026))
    tube("spoke", points, 0.0045, 6)
    for end in (a, b):
        disc("alloy", end, 0.018, 0.05)
    # Seatpost and saddle.
    rod("alloy", SEAT_TOP, (-0.29, 0.895), 0.014)
    saddle()
    rod("alloy", (-0.33, 0.9), (-0.24, 0.9), 0.008, 0.025)
    rod("alloy", (-0.33, 0.9), (-0.24, 0.9), 0.008, -0.025)
    # Cogs, chain and derailleur, on the right-hand side.
    for i, r in enumerate((0.05, 0.042, 0.034, 0.026)):
        disc("alloy", REAR, r, 0.004, 0.038 + i * 0.008)
    top_a, top_b = (CRANK[0], CRANK[1] + 0.088), (REAR[0], REAR[1] + 0.046)
    low_a, low_b = (CRANK[0], CRANK[1] - 0.088), (REAR[0] - 0.02, REAR[1] - 0.11)
    for a, b in ((top_a, top_b), (low_a, low_b)):
        for i in range(40):
            p = between(a, b, (i + 0.5) / 40)
            box("spoke", 0.05, -p[0], p[1] - 0.005, 0.008, 0.012, 0.01, 0.002)
    rod("alloy", (REAR[0], REAR[1] - 0.02), (REAR[0] - 0.02, REAR[1] - 0.11), 0.01, 0.055)
    disc("alloy", (REAR[0] - 0.02, REAR[1] - 0.11), 0.022, 0.012, 0.05)
    # Brake cables along the top tube, and the rear brake.
    tube("saddle", [at((0.34, 0.9), 0.04), at((0.12, 0.74), 0.028), at((-0.2, 0.62), 0.03),
                    at((-0.4, 0.5), 0.045)], 0.003, 5)
    for s in (-1, 1):
        box("alloy", 0.042 * s, 0.33, 0.47, 0.016, 0.03, 0.07, 0.006, turn=(0.5, 0, 0))


def saddle():
    """One smooth shape: wide at the back, narrowing to a nose."""
    # Forward, half width, half height, middle height.
    cuts = [(-0.385, 0.03, 0.008, 0.936), (-0.37, 0.062, 0.02, 0.932), (-0.32, 0.068, 0.022, 0.931),
            (-0.27, 0.04, 0.02, 0.932), (-0.22, 0.024, 0.018, 0.933), (-0.15, 0.02, 0.017, 0.933),
            (-0.125, 0.008, 0.008, 0.93)]
    sides = 16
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
    kit.mesh_part("saddle", verts, faces)


def fork():
    """Everything that turns with the handlebar. Origin on the steering axis at the head tube."""
    lean = (HEAD_TOP[0] - HEAD_LOW[0], HEAD_TOP[1] - HEAD_LOW[1])
    crown = (HEAD_LOW[0] + 0.02, HEAD_LOW[1] - 0.06)
    for s in (-1, 1):
        rod("bike_red", (crown[0], crown[1]), between(crown, FRONT, 0.55), 0.028, 0.062 * s)
        rod("bike_red", between(crown, FRONT, 0.5), FRONT, 0.02, 0.062 * s)
        disc("bike_red", FRONT, 0.03, 0.02, 0.066 * s)
        box("alloy", 0.045 * s, -(FRONT[0] - 0.085), FRONT[1] + 0.27, 0.018, 0.035, 0.08, 0.006, turn=(-0.3, 0, 0))
    box("bike_red", 0, -crown[0], crown[1] - 0.02, 0.16, 0.07, 0.045, 0.018)
    rod("bike_red", crown, HEAD_LOW, 0.024)
    stem_base = (HEAD_TOP[0] + lean[0] * 0.3, HEAD_TOP[1] + lean[1] * 0.3)
    bar = (stem_base[0] + 0.075, stem_base[1] + 0.085)
    rod("alloy", HEAD_TOP, stem_base, 0.018)
    rod("bike_red", stem_base, bar, 0.022)
    half = 0.33
    tube("alloy", [at((bar[0] - 0.035, bar[1] + 0.025), -half), at((bar[0], bar[1] + 0.01), -0.12),
                   at(bar, 0.0), at((bar[0], bar[1] + 0.01), 0.12),
                   at((bar[0] - 0.035, bar[1] + 0.025), half)], 0.012, 12)
    for s in (-1, 1):
        grip = (bar[0] - 0.035, bar[1] + 0.025)
        tube("saddle", [at((grip[0] + 0.011, grip[1] - 0.007), 0.22 * s), at(grip, 0.345 * s)], 0.018, 16)
        box("alloy", 0.2 * s, -(grip[0] + 0.035), grip[1] - 0.02, 0.035, 0.045, 0.035, 0.01)
        tube("alloy", [at((grip[0] + 0.055, grip[1]), 0.2 * s), at((grip[0] + 0.065, grip[1] - 0.02), 0.27 * s)], 0.005, 6)
        tube("saddle", [at((grip[0] + 0.04, grip[1]), 0.19 * s), at((0.47, 0.98), 0.08 * s),
                        at((0.45, 0.72), 0.05 * s), at((FRONT[0] - 0.08, 0.62), 0.04 * s)], 0.003, 5)


def chainset():
    for r, side in ((0.095, 0.05), (0.072, 0.04)):
        ring("alloy", CRANK, r - 0.008, [(-0.002, -0.008), (0.002, -0.008), (0.002, 0.008), (-0.002, 0.008)], side)
        for i in range(36):
            a = math.tau * i / 36
            box("alloy", side, -CRANK[0] + math.cos(a) * (r + 0.002), CRANK[1] + math.sin(a) * (r + 0.002) - 0.003,
                0.004, 0.007, 0.006, 0.001, turn=(a - math.pi / 2, 0, 0))
    for i in range(5):
        a = math.tau * i / 5
        rod("alloy", CRANK, (CRANK[0] + math.cos(a) * 0.072, CRANK[1] + math.sin(a) * 0.072), 0.009, 0.053)
    disc("alloy", CRANK, 0.03, 0.14)
    # One crank arm up and one down, each on its own side.
    for s, up in ((1, -1), (-1, 1)):
        end = (CRANK[0] + 0.045 * up, CRANK[1] + 0.164 * up)
        rod("alloy", CRANK, end, 0.012, 0.074 * s)


def pedal(side, up):
    end = (CRANK[0] + 0.045 * up, CRANK[1] + 0.164 * up)
    rod("alloy", end, end, 0.001)
    tube("alloy", [at(end, 0.07 * side), at(end, 0.11 * side)], 0.007, 8)
    for dx in (-0.035, 0.035):
        box("saddle", 0.125 * side, -(end[0] + dx), end[1] - 0.012, 0.085, 0.016, 0.024, 0.004)
    for edge in (0.085, 0.165):
        box("alloy", edge * side, -end[0], end[1] - 0.008, 0.008, 0.085, 0.016, 0.003)


def part(name, origin, build):
    """Builds, joins into one object and puts its origin where it turns."""
    kit.parts.clear()
    build()
    bpy.ops.object.select_all(action="DESELECT")
    for p in kit.parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = kit.parts[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    model = bpy.context.view_layer.objects.active
    bpy.context.scene.cursor.location = origin
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    model.name = name
    # Built with the chain on +X, which is the bike's left; it belongs on the right.
    model.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
    model.data.flip_normals()
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
    return model


def bicycle():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    crank_low = (CRANK[0] + 0.045 * -1, CRANK[1] - 0.164)
    crank_high = (CRANK[0] + 0.045, CRANK[1] + 0.164)
    made = [
        part("frame", (0, 0, 0), frame),
        part("fork", at(HEAD_LOW), fork),
        part("wheel_front", at(FRONT), lambda: (wheel(FRONT), reflector(FRONT))),
        part("wheel_rear", at(REAR), lambda: (wheel(REAR), reflector(REAR))),
        part("crank", at(CRANK), chainset),
        part("pedal_right", at(crank_low), lambda: pedal(1, -1)),
        part("pedal_left", at(crank_high), lambda: pedal(-1, 1)),
    ]
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "bicycle.glb"), export_format="GLB",
                              use_selection=True, export_apply=True, export_animations=False)
    print("MADE bicycle", sum(len(o.data.polygons) for o in made), "faces")


def picture(path, eye, target, lens, size):
    """A studio shot on white, to set beside the reference."""
    scene = bpy.context.scene
    camera = bpy.data.cameras.new("camera")
    camera.lens = lens
    shot = bpy.data.objects.new("camera", camera)
    scene.collection.objects.link(shot)
    shot.location = eye
    shot.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    scene.camera = shot
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 2.0
    sun.rotation_euler = (math.radians(40), math.radians(25), 0)
    scene.collection.objects.link(sun)
    world = bpy.data.worlds.new("white")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    scene.world = world
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    bicycle()
    if "render" in sys.argv:
        folder = sys.argv[sys.argv.index("render") + 1]
        # From ahead and to the right of the bike, as the reference is taken.
        picture(os.path.join(folder, "bicycle_render.png"), (-2.15, -1.75, 1.15), (0.0, -0.05, 0.47), 55, (1400, 980))


if __name__ == "__main__":
    main()
