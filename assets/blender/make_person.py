# Dresses the master body (assets/characters/base_body.blend, which this only reads): the
# features of the face, hair, shirt, trousers and shoes. Writes person.glb, in one
# size only: scripts/people/person_shape.gd can resize a copy in the game.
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
SKIN = colour(214, 150, 108)
# The eyes: how far out from the middle, how high, and how big.
EYE_X, EYE_Z, EYE_R = 0.055, z(172), 0.038


def canvas(base):
    return np.tile(base, (SIZE, SIZE, 1)).astype(np.float32)


def blend(image, mask, tone, strength=1.0):
    a = (np.clip(mask, 0, 1) * strength)[..., None]
    image[:] = image * (1 - a) + tone * a


def mottle(seed, cells=40):
    """Soft blotches, 0 to 1, that tile: the unevenness of a hand-finished surface."""
    random = np.random.default_rng(seed).random((cells, cells))
    at = np.arange(SIZE) * cells / SIZE
    low = at.astype(int)
    t = at - low
    t = t * t * (3 - 2 * t)
    high = (low + 1) % cells
    top = random[low][:, low] * (1 - t) + random[low][:, high] * t
    bottom = random[high][:, low] * (1 - t) + random[high][:, high] * t
    return top * (1 - t[:, None]) + bottom * t[:, None]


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
    for side in (-1, 1):
        blend(image, soft(ellipse(side * 0.078, z(207), 0.030, 0.022), 0.035), colour(214, 110, 92), 0.30)
    blend(image, soft(ellipse(0, z(199), 0.016, 0.013), 0.02), colour(212, 112, 90), 0.35)
    blend(image, mottle(1), SKIN * 0.90, 0.22)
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
    blend(image, mottle(2, 256), dark, 0.22)
    blend(image, mottle(3, 24), pale, 0.07)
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
    # Colour (flat or painted) times the soft shade stored on each vertex.
    shade = tree.nodes.new("ShaderNodeVertexColor")
    shade.layer_name = "shade"
    mix = tree.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    tree.links.new(shade.outputs["Color"], mix.inputs[7])
    if tone is not None:
        mix.inputs[6].default_value = (*linear, 1)
    if picture is not None:
        texture = tree.nodes.new("ShaderNodeTexImage")
        texture.image = picture
        tree.links.new(texture.outputs["Color"], mix.inputs[6])
    tree.links.new(mix.outputs[2], node.inputs["Base Color"])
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


def styled_hair(head, made_of):
    """A side-parted crop with a swept fringe, grown out from the surface of the head."""
    surface = surface_of(head)
    middle = Vector((0, 0, z(150)))
    # Hairline height (degrees above the middle of the head) by the angle round from the face.
    line = [(-180, -30), (-135, -22), (-112, -4), (-96, 14), (-80, 2), (-66, 8), (-52, 24), (-30, 33),
            (-8, 37), (14, 42), (28, 49), (38, 41), (52, 25), (66, 8), (80, 2), (96, 14), (112, -4),
            (135, -22), (180, -30)]
    around, up = 128, 28

    def bump(value, centre, wide):
        return math.exp(-((value - centre) / wide) ** 2)

    points, faces = [], []
    for k in range(up):
        for i in range(around):
            turn = -180 + 360 * i / around
            low = float(np.interp(turn, *zip(*line)))
            t = k / up
            high = low + (90 - low) * t ** 1.25
            a, b = math.radians(turn), math.radians(high)
            way = Vector((math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b)))
            hit = surface.ray_cast(middle, way)[0]
            thick = 0.010 + 0.016 * math.sin(max(b, 0)) ** 2
            thick += 0.030 * bump(turn, -14, 46) * bump(high, 56, 20)        # the swept fringe
            thick -= 0.013 * bump(turn, 30, 5) * min(max((high - 40) / 15, 0), 1) * (1 - t ** 4)   # parting
            thick += 0.0024 * math.sin(math.radians(turn * 13 + high * 4.5)) * min(t * 4, 1) * (1 - t ** 3)  # locks
            edge = min(t / 0.16, 1.0)
            points.append(hit + way * (-0.002 + (thick + 0.002) * math.sqrt(edge * (2 - edge))))
    top = surface.ray_cast(middle, Vector((0, 0, 1)))[0]
    points.append(top + Vector((0, 0, 0.026)))
    for k in range(up - 1):
        for i in range(around):
            a, b = k * around + i, k * around + (i + 1) % around
            faces.append((a, b, b + around, a + around))
    for i in range(around):
        faces.append(((up - 1) * around + i, (up - 1) * around + (i + 1) % around, up * around))
    return mesh_part("hair", points, faces, made_of)


