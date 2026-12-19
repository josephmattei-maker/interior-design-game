# How a person's height, width and head size change the master body. The same rule is applied to
# every part (skin, clothes, hair) and becomes three blend shapes, so the base mesh is never
# edited. scripts/people/person_shape.gd holds the same numbers for the game.
# Blender's axes: z is up.
from mathutils import Vector

# Heights on the standing body, in metres.
NECK_BASE = 1.308   # Height changes stretch everything below this and lift what is above.
WIDTH_FADE = (1.29, 1.375)   # Width changes fade out between these, leaving the head alone.
HEAD_PIVOT = 1.356   # The head grows about this point, at the top of the neck.
HEAD_FADE = (1.325, 1.384)

# What a blend value of 1 adds. Negative values go the other way.
TALLER = 0.25   # metres of height
WIDER = 0.25    # share of width
BIGGER_HEAD = 0.25
# Depth follows width, but less.
DEPTH_SHARE = 0.7


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def taller(p):
    """Where this point moves for one step of height. Legs and body stretch; the head does not."""
    return Vector((0.0, 0.0, TALLER * min(p.z, NECK_BASE) / NECK_BASE))


def wider(p):
    keep = 1.0 - smooth(*WIDTH_FADE, p.z)
    return Vector((p.x * WIDER * keep, p.y * WIDER * DEPTH_SHARE * keep, 0.0))


def bigger_head(p):
    return (p - Vector((0.0, 0.0, HEAD_PIVOT))) * BIGGER_HEAD * smooth(*HEAD_FADE, p.z)


# Blend shape name to the change it makes. Each reads only the base position, so they add up.
SHAPES = {"height": taller, "width": wider, "head_size": bigger_head}
