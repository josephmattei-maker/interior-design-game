# The basic person: one skeleton, skinned meshes (arms, body, head), UVs into a small texture
# atlas, and the atlas itself. Long thin smooth arms and simple hands, after the look of the
# character reference. Run: blender --background --python assets/blender/make_rider.py
# Built standing with the arms out a little; the game poses it with inverse kinematics.
# Blender's -Y is forward and +X is the person's left.
import math
import os

import bpy
import numpy as np
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models", "people")
TEXTURES = os.path.join(ROOT, "assets", "textures")

# Atlas cells, four across and two down: name, colour (sRGB), roughness, bump kind.
CELLS = [("skin", (214, 160, 118), "skin"), ("shirt", (52, 110, 150), "weave"),
         ("jeans", (48, 62, 98), "weave"), ("shoe", (58, 52, 50), "skin"),
         ("hair", (74, 48, 32), "strand"), ("white", (232, 228, 220), "flat"),
         ("dark", (30, 24, 22), "flat"), ("lip", (178, 112, 92), "skin")]
CELL = 256


def textures():
    rng = np.random.default_rng(3)
    albedo = np.ones((CELL * 2, CELL * 4, 4), np.float32)
    normal = np.ones((CELL * 2, CELL * 4, 4), np.float32)
    for i, (_, colour, kind) in enumerate(CELLS):
        # Soft painted mottling: coarse noise, smoothed.
        coarse = rng.random((9, 9))
        coarse[-1], coarse[:, -1] = coarse[0], coarse[:, 0]
        at = np.linspace(0, 8, CELL)
        rows = np.array([np.interp(at, np.arange(9), coarse[r]) for r in range(9)])
        mottle = np.array([np.interp(at, np.arange(9), rows[:, c]) for c in range(CELL)]).T
        shade = 1.0 + (mottle - 0.5) * (0.0 if kind == "flat" else 0.14)
        y, x = np.mgrid[0:CELL, 0:CELL]
        if kind == "weave":
            height = (np.sin(x * math.tau / 8) * np.sin(y * math.tau / 8)) * 0.6 + rng.random((CELL, CELL)) * 0.4
            shade = shade * (1.0 + (height - 0.2) * 0.07)
        elif kind == "strand":
            height = np.sin((x + mottle * 40) * math.tau / 10)
            shade = shade * (1.0 + height * 0.12)
        elif kind == "skin":
            height = rng.random((CELL, CELL)) * 0.35
        else:
            height = np.zeros((CELL, CELL))
        row, col = i // 4, i % 4
        spot = (slice(row * CELL, (row + 1) * CELL), slice(col * CELL, (col + 1) * CELL))
        albedo[spot][..., :3] = np.clip(np.array(colour) / 255.0 * shade[..., None], 0, 1)
        dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5
        dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.5
        n = np.dstack((-dx, dy, np.ones_like(dx)))
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        normal[spot][..., :3] = n * 0.5 + 0.5
    for name, pixels in (("rider_albedo", albedo), ("rider_normal", normal)):
        image = bpy.data.images.new(name, CELL * 4, CELL * 2, alpha=True)
        if name.endswith("normal"):
            image.colorspace_settings.name = "Non-Color"
        # Blender's rows run bottom-up.
        image.pixels.foreach_set(np.flipud(pixels).astype(np.float32).ravel())
        image.filepath_raw = os.path.join(TEXTURES, name + ".png")
        image.file_format = "PNG"
        image.save()


def P(side, forward, up):
    return Vector((side, -forward, up))


BONES = {}  # name: (head, tail, parent)


def bone(name, head, tail, parent=None):
    BONES[name] = (head, tail, parent)


ARM_OUT = math.radians(40)


