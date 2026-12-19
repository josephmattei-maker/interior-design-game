# Dresses the master body (assets/characters/base_body.blend, which this only reads): the
# features of the face, hair, shirt, trousers and shoes, plus the size blend shapes. Writes person.glb.
#   blender --background --python assets/blender/make_person.py -- <folder for check pictures>
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets", "characters")
sys.path.insert(0, HERE)
import person_shape  # noqa: E402

# The sheet the body was traced from: pixel rows to metres.
FLOOR, PPM = 1152, 1125 / 1.75
HEAD_RADIUS = 0.15
SIZE = 1024


def z(row):
    return (FLOOR - row) / PPM


def colour(r, g, b):
    return np.array((r, g, b), np.float32) / 255.0


# ---------------------------------------------------------------- painting

# The face texture covers all the way round the head, and from the neck up to the crown.
FACE_LOW, FACE_HIGH = z(330), z(20)
SKIN = colour(206, 146, 104)
# The eyes: how far out from the middle, how high, and how big.
EYE_X, EYE_Z, EYE_R = 0.055, z(172), 0.038


def canvas(base):
    return np.tile(base, (SIZE, SIZE, 1)).astype(np.float32)


def blend(image, mask, tone, strength=1.0):
    a = (np.clip(mask, 0, 1) * strength)[..., None]
    image[:] = image * (1 - a) + tone * a


def paint_face():
    u = (np.arange(SIZE) + 0.5) / SIZE
    v = 1.0 - (np.arange(SIZE) + 0.5) / SIZE
    # x: metres round the head from the middle of the face. y: height.
    x = (u[None, :] - 0.5) * math.tau * HEAD_RADIUS * np.ones((SIZE, 1))
    y = (FACE_LOW + v[:, None] * (FACE_HIGH - FACE_LOW)) * np.ones((1, SIZE))
    image = canvas(SKIN)

    def soft(distance, edge=0.0012):
        return 0.5 - distance / edge

    def ellipse(cx, cy, rx, ry):
        return (np.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2) - 1.0) * min(rx, ry)

    # Only soft colour is painted. Eyes, lids, brows, nose and mouth are shapes (face_parts).
    for side in (-1, 1):
        blend(image, soft(ellipse(side * EYE_X, EYE_Z - 0.004, 0.048, 0.050), 0.024), colour(176, 106, 90), 0.4)
    # Stubble shadow along the jaw.
    blend(image, soft(ellipse(0, z(245), 0.075, 0.032), 0.03), colour(128, 92, 76), 0.3)
    return image


def paint_eye():
    """An eyeball seen from the front: off white, going pink toward the rim."""
    t = (np.arange(SIZE) + 0.5) / SIZE * 2 - 1
    away = np.hypot(t[None, :], t[:, None])
    image = canvas(colour(244, 238, 224))
    blend(image, np.clip((away - 0.55) / 0.35, 0, 1), colour(224, 140, 136), 0.75)
    return image


