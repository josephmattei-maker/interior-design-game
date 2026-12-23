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
    # Sizes follow the body width; lamp spots come from the spec and match the lights in the car's script.
    wide = g["hw"] / 0.85
    hx, hz = g.get("head_lx", 0.60), g.get("head_lz", 0.56)
    tx, tz = g.get("tail_lx", 0.56), g.get("tail_lz", 0.72)
    box("car_chrome", 0, -(f + 0.04), 0.30, 1.50 * wide, 0.06, 0.10, 0.02)
    box("car_chrome", 0, -g["tail"] + 0.04, 0.34, 1.50 * wide, 0.06, 0.10, 0.02)
    box("car_dark", 0, -(f - 0.02), hz - 0.09, 0.80 * wide, 0.04, 0.17, 0.012)
    for i in range(5):
        box("car_chrome", 0, -(f + 0.0), hz - 0.145 + i * 0.038, 0.78 * wide, 0.012, 0.012, 0.004)
    for s in (-1, 1):
        lamp_disc("car_chrome", f - 0.0, s * hx, hz, 0.095, 0.04)
        lamp_disc("car_headlamp", f + 0.012, s * hx, hz, 0.078, 0.03)
        box("car_amber", s * hx, -(f + 0.0), hz - 0.14, 0.16, 0.03, 0.045, 0.012)
        box("car_taillamp", s * tx, -g["tail"] - 0.0, tz, 0.28, 0.03, 0.12, 0.018)
        box("car_amber", s * (tx - 0.21), -g["tail"] - 0.0, tz, 0.07, 0.028, 0.12, 0.01)
        # Side trim: a chrome strip along the belt, door gaps, handles, mirrors.
        side = s * (g["hw"] + 0.005)
        strip_a, strip_b = g["mirror_f"] - 0.1, g["tail"] + 0.4
        box("car_chrome", side, -(strip_a + strip_b) / 2, g["belt"] - 0.04, 0.006, strip_a - strip_b, 0.012, 0.002)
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


SPOKES = 5


def wheel_alloy():
    """A tyre with a five-spoke alloy wheel, dark brake disc behind it."""
    k = mc.WHEEL / 0.31
    flat = (0, math.pi / 2, 0)
    profile = [(-0.115, -0.012), (-0.125, -0.045), (-0.11, -0.07), (-0.05, -0.075), (0.05, -0.075), (0.11, -0.07),
               (0.125, -0.045), (0.115, -0.012), (0.09, 0.0)]
    verts, faces = [], []
    sides = 40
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
    cyl("car_dark", -0.03, 0, -0.04, 0.23 * k, 0.07, turn=flat, sides=40)
    cyl("car_wheel", 0.05, 0, -0.045, 0.24 * k, 0.014, turn=flat, sides=40)
    cyl("car_dark", 0.058, 0, -0.045, 0.17 * k, 0.012, turn=flat, sides=40)
    # A bright rim lip, then the spokes: five fat ones, or ten thin ones in pairs, and a brake caliper.
    cyl("car_wheel", 0.062, 0, -0.045, 0.252 * k, 0.012, turn=flat, sides=48)
    cyl("car_dark", 0.066, 0, -0.045, 0.232 * k, 0.012, turn=flat, sides=48)
    count = SPOKES
    for i in range(count):
        a = math.tau * i / count + 0.3
        thick = 0.024 if count == 5 else 0.011
        for off in ((0.0,) if count == 5 else (-0.05, 0.05)):
            tube("car_wheel", [(0.074, math.cos(a) * 0.04 * k, math.sin(a) * 0.04 * k - 0.045),
                               (0.074, math.cos(a + 0.10 + off) * 0.225 * k, math.sin(a + 0.10 + off) * 0.225 * k - 0.045)], thick * k, 6)
    cyl("car_wheel", 0.082, 0, -0.045, 0.045 * k, 0.012, turn=flat, sides=20)
    box("car_caliper", 0.02, 0.17 * k, -0.045 + 0.06 * k, 0.05, 0.10 * k, 0.08 * k, 0.012)


