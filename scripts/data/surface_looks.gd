# Which texture each model material wears. Written by assets/blender/make_models.py.
class_name SurfaceLooks
extends Resource

## Material name: [texture name, meters one copy of the texture covers, bump strength].
@export var looks: Dictionary = {}
