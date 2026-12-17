# Builds the walkthrough's doors in Blender: a frame model and a moving leaf model for each door
# that can be opened. The normal catalog models stay as they are (the editor uses those); only the
# first-person walkthrough swaps in these parts so the leaf can swing, slide or roll.
# Run from the project folder:
#   blender --background --python assets/blender/make_door_parts.py
# A swinging leaf has its origin on its hinge, so the game can turn it directly. The sliding and
# rolling leaves keep the door's own origin (the middle of the wall at the bottom of the hole).
import math
import os
import sys

import bpy

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import make_models as base
import set_build
from kit import *

OUT = os.path.join(MODELS, "doors")


def wooden_frame(w, h):
    base.frame(w, h)


def wooden_leaf(w, h):
    base.door_leaf((w - 0.14) / 2, w - 0.14, h - 0.07)


def double_leaf(w, h):
    leaf = (w - 0.14) / 2
    base.door_leaf((leaf - 0.006) / 2, leaf - 0.006, h - 0.07, "walnut", 1)


def glass_frame(w, h):
    base.frame(w, h, "black", 0.06, 0.2)


def glass_leaf(w, h):
    wide, tall = w - 0.12, h - 0.065
    x = wide / 2
    for s in (-1, 1):
        box("black", x + s * (wide / 2 - 0.035), 0, 0.0, 0.07, 0.045, tall, 0.006)
    box("black", x, 0, 0.0, wide, 0.045, 0.1, 0.006)
    box("black", x, 0, tall - 0.07, wide, 0.045, 0.07, 0.006)
    box("black", x, 0, 0.95, wide - 0.1, 0.04, 0.04, 0.004)
    box("glass", x, 0, 0.1, wide - 0.14, 0.012, tall - 0.17, 0.002)
    for s in (-1, 1):
        box("steel", x + wide / 2 - 0.1, s * 0.05, 0.8, 0.022, 0.02, 0.42, 0.006)
        for z in (0.82, 1.16):
            box("steel", x + wide / 2 - 0.1, s * 0.03, z, 0.02, 0.04, 0.02, 0.004)
    for z in (0.25, h / 2, h - 0.3):
        box("black", 0.005, 0, z, 0.012, 0.07, 0.11, 0.003)


def french_frame(w, h):
    set_build.casing(w, h, "white", 0.07, 0.22, False)


def french_leaf(w, h):
    leaf = (w - 0.14) / 2
    x = leaf / 2
    for side in (-1, 1):
        box("white", x + side * (leaf / 2 - 0.03), 0, 0.03, 0.06, 0.05, h - 0.1, 0.006)
    box("white", x, 0, 0.03, leaf, 0.05, 0.1, 0.006)
    box("white", x, 0, h - 0.17, leaf, 0.05, 0.1, 0.006)
    box("glass", x, 0, 0.13, leaf - 0.1, 0.012, h - 0.3, 0.002)
    for i in range(1, 3):
        box("white", x, 0, 0.13 + (h - 0.3) / 3 * i, leaf - 0.1, 0.03, 0.022, 0.003)
    box("white", x, 0, 0.13, 0.022, 0.03, h - 0.3, 0.003)
    box("brass", leaf - 0.05, 0.045, 1.0, 0.025, 0.02, 0.2, 0.006)
    box("brass", leaf - 0.05, -0.045, 1.0, 0.025, 0.02, 0.2, 0.006)


def gate_leaf(w, h):
    for i in range(6):
        x = 0.14 + i * (w - 0.28) / 5
        box("white", x, 0, 0.1, 0.085, 0.035, 0.74 + 0.16 * math.sin(math.pi * i / 5), 0.012)
    for z in (0.3, 0.72):
        box("white", w / 2, 0.028, z, w - 0.14, 0.03, 0.07, 0.006)
    box("black", w - 0.17, -0.03, 0.62, 0.12, 0.018, 0.03, 0.004)


def garage_leaf(w, h):
    wide = w - 0.14
    rows = 5
    tall = (h - 0.07) / rows
    for i in range(rows):
        box("white", 0, 0, i * tall, wide, 0.05, tall - 0.012, 0.012)
        for j in (-1, 1):
            box("white", j * wide / 4, -0.028, i * tall + 0.07, wide / 2 - 0.16, 0.014, tall - 0.15, 0.008)
    for j in (-1, 1):
        box("glass", j * wide / 4, -0.04, (rows - 1) * tall + 0.09, wide / 2 - 0.3, 0.012, tall - 0.2, 0.004)
    box("black", 0, -0.045, 0.75, 0.22, 0.02, 0.035, 0.006)


def sliding_frame(w, h):
    base.frame(w, h, "black", 0.05, 0.2)
    box("black", 0, 0, 0, w, 0.2, 0.035)


def sliding_leaf(w, h):
    x = w / 4 - 0.015
    box("glass", x, 0.025, 0.05, w / 2 - 0.07, 0.012, h - 0.12, 0.002)
    for dx in (-1, 1):
        box("black", x + dx * (w / 4 - 0.04), 0.025, 0.035, 0.035, 0.035, h - 0.09)
    box("steel", 0.06, 0.06, 0.9, 0.02, 0.02, 0.3)


# id: (frame builder or None, leaf builder, width, height)
DOORS = {
    "door": (wooden_frame, wooden_leaf, 1.2, 2.15),
    "double_door": (wooden_frame, double_leaf, 2.0, 2.2),
    "glass_door": (glass_frame, glass_leaf, 1.2, 2.15),
    "french_door": (french_frame, french_leaf, 2.0, 2.3),
    "fence_gate": (None, gate_leaf, 1.2, 1.0),
    "garage_door": (wooden_frame, garage_leaf, 2.8, 2.3),
    "sliding_door": (sliding_frame, sliding_leaf, 2.4, 2.2),
}


def export(name, builder, w, h):
    parts.clear()
    builder(w, h)
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    model = bpy.context.view_layer.objects.active
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    model.name = name
    used = [slot.material for slot in model.material_slots]
    undress(used)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB",
            use_selection=True, export_apply=True, export_animations=False)
    dress(used)
    bpy.data.objects.remove(model)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT, exist_ok=True)
    for door_id, (frame_builder, leaf_builder, w, h) in DOORS.items():
        if frame_builder:
            export(door_id + "_frame", frame_builder, w, h)
        export(door_id + "_leaf", leaf_builder, w, h)
    print("MADE", len(DOORS))


if __name__ == "__main__":
    main()
