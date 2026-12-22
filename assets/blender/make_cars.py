# The cars of the town. Run: blender --background --python assets/blender/make_cars.py
# Add "-- render <folder>" to also take a picture from where the reference was taken.
# The body, each wheel and the steering wheel ("helm", since Godot turns names ending in wheel into
# suspension) are their own nodes, wheels with their origins on the
# axles and the steering wheel on its hub.
# Blender's -Y is forward and +X is the car's left.
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import box, cyl, paint, tube
from make_vehicles import OUT, linear, picture

paint("car_yellow", linear("ecd071"), 0.3, "", metal=0.1)
paint("car_trim", linear("26242a"), 0.5, "")
paint("car_dark", linear("121214"), 0.7, "")
paint("car_glass", linear("39434a"), 0.04, "", metal=0.4, alpha=0.55)
paint("car_chrome", linear("b9bcc0"), 0.12, "", metal=1.0)
paint("car_lens", linear("9aa0a4"), 0.04, "", metal=0.9)
paint("car_red", linear("b4120c"), 0.25, "")
# The lamps are their own materials so the game can light only them.
paint("car_headlamp", linear("9aa0a4"), 0.04, "", metal=0.9)
paint("car_taillamp", linear("b4120c"), 0.25, "")
paint("car_amber", linear("e07a10"), 0.25, "")
paint("car_seat", linear("3a3432"), 0.85, "")
paint("car_tyre", linear("151517"), 0.9, "")
paint("car_wheel", linear("6c7076"), 0.32, "", metal=0.85)

# Metres. f is how far forward of the middle.
WHEEL = 0.30
FRONT_AXLE = 1.17
REAR_AXLE = -1.18
TRACK = 0.69
ARCH = 0.355
# Along the body: f, half width, underside, top.
STATIONS = [(1.86, 0.715, 0.235, 0.665), (1.83, 0.75, 0.20, 0.715), (1.70, 0.768, 0.20, 0.745),
            (1.20, 0.782, 0.22, 0.805), (0.66, 0.785, 0.215, 0.875), (0.0, 0.785, 0.215, 0.89),
            (-0.9, 0.785, 0.215, 0.90), (-1.50, 0.775, 0.23, 0.915), (-1.77, 0.755, 0.28, 0.905),
            (-1.85, 0.72, 0.34, 0.845)]
ROOF = 1.37


def v(f, side, z):
    return (side, -f, z)


def solid(mat, points, faces, bevel=0.0):
    part = kit.mesh_part(mat, points, faces, smooth=False)
    # Every face turned outward, however it was wound.
    skin = bmesh.new()
    skin.from_mesh(part.data)
    bmesh.ops.recalc_face_normals(skin, faces=skin.faces)
    skin.to_mesh(part.data)
    skin.free()
    if bevel:
        mod = part.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
    return part


