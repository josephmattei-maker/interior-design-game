# The master body every person will be built on. One seamless quad mesh, box-modelled from
# outlines traced off the turnaround sheet (docs/refs/npc, kept local), with a subdivision
# modifier left live so it can still be edited.
#   blender --background --python assets/blender/make_base_body.py -- <folder for check pictures>
# Writes assets/characters/base_body.blend and the pictures. Run it only to change the body.
# Blender's -Y is forward and +X is the person's left.
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "characters")
SHEET = os.path.join(ROOT, "docs", "refs", "npc", "npc_turnaround.png")

# The sheet's pixels: the floor, the middle of each figure, and pixels to a metre (1.75 m tall).
FLOOR, FRONT_X, BACK_X = 1152, 379, 947
PPM = 1125 / 1.75


def m(px):
    return px / PPM


def z(y):
    return (FLOOR - y) / PPM


verts, faces = [], []


def add(point):
    verts.append(Vector(point))
    return len(verts) - 1


def bridge(a, b):
    """Quads between two loops of the same length."""
    n = len(a)
    for i in range(n):
        faces.append((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))


def ellipse(n, cx, cy, height, half_w, front, back, keep=1.0):
    """A level loop. Point 0 is the person's left side, a quarter round is the front."""
    loop = []
    for i in range(n):
        t = math.tau * i / n
        deep = front if math.sin(t) > 0 else back
        loop.append(add((cx + math.cos(t) * half_w / keep, cy - math.sin(t) * deep / keep, height)))
    return loop


# A loop of n points shrinks to about this share of its size when subdivided.
def shrink(n):
    return (4 + 2 * math.cos(math.tau / n)) / 6


# Sheet rows from the crotch up: row, half width, depth forward, depth back (all in sheet pixels).
TRUNK = [
    (722, 80, 50, 56), (690, 86, 55, 60), (645, 89, 58, 54), (585, 88, 70, 50),
    (525, 86, 66, 50), (470, 87, 55, 52), (418, 90, 56, 56), (385, 90, 54, 55),
    (350, 98, 48, 52), (326, 80, 41, 45), (311, 52, 39, 40), (294, 45, 42, 40),
    (280, 46, 49, 42), (268, 50, 65, 48), (250, 66, 81, 62), (222, 83, 91, 78),
    (190, 93, 93, 92), (152, 99, 96, 101), (114, 97, 93, 102), (80, 85, 80, 92),
    (55, 65, 60, 72), (40, 38, 36, 44),
]
# The two rows of side faces left open for the arm, by the index of the loop under them.
ARMHOLE = (6, 7)
N = 16

# Arm: row, distance out from the middle, half width, half depth.
ARM = [
    (392, 106, 27, 27), (432, 107, 25, 26), (478, 113, 25, 25), (507, 120, 23, 24),
    (522, 121, 22, 23), (537, 123, 22, 23), (580, 129, 21, 21), (622, 134, 18, 18),
    (648, 136, 15, 14), (668, 136, 17, 12), (690, 135, 20, 12), (710, 134, 17, 10),
    (724, 133, 10, 7),
]
# Leg: row, distance out, half width, depth forward, depth back.
LEG = [
    (750, 50, 42, 46, 52), (800, 55, 39, 40, 46), (862, 60, 35, 36, 39), (902, 61, 33, 35, 33),
    (924, 61, 32, 36, 32), (946, 61, 32, 33, 33), (1004, 63, 30, 30, 34), (1066, 66, 30, 30, 31),
    (1096, 70, 29, 32, 30), (1112, 77, 36, 56, 32), (1134, 80, 39, 70, 33), (1150, 81, 36, 68, 30),
]


