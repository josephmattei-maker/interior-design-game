# Builds the furniture collections: a model, its picture and its item file for each piece.
# Run from the project folder. After -- give collection names to build only those, or ids.
#   blender --background --python assets/blender/make_collections.py
#   blender --background --python assets/blender/make_collections.py -- lookout deco_sofa
import os
import sys

import bpy

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import kit
import make_models
import set_collections

bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(make_models.MODELS, exist_ok=True)
os.makedirs(make_models.THUMBS, exist_ok=True)
make_models.set_up_studio()
wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
catalog = set_collections.catalog()
if wanted:
    catalog = [entry for entry in catalog if entry["id"] in wanted or entry["id"].split("_")[0] in wanted]
if "--looks" in sys.argv or not wanted:
    make_models.write_looks()
# One collection at a time, so the scene never grows too big to stay quick.
for name in dict.fromkeys(entry["id"].split("_")[0] for entry in catalog):
    group = [entry for entry in catalog if entry["id"].split("_")[0] == name]
    make_models.build(group, "collections.blend", save=False)
    for old in list(bpy.data.objects):
        if old.type == "MESH":
            bpy.data.objects.remove(old)
    for mesh in list(bpy.data.meshes):
        bpy.data.meshes.remove(mesh)
print("DONE", len(catalog))