def super_face(g):
    f = g["nose"]
    tl = -g["tail"]
    # Low black intake across the nose, slim angled lamps, a dark splitter, tail lamp bar and diffuser.
    box("car_dark", 0, -(f + 0.012), 0.32, 1.02, 0.05, 0.17, 0.05)
    box("car_dark", 0, -(f + 0.02), 0.20, 1.4, 0.12, 0.04, 0.012)
    box("car_dark", 0, tl + 0.0, 0.22, 1.30, 0.14, 0.12, 0.02)
    box("car_taillamp", 0, tl - 0.005, 0.60, 1.5, 0.03, 0.06, 0.02)
    for i in range(3):
        box("car_dark", 0, -(f - 0.02), 0.25 + i * 0.05, 0.95, 0.02, 0.02, 0.005)
    if g.get("scoops"):
        for s in (-1, 1):
            # Rear side intakes, a long dark slit in the haunch, and louvres in it.
            box("car_dark", s * 0.985, 0.55, 0.52, 0.04, 0.85, 0.20, 0.015, turn=(0, 0, 0))
            for i in range(5):
                box("car_yellow", s * 0.995, 0.22 + i * 0.16, 0.52, 0.02, 0.025, 0.19, 0.005)
            # Nose vent and a rear wing on two struts.
            box("car_dark", 0, -1.55, 0.72, 0.50, 0.55, 0.02, 0.008)
            box("car_dark", s * 0.30, -1.30, 0.72, 0.18, 0.10, 0.02, 0.006)
            tube("car_dark", [v(-2.02, s * 0.55, 0.80), v(-2.10, s * 0.55, 0.98)], 0.022, 8)
        box("car_yellow", 0, 2.12, 1.0, 1.55, 0.34, 0.03, 0.012)
        for s in (-1, 1):
            box("car_yellow", s * 0.77, 2.12, 0.98, 0.03, 0.34, 0.10, 0.01)
    if g.get("hawkeye"):
        for s in (-1, 1):
            # Lamp detail: a row of LED slashes along each lamp, side intake slits beside the grille.
            for i in range(7):
                u = -0.15 + i * 0.05
                cx = s * 0.66 + u * math.cos(s * 0.45) * 1.0
                cy = -(f - 0.12) + u * math.sin(s * 0.45) * 1.0
                box("car_headlamp", cx, cy - 0.05, g.get("lamp_z", 0.545) + 0.052, 0.024, 0.024, 0.012, 0.004)
            box("car_dark", s * 0.38, -(f + 0.012), 0.28, 0.07, 0.04, 0.12, 0.012)
            box("car_dark", s * 0.52, -(f + 0.012), 0.28, 0.07, 0.04, 0.12, 0.012)
        for i in range(8):
            box("car_trim", (i - 3.5) * 0.12, -(f + 0.03), 0.32, 0.008, 0.01, 0.15, 0.002)
    for s in (-1, 1):
        box("car_headlamp", s * 0.66, -(f - 0.12), g.get("lamp_z", 0.545), 0.34, 0.14, 0.07, 0.03, turn=(0, 0, s * 0.45))
        box("car_dark", s * 0.66, -(f - 0.12), g.get("lamp_z", 0.545) + 0.035, 0.40, 0.17, 0.02, 0.008, turn=(0, 0, s * 0.45))
        box("car_amber", s * 0.88, -(f - 0.55), 0.40, 0.03, 0.14, 0.04, 0.01)
        side = s * (g["hw"] + 0.005)
        for line in g["door_lines"]:
            tube("car_dark", [v(fz[0], s * (g["hw"] + 0.003), fz[1]) for fz in line], 0.0045, 5)
        tube("car_trim", [v(g["mirror_f"], s * (g["hw"] - 0.17), g["belt"] - 0.02),
                          v(g["mirror_f"] - 0.02, s * (g["hw"] - 0.03), g["belt"] + 0.03)], 0.014, 8)
        box("car_yellow", s * (g["hw"] - 0.01), -(g["mirror_f"] - 0.02), g["belt"] + 0.04, 0.13, 0.17, 0.08, 0.03)


def loft_sections(mat, sections, n=2.6, m=28, flip=False):
    """A smooth solid through (forward, half-width, bottom z, top z) sections, closed at both ends."""
    verts, faces = [], []
    for f, hw, zb, zt in sections:
        zc, hh = (zb + zt) / 2, max((zt - zb) / 2, 0.001)
        for k in range(m):
            t = math.tau * k / m
            c, s = math.cos(t), math.sin(t)
            verts.append((hw * math.copysign(abs(c) ** (2 / n), c), -f, zc + hh * math.copysign(abs(s) ** (2 / n), s)))
    for i in range(len(sections) - 1):
        for k in range(m):
            a, b = i * m + k, i * m + (k + 1) % m
            faces.append((a, b, b + m, a + m))
    last = (len(sections) - 1) * m
    faces.append(tuple(range(m - 1, -1, -1)))
    faces.append(tuple(range(last, last + m)))
    obj = kit.mesh_part(mat, verts, faces)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def super_body(g):
    """Low wide body, wheel arches cut with a boolean, black wheel wells behind the wheels."""
    body = loft_sections("car_yellow", g["stations"], n=2.9)
    cutters = []
    for fa in (mc.FRONT_AXLE, mc.REAR_AXLE):
        for s in (-1, 1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=40, radius=mc.ARCH, depth=0.6,
                                                location=(s * (mc.TRACK + 0.05), -fa, mc.WHEEL), rotation=(0, math.pi / 2, 0))
            cutters.append(bpy.context.object)
    for cutter in cutters:
        mod = body.modifiers.new("arch", "BOOLEAN")
        mod.operation, mod.object, mod.solver = "DIFFERENCE", cutter, "EXACT"
        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.view_layer.objects.active = body
        body.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
    for cutter in cutters:
        bpy.data.objects.remove(cutter, do_unlink=True)
    for fa in (mc.FRONT_AXLE, mc.REAR_AXLE):
        for s in (-1, 1):
            cyl("car_dark", s * (mc.TRACK - 0.20), -fa, mc.WHEEL, mc.ARCH - 0.015, 0.05, turn=(0, math.pi / 2, 0), sides=40)