def build():
    verts.clear()
    faces.clear()
    loops = [ellipse(N, 0, 0, z(row), m(w), m(f), m(b), shrink(N)) for row, w, f, b in TRUNK]
    # Arm openings: two faces tall and two wide on each side.
    holes = {}
    for side, middle in (("L", 0), ("R", N // 2)):
        holes[side] = {(k, (middle + d) % N) for k in ARMHOLE for d in (-1, 0)}
    skipped = holes["L"] | holes["R"]
    for k in range(len(loops) - 1):
        for i in range(N):
            if (k, i) not in skipped:
                a, b = loops[k], loops[k + 1]
                faces.append((a[i], a[(i + 1) % N], b[(i + 1) % N], b[i]))
    faces.append(tuple(loops[-1]))

    # Legs: the bottom loop is split in two by a seam running from front to back under the body.
    base = loops[0]
    front, back = base[N // 4], base[3 * N // 4]
    low = z(748)
    seam = [add((0, y, low)) for y in (-m(30), 0.0, m(34))]
    left = [base[(3 * N // 4 + i) % N] for i in range(N // 2 + 1)] + seam
    right = [base[(N // 4 + i) % N] for i in range(N // 2 + 1)] + seam[::-1]
    for s, start in ((1, left), (-1, right)):
        n = len(start)
        last = start
        for row, out, w, f, b in LEG:
            # Point each new loop's points the same way round as the opening above it.
            cx = s * m(out)
            first = verts[start[0]]
            turn = math.atan2(-first.y, first.x - s * m(45))
            ring = []
            for i in range(n):
                t = turn + math.tau * i / n
                deep = m(f) if math.sin(t) > 0 else m(b)
                ring.append(add((cx + math.cos(t) * m(w) / shrink(n), -math.sin(t) * deep / shrink(n), z(row))))
            bridge(last, ring)
            last = ring
        faces.append(tuple(last))

    # Arms and hands: eight points, matching the opening's eight corners.
    for side, s, middle in (("L", 1, 0), ("R", -1, N // 2)):
        lo, mid, hi = loops[ARMHOLE[0]], loops[ARMHOLE[0] + 1], loops[ARMHOLE[1] + 1]
        a, b, c = (middle - 1) % N, middle, (middle + 1) % N
        hole = [lo[a], lo[b], lo[c], mid[c], hi[c], hi[b], hi[a], mid[a]]
        centre = sum((verts[v] for v in hole), Vector()) / 8
        angles = [math.atan2(verts[v].z - centre.z, -verts[v].y) for v in hole]
        last = hole
        rings = []
        for index, (row, out, w, d) in enumerate(ARM):
            ring = []
            for t in angles:
                # The opening's angle round the upright side carries over to angle round the arm:
                # "up" on the opening becomes "outward" on the hanging arm.
                ring.append(add((s * (m(out) + math.sin(t) * m(w) / shrink(8)),
                                 -math.cos(t) * m(d) / shrink(8), z(row))))
            if index == 10:
                rings.append(ring)
            bridge(last, ring)
            last = ring
        faces.append(tuple(last))
        thumb(side, s)

    mesh = bpy.data.meshes.new("base_body")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    body = bpy.data.objects.new("base_body", mesh)
    bpy.context.collection.objects.link(body)
    return body


def thumb(side, s):
    """Swaps one front face of the hand for a short thumb, so the mitten stays one mesh."""
    wrist_z, knuckle_z = z(668), z(690)
    for index, face in enumerate(faces):
        if len(face) != 4:
            continue
        pts = [verts[v] for v in face]
        middle = sum(pts, Vector()) / 4
        if (middle.x * s > m(108) and middle.y < -m(6) and knuckle_z - 0.001 < middle.z < wrist_z + 0.001
                and middle.x * s < m(136)):
            break
    else:
        raise RuntimeError("no face for the thumb " + side)
    last = list(faces.pop(index))
    start = sum((verts[v] for v in last), Vector()) / 4
    offsets = [verts[v] - start for v in last]
    for step, size in ((1, 0.8), (2, 0.55)):
        to = start + Vector((-s * m(5) * step, -m(9) * step, -m(11) * step))
        ring = [add(to + o * size) for o in offsets]
        bridge(last, ring)
        last = ring
    faces.append(tuple(last))


def finish(body):
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    # Seams: up the back, and under each limb, so the face and chest lie flat in one piece.
    for edge in body.data.edges:
        a, b = (body.data.vertices[v].co for v in edge.vertices)
        back = abs(a.x) < 1e-4 and abs(b.x) < 1e-4 and a.y > 0 and b.y > 0
        shoulder = abs(abs(a.x) - abs(b.x)) < m(12) and abs(a.z - b.z) < 1e-4 and abs(a.z - z(311)) < 1e-3
        arm = abs(a.x) > m(92) and abs(b.x) > m(92) and a.y > m(10) and b.y > m(10) and abs(a.z - b.z) > m(5) \
            and abs(a.y - b.y) < m(5)
        leg = a.z < z(745) and b.z < z(745) and abs(a.z - b.z) > m(5) and a.y > m(20) and b.y > m(20)
        edge.use_seam = back or shoulder or arm or leg
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.unwrap(method="ANGLE_BASED", margin=0.01)
    bpy.ops.object.mode_set(mode="OBJECT")
    for polygon in body.data.polygons:
        polygon.use_smooth = True
    smooth = body.modifiers.new("subdivision", "SUBSURF")
    smooth.levels = smooth.render_levels = 2
    # A small nose nub: the only feature that is shape rather than paint.
    for v in body.data.vertices:
        if v.co.y < 0 and abs(v.co.x) < 1e-4 and abs(v.co.z - z(190)) < m(20):
            v.co.y -= m(17)


def hair():
    """The solid cap, its own shell, so the outline of the head matches the sheet."""
    cuts = [(150, 109, 92, 106), (114, 107, 104, 112), (80, 96, 93, 104), (52, 76, 74, 85), (34, 48, 46, 55)]
    pts, quads = [], []
    n = 16
    for k, (row, w, f, b) in enumerate(cuts):
        for i in range(n):
            t = math.tau * i / n
            front = math.sin(t) > 0
            height = z(row)
            # The hairline: high across the forehead, low at the back.
            if k == 0:
                height = z(row - (64 * max(math.sin(t), 0)) + (68 * max(-math.sin(t), 0)))
            pts.append((math.cos(t) * m(w), -math.sin(t) * m(f if front else b), height))
    for k in range(len(cuts) - 1):
        for i in range(n):
            a, b = k * n + i, k * n + (i + 1) % n
            quads.append((a, b, b + n, a + n))
    top = len(pts)
    pts.append((0, m(4), z(25)))
    last = (len(cuts) - 1) * n
    for i in range(n):
        quads.append((last + i, last + (i + 1) % n, top))
    mesh = bpy.data.meshes.new("hair")
    mesh.from_pydata(pts, [], quads)
    mesh.update()
    part = bpy.data.objects.new("hair", mesh)
    bpy.context.collection.objects.link(part)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    part.modifiers.new("thickness", "SOLIDIFY").thickness = m(5)
    smooth = part.modifiers.new("subdivision", "SUBSURF")
    smooth.levels = smooth.render_levels = 2
    return part


def clay(name, colour):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    node = made.node_tree.nodes["Principled BSDF"]
    node.inputs["Base Color"].default_value = (*colour, 1)
    node.inputs["Roughness"].default_value = 0.85
    node.inputs["Metallic"].default_value = 0.0
    node.inputs["Specular IOR Level"].default_value = 0.1
    return made


def empty(name, image, centre_px, facing, away):
    """The sheet stood behind the body, sized so that its figure and the model share a scale."""
    holder = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(holder)
    holder.empty_display_type = "IMAGE"
    holder.data = image
    wide, high = image.size
    holder.empty_display_size = m(max(wide, high))
    holder.empty_image_offset = (-centre_px / wide, -(high - FLOOR) / high)
    holder.rotation_euler = facing
    holder.location = away
    holder.hide_render = True
    return holder


# ---------------------------------------------------------------- check pictures

def camera(eye, target, ortho=0.0, lens=50.0):
    data = bpy.data.cameras.new("check")
    data.lens = lens
    if ortho:
        data.type = "ORTHO"
        data.ortho_scale = ortho
    shot = bpy.data.objects.new("check", data)
    bpy.context.collection.objects.link(shot)
    shot.location = eye
    shot.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = shot
    return shot


def render(path, wide, high):
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = wide, high
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return load(path)


def load(path):
    """An image as rows from the top, RGBA 0..1."""
    image = bpy.data.images.load(path, check_existing=False)
    wide, high = image.size
    pixels = np.empty(wide * high * 4, np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    return np.flipud(pixels.reshape(high, wide, 4)).copy()


def save(path, pixels):
    high, wide = pixels.shape[:2]
    image = bpy.data.images.new("out", wide, high, alpha=True)
    image.pixels.foreach_set(np.flipud(pixels).astype(np.float32).ravel())
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)


def on_white(pixels):
    alpha = pixels[..., 3:4]
    out = pixels.copy()
    out[..., :3] = pixels[..., :3] * alpha + (1 - alpha)
    out[..., 3] = 1
    return out


def checks(folder):
    os.makedirs(folder, exist_ok=True)
    scene = bpy.context.scene
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("soft")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 2.2
    sun.rotation_euler = (math.radians(45), math.radians(-20), 0)
    bpy.context.collection.objects.link(sun)

    sheet = load(SHEET)
    high, wide = 1200, 440
    scores = {}
    for name, centre, eye_y, mirror in (("front", FRONT_X, -6, False), ("back", BACK_X, 6, True)):
        camera((0, eye_y, z(600)), (0, 0, z(600)), ortho=high / PPM)
        shot = render(os.path.join(folder, "ortho_" + name + ".png"), wide, high)
        ref = np.ones((high, wide, 4), np.float32)
        x0 = centre - wide // 2
        ref[: min(high, sheet.shape[0])] = sheet[: min(high, sheet.shape[0]), x0: x0 + wide]
        ours = shot[..., 3] > 0.5
        theirs = ref[..., :3].min(axis=2) < 0.93
        scores[name] = float((ours & theirs).sum() / (ours | theirs).sum())
        half = on_white(shot) * 0.5 + ref * 0.5
        # Outlines: grey where both, red where only the sheet, blue where only the model.
        sil = np.ones((high, wide, 4), np.float32)
        sil[ours & theirs] = (0.25, 0.25, 0.25, 1)
        sil[theirs & ~ours] = (0.9, 0.15, 0.1, 1)
        sil[ours & ~theirs] = (0.1, 0.35, 0.95, 1)
        gap = np.zeros((high, 12, 4), np.float32) + 1
        save(os.path.join(folder, "overlay_" + name + ".png"), np.hstack((ref, gap, half, gap, sil)))
    views = {"view_front": (0, -5.2, 1.0), "view_side": (5.2, 0, 1.0), "view_three_quarter": (3.4, -3.9, 1.25)}
    shots = []
    for name, eye in views.items():
        camera(eye, (0, 0, 0.9), lens=90)
        shots.append(on_white(render(os.path.join(folder, name + ".png"), 600, 1100)))
    save(os.path.join(folder, "views.png"), np.hstack(shots))
    print("OVERLAP front %.3f back %.3f" % (scores["front"], scores["back"]))


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    body = build()
    finish(body)
    cap = hair()
    body.data.materials.append(clay("skin", (0.62, 0.42, 0.24)))
    cap.data.materials.append(clay("hair", (0.22, 0.09, 0.03)))
    image = bpy.data.images.load(SHEET)
    empty("sheet_front", image, FRONT_X, (math.pi / 2, 0, 0), (0, 0.6, 0))
    empty("sheet_back", image, BACK_X, (math.pi / 2, 0, math.pi), (0, -0.6, 0))
    bpy.data.objects["sheet_back"].hide_viewport = True
    os.makedirs(OUT, exist_ok=True)
    # Godot must not try to import the working file.
    open(os.path.join(OUT, ".gdignore"), "a").close()
    image.filepath = bpy.path.relpath(SHEET, start=OUT)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "base_body.blend"), relative_remap=False)
    open_edges = sum(1 for e in _edge_uses(body).values() if e != 2)
    print("BODY", len(body.data.polygons), "control faces,",
          sum(1 for p in body.data.polygons if len(p.vertices) == 4), "quads, open edges", open_edges)
    if "--" in sys.argv:
        checks(sys.argv[sys.argv.index("--") + 1])


def _edge_uses(body):
    uses = {}
    for polygon in body.data.polygons:
        for key in polygon.edge_keys:
            uses[key] = uses.get(key, 0) + 1
    return uses


main()
