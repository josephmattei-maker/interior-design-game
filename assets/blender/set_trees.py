# Trees in three sizes. Each one is built several times with a different seed, so two placed side
# by side never look like copies (the game picks a variant from where the tree stands).
# Run from the project folder:
#   blender --background --python assets/blender/set_trees.py
import math
import os
import random
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import bpy
from mathutils import Vector

import make_models
from kit import *

VARIANTS = 4


def limb(mat, points, thick, thin):
    """A branch that narrows from thick to thin along its points."""
    steps = len(points) - 1
    for i in range(steps):
        t = i / max(1, steps - 1)
        tube(mat, [points[i], points[i + 1]], thick + (thin - thick) * t, 8)


def clump(x, y, z, r, mats, count, leaf):
    """A crown clump: the lighter leaf colour sits on top, the darker underneath."""
    leaves(x, y, z + r * 0.18, r * 0.92, int(count * 0.55), leaf, mats[0])
    leaves(x, y, z - r * 0.15, r, int(count * 0.45), leaf, mats[1])


def broadleaf(s, mats, fallen=None, bark="bark", slim=1.0):
    lean = Vector((random.uniform(-0.14, 0.14), random.uniform(-0.14, 0.14), 0))
    trunk_h = random.uniform(1.35, 1.75) * s
    mid = Vector((0, 0, trunk_h * 0.55)) + lean * s * 0.4
    fork = Vector((0, 0, trunk_h)) + lean * s
    limb(bark, [(0, 0, 0), tuple(mid), tuple(fork)], 0.14 * s, 0.085 * s)
    cyl(bark, 0, 0, 0, 0.2 * s, 0.16 * s, 0.13 * s)
    spread = random.uniform(0.7, 1.05) * s * slim
    tall = random.uniform(2.35, 2.85) * s
    centres = [Vector((fork.x, fork.y, tall + random.uniform(0.2, 0.5) * s))]
    n = random.randint(4, 6)
    start = random.uniform(0, math.tau)
    for i in range(n):
        a = start + i * math.tau / n + random.uniform(-0.3, 0.3)
        far = spread * random.uniform(0.6, 1.0)
        centres.append(Vector((fork.x + math.cos(a) * far, fork.y + math.sin(a) * far,
                               tall + random.uniform(-0.45, 0.25) * s)))
    for c in centres:
        bend = fork.lerp(c, 0.5) + Vector((0, 0, 0.18 * s))
        limb(bark, [tuple(fork), tuple(bend), tuple(c)], 0.06 * s, 0.018 * s)
        r = random.uniform(0.42, 0.66) * s * (0.55 + 0.45 * slim)
        clump(c.x, c.y, c.z, r, mats, 300, 0.15 * s ** 0.5)
    if fallen:
        for i in range(int(70 * s)):
            a, r = random.uniform(0, math.tau), math.sqrt(random.random()) * 1.15 * s
            x, y, turn = math.cos(a) * r, math.sin(a) * r, random.uniform(0, math.tau)
            c, q = math.cos(turn) * 0.04, math.sin(turn) * 0.04
            mesh_part(fallen, [(x - c, y - q, 0.008), (x + q * 0.5, y - c * 0.5, 0.012), (x + c, y + q, 0.008),
                               (x - q * 0.5, y + c * 0.5, 0.012)], [(0, 1, 2, 3)], False)


def pine(s):
    h = random.uniform(3.4, 4.2) * s
    cyl("bark", 0, 0, 0, 0.14 * s, h * 0.75, 0.05 * s)
    tiers = random.randint(7, 9)
    base = random.uniform(0.9, 1.2) * s
    for i in range(tiers):
        t = i / tiers
        z = h * (0.18 + 0.72 * t)
        r = base * (1.0 - t * 0.82) * random.uniform(0.88, 1.12)
        count = max(9, int(34 * (1.0 - t * 0.6)))
        turn = random.uniform(0, math.tau)
        for k in range(count):
            a = turn + k * 2.4
            reach = r * random.uniform(0.2, 0.62)
            blade("leaf3" if k % 3 else "leaf", math.cos(a) * reach, math.sin(a) * reach,
                  z + random.uniform(-0.05, 0.18) * s, a, random.uniform(1.6, 1.95), r * random.uniform(0.4, 0.62),
                  0.15 * s, 0.12, 4)
    lathe("leaf3", 0, 0, h * 0.86, [(0.16 * s, 0), (0.01, h * 0.16)], 10)


