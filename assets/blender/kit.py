# Shared tools for building the models: materials, shapes and catalog entries.
# Sizes are in meters. Blender's -Y is the front of a model (+Z in Godot).
import math
import os
import random

import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
ITEMS = os.path.join(ROOT, "data", "items")
THUMBS = os.path.join(ROOT, "assets", "thumbnails")
TEXTURES = os.path.join(ROOT, "assets", "textures")
random.seed(3)

# name: (color, roughness, metallic, alpha, glow, texture, meters per tile, bump)
PALETTE = {}


def paint(name, color, rough=0.5, texture="paint", tile=0.8, bump=0.4, metal=0.0, alpha=1.0, glow=0.0):
    PALETTE[name] = (color, rough, metal, alpha, glow, texture, tile, bump)


paint("oak", (0.55, 0.36, 0.18), 0.45, "wood", 0.7)
paint("walnut", (0.18, 0.09, 0.04), 0.4, "wood", 0.7)
paint("pine", (0.70, 0.50, 0.27), 0.55, "wood", 0.6)
paint("ebony", (0.035, 0.025, 0.02), 0.3, "wood", 0.7)
paint("cherry", (0.30, 0.07, 0.035), 0.35, "wood", 0.7)
paint("white", (0.82, 0.80, 0.76), 0.35, "paint")
paint("cream", (0.72, 0.65, 0.52), 0.9, "linen", 0.45, 0.8)
paint("linen", (0.55, 0.52, 0.45), 0.95, "linen", 0.45, 0.9)
paint("sage", (0.22, 0.32, 0.22), 0.9, "linen", 0.45, 0.9)
paint("teal", (0.05, 0.22, 0.25), 0.85, "velvet", 0.6, 0.5)
paint("rust", (0.45, 0.12, 0.05), 0.9, "boucle", 0.5, 0.9)
paint("mustard", (0.65, 0.38, 0.04), 0.9, "linen", 0.4, 0.9)
paint("navy", (0.03, 0.06, 0.15), 0.85, "linen", 0.45, 0.7)
paint("blush", (0.70, 0.36, 0.33), 0.85, "velvet", 0.6, 0.5)
paint("emerald", (0.015, 0.20, 0.11), 0.7, "velvet", 0.6, 0.5)
paint("grey_cloth", (0.19, 0.20, 0.22), 0.95, "canvas", 0.35, 0.9)
paint("ivory_boucle", (0.78, 0.72, 0.62), 0.95, "boucle", 0.45, 1.0)
paint("denim", (0.08, 0.16, 0.32), 0.95, "canvas", 0.35, 0.9)
paint("leather_tan", (0.36, 0.15, 0.05), 0.45, "leather", 0.5, 0.7)
paint("leather_black", (0.022, 0.02, 0.02), 0.38, "leather", 0.5, 0.7)
paint("black", (0.02, 0.02, 0.022), 0.35, "paint", 0.8, 0.3, metal=0.2)
paint("screen", (0.006, 0.008, 0.012), 0.08, "", metal=0.4)
paint("screen_on", (0.05, 0.22, 0.42), 0.1, "", glow=1.1)
paint("steel", (0.55, 0.56, 0.58), 0.25, "metal", 0.6, 0.4, metal=0.9)
paint("chrome", (0.78, 0.79, 0.82), 0.08, "", metal=1.0)
paint("brass", (0.75, 0.52, 0.18), 0.3, "metal", 0.5, 0.4, metal=1.0)
paint("copper", (0.62, 0.25, 0.12), 0.3, "metal", 0.5, 0.4, metal=1.0)
paint("ceramic", (0.85, 0.86, 0.87), 0.12, "gloss", 0.5, 0.3)
paint("glaze_blue", (0.04, 0.14, 0.35), 0.1, "gloss", 0.3, 0.8)
paint("glaze_green", (0.09, 0.26, 0.16), 0.12, "gloss", 0.3, 0.8)
paint("stone", (0.36, 0.34, 0.31), 0.85, "stone", 0.9, 1.0)
paint("slate", (0.07, 0.08, 0.09), 0.7, "stone", 0.8, 0.8)
paint("brick_red", (0.33, 0.10, 0.055), 0.85, "stone", 0.35, 1.2)
paint("concrete", (0.42, 0.41, 0.39), 0.9, "stone", 1.6, 0.4)
paint("marble", (0.78, 0.76, 0.73), 0.15, "marble", 1.4, 0.0)
paint("black_marble", (0.035, 0.035, 0.04), 0.12, "marble", 1.2, 0.0)
paint("terrazzo", (0.78, 0.68, 0.58), 0.3, "terrazzo", 0.7, 0.0)
paint("wicker", (0.52, 0.34, 0.15), 0.7, "wicker", 0.4, 1.0)
paint("paper", (0.86, 0.83, 0.76), 0.9, "paint", 0.3, 0.3)
paint("rubber", (0.04, 0.04, 0.045), 0.8, "paint", 0.3, 0.5)
paint("cork", (0.42, 0.25, 0.12), 0.95, "stone", 0.25, 1.0)
paint("glass", (0.55, 0.72, 0.80), 0.02, "", metal=0.3, alpha=0.25)
paint("water", (0.08, 0.35, 0.50), 0.02, "", metal=0.2, alpha=0.7)
paint("shade", (0.95, 0.78, 0.52), 0.8, "linen", 0.3, 0.6, glow=1.6)
paint("bulb", (1.0, 0.80, 0.48), 0.4, "", glow=4.0)
paint("flame", (1.0, 0.55, 0.12), 0.5, "", glow=6.0)
paint("ember", (1.0, 0.22, 0.02), 0.6, "stone", 0.2, 1.0, glow=3.0)
paint("leaf", (0.06, 0.20, 0.03), 0.7, "")
paint("leaf2", (0.12, 0.28, 0.05), 0.7, "")
paint("leaf3", (0.02, 0.11, 0.05), 0.6, "")
paint("blossom", (0.85, 0.38, 0.48), 0.8, "")
paint("autumn", (0.55, 0.16, 0.02), 0.8, "")
paint("cactus", (0.07, 0.24, 0.10), 0.7, "leafy", 0.3, 0.8)
paint("grass_tuft", (0.16, 0.33, 0.05), 0.8, "")
paint("bark", (0.13, 0.075, 0.035), 0.95, "bark", 0.5, 1.4)
paint("soil", (0.07, 0.04, 0.02), 1.0, "stone", 0.2, 1.2)
paint("terracotta", (0.45, 0.17, 0.07), 0.8, "stone", 0.5, 0.5)
paint("pink", (0.75, 0.25, 0.35), 0.7, "")
paint("red", (0.55, 0.03, 0.02), 0.4, "gloss", 0.3, 0.3)
paint("orange", (0.85, 0.30, 0.02), 0.6, "leather", 0.15, 0.6)
paint("green", (0.25, 0.45, 0.05), 0.5, "gloss", 0.3, 0.3)
paint("yellow", (0.90, 0.62, 0.02), 0.45, "gloss", 0.3, 0.3)
paint("sky", (0.20, 0.45, 0.70), 0.5, "paint")

