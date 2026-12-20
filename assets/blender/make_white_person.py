# Makes the game's person from Joseph's plain white model (assets/characters/eliber.blend,
# which this only reads): 1.75 m tall, feet on the floor, the deforming bones only and under
# simple names, and two meshes so the body can be hidden from the rider's own eyes.
#   blender --background --python assets/blender/make_white_person.py
import os

import bpy
from mathutils import Matrix

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
HEIGHT = 1.75
NAMES = {"Body": "hips", "Spine bot": "spine", "Spine mid": "chest", "Spine top": "upper_chest",
         "Neck": "neck", "Head": "head", "Hip": "hip", "Leg top": "thigh", "Leg bot": "shin",
         "Feet top": "foot", "Feet": "toe", "Shoulder": "shoulder", "Arm": "upper_arm",
         "Hand": "forearm", "Wrist": "hand"}


def simple(name):
    stem, _, side = name.partition(" .")
    stem = NAMES.get(stem, stem.lower().replace(" ", "_"))
    return stem + "_" + side if side else stem


def main():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(ROOT, "assets", "characters", "eliber.blend"))
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    rig = bpy.data.objects["Armature"]
    body = bpy.data.objects["Base mesh"]
    for bone in rig.pose.bones:
        for constraint in list(bone.constraints):
            bone.constraints.remove(constraint)
        bone.matrix_basis = Matrix()
    keep = {b.name for b in rig.data.bones if b.use_deform} | {"Body"}
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for bone in list(rig.data.edit_bones):
        if bone.name not in keep:
            rig.data.edit_bones.remove(bone)
    rig.data.edit_bones["Body"].parent = None
    rig.data.edit_bones["Body"].use_deform = True
    # The pelvis turns about a point between the hip joints (the control it was stood behind them).
    pelvis = rig.data.edit_bones["Body"]
    height = pelvis.head.z
    pelvis.head = (0, 0, height)
    pelvis.tail = (0, 0, height + 0.8)
    bpy.ops.object.mode_set(mode="OBJECT")
    # Renaming a bone renames the vertex group that goes with it.
    for bone in rig.data.bones:
        bone.name = simple(bone.name)

    # One level of the model's own smoothing, baked in.
    for modifier in body.modifiers:
        if modifier.type == "SUBSURF":
            modifier.levels = 1
    body.modifiers["Armature"].show_viewport = False
    depsgraph = bpy.context.evaluated_depsgraph_get()
    smooth = bpy.data.meshes.new_from_object(body.evaluated_get(depsgraph), preserve_all_data_layers=True,
                                             depsgraph=depsgraph)
    groups = [g.name for g in body.vertex_groups]

    size = HEIGHT / (max(v.co.z for v in smooth.vertices) - min(v.co.z for v in smooth.vertices))
    low = min(v.co.z for v in smooth.vertices)
    fit = Matrix.Scale(size, 4) @ Matrix.Translation((0, 0, -low))
    smooth.transform(fit)
    rig.data.transform(fit)

    white = bpy.data.materials.new("white")
    white.use_nodes = True
    node = white.node_tree.nodes["Principled BSDF"]
    node.inputs["Base Color"].default_value = (0.8, 0.8, 0.8, 1)
    node.inputs["Roughness"].default_value = 0.85
    node.inputs["Specular IOR Level"].default_value = 0.1

    normals = [n.vector.copy() for n in smooth.vertex_normals]
    weights = [{groups[g.group]: g.weight for g in v.groups if g.weight > 0} for v in smooth.vertices]
    limb = ("upper_arm", "forearm", "hand", "thumb", "little", "ring", "middle", "index")
    in_arm = [sum(w for n, w in weight.items() if n.startswith(limb)) > 0.5 * sum(weight.values())
              for weight in weights]
    parts = []
    for name, wanted in (("body", False), ("arms", True)):
        index, faces = {}, []
        for polygon in smooth.polygons:
            if (sum(in_arm[v] for v in polygon.vertices) * 2 > len(polygon.vertices)) != wanted:
                continue
            faces.append([index.setdefault(v, len(index)) for v in polygon.vertices])
        order = sorted(index, key=index.get)
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([smooth.vertices[v].co for v in order], [], faces)
        mesh.materials.append(white)
        for polygon in mesh.polygons:
            polygon.use_smooth = True
        # Both halves keep the normals of the whole, so the join does not show.
        mesh.normals_split_custom_set_from_vertices([normals[v] for v in order])
        part = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(part)
        for new, old in enumerate(order):
            total = sum(weights[old].values())
            for bone, weight in weights[old].items():
                group = part.vertex_groups.get(bone) or part.vertex_groups.new(name=bone)
                group.add([new], weight / total, "REPLACE")
        part.parent = rig
        part.modifiers.new("Armature", "ARMATURE").object = rig
        parts.append(part)
    print("PERSON faces", [len(p.data.polygons) for p in parts], "unweighted", sum(1 for w in weights if not w),
          "bones", len(rig.data.bones), "scale", round(size, 4))

    bpy.ops.object.select_all(action="DESELECT")
    for thing in [rig] + parts:
        thing.hide_set(False)
        thing.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "people", "person.glb"),
                              export_format="GLB", use_selection=True, export_animations=False)


main()
