# Builds only the models in set_build.py, so adding a window does not mean a 10 minute rebuild.
# Ids after -- build those models from any catalog instead, for example to redo one.
# Run from the project folder:
#   blender --background --python assets/blender/make_new.py
#   blender --background --python assets/blender/make_new.py -- hedge
import os
import sys

import bpy

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import make_models
import set_build
import set_stairs
import set_styles

bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(make_models.MODELS, exist_ok=True)
os.makedirs(make_models.THUMBS, exist_ok=True)
make_models.make_textures.make()
make_models.set_up_studio()
wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
everything = (make_models.CATALOG + make_models.set_home.CATALOG + make_models.set_decor.CATALOG
        + make_models.set_outdoor.CATALOG + make_models.set_extra.CATALOG + set_build.CATALOG
        + set_stairs.CATALOG + set_styles.CATALOG)
catalog = [entry for entry in everything if entry["id"] in wanted] if wanted else set_styles.CATALOG
make_models.build(catalog, "new_models.blend")