def body_hw(g, f, z):
    """Half-width of the lofted body at forward position f and height z."""
    st = g["stations"]
    for (f0, w0, b0, t0), (f1, w1, b1, t1) in zip(st, st[1:]):
        if f1 <= f <= f0:
            u = (f0 - f) / (f0 - f1)
            w, zb, zt = w0 + (w1 - w0) * u, b0 + (b1 - b0) * u, t0 + (t1 - t0) * u
            zc, hh = (zb + zt) / 2, (zt - zb) / 2
            q = min(abs((z - zc) / hh), 0.999)
            return w * (1 - q ** 2.9) ** (1 / 2.9)
    return st[-1][1]


def super_flares(g):
    """A raised lip round every wheel arch, following the body surface, and a belt line under the glass."""
    for fa in (mc.FRONT_AXLE, mc.REAR_AXLE):
        for s in (-1, 1):
            pts = []
            for i in range(25):
                a = math.pi * 0.05 + math.pi * 0.9 * i / 24
                f, z = fa + math.cos(a) * (mc.ARCH + 0.012), mc.WHEEL + math.sin(a) * (mc.ARCH + 0.012)
                pts.append(v(f, s * (body_hw(g, f, z) + 0.004), z))
            tube("car_yellow", pts, 0.021, 8)
    for s in (-1, 1):
        pts = []
        for f in (1.2, 0.8, 0.3, -0.3, -0.9, -1.35):
            w = body_hw(g, f, g["belt"])
            if w > 0.5:
                pts.append(v(f, s * (w + 0.002), g["belt"]))
        if len(pts) > 1:
            tube("car_yellow", pts, 0.016, 8)


def super_cabin(g):
    r = g["roof"]
    bubble = g.get("bubble") or [(1.05, 0.72, 0.79, 0.805), (0.85, 0.70, 0.79, 0.93), (0.45, 0.66, 0.79, 1.08), (0.10, 0.63, 0.79, r - 0.01),
              (-0.5, 0.61, 0.79, r), (-1.0, 0.60, 0.79, r - 0.06), (-1.5, 0.59, 0.79, r - 0.20), (-1.95, 0.57, 0.79, 0.84)]
    N = 4.0
    loft_sections("car_glass", bubble, n=N, m=24)

    def shoulder(sec, t):
        f, hw, zb, zt = sec
        zc, hh = (zb + zt) / 2, (zt - zb) / 2
        return (f, math.cos(t) ** (2 / N) * hw, zc + hh * math.sin(t) ** (2 / N))

    # Red roof panel on top of the glass bubble.
    roofs = [(0.45, 0.40, bubble[2][3] - 0.04, bubble[2][3] + 0.005), (0.10, 0.46, r - 0.05, r + 0.012),
             (-0.5, 0.46, r - 0.05, r + 0.012), (-1.0, 0.46, r - 0.11, r - 0.048), (-1.4, 0.44, r - 0.22, r - 0.16)]
    if g.get("bubble"):
        roofs = [(f, hw * 0.74, zt - 0.045, zt + 0.012) for f, hw, zb, zt in bubble[2:-1]]
    loft_sections("car_yellow", roofs, n=3.0, m=20)
    for s in (-1, 1):
        a = [shoulder(bubble[i], 0.62) for i in (0, 1, 2, 3)]
        tube("car_yellow", [v(f, s * x, z) for f, x, z in a], 0.024, 8)
        b = [shoulder(bubble[i], 0.62) for i in range(3, len(bubble))]
        tube("car_yellow", [v(f, s * x, z) for f, x, z in b], 0.03, 8)