def paint_plaid():
    """A tiling check: 8 repeats round, woven from broad and thin bands."""
    base, dark, pale = colour(42, 104, 96), colour(22, 54, 60), colour(206, 190, 140)
    t = (np.arange(SIZE) % (SIZE // 8)) / (SIZE // 8)
    broad = ((t > 0.08) & (t < 0.42)).astype(np.float32)
    thin = ((t > 0.68) & (t < 0.72)).astype(np.float32)
    image = canvas(base)
    for mask in (broad[None, :] * np.ones((SIZE, 1)), broad[:, None] * np.ones((1, SIZE))):
        blend(image, mask, dark, 0.55)
    for mask in (thin[None, :] * np.ones((SIZE, 1)), thin[:, None] * np.ones((1, SIZE))):
        blend(image, mask, pale, 0.5)
    # Front opening, buttons and a turned-down collar. The picture repeats every 0.55 m of
    # height and the sleeves never reach its middle, so these land once, on the chest.
    x = (np.arange(SIZE) + 0.5)[None, :] / SIZE - 0.5
    y = (1.0 - (np.arange(SIZE) + 0.5) / SIZE)[:, None]
    blend(image, (np.abs(x) < 0.016).astype(np.float32) * np.ones((SIZE, 1)), dark, 0.35)
    blend(image, (np.abs(np.abs(x) - 0.016) < 0.0015).astype(np.float32) * np.ones((SIZE, 1)), dark, 0.9)
    for button in range(5):
        away = np.hypot(x * 0.9, (y - (button + 0.5) / 5) * 0.55)
        blend(image, (away < 0.0085).astype(np.float32), dark, 0.9)
        blend(image, (away < 0.0062).astype(np.float32), pale)
    top = (z(306) / 0.55) % 1.0
    drop = (top - y) * 0.55   # metres below the neckline
    side = np.abs(x)
    flap = ((drop > -0.01) & (side > 0.008) & (side < 0.12)
            & (drop < 0.062 - np.abs(side - 0.045) * 0.75)).astype(np.float32)
    edge = ((drop > -0.01) & (side > 0.005) & (side < 0.124)
            & (drop < 0.067 - np.abs(side - 0.045) * 0.75)).astype(np.float32)
    blend(image, edge, dark, 0.9)
    blend(image, flap, base * 1.18)
    return image


def save_image(name, pixels):
    image = bpy.data.images.new(name, SIZE, SIZE, alpha=True)
    rgba = np.ones((SIZE, SIZE, 4), np.float32)
    rgba[..., :3] = np.flipud(pixels)
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw = os.path.join(OUT, name + ".png")
    image.file_format = "PNG"
    image.save()
    return image


def material(name, tone=None, picture=None):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    tree = made.node_tree
    node = tree.nodes["Principled BSDF"]
    node.inputs["Roughness"].default_value = 0.85
    node.inputs["Metallic"].default_value = 0.0
    node.inputs["Specular IOR Level"].default_value = 0.1
    if tone is not None:
        linear = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in tone]
        node.inputs["Base Color"].default_value = (*linear, 1)
    if picture is not None:
        texture = tree.nodes.new("ShaderNodeTexImage")
        texture.image = picture
        tree.links.new(texture.outputs["Color"], node.inputs["Base Color"])
    return made


# ---------------------------------------------------------------- parts

# Which garment each control face of the body wears.
SKIN_ONLY, SHIRT, TROUSERS, SHOE = 0, 1, 2, 3


def arm_vertices(mesh):
    """Everything beyond the two arm openings: flooded in from each hand tip. The openings are
    the trunk's rings 6 to 8 (16 points a ring, built first) at the two sides."""
    opening = {ring * 16 + (side + d) % 16 for ring in (6, 7, 8) for side in (0, 8) for d in (-1, 0, 1)}
    near = [[] for _ in mesh.vertices]
    for edge in mesh.edges:
        a, b = edge.vertices
        near[a].append(b)
        near[b].append(a)
    across = [v for v in mesh.vertices if abs(v.co.x) > 0.16 and z(760) < v.co.z < z(690)]
    found = {v.index for v in (min(across, key=lambda v: v.co.z * 1.0 + (0 if v.co.x > 0 else 9)),
                               min(across, key=lambda v: v.co.z * 1.0 + (0 if v.co.x < 0 else 9)))}
    todo = list(found)
    while todo:
        for other in near[todo.pop()]:
            if other not in found and other not in opening:
                found.add(other)
                todo.append(other)
    assert len(found) < len(mesh.vertices) * 0.45, "the flood got into the body"
    return found


def garment_of(face, mesh, arms):
    middle = sum((mesh.vertices[v].co for v in face.vertices), Vector()) / len(face.vertices)
    if any(v in arms for v in face.vertices):
        return SHIRT if middle.z > z(648) else SKIN_ONLY
    if middle.z > z(305):
        return SKIN_ONLY
    if middle.z > z(645):
        return SHIRT
    return TROUSERS if middle.z > z(1096) else SHOE


def extract(name, source, wanted, lift, made_of):
    """The faces of the smoothed body that wear one garment, pushed out into a thin shell."""
    tags = source.attributes["garment"].data
    picked = [p for p in source.polygons if tags[p.index].value in wanted]
    index, points, faces = {}, [], []
    for polygon in picked:
        face = []
        for v in polygon.vertices:
            if v not in index:
                index[v] = len(points)
                points.append(source.vertices[v].co + source.vertex_normals[v].vector * lift)
            face.append(index[v])
        faces.append(face)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    part = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(part)
    keep = mesh.attributes.new("arm", "INT", "FACE")
    for i, polygon in enumerate(picked):
        keep.data[i].value = source.attributes["arm"].data[polygon.index].value
    mesh.materials.append(made_of)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    return part


def arm_centre(height):
    """How far out the middle of the sleeve is at a height, from the body's arm table."""
    rows = [(z(724), 133), (z(648), 136), (z(580), 129), (z(507), 120), (z(432), 107), (z(350), 96)]
    return float(np.interp(height, [r[0] for r in rows], [r[1] / PPM for r in rows]))


def wrap(part, coordinate):
    """UVs from a rule of (point) -> (round 0..1, up). Faces over the back seam are unbroken."""
    layer = part.data.uv_layers.new(name="UVMap")
    for polygon in part.data.polygons:
        points = [part.data.vertices[v].co for v in polygon.vertices]
        middle = sum(points, Vector()) / len(points)
        arms = part.data.attributes.get("arm")   # the hair has none
        arm = bool(arms and arms.data[polygon.index].value)
        uvs = [coordinate(p, middle, arm) for p in points]
        # A face over the back seam takes its far points one whole turn further on.
        turn = 0.375 if arm and part.name == "shirt" else 1.0
        low = max(u for u, _ in uvs) - turn / 2
        for loop, (u, v) in zip(polygon.loop_indices, uvs):
            layer.data[loop].uv = (u + turn if u < low else u, v)


def round_head(p, _middle, _arm):
    # The face is the middle of the picture; the seam runs down the back.
    return 0.5 + math.atan2(p.x, -p.y) / math.tau, (p.z - FACE_LOW) / (FACE_HIGH - FACE_LOW)


def round_shirt(p, middle, arm):
    if arm:
        side = 1 if middle.x > 0 else -1
        # Three checks round a sleeve keep them about the size of the ones on the body.
        return math.atan2(p.x - side * arm_centre(p.z), -p.y) / math.tau * 0.375, p.z / 0.55
    return 0.5 + math.atan2(p.x, -p.y) / math.tau * 1.0, p.z / 0.55


def hair(source_colour):
    """A short cap of its own, a little off the skull, with a clean hairline."""
    body = bpy.data.objects["hair"]
    body.data.materials.clear()
    body.data.materials.append(source_colour)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(body.evaluated_get(depsgraph))
    body.modifiers.clear()
    body.data = mesh
    return body


def mesh_part(name, points, faces, made_of):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    work = bmesh.new()
    work.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(work, faces=work.faces)
    work.to_mesh(mesh)
    work.free()
    part = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(part)
    mesh.materials.append(made_of)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    return part


class Shapes:
    """Collects several rounded shapes into one mesh."""

    def __init__(self):
        self.points, self.faces = [], []

    def grid(self, rows):
        """Joins rings of equal length, closed round each ring."""
        start, n = len(self.points), len(rows[0])
        for row in rows:
            self.points.extend(row)
        for k in range(len(rows) - 1):
            for i in range(n):
                a, b = start + k * n + i, start + k * n + (i + 1) % n
                self.faces.append((a, b, b + n, a + n))
        return start, n

    def tube(self, path, radii, sides=10):
        """A round bar along a smooth line through the path, rounded off at both ends."""
        line, thick = [], []
        for i in range(len(path) - 1):
            p0, p1 = path[max(i - 1, 0)], path[i]
            p2, p3 = path[i + 1], path[min(i + 2, len(path) - 1)]
            for step in range(6):
                t = step / 6
                line.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                                   + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
                thick.append(radii[i] + (radii[i + 1] - radii[i]) * t)
        line.append(path[-1])
        thick.append(radii[-1])
        ways = [(line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized() for i in range(len(line))]
        caps = [(math.cos(a), math.sin(a)) for a in (1.45, 0.95, 0.45)]
        stations = [(line[0] - ways[0] * thick[0] * s, thick[0] * c, ways[0]) for c, s in caps]
        stations += list(zip(line, thick, ways))
        stations += [(line[-1] + ways[-1] * thick[-1] * s, thick[-1] * c, ways[-1]) for c, s in caps[::-1]]
        rows = []
        for centre, radius, way in stations:
            across = way.cross(Vector((0, 1, 0))).normalized()
            up = across.cross(way)
            rows.append([centre + (across * math.cos(math.tau * i / sides) + up * math.sin(math.tau * i / sides))
                         * radius for i in range(sides)])
        start, n = self.grid(rows)
        self.faces.append(tuple(range(start, start + n)))
        self.faces.append(tuple(range(start + (len(rows) - 1) * n, start + len(rows) * n)))

    def dome(self, centre, size, low, high, sides=28, rings=10):
        """Part of an ellipsoid facing the front, between two heights given as -1 to 1."""
        rows = []
        for k in range(rings + 1):
            a = math.asin(low) + (math.asin(high) - math.asin(low)) * k / rings
            rows.append([centre + Vector((size[0] * math.cos(a) * math.cos(math.tau * i / sides),
                                          size[1] * math.cos(a) * math.sin(math.tau * i / sides),
                                          size[2] * math.sin(a))) for i in range(sides)])
        self.grid(rows)

    def make(self, name, made_of):
        return mesh_part(name, self.points, self.faces, made_of)


def face_parts(head, skin, iris, lips, dark, brow, eye):
    """Eyes, lids, brows, nose and mouth as real shapes, set on the surface of the head."""
    surface = BVHTree.FromPolygons([v.co for v in head.data.vertices], [p.vertices for p in head.data.polygons])

    def on(x, height, out=0.0):
        hit = surface.ray_cast(Vector((x, -1.0, height)), Vector((0, 1, 0)))[0]
        assert hit is not None, "no head at %.3f %.3f" % (x, height)
        return Vector((x, hit.y - out, height))

    balls, pupils, flesh, mouth, line, brows = (Shapes() for _ in range(6))
    r = EYE_R
    deep = r * 0.72
    for s in (-1, 1):
        cx = s * EYE_X
        centre = on(cx, EYE_Z) + Vector((0, 0.010, 0))
        balls.dome(centre, (r, deep, r), -1.0, 1.0, rings=18)
        pupils.dome(centre + Vector((-s * 0.003, -deep + 0.0015, -0.002)), (0.0082, 0.0042, 0.0082), -1.0, 1.0, 16, 8)
        # The upper lid wraps the top of the ball and ends in a soft edge.
        cut = 0.66
        flesh.dome(centre, (r * 1.07, deep * 1.09, r * 1.07), cut, 1.0)
        half = math.sqrt(1 - cut * cut) * r * 1.07
        flesh.tube([centre + Vector((half * t, -deep * 1.09 * math.sqrt(max(1 - cut * cut - (t * half / r / 1.07) ** 2, 0)),
                                     r * 1.07 * cut - 0.007 * t * t)) for t in (-1.0, -0.6, 0.0, 0.6, 1.0)], [0.0038] * 5)

        def round_eye(angle, wide, out):
            x = cx + math.cos(math.radians(angle)) * r * wide
            height = EYE_Z + math.sin(math.radians(angle)) * r * wide
            return on(x, height, out)

        # The lower lid, running up into the corners of the upper one.
        flesh.tube([round_eye(a, 1.03, 0.006) for a in (198, 232, 270, 308, 342)], [0.0028, 0.0046, 0.0054, 0.0046, 0.0028])
        brows.tube([on(s * x, EYE_Z + h, 0.004) for x, h in ((0.020, 0.052), (0.052, 0.062), (0.090, 0.050))],
                   [0.0062, 0.0072, 0.005])
    # A nose with a bridge, a rounded tip and wings.
    nose = [on(0, z(158), 0.000), on(0, z(174), 0.004), on(0, z(188), 0.008), on(0, z(198), 0.010)]
    flesh.tube(nose, [0.005, 0.007, 0.010, 0.0125], 14)
    for s in (-1, 1):
        flesh.tube([nose[-1], on(s * 0.017, z(200), 0.002)], [0.0095, 0.0065])
    # Two soft lips with a shadowed line between them.
    for height, thick, curve in ((z(226), 0.0042, -0.001), (z(235), 0.0052, 0.002)):
        mouth.tube([on(x, height + (curve if x else 0), 0.0005) for x in (-0.030, -0.015, 0.0, 0.015, 0.030)],
                   [0.0015, thick * 0.85, thick, thick * 0.85, 0.0015])
    line.tube([on(x, z(230.5), 0.0022) for x in (-0.031, 0.0, 0.031)], [0.0017, 0.0026, 0.0017], 8)

    parts = [balls.make("eyes", eye), pupils.make("pupils", iris), flesh.make("features", skin),
             mouth.make("lips", lips), line.make("mouth_line", dark), brows.make("brows", brow)]
    layer = parts[0].data.uv_layers.new(name="UVMap")
    for polygon in parts[0].data.polygons:
        for loop, v in zip(polygon.loop_indices, polygon.vertices):
            p = parts[0].data.vertices[v].co
            cx = EYE_X if p.x > 0 else -EYE_X
            layer.data[loop].uv = (0.5 + (p.x - cx) / (2 * r), 0.5 + (p.z - EYE_Z) / (2 * r))
    wrap(parts[2], round_head)   # the same picture as the face, so the colour matches
    return parts


def add_shapes(part):
    part.shape_key_add(name="Basis")
    base = [v.co.copy() for v in part.data.vertices]
    for name, change in person_shape.SHAPES.items():
        key = part.shape_key_add(name=name)
        key.slider_min, key.slider_max = -2.0, 2.0
        key.value = 0.0   # Blender 5 starts a new key switched on.
        for i, p in enumerate(base):
            key.data[i].co = p + change(p)


def main():
    out = sys.argv[sys.argv.index("--") + 1]
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=os.path.join(OUT, "base_body.blend"))
    for holder in [o for o in bpy.data.objects if o.type == "EMPTY"]:
        bpy.data.objects.remove(holder)
    body = bpy.data.objects["base_body"]
    tags = body.data.attributes.new("garment", "INT", "FACE")
    arms = arm_vertices(body.data)
    is_arm = body.data.attributes.new("arm", "INT", "FACE")
    for face in body.data.polygons:
        tags.data[face.index].value = garment_of(face, body.data, arms)
        is_arm.data[face.index].value = int(any(v in arms for v in face.vertices))
    depsgraph = bpy.context.evaluated_depsgraph_get()
    smoothed = bpy.data.meshes.new_from_object(body.evaluated_get(depsgraph), preserve_all_data_layers=True,
                                               depsgraph=depsgraph)

    face_picture = save_image("person_face", paint_face())
    plaid_picture = save_image("person_shirt", paint_plaid())
    skin = material("skin", picture=face_picture)
    shirt = material("shirt", picture=plaid_picture)
    trousers = material("trousers", tone=colour(52, 66, 96))
    shoes = material("shoes", tone=colour(74, 52, 40))
    locks = material("hair", tone=colour(48, 34, 28))

    # Skin that is covered is left out, so it can never show through the cloth.
    parts = [extract("skin", smoothed, {SKIN_ONLY}, 0.0, skin),
             extract("shirt", smoothed, {SHIRT}, 0.006, shirt),
             extract("trousers", smoothed, {TROUSERS}, 0.005, trousers),
             extract("shoes", smoothed, {SHOE}, 0.006, shoes)]
    wrap(parts[0], round_head)
    wrap(parts[1], round_shirt)
    eye_picture = save_image("person_eye", paint_eye())
    parts += face_parts(parts[0], skin, material("pupil", tone=colour(26, 18, 16)),
                        material("lips", tone=colour(178, 108, 92)), material("mouth", tone=colour(72, 36, 32)),
                        locks, material("eye", picture=eye_picture))
    cap = hair(locks)
    parts.append(cap)
    bpy.data.objects.remove(body)
    for part in parts:
        if not part.data.uv_layers:
            wrap(part, round_head)   # plain colours, but every part keeps UVs to paint on later
        add_shapes(part)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "person.blend"), relative_remap=False)
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "people", "person.glb"), export_format="GLB", use_selection=True,
                              export_morph=True, export_morph_normal=True, export_animations=False)
    print("PERSON", sum(len(p.data.polygons) for p in parts), "faces")
    pictures(out, parts)


def pictures(out, parts):
    scene = bpy.context.scene
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("studio")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.8, 0.8, 0.8, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.75
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 1.8
    sun.rotation_euler = (math.radians(45), math.radians(-20), 0)
    scene.collection.objects.link(sun)
    data = bpy.data.cameras.new("check")
    camera = bpy.data.objects.new("check", data)
    scene.collection.objects.link(camera)
    scene.camera = camera

    def shot(name, eye, target, lens, wide, high):
        data.lens = lens
        camera.location = eye
        camera.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
        scene.render.resolution_x, scene.render.resolution_y = wide, high
        scene.render.filepath = os.path.join(out, name + ".png")
        bpy.ops.render.render(write_still=True)

    shot("p_front", (0, -5.2, 1.0), (0, 0, 0.9), 90, 600, 1100)
    shot("p_side", (5.2, 0, 1.0), (0, 0, 0.9), 90, 600, 1100)
    shot("p_three_quarter", (3.4, -3.9, 1.25), (0, 0, 0.9), 90, 600, 1100)
    shot("p_back", (0, 5.2, 1.0), (0, 0, 0.9), 90, 600, 1100)
    shot("p_face", (0.25, -1.5, 1.6), (0, 0, 1.53), 120, 900, 900)


main()
