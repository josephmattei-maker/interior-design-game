# The brown muscle coupe (Car 2). Run: blender --background --python assets/blender/make_muscle.py
# Add "-- render <folder>" for pictures. Built on the hatchback's tools (make_cars.py): the body
# shell, wheel wells, interior, steering wheel and tyre profile are shared, with a longer, wider
# body, a fastback roof, a hood scoop, a dark grille and five-spoke wheels. Original design after
# docs/refs/vehicles/muscle_brown.webp for shape and proportion only: no badges, no plates.
# Blender's -Y is forward and +X is the car's left.
import math
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
import make_cars as mc
from kit import box, cyl, paint, tube
from make_cars import OUT, bumper, lamp_disc, part, roof, slab, v
from make_vehicles import linear, picture

# The shared tools read these at the time they run.
mc.WHEEL = 0.335
mc.FRONT_AXLE = 1.38
mc.REAR_AXLE = -1.34
mc.TRACK = 0.775
mc.ARCH = 0.39
mc.STATIONS = [(2.36, 0.77, 0.28, 0.63), (2.32, 0.83, 0.24, 0.69), (2.18, 0.89, 0.24, 0.75),
               (1.55, 0.925, 0.25, 0.83), (0.85, 0.94, 0.25, 0.975), (0.0, 0.94, 0.25, 1.00),
               (-1.0, 0.94, 0.25, 1.01), (-1.9, 0.93, 0.27, 1.03), (-2.25, 0.90, 0.31, 1.01),
               (-2.36, 0.85, 0.37, 0.95)]
# The paint keeps the hatchback's name inside the shared tools; it is renamed when exported.
paint("car_yellow", linear("7a4c22"), 0.28, "", metal=0.2)
paint("car_wheel", linear("b9bcc0"), 0.25, "", metal=0.9)

ROOF = mc.ROOF
BASE_Z = 1.0


def greenhouse():
    base_f, base_hw = 0.80, 0.875
    top_f, top_hw = 0.02, 0.70
    back_f, tail_f, tail_z = -1.08, -1.90, 1.05
    roof(top_f + 0.04, back_f - 0.04, top_hw + 0.015)
    for s in (-1, 1):
        def at_side(f, z):
            t = (z - BASE_Z) / (ROOF - BASE_Z)
            return (f, s * (base_hw + (top_hw - base_hw) * t), z)

        def pane(mat, outline, thick, bevel=0.0):
            slab(mat, [at_side(f, z) for f, z in outline], thick, bevel)

        pane("car_yellow", [(base_f + 0.04, BASE_Z), (top_f + 0.04, ROOF), (top_f - 0.07, ROOF),
                            (base_f - 0.10, BASE_Z)], 0.05, 0.015)
        pane("car_yellow", [(-0.34, BASE_Z), (-0.39, ROOF), (-0.48, ROOF), (-0.45, BASE_Z)], 0.045, 0.01)
        pane("car_yellow", [(-1.32, BASE_Z), (-1.0, ROOF), (back_f, ROOF), (tail_f, tail_z),
                            (tail_f, BASE_Z)], 0.05)
        pane("car_yellow", [(top_f, ROOF), (back_f, ROOF), (back_f, ROOF - 0.075), (top_f - 0.02, ROOF - 0.07)],
             0.048, 0.012)
        pane("car_yellow", [(base_f, BASE_Z + 0.035), (-1.5, BASE_Z + 0.04), (-1.5, BASE_Z - 0.02),
                            (base_f, BASE_Z - 0.02)], 0.05, 0.01)
        door = [(base_f - 0.12, BASE_Z + 0.04), (top_f - 0.085, ROOF - 0.075), (-0.30, ROOF - 0.075),
                (-0.29, BASE_Z + 0.04)]
        quarter = [(-0.51, BASE_Z + 0.04), (-0.53, ROOF - 0.075), (-0.99, ROOF - 0.085), (-1.27, BASE_Z + 0.045)]
        for outline in (door, quarter):
            pane("car_glass", outline, 0.008)
            loop = [v(*at_side(f, z)) for f, z in outline + outline[:1]]
            tube("car_trim", loop, 0.011, 6)
    screen = [(base_f - 0.03, -0.72, BASE_Z + 0.035), (base_f - 0.03, 0.72, BASE_Z + 0.035),
              (top_f + 0.005, 0.60, ROOF - 0.045), (top_f + 0.005, -0.60, ROOF - 0.045)]
    hatch = [(back_f - 0.05, -0.58, ROOF - 0.07), (back_f - 0.05, 0.58, ROOF - 0.07),
             (tail_f + 0.12, 0.70, tail_z + 0.06), (tail_f + 0.12, -0.70, tail_z + 0.06)]
    for corners in (screen, hatch):
        slab("car_glass", corners, 0.008)
        tube("car_trim", [v(*c) for c in corners + corners[:1]], 0.015, 8)
    slab("car_yellow", [(top_f + 0.045, -0.66, ROOF - 0.012), (top_f + 0.045, 0.66, ROOF - 0.012),
                        (top_f - 0.05, 0.66, ROOF + 0.004), (top_f - 0.05, -0.66, ROOF + 0.004)], 0.035, 0.012)
    slab("car_yellow", [(back_f, -0.66, ROOF - 0.01), (back_f, 0.66, ROOF - 0.01),
                        (back_f - 0.08, 0.62, ROOF - 0.075), (back_f - 0.08, -0.62, ROOF - 0.075)], 0.035, 0.01)
    for s in (-1, 1):
        slab("car_yellow", [(back_f, s * top_hw, ROOF - 0.004), (back_f - 0.06, s * 0.575, ROOF - 0.06),
                            (tail_f + 0.12, s * 0.715, tail_z + 0.05), (tail_f, s * base_hw, tail_z)], 0.04)
    # The rear deck behind the glass, a short flat lid.
    slab("car_yellow", [(tail_f + 0.02, -0.86, tail_z + 0.005), (tail_f + 0.02, 0.86, tail_z + 0.005),
                        (-2.28, 0.84, tail_z - 0.01), (-2.28, -0.84, tail_z - 0.01)], 0.04, 0.012)