def material(name):
    found = bpy.data.materials.get(name)
    if found:
        return found
    color, rough, metal, alpha, glow, texture, tile, bump = PALETTE[name]
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    tree = made.node_tree
    node = tree.nodes["Principled BSDF"]
    node.inputs["Base Color"].default_value = (*color, 1)
    node.inputs["Roughness"].default_value = rough
    node.inputs["Metallic"].default_value = metal
    node.inputs["Alpha"].default_value = alpha
    if glow:
        node.inputs["Emission Color"].default_value = (*color, 1)
        node.inputs["Emission Strength"].default_value = glow
    if alpha < 1:
        made.surface_render_method = "BLENDED"
    return made


def dress(made_materials):
    """Adds the textures for the panel pictures. The exported models stay plain: the game adds
    the same textures itself, so they are stored once."""
    for made in made_materials:
        color, rough, metal, alpha, glow, texture, tile, bump = PALETTE[made.name]
        tree = made.node_tree
        if not texture or tree.nodes["Principled BSDF"].inputs["Base Color"].links:
            continue
        node = tree.nodes["Principled BSDF"]
        coords = tree.nodes.new("ShaderNodeTexCoord")
        coords.name = "coords"
        scale = tree.nodes.new("ShaderNodeMapping")
        scale.inputs["Scale"].default_value = (1 / tile,) * 3
        tree.links.new(coords.outputs["Object"], scale.inputs["Vector"])
        image = tree.nodes.new("ShaderNodeTexImage")
        image.image = bpy.data.images.load(os.path.join(TEXTURES, texture + "_albedo.png"), check_existing=True)
        image.projection = "BOX"
        image.projection_blend = 0.2
        tree.links.new(scale.outputs["Vector"], image.inputs["Vector"])
        mix = tree.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs["A"].default_value = (*color, 1)
        tree.links.new(image.outputs["Color"], mix.inputs["B"])
        tree.links.new(mix.outputs["Result"], node.inputs["Base Color"])