def joints():
    bone("hips", P(0, 0, 0.95), P(0, 0, 1.08))
    bone("spine", P(0, 0, 1.08), P(0, 0, 1.25), "hips")
    bone("chest", P(0, 0, 1.25), P(0, 0, 1.45), "spine")
    bone("neck", P(0, 0, 1.45), P(0, 0, 1.55), "chest")
    bone("head", P(0, 0, 1.55), P(0, 0, 1.78), "neck")
    for tag, s in (("L", 1), ("R", -1)):
        shoulder = P(0.17 * s, 0, 1.40)
        along = P(math.sin(ARM_OUT) * s, 0, -math.cos(ARM_OUT))
        elbow = shoulder + along * 0.30
        wrist = elbow + along * 0.29
        bone("upper_arm_" + tag, shoulder, elbow, "chest")
        bone("forearm_" + tag, elbow, wrist, "upper_arm_" + tag)
        bone("hand_" + tag, wrist, wrist + along * 0.09, "forearm_" + tag)
        bone("thigh_" + tag, P(0.095 * s, 0, 0.93), P(0.095 * s, 0, 0.50), "hips")
        bone("shin_" + tag, P(0.095 * s, 0, 0.50), P(0.095 * s, 0, 0.08), "thigh_" + tag)
        bone("foot_" + tag, P(0.095 * s, 0, 0.08), P(0.095 * s, 0.14, 0.03), "shin_" + tag)


class Skin:
    """A mesh being gathered: points, faces, each face's atlas cell and UVs, and bone weights."""

    def __init__(self):
        self.verts, self.faces, self.uvs, self.weights = [], [], [], []

    def tube(self, rings, sides=14, caps=True):
        """rings: (centre, half width, half depth, {bone: weight}, cell). Depth runs toward `front`."""
        start = len(self.verts)
        for n, (centre, a, b, weights, _) in enumerate(rings):
            along = (rings[min(n + 1, len(rings) - 1)][0] - rings[max(n - 1, 0)][0]).normalized()
            front = Vector((0, -1, 0))
            front = (front - along * front.dot(along))
            if front.length < 0.2:
                front = Vector((0, 0, 1)) - along * along.z
            front.normalize()
            across = along.cross(front).normalized()
            for i in range(sides):
                t = math.tau * i / sides
                self.verts.append(centre + across * math.cos(t) * a + front * math.sin(t) * b)
                self.weights.append(weights)
        for n in range(len(rings) - 1):
            cell = rings[n + 1][4]
            for i in range(sides):
                a, b = start + n * sides + i, start + n * sides + (i + 1) % sides
                self.face((a, a + sides, b + sides, b), cell,
                          [(i / sides, n), (i / sides, n + 1), ((i + 1) / sides, n + 1), ((i + 1) / sides, n)],
                          len(rings) - 1)
        if caps:
            first = tuple(range(start, start + sides))
            last = tuple(range(len(self.verts) - 1, len(self.verts) - sides - 1, -1))
            for face, cell in ((first, rings[0][4]), (last, rings[-1][4])):
                self.face(face, cell, [(0.5 + 0.4 * math.cos(math.tau * i / sides),
                                        0.5 + 0.4 * math.sin(math.tau * i / sides)) for i in range(sides)], 1)

    def face(self, indices, cell, uvs, height):
        index = [c[0] for c in CELLS].index(cell)
        row, col = index // 4, index % 4
        # A margin keeps neighbouring cells from bleeding in.
        self.faces.append(indices)
        self.uvs.append([((col + 0.04 + 0.92 * u) / 4, 1.0 - (row + 0.04 + 0.92 * v / height) / 2) for u, v in uvs])

    def ball(self, centre, rx, ry, rz, weights, cell, sides=14, rings=9, low=0.0):
        """An ellipsoid; low > 0 leaves off that share from the bottom."""
        out = []
        for i in range(rings + 1):
            a = -math.pi / 2 + math.pi * (low + (1 - low) * i / rings)
            a = max(min(a, math.pi / 2 - 0.06), -math.pi / 2 + 0.06)
            out.append((centre + Vector((0, 0, math.sin(a) * rz)), math.cos(a) * rx, math.cos(a) * ry, weights, cell))
        self.tube(out, sides)

    def make(self, name, armature, material):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        layer = mesh.uv_layers.new(name="UVMap")
        for polygon, uvs in zip(mesh.polygons, self.uvs):
            polygon.use_smooth = True
            for loop, uv in zip(polygon.loop_indices, uvs):
                layer.data[loop].uv = uv
        mesh.update()
        part = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(part)
        mesh.materials.append(material)
        for index, weights in enumerate(self.weights):
            for bone_name, weight in weights.items():
                group = part.vertex_groups.get(bone_name) or part.vertex_groups.new(name=bone_name)
                group.add([index], weight, "REPLACE")
        part.parent = armature
        part.modifiers.new("skin", "ARMATURE").object = armature
        return part