def fender(side, cuts):
    """A bulge over a wheel: cuts of (f, half width, half height, middle height), at x = side."""
    verts, faces = [], []
    n = 14
    for f, wide, high, up in cuts:
        for i in range(n):
            a = math.tau * i / n
            verts.append((side + math.cos(a) * wide, -f, up + math.sin(a) * high))
    for i in range(len(cuts) - 1):
        for j in range(n):
            a, b = i * n + j, i * n + (j + 1) % n
            faces.append((a, a + n, b + n, b))
    faces.append(tuple(range(n)))
    faces.append(tuple(reversed(range(len(verts) - n, len(verts)))))
    return kit.mesh_part("car_yellow", verts, faces)


def haunches():
    for s in (-1, 1):
        x = s * 0.80
        fender(x, [(2.27, 0.11, 0.07, 0.715), (2.08, 0.15, 0.085, 0.765), (1.65, 0.16, 0.085, 0.835),
                   (1.25, 0.16, 0.08, 0.885), (0.85, 0.14, 0.07, 0.925), (0.55, 0.10, 0.05, 0.945)])
        fender(x, [(-0.7, 0.10, 0.05, 0.985), (-1.0, 0.15, 0.075, 0.99), (-1.35, 0.16, 0.085, 1.00),
                   (-1.85, 0.15, 0.08, 1.00), (-2.28, 0.11, 0.06, 0.975)])


def face():
    # A low chin grille and a dark upper bar, smoked lamps in the corners.
    box("car_dark", 0, -2.345, 0.40, 1.16, 0.04, 0.17, 0.012)
    for i in range(4):
        box("car_trim", 0, -2.368, 0.43 + i * 0.035, 1.12, 0.012, 0.012, 0.004)
    box("car_dark", 0, -2.33, 0.52, 0.50, 0.04, 0.10, 0.012)
    for s in (-1, 1):
        box("car_dark", s * 0.68, -2.29, 0.50, 0.34, 0.05, 0.17, 0.05)
        lamp_disc("car_chrome", 2.31, s * 0.68, 0.565, 0.085, 0.03)
        lamp_disc("car_headlamp", 2.321, s * 0.68, 0.565, 0.068, 0.03)
        box("car_amber", s * 0.68, -2.325, 0.40, 0.2, 0.03, 0.05, 0.015)
    # Hood scoop: a raised bar with a dark mouth.
    box("car_yellow", 0.0, -1.50, 0.835, 0.52, 0.64, 0.06, 0.03)
    box("car_dark", 0.0, -1.83, 0.85, 0.44, 0.02, 0.04, 0.008)