def undress(made_materials):
    for made in made_materials:
        tree = made.node_tree
        node = tree.nodes["Principled BSDF"]
        for link in list(node.inputs["Base Color"].links):
            tree.links.remove(link)


parts = []


def finish(mat, bevel=0.0, smooth=False):
    part = bpy.context.object
    part.data.materials.append(material(mat))
    if bevel > 0:
        mod = part.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
    if smooth or bevel > 0:
        bpy.ops.object.shade_auto_smooth() if not smooth else bpy.ops.object.shade_smooth()
    parts.append(part)
    return part


def box(mat, x, y, z, w, d, h, bevel=0.012, turn=(0, 0, 0)):
    """A box whose middle is at x, y and whose bottom is at z."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + h / 2), rotation=turn)
    bpy.context.object.scale = (w, d, h)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(mat, min(bevel, min(w, d, h) * 0.45))


def cyl(mat, x, y, z, radius, h, top=None, turn=(0, 0, 0), sides=28):
    bpy.ops.mesh.primitive_cone_add(
        vertices=sides, radius1=radius, radius2=radius if top is None else top,
        depth=h, location=(x, y, z + h / 2), rotation=turn)
    return finish(mat, min(0.008, h * 0.2))


def ball(mat, x, y, z, rx, ry=None, rz=None):
    biggest = max(rx, ry or rx, rz or rx)
    around = 8 if biggest < 0.035 else 12 if biggest < 0.09 else 24
    bpy.ops.mesh.primitive_uv_sphere_add(segments=around, ring_count=max(5, around // 2), location=(x, y, z))
    bpy.context.object.scale = (rx, ry or rx, rz or rx)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(mat, smooth=True)


def leaves(x, y, z, radius, count, size=0.09, mat="leaf"):
    """A clump of separate pointed leaves."""
    verts, faces = [], []
    for i in range(count):
        out = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized()
        middle = Vector((x, y, z)) + out * radius * random.uniform(0.4, 1.0)
        side = out.orthogonal().normalized() * size * 0.45
        tip = (out + Vector((0, 0, -0.5))).normalized() * size
        base = len(verts)
        verts += [middle - tip, middle + side, middle + tip, middle - side]
        faces.append((base, base + 1, base + 2, base + 3))
    mesh = bpy.data.meshes.new("leaves")
    mesh.from_pydata(verts, [], faces)
    part = bpy.data.objects.new("leaves", mesh)
    bpy.context.collection.objects.link(part)
    mesh.materials.append(material(mat))
    parts.append(part)


def legs(w, d, height, mat="walnut", r=0.028, inset=0.07):
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(mat, sx * (w / 2 - inset), sy * (d / 2 - inset), 0, r * 0.7, height, r)


def table(w, d, h, top="oak", leg="walnut", thick=0.045):
    box(top, 0, 0, h - thick, w, d, thick, 0.014)
    box(leg, 0, 0, h - thick - 0.06, w - 0.16, d - 0.16, 0.06, 0.008)
    legs(w, d, h - thick, leg, 0.035)


def chair(seat="linen", frame="oak"):
    legs(0.46, 0.46, 0.44, frame, 0.025, 0.04)
    box(frame, 0, 0, 0.42, 0.46, 0.46, 0.04, 0.01)
    box(seat, 0, -0.01, 0.46, 0.42, 0.4, 0.045, 0.02)
    for s in (-1, 1):
        box(frame, s * 0.2, 0.21, 0.44, 0.035, 0.035, 0.46)
    box(frame, 0, 0.215, 0.72, 0.44, 0.03, 0.17, 0.012)


def handle(x, y, z, horizontal=True):
    box("brass", x, y, z, 0.16 if horizontal else 0.018, 0.022, 0.018 if horizontal else 0.16, 0.007)


def cabinet(w, d, h, body="white", rows=1, cols=2, base=0.08, top=None):
    """Body with drawer or door fronts and handles."""
    box("black", 0, 0.02, 0, w - 0.06, d - 0.08, base, 0.005)
    box(body, 0, 0, base, w, d, h - base, 0.012)
    cw, rh = (w - 0.03) / cols, (h - base - 0.04) / rows
    for c in range(cols):
        for r in range(rows):
            x = -w / 2 + 0.015 + cw * (c + 0.5)
            z = base + 0.02 + rh * r
            box(body, x, -d / 2, z + 0.008, cw - 0.016, 0.028, rh - 0.016, 0.008)
            if rows > 1:
                handle(x, -d / 2 - 0.022, z + rh * 0.62)
            else:
                side = 1 if c % 2 == 0 else -1
                handle(x + side * (cw / 2 - 0.07), -d / 2 - 0.022, z + rh * 0.55, False)
    if top:
        box(top, 0, -0.01, h, w + 0.03, d + 0.035, 0.04, 0.008)


def pot(r, h, mat="terracotta"):
    cyl(mat, 0, 0, 0, r * 0.72, h, r)
    cyl(mat, 0, 0, h - 0.03, r * 1.07, 0.04, r * 1.07)
    cyl("soil", 0, 0, h + 0.004, r * 0.92, 0.01)


def mesh_part(mat, verts, faces, smooth=True):
    mesh = bpy.data.meshes.new("shape")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    part = bpy.data.objects.new("shape", mesh)
    bpy.context.collection.objects.link(part)
    mesh.materials.append(material(mat))
    if smooth:
        for face in mesh.polygons:
            face.use_smooth = True
    parts.append(part)
    return part


def lathe(mat, x, y, z, profile, sides=28, smooth=True, caps=True):
    """Spins a side view, a list of (radius, height) from bottom to top, round an upright axis.
    Good for vases, pots, turned legs, bowls and lamp bases."""
    verts, faces = [], []
    for radius, height in profile:
        for i in range(sides):
            a = math.tau * i / sides
            verts.append((x + math.cos(a) * radius, y + math.sin(a) * radius, z + height))
    for ring in range(len(profile) - 1):
        for i in range(sides):
            a, b = ring * sides + i, ring * sides + (i + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    if caps:
        faces.append(tuple(reversed(range(sides))))
        faces.append(tuple(range(len(verts) - sides, len(verts))))
    return mesh_part(mat, verts, faces, smooth)


def tube(mat, points, radius, sides=10):
    """A bent round rod through the points."""
    pts = [Vector(p) for p in points]
    verts, faces = [], []
    side = None
    for n, point in enumerate(pts):
        along = (pts[min(n + 1, len(pts) - 1)] - pts[max(n - 1, 0)]).normalized()
        side = along.orthogonal().normalized() if side is None else (side - along * side.dot(along)).normalized()
        other = along.cross(side)
        for i in range(sides):
            a = math.tau * i / sides
            verts.append(point + (side * math.cos(a) + other * math.sin(a)) * radius)
    for ring in range(len(pts) - 1):
        for i in range(sides):
            a, b = ring * sides + i, ring * sides + (i + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    faces.append(tuple(reversed(range(sides))))
    faces.append(tuple(range(len(verts) - sides, len(verts))))
    return mesh_part(mat, verts, faces)


def arc(cx, cz, radius, start, end, steps=12, y=0.0):
    """Points on an upright arc, angles in degrees, for tube()."""
    out = []
    for i in range(steps + 1):
        a = math.radians(start + (end - start) * i / steps)
        out.append((cx + math.cos(a) * radius, y, cz + math.sin(a) * radius))
    return out


def cushion(mat, x, y, z, w, d, h, puff=0.25, turn=(0, 0, 0), n=10):
    """A soft stuffed block: rounded edges and a top that swells in the middle."""
    verts, index, faces = [], {}, []

    def vert(u, v, t):
        key = (u, v, t)
        if key not in index:
            a, b, c = u / n * 2 - 1, v / n * 2 - 1, t / n * 2 - 1
            # Pull corners in to round them, then swell the flat sides.
            px = a * (1 - 0.10 * b ** 8) * (1 - 0.10 * c ** 8)
            py = b * (1 - 0.10 * a ** 8) * (1 - 0.10 * c ** 8)
            pz = c * (1 - 0.34 * a ** 8) * (1 - 0.34 * b ** 8)
            pz *= 1 + puff * (1 - a * a) * (1 - b * b)
            index[key] = len(verts)
            verts.append(Vector((px * w / 2, py * d / 2, pz * h / 2)))
        return index[key]

    for i in range(n):
        for j in range(n):
            faces.append((vert(i, j, n), vert(i + 1, j, n), vert(i + 1, j + 1, n), vert(i, j + 1, n)))
            faces.append((vert(i, j, 0), vert(i, j + 1, 0), vert(i + 1, j + 1, 0), vert(i + 1, j, 0)))
            faces.append((vert(i, 0, j), vert(i + 1, 0, j), vert(i + 1, 0, j + 1), vert(i, 0, j + 1)))
            faces.append((vert(i, n, j), vert(i, n, j + 1), vert(i + 1, n, j + 1), vert(i + 1, n, j)))
            faces.append((vert(0, i, j), vert(0, i, j + 1), vert(0, i + 1, j + 1), vert(0, i + 1, j)))
            faces.append((vert(n, i, j), vert(n, i + 1, j), vert(n, i + 1, j + 1), vert(n, i, j + 1)))
    part = mesh_part(mat, verts, faces)
    part.location = (x, y, z + h / 2)
    part.rotation_euler = turn
    return part


def blade(mat, x, y, z, angle, lean, length, width, curl=0.5, steps=7):
    """One long leaf that rises, arches over and narrows to a point."""
    verts, faces = [], []
    out = Vector((math.cos(angle), math.sin(angle), 0))
    across = Vector((-out.y, out.x, 0))
    at = Vector((x, y, z))
    for i in range(steps + 1):
        t = i / steps
        wide = width * math.sin(math.pi * min(t * 0.85 + 0.12, 1.0))
        verts += [at - across * wide / 2, at + across * wide / 2]
        bend = lean + curl * t * t * 2.2
        at = at + (out * math.sin(bend) + Vector((0, 0, math.cos(bend)))) * (length / steps)
    for i in range(steps):
        faces.append((i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2))
    return mesh_part(mat, verts, faces)


FLOOR, WALL, IN_WALL, SURFACE, CEILING = 0, 1, 2, 8, 9
WOOD, FABRIC, METAL, CERAMIC, STONE = range(5)


def item(name, label, category, cells, price, build, args=(), **extra):
    data = dict(id=name, label=label, category=category, cells=cells, price=price,
                build=build, args=args)
    data.update(extra)
    return data


def top(height, w, d, y=0.0):
    """A surface for props, in the game's axes."""
    return (-w / 2, height, -d / 2 + y, w, 0.0, d)