def inside_super(g):
    box("car_dark", 0, -0.55, 0.78, 1.30, 0.30, 0.10, 0.04)
    for s in (-1, 1):
        box("car_seat", s * 0.34, 0.22, 0.30, 0.46, 0.46, 0.14, 0.05)
        box("car_seat", s * 0.34, 0.47, 0.42, 0.44, 0.13, 0.46, 0.05, turn=(-0.17, 0, 0))
        box("car_seat", s * 0.34, 0.53, 0.84, 0.22, 0.09, 0.12, 0.035)
    tube("car_trim", [mc.HUB, v(0.34, 0.34, 0.80)], 0.022, 8)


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
    global ROOF, SPOKES
    ROOF = g.get("roof", 1.37)
    SPOKES = g.get("spokes", 5)
    paint("car_caliper", linear(g.get("caliper", "c8202a")), 0.4, "", metal=0.3)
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
    head_lx=0.70, head_lz=0.60, tail_lx=0.66, tail_lz=0.84,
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
    head_lx=0.64, head_lz=0.66, tail_lx=0.60, tail_lz=0.82,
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
    head_lx=0.64, head_lz=0.56, tail_lx=0.60, tail_lz=0.72,
    door_lines=[[(0.56, 0.88), (0.60, 0.6), (0.54, 0.30)], [(-0.90, 0.9), (-0.93, 0.30)], [(0.54, 0.30), (-0.93, 0.30)]],
    handles=[-0.30],
)
SUPER_RED = dict(
    SEDAN, name="supercar_red", face="super", colour="e0302a", roof=1.18, wheel=0.345, front=1.38, rear=-1.35, track=0.84, arch=0.385,
    stations=[(2.25, 0.70, 0.20, 0.50), (2.2, 0.82, 0.17, 0.58), (2.0, 0.92, 0.16, 0.68), (1.4, 0.97, 0.17, 0.80),
              (0.7, 0.98, 0.18, 0.80), (0.0, 0.98, 0.18, 0.80), (-0.8, 0.98, 0.18, 0.80), (-1.6, 0.98, 0.18, 0.80),
              (-2.05, 0.92, 0.2, 0.78), (-2.25, 0.80, 0.24, 0.72)],
    base_z=0.80, base_f=1.0, base_hw=0.80, top_f=0.20, top_hw=0.58, back_f=-1.25, tail_f=-1.9, tail_z=0.80,
    c_start=-1.05, b_pillars=[],
    windows=[[(0.92, 0.83), (0.20, 1.045), (-0.95, 1.045), (-1.15, 0.83)]],
    nose=2.25, tail=-2.25, hw=0.98, belt=0.80, mirror_f=0.82, rack=False,
    door_lines=[],
    handles=[],
)
SUPER_RED["hawkeye"] = True
SUPER_WHITE = dict(
    SUPER_RED, name="supercar_white", colour="ece8de", hawkeye=False, scoops=True, lamp_z=0.46, belt=0.70, spokes=10, caliper="d9d9d9", roof=1.12, nose=2.30, tail=-2.25,
    stations=[(2.3, 0.62, 0.20, 0.42), (2.2, 0.78, 0.16, 0.50), (1.9, 0.90, 0.16, 0.60), (1.4, 0.97, 0.17, 0.74),
              (0.7, 0.98, 0.18, 0.74), (0.0, 0.99, 0.18, 0.76), (-0.8, 1.0, 0.18, 0.86), (-1.5, 1.0, 0.18, 0.90),
              (-2.0, 0.94, 0.20, 0.86), (-2.25, 0.82, 0.24, 0.78)],
    bubble=[(1.30, 0.66, 0.70, 0.72), (1.00, 0.67, 0.70, 0.82), (0.55, 0.65, 0.70, 0.98), (0.15, 0.62, 0.70, 1.09),
            (-0.4, 0.60, 0.70, 1.12), (-0.9, 0.58, 0.70, 1.05), (-1.25, 0.55, 0.70, 0.92)],
)
SPECS = {"supercar_red": SUPER_RED, "supercar_white": SUPER_WHITE, "sedan": SEDAN, "wagon": WAGON, "van": VAN, "pickup": PICKUP, "suv": SUV, "coupe70": COUPE}


def build(g):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    setup(g)
    made = [part("body", (0, 0, 0), lambda: ((super_body(g), super_cabin(g), super_flares(g), inside_super(g)) if g.get("face") == "super" else (mc.shell(), greenhouse(g), inside_front(g) if g.get("bed") else mc.inside()), (super_face(g) if g.get("face") == "super" else sedan_face(g)), extras(g))),
            part("helm", mc.HUB, mc.steering_wheel)]
    for name, fa, s in (("wheel_fl", mc.FRONT_AXLE, 1), ("wheel_fr", mc.FRONT_AXLE, -1),
                        ("wheel_rl", mc.REAR_AXLE, 1), ("wheel_rr", mc.REAR_AXLE, -1)):
        model = part(name, (0, 0, 0), wheel_alloy if g.get("face") == "super" else wheel_steel)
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