def surface_of(*parts):
    points, faces = [], []
    for part in parts:
        start = len(points)
        points += [v.co.copy() for v in part.data.vertices]
        faces += [[start + v for v in p.vertices] for p in part.data.polygons]
    return BVHTree.FromPolygons(points, faces)


def band(shapes, surface, axis, height, out, wide, tall, sides=72):
    """A rounded strip right round a body part (hem, cuff, belt, sole)."""
    rows = []
    for i in range(sides):
        a = math.tau * i / sides
        way = Vector((math.cos(a), math.sin(a), 0))
        hit = surface.ray_cast(Vector((axis[0], axis[1], height)), way)[0]
        centre = hit + way * out
        rows.append([centre + way * (wide * math.cos(math.tau * j / 10))
                     + Vector((0, 0, tall * math.sin(math.tau * j / 10))) for j in range(10)])
    shapes.grid(rows + [rows[0]])


def outfit_parts(shirt_part, trousers_part, shoe_part, skin, collar, hem, denim, button, leather, metal, sole):
    """What makes flat shells read as clothes: open collar, cuffs, hem, buttons, belt, soles."""
    shirt = surface_of(shirt_part)
    trousers = surface_of(trousers_part)
    shoes = surface_of(shoe_part)
    flaps, chest, cloth, turnups, studs, belt, buckle, soles = (Shapes() for _ in range(8))

    def on(x, height, out):
        hit = shirt.ray_cast(Vector((x, -1.0, height)), Vector((0, 1, 0)))[0]
        if hit is None:   # just above the neckline
            hit = shirt.ray_cast(Vector((x, -1.0, height - 0.012)), Vector((0, 1, 0)))[0]
        return Vector((x, hit.y - out, height))

    top, point = z(313), z(362)
    steps = 12
    # The open neck: a V of skin laid on the shirt.
    rows = []
    for k in range(steps + 1):
        t = k / steps
        half = 0.050 * (1 - t) + 0.001
        rows.append([on(half * (j / 5 - 1), top + (point - top) * t, 0.0016) for j in range(11)])
    start = len(chest.points)
    for row in rows:
        chest.points.extend(row)
    for k in range(steps):
        for j in range(10):
            a = start + k * 11 + j
            chest.faces.append((a, a + 1, a + 12, a + 11))
    # The two points of the collar, lying open either side of it.
    for s in (-1, 1):
        rows = []
        for k in range(steps + 1):
            t = k / steps
            inner = Vector((s * (0.050 * (1 - t) + 0.002), 0, top + (point - top) * t))
            outer = Vector((s * float(np.interp(t, [0, 0.55, 0.8, 1], [0.088, 0.072, 0.060, 0.004])), 0,
                            float(np.interp(t, [0, 0.55, 0.8, 1], [top - 0.004, z(342), z(352), point]))))
            rows.append([on((inner.x * (1 - u) + outer.x * u), inner.z * (1 - u) + outer.z * u,
                            0.0025 + 0.0085 * math.sin(math.pi * min(u * 0.9 + 0.05, 1)) ** 0.5)
                         for u in (0, 0.2, 0.4, 0.6, 0.8, 1)])
        start = len(flaps.points)
        for row in rows:
            flaps.points.extend(row)
        for k in range(steps):
            for j in range(5):
                a = start + k * 6 + j
                flaps.faces.append((a, a + 1, a + 7, a + 6))
    band(flaps, shirt, (0, 0), z(314), -0.001, 0.0052, 0.0085)    # collar stand round the neck
    band(cloth, shirt, (0, 0), z(641), 0.000, 0.0052, 0.0075)   # hem
    for s in (-1, 1):
        band(cloth, shirt, (s * arm_centre(z(640)), 0), z(640), 0.001, 0.0065, 0.011, 40)
        band(turnups, trousers, (s * 68 / PPM, 0), z(1086), 0.001, 0.0045, 0.008, 40)
        band(soles, shoes, (s * 82 / PPM, -0.030), 0.014, 0.001, 0.008, 0.012, 56)
    for k in range(5):
        height = z(385) + (z(618) - z(385)) * k / 4
        studs.dome(on(0, height, 0.002), (0.0085, 0.0045, 0.0085), -1.0, 1.0, 14, 8)
    band(belt, trousers, (0, 0), z(662), 0.001, 0.0045, 0.015)
    front = trousers.ray_cast(Vector((0, -1, z(662))), Vector((0, 1, 0)))[0]
    frame = [Vector((x, front.y - 0.007, z(662) + h)) for x, h in
             ((-0.022, -0.016), (0.022, -0.016), (0.022, 0.016), (-0.022, 0.016), (-0.022, -0.016))]
    for a, b in zip(frame, frame[1:]):
        buckle.tube([a, b], [0.0042, 0.0042], 8)

    made = [chest.make("open_neck", skin), flaps.make("collar", collar), cloth.make("trim", hem), turnups.make("turnups", denim),
            studs.make("buttons", button), belt.make("belt", leather), buckle.make("buckle", metal),
            soles.make("soles", sole)]
    wrap(made[0], round_head)
    return made