def slab(mat, corners, thick, bevel=0.0):
    """A plate through the corners (f, side, z), given thickness along its own normal."""
    pts = [Vector(v(*c)) for c in corners]
    normal = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized() * (thick / 2)
    n = len(pts)
    verts = [tuple(p + normal) for p in pts] + [tuple(p - normal) for p in pts]
    faces = [tuple(range(n)), tuple(reversed(range(n, 2 * n)))]
    faces += [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    return solid(mat, verts, faces, bevel)


def section(hw, low, high):
    """One cross-section, round at the corners, the top a little narrower and crowned."""
    r_low, r_high = 0.07, 0.085
    ring = [(0.0, low)]
    for i in range(5):
        a = -math.pi / 2 + i * math.pi / 8
        ring.append((hw - r_low + math.cos(a) * r_low, low + r_low + math.sin(a) * r_low))
    ring.append((hw + 0.008, (low + high) / 2 + 0.03))
    for i in range(5):
        a = i * math.pi / 8
        ring.append((hw - 0.022 - r_high + math.cos(a) * r_high, high - r_high + math.sin(a) * r_high))
    ring.append((hw * 0.5, high + 0.014))
    ring.append((0.0, high + 0.022))
    return ring + [(-x, z) for x, z in reversed(ring[1:-1])]


def shell():
    rings = [section(hw, low, high) for _, hw, low, high in STATIONS]
    n = len(rings[0])
    verts = [v(STATIONS[i][0], x, z) for i, ring in enumerate(rings) for x, z in ring]
    faces = []
    for i in range(len(rings) - 1):
        for j in range(n):
            a, b = i * n + j, i * n + (j + 1) % n
            faces.append((a, b, b + n, a + n))
    faces.append(tuple(reversed(range(n))))
    faces.append(tuple(range(len(verts) - n, len(verts))))
    body = kit.mesh_part("car_yellow", verts, faces, smooth=True)
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    # Wheel wells, and the inside of the cabin.
    cutters = []
    for f in (FRONT_AXLE, REAR_AXLE):
        for s in (-1, 1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=ARCH, depth=0.5,
                                                location=v(f, s * 0.72, WHEEL + 0.005),
                                                rotation=(0, math.pi / 2, 0))
            cutters.append(bpy.context.object)
    bpy.ops.mesh.primitive_cube_add(size=1, location=v(-0.52, 0, 0.82))
    cabin = bpy.context.object
    cabin.scale = (1.40, 2.20, 0.62)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    cutters.append(cabin)
    dark = kit.material("car_dark")
    for cutter in cutters:
        cutter.data.materials.append(dark)
        mod = body.modifiers.new("cut", "BOOLEAN")
        mod.operation = "DIFFERENCE"
        mod.solver = "EXACT"
        mod.material_mode = "TRANSFER"
        mod.object = cutter
        bpy.context.view_layer.objects.active = body
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(cutter)


def roof(front, back, hw):
    """One smooth skin, crowned both ways."""
    along = [(front, -0.016), (front - 0.12, 0.0), (-0.25, 0.014), (-0.55, 0.016), (-0.85, 0.008),
             (back + 0.1, -0.006), (back, -0.024)]
    across = [(-1.0, -0.016), (-0.94, 0.0), (-0.7, 0.012), (-0.35, 0.02), (0.0, 0.022), (0.35, 0.02),
              (0.7, 0.012), (0.94, 0.0), (1.0, -0.016)]
    ring = [(x * hw, z) for x, z in across] + [(x * hw, z - 0.045) for x, z in reversed(across)]
    n = len(ring)
    verts = [v(f, x, ROOF + lift + z) for f, lift in along for x, z in ring]
    faces = []
    for i in range(len(along) - 1):
        for j in range(n):
            a, b = i * n + j, i * n + (j + 1) % n
            faces.append((a, b, b + n, a + n))
    faces.append(tuple(range(n)))
    faces.append(tuple(reversed(range(len(verts) - n, len(verts)))))
    solid("car_yellow", verts, faces)


def greenhouse():
    base_f, base_z, base_hw = 0.66, 0.885, 0.725
    top_f, top_hw = 0.13, 0.635
    back_f, tail_f, tail_z = -1.10, -1.73, 0.915
    roof(top_f + 0.04, back_f - 0.04, top_hw + 0.015)
    for s in (-1, 1):
        def at_side(f, z):
            """A point on the side of the greenhouse, which leans in as it rises."""
            t = (z - base_z) / (ROOF - base_z)
            return (f, s * (base_hw + (top_hw - base_hw) * t), z)

        def pane(mat, outline, thick, bevel=0.0):
            slab(mat, [at_side(f, z) for f, z in outline], thick, bevel)

        # A pillar, B pillar, the broad C pillar, the roof edge and the sill.
        pane("car_yellow", [(base_f + 0.04, base_z), (top_f + 0.04, ROOF), (top_f - 0.07, ROOF),
                            (base_f - 0.09, base_z)], 0.05, 0.015)
        pane("car_yellow", [(-0.38, base_z), (-0.43, ROOF), (-0.52, ROOF), (-0.49, base_z)], 0.045, 0.01)
        pane("car_yellow", [(-1.18, base_z), (-0.98, ROOF), (back_f, ROOF), (tail_f, tail_z),
                            (tail_f, base_z)], 0.05)
        pane("car_yellow", [(top_f, ROOF), (back_f, ROOF), (back_f, ROOF - 0.075), (top_f - 0.02, ROOF - 0.07)],
             0.048, 0.012)
        pane("car_yellow", [(base_f, base_z + 0.035), (-1.3, base_z + 0.04), (-1.3, base_z - 0.02),
                            (base_f, base_z - 0.02)], 0.05, 0.01)
        # Glass, and the dark rubber round it.
        front = [(base_f - 0.11, base_z + 0.04), (top_f - 0.085, ROOF - 0.075), (-0.42, ROOF - 0.075),
                 (-0.385, base_z + 0.04)]
        rear = [(-0.50, base_z + 0.04), (-0.53, ROOF - 0.075), (-0.99, ROOF - 0.085), (-1.165, base_z + 0.045)]
        for outline in (front, rear):
            pane("car_glass", outline, 0.008)
            loop = [v(*at_side(f, z)) for f, z in outline + outline[:1]]
            tube("car_trim", loop, 0.011, 6)
    # Windscreen and hatch glass with their frames.
    screen = [(base_f - 0.03, -0.655, base_z + 0.035), (base_f - 0.03, 0.655, base_z + 0.035),
              (top_f + 0.005, 0.585, ROOF - 0.045), (top_f + 0.005, -0.585, ROOF - 0.045)]
    hatch = [(back_f - 0.05, -0.54, ROOF - 0.07), (back_f - 0.05, 0.54, ROOF - 0.07),
             (tail_f + 0.13, 0.60, tail_z + 0.105), (tail_f + 0.13, -0.60, tail_z + 0.105)]
    for corners in (screen, hatch):
        slab("car_glass", corners, 0.008)
        tube("car_trim", [v(*c) for c in corners + corners[:1]], 0.015, 8)
    # Header over the windscreen, scuttle below it, and the hatch's surround.
    slab("car_yellow", [(top_f + 0.045, -0.64, ROOF - 0.012), (top_f + 0.045, 0.64, ROOF - 0.012),
                        (top_f - 0.05, 0.64, ROOF + 0.004), (top_f - 0.05, -0.64, ROOF + 0.004)], 0.035, 0.012)
    slab("car_yellow", [(back_f, -0.64, ROOF - 0.01), (back_f, 0.64, ROOF - 0.01),
                        (back_f - 0.08, 0.60, ROOF - 0.075), (back_f - 0.08, -0.60, ROOF - 0.075)], 0.035, 0.01)
    slab("car_yellow", [(tail_f + 0.15, -0.66, tail_z + 0.10), (tail_f + 0.15, 0.66, tail_z + 0.10),
                        (tail_f - 0.02, 0.71, tail_z - 0.01), (tail_f - 0.02, -0.71, tail_z - 0.01)], 0.035, 0.012)
    for s in (-1, 1):
        # Meets the outer edge of the pillar beside it.
        slab("car_yellow", [(back_f, s * top_hw, ROOF - 0.004), (back_f - 0.06, s * 0.535, ROOF - 0.06),
                            (tail_f + 0.12, s * 0.595, tail_z + 0.10), (tail_f, s * base_hw, tail_z)], 0.04)


def inside():
    box("car_dark", 0, -0.42, 0.80, 1.34, 0.22, 0.13, 0.04)
    for s in (-1, 1):
        box("car_seat", s * 0.34, 0.22, 0.34, 0.46, 0.46, 0.14, 0.05)
        box("car_seat", s * 0.34, 0.47, 0.43, 0.44, 0.13, 0.48, 0.05, turn=(-0.17, 0, 0))
        box("car_seat", s * 0.34, 0.53, 0.88, 0.22, 0.09, 0.13, 0.035)
    box("car_seat", 0, 1.08, 0.34, 1.30, 0.42, 0.14, 0.05)
    box("car_seat", 0, 1.32, 0.43, 1.30, 0.13, 0.34, 0.05, turn=(-0.2, 0, 0))
    # The column, from behind the hub to the dashboard.
    tube("car_trim", [HUB, v(0.34, 0.34, 0.86)], 0.022, 8)
    box("car_trim", 0.0, 0.05, 1.235, 0.16, 0.03, 0.05, 0.01)


# Where the steering wheel turns: left of the middle, a little ahead of the seat. Its face looks
# back and up at the driver.
HUB = v(0.20, 0.34, 0.95)


def steering_wheel():
    centre = Vector(HUB)
    rim = [tuple(centre + Vector((math.cos(a) * 0.17, -math.sin(a) * 0.075, math.sin(a) * 0.15)))
           for a in (math.tau * i / 28 for i in range(29))]
    tube("car_trim", rim, 0.017, 8)
    facing = Vector((0.0, 0.894, 0.447))
    tube("car_trim", [tuple(centre - facing * 0.03), tuple(centre + facing * 0.035)], 0.048, 12)
    # Three spokes: left, right and down.
    for a in (0.0, math.pi, math.pi * 1.5):
        end = centre + Vector((math.cos(a) * 0.165, -math.sin(a) * 0.073, math.sin(a) * 0.146))
        tube("car_trim", [tuple(centre), tuple(end)], 0.014, 8)


def lamp_disc(mat, f, side, z, radius, deep):
    return cyl(mat, side, -f, z - deep / 2, radius, deep, turn=(math.pi / 2, 0, 0), sides=32)


def face():
    # Grille: a black recess with thin bright-edged bars, between the lamps.
    box("car_dark", 0, -1.857, 0.475, 0.90, 0.035, 0.17, 0.012)
    for i in range(4):
        box("car_trim", 0, -1.878, 0.497 + i * 0.037, 0.87, 0.012, 0.012, 0.004)
    for x in (-0.22, 0.0, 0.22):
        box("car_trim", x, -1.878, 0.48, 0.018, 0.014, 0.155, 0.004)
    box("car_chrome", 0, -1.882, 0.645, 0.90, 0.012, 0.01, 0.003)
    for s in (-1, 1):
        box("car_dark", s * 0.575, -1.855, 0.455, 0.24, 0.05, 0.215, 0.04)
        lamp_disc("car_chrome", 1.882, s * 0.575, 0.562, 0.092, 0.03)
        lamp_disc("car_headlamp", 1.893, s * 0.575, 0.562, 0.074, 0.03)
        lamp_disc("car_red", 1.872, s * 0.52, 0.28, 0.05, 0.07)


def bumper(f, out, z):
    """A dark bar across the end, turning back along the sides."""
    half = 0.775
    path = [(f - out * 0.30, -half - 0.012), (f - out * 0.09, -half - 0.01), (f - out * 0.012, -half + 0.055),
            (f, -half + 0.16), (f, half - 0.16), (f - out * 0.012, half - 0.055),
            (f - out * 0.09, half + 0.01), (f - out * 0.30, half + 0.012)]
    profile = [(0.0, -0.07), (0.045, -0.052), (0.052, 0.035), (0.028, 0.068), (-0.05, 0.07), (-0.05, -0.07)]
    verts, faces = [], []
    for i, (pf, side) in enumerate(path):
        before, after = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        along = Vector((after[1] - before[1], -(after[0] - before[0]))).normalized()
        # Outward in the ground plan, as (side, forward).
        normal = Vector((-along.y, along.x))
        # Away from the middle of the car.
        if normal.dot(Vector((side, pf * 0.6))) < 0:
            normal = -normal
        for depth, up in profile:
            verts.append(v(pf + normal.y * depth, side + normal.x * depth, z + up))
    n = len(profile)
    for i in range(len(path) - 1):
        for j in range(n):
            a, b = i * n + j, i * n + (j + 1) % n
            faces.append((a, b, b + n, a + n))
    faces.append(tuple(range(n)))
    faces.append(tuple(reversed(range(len(verts) - n, len(verts)))))
    solid("car_trim", verts, faces, 0.008)


def trimmings():
    bumper(1.93, 1, 0.405)
    bumper(-1.88, -1, 0.46)
    for s in (-1, 1):
        side = s * 0.797
        # The rubbing strip, broken at the wheels.
        for a, b in ((0.80, -0.80), (-1.56, -1.78), (1.56, 1.62)):
            box("car_trim", side - s * 0.004, -(a + b) / 2, 0.41, 0.028, abs(a - b), 0.065, 0.012)
        box("car_chrome", side + s * 0.01, 0.0, 0.456, 0.004, 1.6, 0.008, 0.001)
        # Arch lips.
        for f in (FRONT_AXLE, REAR_AXLE):
            lip = [v(f + math.cos(a) * (ARCH + 0.008), s * 0.785, WHEEL + math.sin(a) * (ARCH + 0.008))
                   for a in (math.pi * i / 24 for i in range(25))]
            tube("car_yellow", lip, 0.016, 8)
        # Door gaps and handle.
        for line in ([(0.62, 0.86), (0.66, 0.60), (0.60, 0.30)], [(-0.44, 0.88), (-0.45, 0.30)],
                     [(0.60, 0.30), (-0.45, 0.30)]):
            tube("car_dark", [v(f, s * 0.793, z) for f, z in line], 0.0045, 5)
        box("car_trim", s * 0.801, 0.32, 0.74, 0.016, 0.13, 0.032, 0.008)
        # Red marker on the front wing.
        box("car_chrome", s * 0.794, -0.76, 0.645, 0.01, 0.075, 0.075, 0.02)
        box("car_red", s * 0.801, -0.76, 0.657, 0.008, 0.05, 0.05, 0.016)
        # Mirrors out on the front wings.
        tube("car_trim", [v(1.02, s * 0.70, 0.83), v(1.00, s * 0.775, 0.90), v(0.99, s * 0.81, 0.915)], 0.016, 8)
        box("car_trim", s * 0.855, -0.98, 0.875, 0.16, 0.095, 0.11, 0.04)
        box("car_lens", s * 0.855, -0.93, 0.89, 0.125, 0.006, 0.078, 0.002)
        # Tail lamps.
        box("car_taillamp", s * 0.56, 1.855, 0.62, 0.24, 0.03, 0.14, 0.02)
        box("car_amber", s * 0.40, 1.858, 0.62, 0.07, 0.026, 0.14, 0.012)
        # Wipers.
        tube("car_dark", [v(0.67, s * 0.05, 0.935), v(0.53, s * 0.45, 1.035)], 0.007, 5)
    box("car_chrome", 0, 1.862, 0.60, 0.42, 0.012, 0.11, 0.008)


def wheel():
    """Made at the origin, its axle running sideways and its outer face toward +X."""
    profile = [(-0.095, -0.08), (-0.1, -0.03), (-0.078, -0.004), (-0.03, 0.0), (0.03, 0.0),
               (0.078, -0.004), (0.1, -0.03), (0.095, -0.08)]
    sides = 48
    verts, faces = [], []
    for i in range(sides):
        a = math.tau * i / sides
        for across, out in profile:
            r = WHEEL + out
            verts.append((across, math.cos(a) * r, math.sin(a) * r))
    n = len(profile)
    for i in range(sides):
        for j in range(n - 1):
            a, b = i * n + j, ((i + 1) % sides) * n + j
            faces.append((a, b, b + 1, a + 1))
    kit.mesh_part("car_tyre", verts, faces)
    flat = (0, math.pi / 2, 0)
    cyl("car_dark", -0.02, 0, -0.04, 0.215, 0.08, turn=flat, sides=40)
    for x, r in ((0.052, 0.208), (0.062, 0.196)):
        tube("car_wheel", [(x, math.cos(a) * r, math.sin(a) * r)
                           for a in (math.tau * i / 40 for i in range(41))], 0.012, 8)
    for i in range(4):
        a = math.tau * i / 4 + math.pi / 4
        end = (0.05, math.cos(a) * 0.19, math.sin(a) * 0.19)
        tube("car_wheel", [(0.072, 0, 0), end], 0.032, 8)
    cyl("car_wheel", 0.07, 0, -0.02, 0.062, 0.04, turn=flat, sides=24)
    cyl("car_dark", 0.092, 0, -0.008, 0.026, 0.016, turn=flat, sides=16)


def part(name, origin, build):
    """Builds, joins into one object with its origin where it turns."""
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
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
    return model


def hatchback():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    made = [part("body", (0, 0, 0), lambda: (shell(), greenhouse(), inside(), face(), trimmings())),
            part("helm", HUB, steering_wheel)]
    for name, f, s in (("wheel_fl", FRONT_AXLE, 1), ("wheel_fr", FRONT_AXLE, -1),
                       ("wheel_rl", REAR_AXLE, 1), ("wheel_rr", REAR_AXLE, -1)):
        model = part(name, (0, 0, 0), wheel)
        if s < 0:
            model.rotation_euler = (0, 0, math.pi)
            bpy.ops.object.select_all(action="DESELECT")
            model.select_set(True)
            bpy.context.view_layer.objects.active = model
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        model.location = v(f, s * TRACK, WHEEL)
        made.append(model)
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "hatchback.glb"), export_format="GLB",
                              use_selection=True, export_apply=True, export_animations=False)
    print("MADE hatchback", sum(len(o.data.polygons) for o in made), "faces")


def main():
    hatchback()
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

        # From where the reference was taken, then the side and the back.
        shot("hatch_ref.png", 29, 19, 8.6, 74)
        shot("hatch_side.png", 90, 6, 11.5, 85)
        shot("hatch_back.png", 145, 20, 11.5, 90)


if __name__ == "__main__":
    main()