def trimmings():
    # Front chin and rear bumper: dark bars across the ends, body colour above.
    box("car_trim", 0, -2.36, 0.285, 1.78, 0.09, 0.12, 0.03)
    box("car_trim", 0, 2.34, 0.34, 1.76, 0.09, 0.14, 0.03)
    for s in (-1, 1):
        side = s * 0.945
        # Side scoop ahead of the rear wheel, the sill and the door gaps.
        box("car_dark", s * 0.948, 1.10, 0.66, 0.02, 0.30, 0.08, 0.008)
        box("car_trim", side - s * 0.004, 0.0, 0.265, 0.04, 2.0, 0.06, 0.012)
        for line in ([(0.74, 0.97), (0.78, 0.65), (0.72, 0.31)], [(-0.45, 0.98), (-0.47, 0.31)],
                     [(0.72, 0.31), (-0.47, 0.31)]):
            tube("car_dark", [v(f, s * 0.947, z) for f, z in line], 0.0045, 5)
        box("car_trim", s * 0.955, 0.36, 0.86, 0.016, 0.14, 0.032, 0.008)
        for f in (mc.FRONT_AXLE, mc.REAR_AXLE):
            lip = [v(f + math.cos(a) * (mc.ARCH + 0.008), s * 0.94, mc.WHEEL + math.sin(a) * (mc.ARCH + 0.008))
                   for a in (math.pi * i / 24 for i in range(25))]
            tube("car_yellow", lip, 0.016, 8)
        # Mirrors on the doors.
        tube("car_trim", [v(0.70, s * 0.80, 1.0), v(0.66, s * 0.90, 1.06), v(0.64, s * 0.95, 1.075)], 0.016, 8)
        box("car_trim", s * 1.0, -0.62, 1.04, 0.16, 0.095, 0.11, 0.04)
        # Tail lamps across the back, the three-bar look kept plain.
        box("car_taillamp", s * 0.58, 2.35, 0.80, 0.42, 0.03, 0.14, 0.02)
        box("car_amber", s * 0.80, 2.345, 0.80, 0.07, 0.026, 0.14, 0.012)
    box("car_chrome", 0, 2.352, 0.80, 0.30, 0.012, 0.06, 0.008)


def wheel():
    """Five-spoke alloy, deep tyre. Made at the origin, outer face toward +X."""
    k = mc.WHEEL / 0.30
    profile = [(-0.105, -0.085), (-0.11, -0.03), (-0.085, -0.004), (-0.03, 0.0), (0.03, 0.0),
               (0.085, -0.004), (0.11, -0.03), (0.105, -0.085)]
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
    for x, r in ((0.056, 0.236), (0.066, 0.222)):
        tube("car_wheel", [(x, math.cos(a) * r, math.sin(a) * r)
                           for a in (math.tau * i / 40 for i in range(41))], 0.013, 8)
    for i in range(5):
        a = math.tau * i / 5 + math.pi / 2
        end = (0.055, math.cos(a) * 0.22, math.sin(a) * 0.22)
        mid = (0.07, math.cos(a + 0.12) * 0.12, math.sin(a + 0.12) * 0.12)
        tube("car_wheel", [(0.078, 0, 0), mid, end], 0.026, 8)
    cyl("car_wheel", 0.07, 0, -0.02, 0.062, 0.04, turn=flat, sides=24)
    cyl("car_dark", 0.092, 0, -0.008, 0.026, 0.016, turn=flat, sides=16)


def muscle():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    made = [part("body", (0, 0, 0), lambda: (mc.shell(), greenhouse(), mc.inside(), face(), trimmings(), haunches())),
            part("helm", mc.HUB, mc.steering_wheel)]
    for name, f, s in (("wheel_fl", mc.FRONT_AXLE, 1), ("wheel_fr", mc.FRONT_AXLE, -1),
                       ("wheel_rl", mc.REAR_AXLE, 1), ("wheel_rr", mc.REAR_AXLE, -1)):
        model = part(name, (0, 0, 0), wheel)
        if s < 0:
            model.rotation_euler = (0, 0, math.pi)
            bpy.ops.object.select_all(action="DESELECT")
            model.select_set(True)
            bpy.context.view_layer.objects.active = model
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        model.location = v(f, s * mc.TRACK, mc.WHEEL)
        made.append(model)
    bpy.data.materials["car_yellow"].name = "car_brown"
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "muscle.glb"), export_format="GLB",
                              use_selection=True, export_apply=True, export_animations=False)
    print("MADE muscle", sum(len(o.data.polygons) for o in made), "faces")


def main():
    muscle()
    if "render" in sys.argv:
        folder = sys.argv[sys.argv.index("render") + 1]
        bpy.ops.mesh.primitive_plane_add(size=60)
        ground = bpy.context.object
        floor = bpy.data.materials.new("floor")
        floor.use_nodes = True
        floor.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*linear("868d93"), 1)
        ground.data.materials.append(floor)

        def shot(name, turn, rise, far, lens):
            a, e = math.radians(turn), math.radians(rise)
            target = Vector((0.0, 0.0, 0.55))
            eye = target + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * far
            picture(os.path.join(folder, name), tuple(eye), tuple(target), lens, (1500, 1060))

        shot("muscle_ref.png", 38, 24, 9.6, 70)
        shot("muscle_side.png", 90, 5, 13.0, 85)
        shot("muscle_back.png", 145, 20, 12.0, 85)


if __name__ == "__main__":
    main()