def blend(a, b, t):
    if t <= 0:
        return {a: 1.0}
    if t >= 1:
        return {b: 1.0}
    return {a: 1.0 - t, b: t}


def limb(skin, upper, lower, end_bone, radii, cells, sides=14):
    """One smooth tube over two bones, the weights shading across the joint."""
    a, b = BONES[upper][0], BONES[upper][1]
    c = BONES[lower][1]
    rings = []
    for t, r in radii:
        point = a.lerp(b, t) if t <= 1 else b.lerp(c, t - 1)
        weights = blend(upper, lower, (t - 0.82) / 0.36)
        if t > 1.88 and end_bone:
            weights = blend(lower, end_bone, (t - 1.88) / 0.24)
        cell = [name for limit, name in cells if t <= limit][0]
        rings.append((point, r, r, weights, cell))
    skin.tube(rings, sides)


def arm(skin, tag, s):
    limb(skin, "upper_arm_" + tag, "forearm_" + tag, "hand_" + tag,
         [(0.0, 0.046), (0.12, 0.047), (0.45, 0.044), (0.47, 0.036), (0.65, 0.033), (0.85, 0.030),
          (1.0, 0.031), (1.15, 0.033), (1.35, 0.032), (1.65, 0.026), (1.9, 0.021), (2.0, 0.022)],
         [(0.455, "shirt"), (9, "skin")])
    hand = "hand_" + tag
    wrist = BONES[hand][0]
    along = (BONES[hand][1] - wrist).normalized()
    # Palm faces in and down; the thumb is forward.
    palm = P(-math.cos(ARM_OUT) * s, 0, -math.sin(ARM_OUT))
    wide = P(0, 1, 0)
    only = {hand: 1.0}
    skin.tube([(wrist, 0.022, 0.022, only, "skin"), (wrist + along * 0.03, 0.036, 0.019, only, "skin"),
               (wrist + along * 0.062, 0.042, 0.017, only, "skin"),
               (wrist + along * 0.078, 0.040, 0.013, only, "skin")])
    # The fingers wrap a bar whose middle is here; rider.gd puts this point on the grip.
    bar = wrist + along * 0.075 + palm * 0.032
    wrap = 0.028
    for i, reach in ((-1.5, 215), (-0.5, 230), (0.5, 225), (1.5, 205)):
        points = [wrist + along * 0.06 + wide * i * 0.021]
        for k in range(7):
            angle = math.radians(reach * k / 6)
            # From over the bar, round its far side and under.
            points.append(bar + wide * i * 0.021 - palm * math.cos(angle) * wrap + along * math.sin(angle) * wrap)
        skin.tube([(p, 0.0105 - 0.0004 * k, 0.0105 - 0.0004 * k, only, "skin")
                   for k, p in enumerate(points)], 8)
    thumb = [wrist + along * 0.025 + wide * 0.032 + palm * 0.008,
             wrist + along * 0.045 + wide * 0.05 + palm * 0.025,
             bar - along * 0.022 + wide * 0.048 + palm * 0.02,
             bar - along * 0.005 + wide * 0.043 + palm * 0.031,
             bar + along * 0.014 + wide * 0.038 + palm * 0.028]
    skin.tube([(p, 0.0135 - 0.0008 * k, 0.0135 - 0.0008 * k, only, "skin") for k, p in enumerate(thumb)], 8)