def soft_shade(parts):
    """Darkens creases: how much of the sky above each vertex is blocked close by."""
    everything = surface_of(*parts)
    random = np.random.default_rng(7)
    ways = [Vector(v).normalized() for v in random.normal(size=(40, 3))]
    for part in parts:
        strength = 0.18 if part.name in ("eyes", "pupils", "glints") else 0.55
        normals = [n.vector.copy() for n in part.data.vertex_normals]
        values = []
        for vertex, normal in zip(part.data.vertices, normals):
            blocked = 0.0
            for way in ways:
                if way.dot(normal) < 0:
                    way = -way
                hit = everything.ray_cast(vertex.co + normal * 0.0025, way, 0.07)
                if hit[0] is not None:
                    blocked += 1.0 - hit[3] / 0.07
            values.append(1.0 - strength * min(blocked / len(ways) * 1.6, 1.0))
        layer = part.data.color_attributes.new("shade", "FLOAT_COLOR", "POINT")
        for i, value in enumerate(values):
            # Creases go a little warm, not grey.
            layer.data[i].color = (value ** 0.8, value, value * value ** 0.15, 1.0)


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


def face_parts(head, skin, iris, lips, dark, brow, eye, glint):
    """Eyes, lids, brows, nose and mouth as real shapes, set on the surface of the head."""
    surface = BVHTree.FromPolygons([v.co for v in head.data.vertices], [p.vertices for p in head.data.polygons])

    def on(x, height, out=0.0):
        hit = surface.ray_cast(Vector((x, -1.0, height)), Vector((0, 1, 0)))[0]
        assert hit is not None, "no head at %.3f %.3f" % (x, height)
        return Vector((x, hit.y - out, height))

    balls, pupils, flesh, mouth, line, brows, glints = (Shapes() for _ in range(7))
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
        flesh.tube([round_eye(a, 1.0, 0.0015) for a in (200, 234, 270, 306, 340)], [0.0016, 0.004, 0.005, 0.004, 0.0016])
        brows.tube([on(s * x, EYE_Z + h, 0.005) for x, h in ((0.018, 0.053), (0.050, 0.065), (0.093, 0.052))],
                   [0.0078, 0.0095, 0.0055])
    # A short soft nose: a low bridge running into a round tip.
    nose = [on(0, z(176), -0.007), on(0, z(189), 0.001), on(0, z(199), 0.011)]
    flesh.tube(nose, [0.0045, 0.0085, 0.0165], 18)
    for s in (-1, 1):
        flesh.tube([on(s * 0.008, z(202), 0.006), on(s * 0.019, z(202), 0.001)], [0.009, 0.0062])
    # Small ears, tucked under the hair.
    for s in (-1, 1):
        side = surface.ray_cast(Vector((s, 0.012, z(186))), Vector((-s, 0, 0)))[0]
        rim = [side + Vector((s * o, y, h)) for o, y, h in ((-0.002, -0.006, -0.026), (0.010, 0.008, -0.018),
               (0.014, 0.016, 0.008), (0.012, 0.008, 0.030), (-0.001, -0.008, 0.024))]
        flesh.tube(rim, [0.006, 0.0075, 0.0085, 0.008, 0.005], 10)
        flesh.dome(side + Vector((s * 0.002, 0.004, 0.001)), (0.007, 0.012, 0.022), -1.0, 1.0, 16, 8)
    # Two soft lips with a shadowed line between them.
    for height, thick, curve in ((z(226), 0.0042, -0.001), (z(235), 0.0052, 0.002)):
        mouth.tube([on(x, height + curve * (x != 0) + 5.0 * x * x, 0.0012) for x in (-0.032, -0.016, 0.0, 0.016, 0.032)],
                   [0.0015, thick * 0.85, thick, thick * 0.85, 0.0015])
    line.tube([on(x, z(230.5) + 5.0 * x * x, 0.0028) for x in (-0.034, -0.017, 0.0, 0.017, 0.034)],
              [0.0022, 0.0024, 0.0026, 0.0024, 0.0022], 8)
    for s in (-1, 1):   # a dot of light in each eye
        centre = on(s * EYE_X, EYE_Z) + Vector((0, 0.010, 0))
        glints.dome(centre + Vector((-s * 0.003 + 0.0032, -deep - 0.0025, 0.0016)), (0.0024, 0.0014, 0.0024),
                    -1.0, 1.0, 10, 6)

    parts = [balls.make("eyes", eye), pupils.make("pupils", iris), flesh.make("features", skin),
             mouth.make("lips", lips), line.make("mouth_line", dark), brows.make("brows", brow),
             glints.make("glints", glint)]
    layer = parts[0].data.uv_layers.new(name="UVMap")
    for polygon in parts[0].data.polygons:
        for loop, v in zip(polygon.loop_indices, polygon.vertices):
            p = parts[0].data.vertices[v].co
            cx = EYE_X if p.x > 0 else -EYE_X
            layer.data[loop].uv = (0.5 + (p.x - cx) / (2 * r), 0.5 + (p.z - EYE_Z) / (2 * r))
    wrap(parts[2], round_head)   # the same picture as the face, so the colour matches
    return parts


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
    locks = material("hair", tone=colour(74, 46, 30))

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
                        material("brow", tone=colour(52, 32, 22)), material("eye", picture=eye_picture),
                        material("glint", tone=colour(255, 255, 255)))
    parts += outfit_parts(parts[1], parts[2], parts[3], skin, material("collar", tone=colour(58, 132, 120)),
                          material("trim", tone=colour(30, 74, 72)),
                          material("turnup", tone=colour(64, 80, 114)), material("button", tone=colour(222, 206, 160)),
                          material("leather", tone=colour(62, 40, 28)), material("brass", tone=colour(196, 160, 84)),
                          material("sole", tone=colour(198, 182, 158)))
    bpy.data.objects.remove(bpy.data.objects["hair"])
    parts.append(styled_hair(parts[0], locks))
    bpy.data.objects.remove(body)
    for part in parts:
        if not part.data.uv_layers:
            wrap(part, round_head)   # plain colours, but every part keeps UVs to paint on later
    soft_shade(parts)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "person.blend"), relative_remap=False)
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "people", "person.glb"), export_format="GLB", use_selection=True,
                              export_animations=False)
    print("PERSON", sum(len(p.data.polygons) for p in parts), "faces")
    pictures(out, parts)


def pictures(out, parts):
    scene = bpy.context.scene
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("studio")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.8, 0.8, 0.8, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 2.3
    sun.data.color = (1.0, 0.93, 0.82)
    sun.data.angle = math.radians(20)
    rim = bpy.data.objects.new("rim", bpy.data.lights.new("rim", "SUN"))
    rim.data.energy = 2.0
    rim.data.color = (0.8, 0.88, 1.0)
    rim.rotation_euler = (math.radians(55), 0, math.radians(150))
    scene.collection.objects.link(rim)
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