def birch_clumps(s):
    stems = random.choice([1, 2, 2, 3])
    for n in range(stems):
        a = random.uniform(0, math.tau)
        x, y = (0.0, 0.0) if n == 0 else (math.cos(a) * 0.2 * s, math.sin(a) * 0.2 * s)
        h = random.uniform(2.5, 3.1) * s * (1.0 if n == 0 else 0.8)
        lean = 0.0 if n == 0 else random.uniform(0.12, 0.3) * s
        top_at = Vector((x + math.cos(a) * lean, y + math.sin(a) * lean, h))
        limb("paper", [(x, y, 0), (x + math.cos(a) * lean * 0.4, y + math.sin(a) * lean * 0.4, h * 0.55),
                       tuple(top_at)], 0.065 * s, 0.025 * s)
        for i in range(10):
            z = (0.25 + i * 0.22) * s
            if z < h * 0.8:
                box("slate", x + math.cos(a) * lean * z / h, y - 0.055 * s, z, 0.07 * s, 0.02, 0.018, 0.002)
        for i in range(5):
            off = Vector((random.uniform(-0.45, 0.45), random.uniform(-0.45, 0.45), random.uniform(-0.7, 0.3))) * s
            c = top_at + off
            limb("paper", [(top_at.x, top_at.y, h * 0.72), tuple(c)], 0.018 * s, 0.01 * s)
            clump(c.x, c.y, c.z, random.uniform(0.26, 0.42) * s, ["leaf2", "leaf"], 190, 0.1)


def autumn(s):
    broadleaf(s, [random.choice(["orange", "autumn"]), "autumn"], "autumn")


def blossom(s):
    broadleaf(s, ["blossom", "pink"], "blossom")


def oak(s):
    broadleaf(s, [random.choice(["leaf2", "leaf"]), "leaf"])


KINDS = [
    ("tree", "Tree", "Outdoor", oak, 150),
    ("pine_tree", "Pine tree", "Garden", pine, 160),
    ("blossom_tree", "Cherry blossom", "Garden", blossom, 240),
    ("autumn_tree", "Autumn maple", "Garden", autumn, 220),
    ("birch_tree", "Birch", "Garden", birch_clumps, 190),
]
# suffix, label front, scale, footprint in cells, price factor
SIZES = [("_small", "Small ", 0.62, 2, 0.6), ("", "", 1.0, 3, 1.0), ("_large", "Large ", 1.45, 4, 1.8)]


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make_models.make_textures.make()
    make_models.set_up_studio()
    for kind, label, category, make, price in KINDS:
        for suffix, front, scale, cells, factor in SIZES:
            name = kind + suffix
            spread = None
            for v in range(VARIANTS):
                random.seed("%s%d" % (name, v))
                parts.clear()
                make(scale)
                bpy.ops.object.select_all(action="DESELECT")
                for part in parts:
                    part.select_set(True)
                bpy.context.view_layer.objects.active = parts[0]
                bpy.ops.object.convert(target="MESH")
                bpy.ops.object.join()
                model = bpy.context.view_layer.objects.active
                bpy.context.scene.cursor.location = (0, 0, 0)
                bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
                model.name = name if v == 0 else "%s_v%d" % (name, v)
                bpy.context.view_layer.update()
                used = [slot.material for slot in model.material_slots]
                make_models.undress(used)
                bpy.ops.export_scene.gltf(
                    filepath=os.path.join(make_models.MODELS, model.name + ".glb"), export_format="GLB",
                    use_selection=True, export_apply=True, export_animations=False)
                make_models.dress(used)
                if v == 0:
                    corners = [model.matrix_world @ Vector(c) for c in model.bound_box]
                    spread = [max(c[i] for c in corners) - min(c[i] for c in corners) for i in range(3)]
                    make_models.take_picture(model, name)
                bpy.data.objects.remove(model)
            data = dict(id=name, label=front + (label if not front else label.lower()), category=category,
                        cells=(cells, cells), price=int(round(price * factor, -1)), outdoor=True)
            make_models.write_item(data, (spread[0], spread[2], spread[1]))
            add_variants(name)
    print("MADE TREES")


def add_variants(name):
    path = os.path.join(make_models.ITEMS, name + ".tres")
    with open(path, encoding="utf-8") as file:
        text = file.read()
    extra = "".join('[ext_resource type="PackedScene" path="res://assets/models/%s_v%d.glb" id="v%d"]\n' % (name, v, v)
                    for v in range(1, VARIANTS))
    text = text.replace("\n[resource]", extra + "\n[resource]")
    text += "variants = Array[PackedScene]([%s])\n" % ", ".join('ExtResource("v%d")' % v for v in range(1, VARIANTS))
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write(text)


build()