def body(skin):
    def ring(up, a, b, weights, cell, forward=0.0):
        return (P(0, forward, up), a, b, weights, cell)

    skin.tube([ring(0.88, 0.11, 0.09, {"hips": 1}, "jeans"), ring(0.95, 0.145, 0.11, {"hips": 1}, "jeans"),
               ring(1.02, 0.13, 0.095, {"hips": 0.6, "spine": 0.4}, "jeans"),
               ring(1.04, 0.132, 0.097, {"hips": 0.5, "spine": 0.5}, "dark"),
               ring(1.05, 0.128, 0.094, {"hips": 0.4, "spine": 0.6}, "shirt"),
               ring(1.16, 0.122, 0.09, {"spine": 1}, "shirt"),
               ring(1.26, 0.138, 0.10, {"spine": 0.4, "chest": 0.6}, "shirt"),
               ring(1.36, 0.165, 0.108, {"chest": 1}, "shirt"),
               ring(1.42, 0.17, 0.09, {"chest": 1}, "shirt"),
               ring(1.46, 0.09, 0.062, {"chest": 0.8, "neck": 0.2}, "shirt"),
               ring(1.47, 0.045, 0.045, {"neck": 1}, "shirt")], 20)
    for tag, s in (("L", 1), ("R", -1)):
        limb(skin, "thigh_" + tag, "shin_" + tag, "foot_" + tag,
             [(0.0, 0.082), (0.3, 0.07), (0.7, 0.056), (0.9, 0.051), (1.0, 0.052), (1.1, 0.05),
              (1.4, 0.045), (1.8, 0.038), (1.93, 0.042), (2.0, 0.038)], [(9, "jeans")], 14)
        foot = {"foot_" + tag: 1.0}
        side = 0.095 * s
        skin.tube([(P(side, -0.065, 0.045), 0.04, 0.035, foot, "shoe"),
                   (P(side, -0.02, 0.055), 0.052, 0.05, foot, "shoe"),
                   (P(side, 0.05, 0.045), 0.056, 0.04, foot, "shoe"),
                   (P(side, 0.12, 0.034), 0.052, 0.028, foot, "shoe"),
                   (P(side, 0.155, 0.028), 0.03, 0.018, foot, "shoe")])


def head(skin):
    neck = {"neck": 1.0}
    skull = {"head": 1.0}
    skin.tube([(P(0, 0, 1.44), 0.042, 0.042, {"chest": 0.5, "neck": 0.5}, "skin"),
               (P(0, 0.008, 1.52), 0.036, 0.036, neck, "skin"),
               (P(0, 0.012, 1.60), 0.037, 0.037, skull, "skin")])
    skin.ball(P(0, 0.015, 1.665), 0.095, 0.10, 0.118, skull, "skin", 22, 14)
    skin.ball(P(0, 0.004, 1.685), 0.102, 0.108, 0.115, skull, "hair", 22, 9, 0.56)
    skin.ball(P(0, -0.022, 1.665), 0.098, 0.088, 0.11, skull, "hair", 18, 10, 0.2)
    for s in (-1, 1):
        skin.ball(P(0.034 * s, 0.103, 1.68), 0.02, 0.012, 0.022, skull, "white", 12, 7)
        skin.ball(P(0.033 * s, 0.115, 1.678), 0.008, 0.005, 0.009, skull, "dark", 8, 5)
        skin.ball(P(0.096 * s, 0.01, 1.665), 0.016, 0.02, 0.03, skull, "skin", 10, 6)
        skin.tube([(P(0.014 * s, 0.11, 1.712), 0.005, 0.004, skull, "hair"),
                   (P(0.056 * s, 0.103, 1.714), 0.004, 0.003, skull, "hair")], 6)
    skin.ball(P(0, 0.118, 1.645), 0.018, 0.022, 0.028, skull, "skin", 10, 7)
    skin.tube([(P(-0.024, 0.103, 1.604), 0.004, 0.004, skull, "lip"), (P(0, 0.11, 1.602), 0.006, 0.005, skull, "lip"),
               (P(0.024, 0.103, 1.604), 0.004, 0.004, skull, "lip")], 8)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT, exist_ok=True)
    textures()
    joints()
    data = bpy.data.armatures.new("skeleton")
    armature = bpy.data.objects.new("skeleton", data)
    bpy.context.collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (start, end, parent) in BONES.items():
        made = data.edit_bones.new(name)
        made.head, made.tail = start, end
        if parent:
            made.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    material = bpy.data.materials.new("rider")
    arms, trunk, face = Skin(), Skin(), Skin()
    arm(arms, "L", 1)
    arm(arms, "R", -1)
    body(trunk)
    head(face)
    made = [arms.make("arms", armature, material), trunk.make("body", armature, material),
            face.make("face", armature, material)]
    for part in made:
        # Whichever way the faces were wound, turn them outward.
        bpy.context.view_layer.objects.active = part
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "rider.glb"), export_format="GLB",
                              use_selection=True, export_animations=False, export_skins=True)
    print("MADE rider", sum(len(o.data.polygons) for o in made), "faces", len(BONES), "bones")


main()
