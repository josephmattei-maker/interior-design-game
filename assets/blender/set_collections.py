# Twenty furniture collections. Each one has its own legs, arms, backs, fronts, handles, tops and
# lamp shades, so the same kind of piece has a different shape in every collection.
import math
import random

import bpy

import kit
from kit import *

paint("ash", (0.64, 0.50, 0.32), 0.5, "wood", 0.6)
paint("teak", (0.40, 0.19, 0.07), 0.4, "wood", 0.6)
paint("forest", (0.035, 0.12, 0.08), 0.5, "paint")
paint("harbour", (0.09, 0.19, 0.30), 0.5, "paint")
paint("clay", (0.55, 0.22, 0.11), 0.75, "linen", 0.45, 0.8)
paint("oat", (0.60, 0.51, 0.37), 0.95, "boucle", 0.45, 0.9)
paint("moss", (0.12, 0.17, 0.05), 0.9, "velvet", 0.6, 0.5)
paint("iron", (0.045, 0.045, 0.05), 0.5, "metal", 0.6, 0.5, metal=0.8)

# wood, accent wood or paint, cloth, second cloth, metal, table top, legs, arm, back, front,
# handle, corner rounding, top thickness, lamp shade.
COLLECTIONS = [
    ("lookout", "Lookout", "pine", "forest", "rust", "oat", "iron", "pine", "square", "plank", "slats", "plank", "cup", 0.012, 0.06, "lantern"),
    ("lakeside", "Lakeside", "white", "harbour", "denim", "linen", "steel", "oak", "turned", "rolled", "spindle", "shaker", "cup", 0.02, 0.045, "drum"),
    ("midcentury", "Teak", "walnut", "teak", "teal", "mustard", "brass", "walnut", "taper", "track", "button", "flat", "bar", 0.012, 0.03, "cone"),
    ("scandi", "Scandi", "ash", "white", "linen", "grey_cloth", "steel", "ash", "peg", "slope", "curved", "slot", "none", 0.024, 0.032, "dome"),
    ("farmhouse", "Farmhouse", "oak", "cream", "cream", "sage", "iron", "oak", "farm", "rolled", "ladder", "shaker", "knob", 0.01, 0.065, "bell"),
    ("foundry", "Foundry", "ebony", "iron", "leather_tan", "leather_black", "iron", "oak", "sled", "tube", "channel", "mesh", "bar", 0.006, 0.05, "cage"),
    ("gatsby", "Gatsby", "ebony", "black_marble", "emerald", "navy", "brass", "black_marble", "plinth", "barrel", "channel", "fluted", "ring", 0.02, 0.04, "tiered"),
    ("japandi", "Japandi", "oak", "ash", "ivory_boucle", "oat", "black", "oak", "block", "none", "cushion", "reeded", "none", 0.008, 0.055, "paper"),
    ("shaker", "Shaker", "cherry", "moss", "grey_cloth", "cream", "iron", "cherry", "slim", "none", "slats", "shaker", "knob", 0.005, 0.028, "drum"),
    ("atelier", "Atelier", "ash", "black", "leather_black", "leather_tan", "chrome", "black", "hairpin", "tube", "strap", "flat", "slot", 0.004, 0.022, "globe"),
    ("coastal", "Coastal", "wicker", "white", "denim", "white", "steel", "pine", "cross", "wicker", "cane", "louvre", "knob", 0.02, 0.04, "weave"),
    ("parlour", "Parlour", "cherry", "walnut", "blush", "emerald", "brass", "marble", "curve", "rolled", "tufted", "raised", "drop", 0.018, 0.045, "pleat"),
    ("seventies", "Seventies", "teak", "walnut", "mustard", "rust", "chrome", "teak", "bun", "chunky", "channel", "slot", "cup", 0.055, 0.06, "mushroom"),
    ("loft", "Penthouse", "walnut", "concrete", "grey_cloth", "navy", "black", "concrete", "blade", "tuxedo", "cushion", "flat", "none", 0.004, 0.08, "tube"),
    ("glamour", "Glamour", "white", "white", "blush", "ivory_boucle", "brass", "marble", "needle", "tuxedo", "channel", "arched", "ring", 0.03, 0.025, "globe"),
    ("timber", "Timber", "pine", "bark", "rust", "leather_tan", "iron", "pine", "trestle", "log", "logs", "plank", "knob", 0.025, 0.085, "lantern"),
    ("bubble", "Bubble", "white", "sky", "yellow", "pink", "chrome", "white", "chunky", "bolster", "round", "flat", "ball", 0.07, 0.07, "mushroom"),
    ("colonial", "Colonial", "walnut", "sage", "sage", "clay", "brass", "walnut", "bracket", "wing", "wing", "raised", "drop", 0.01, 0.038, "bell"),
    ("riviera", "Riviera", "oak", "terrazzo", "cream", "clay", "iron", "terrazzo", "arch", "slope", "curved", "arched", "knob", 0.035, 0.05, "cone"),
    ("paris", "Parisian", "white", "harbour", "navy", "cream", "brass", "marble", "flute", "barrel", "tufted", "arched", "knob", 0.014, 0.035, "pleat"),
]

# The collection being built.
S = {}


def pick(entry):
    keys = ("key", "name", "wood", "accent", "cloth", "cloth2", "metal", "top", "legs", "arm",
            "back", "front", "handle", "edge", "thick", "shade")
    S.clear()
    S.update(zip(keys, entry))


# ---------------------------------------------------------------- the parts that carry the style

def legs_under(w, d, h, x=0.0, y=0.0, mat=None):
    """Legs from the floor up to h under a w by d footprint, in this collection's manner."""
    style, edge = S["legs"], min(S["edge"], 0.012)
    wood = mat or S["wood"]
    metal = S["metal"]
    ix, iy = w / 2 - 0.06, d / 2 - 0.06
    corners = [(x + sx * ix, y + sy * iy, sx, sy) for sx in (-1, 1) for sy in (-1, 1)]
    if style == "square":
        for cx, cy, sx, sy in corners:
            box(wood, cx, cy, 0, 0.06, 0.06, h, edge)
    elif style == "slim":
        for cx, cy, sx, sy in corners:
            cyl(wood, cx, cy, 0, 0.016, h, 0.03, sides=4, turn=(0, 0, math.pi / 4))
    elif style == "turned":
        for cx, cy, sx, sy in corners:
            lathe(wood, cx, cy, 0, [(0.014, 0), (0.026, h * 0.08), (0.02, h * 0.16), (0.034, h * 0.55),
                                    (0.022, h * 0.72), (0.032, h * 0.8), (0.032, h)], 12)
    elif style == "farm":
        for cx, cy, sx, sy in corners:
            lathe(wood, cx, cy, 0, [(0.028, 0), (0.042, h * 0.12), (0.028, h * 0.24), (0.048, h * 0.48),
                                    (0.03, h * 0.72), (0.04, h * 0.76), (0.04, h)], 12)
    elif style == "taper":
        for cx, cy, sx, sy in corners:
            tube(wood, [(cx + sx * 0.05, cy + sy * 0.04, 0), (cx - sx * 0.01, cy - sy * 0.01, h)], 0.02, 8)
    elif style == "peg":
        for cx, cy, sx, sy in corners:
            lathe(wood, cx, cy, 0, [(0.018, 0), (0.033, h)], 12)
    elif style == "hairpin":
        for cx, cy, sx, sy in corners:
            tube(metal, [(cx - sx * 0.05, cy, h), (cx + sx * 0.01, cy + sy * 0.02, 0.012),
                         (cx, cy + sy * 0.03, 0.008), (cx - sx * 0.01, cy - sy * 0.05, h)], 0.007, 6)
    elif style == "sled":
        for sx in (-1, 1):
            cx = x + sx * ix
            tube(metal, [(cx, y - iy, h), (cx, y - iy, 0.018), (cx, y + iy, 0.018), (cx, y + iy, h)], 0.018, 8)
    elif style == "plinth":
        box(metal, x, y, 0, w - 0.1, d - 0.1, min(0.05, h), 0.004)
        if h > 0.05:
            box(S["accent"], x, y, 0.05, w - 0.04, d - 0.04, h - 0.05, 0.006)
    elif style == "block":
        for sx in (-1, 1):
            box(wood, x + sx * ix, y, 0, 0.09, d - 0.04, h, 0.006)
    elif style == "cross":
        for sx in (-1, 1):
            cx = x + sx * ix
            tube(wood, [(cx, y - iy, 0), (cx, y + iy, h)], 0.022, 8)
            tube(wood, [(cx, y + iy, 0), (cx, y - iy, h)], 0.022, 8)
    elif style == "curve":
        for cx, cy, sx, sy in corners:
            tube(wood, [(cx + sx * 0.035, cy + sy * 0.035, 0.0), (cx - sx * 0.01, cy - sy * 0.01, h * 0.25),
                        (cx + sx * 0.025, cy + sy * 0.025, h * 0.7), (cx - sx * 0.01, cy - sy * 0.01, h)], 0.024, 8)
    elif style == "bun":
        for cx, cy, sx, sy in corners:
            r = min(h / 2, 0.07)
            ball(wood, cx, cy, r, r * 1.1, r * 1.1, r)
            if h > r * 2:
                cyl(wood, cx, cy, r * 1.8, r * 0.6, h - r * 1.8, sides=12)
    elif style == "blade":
        for sx in (-1, 1):
            box(metal, x + sx * ix, y, 0, 0.018, d - 0.06, h, 0.002)
    elif style == "needle":
        for cx, cy, sx, sy in corners:
            cyl(metal, cx, cy, 0, 0.007, h, 0.018, sides=10)
            ball(metal, cx, cy, 0.012, 0.012)
    elif style == "trestle":
        for sx in (-1, 1):
            cx = x + sx * ix
            box(wood, cx, y, 0, 0.09, d - 0.02, min(0.06, h), 0.015)
            box(wood, cx, y, 0, 0.08, 0.14, h, 0.015)
        if h > 0.25:
            box(wood, x, y, h * 0.25, w - 0.2, 0.06, 0.07, 0.015)
    elif style == "chunky":
        for cx, cy, sx, sy in corners:
            cyl(wood, cx, cy, 0, 0.055, h, sides=16)
    elif style == "bracket":
        for cx, cy, sx, sy in corners:
            box(wood, cx - sx * 0.02, cy, 0, 0.11, 0.05, min(h, 0.11), 0.02)
            box(wood, cx, cy - sy * 0.02, 0, 0.05, 0.1, min(h, 0.11), 0.02)
            if h > 0.11:
                box(wood, cx, cy, 0.1, 0.055, 0.055, h - 0.1, 0.01)
    elif style == "arch":
        for sx in (-1, 1):
            cx = x + sx * ix
            points = [(cx, y - iy, 0.0)]
            points += [(cx, y + math.cos(math.radians(a)) * -iy, h * 0.45 + math.sin(math.radians(a)) * h * 0.5)
                       for a in range(0, 181, 20)]
            points.append((cx, y + iy, 0.0))
            tube(wood, points, 0.03, 8)
    elif style == "flute":
        for cx, cy, sx, sy in corners:
            lathe(wood, cx, cy, 0, [(0.016, 0), (0.024, h * 0.06), (0.018, h * 0.12), (0.032, h * 0.86),
                                    (0.04, h * 0.9), (0.04, h)], 8, smooth=False)
            ball(metal, cx, cy, h * 0.9, 0.042, 0.042, 0.012)


def handle_at(x, y, z, tall=False):
    """One handle on the front face at y."""
    style, metal = S["handle"], S["metal"]
    if style == "knob":
        ball(S["wood"] if S["wood"] in ("cherry", "oak") else metal, x, y - 0.02, z, 0.022)
    elif style == "bar":
        box(metal, x, y - 0.022, z, 0.016 if tall else 0.18, 0.016, 0.18 if tall else 0.016, 0.006)
    elif style == "cup":
        box(metal, x, y - 0.014, z, 0.1, 0.028, 0.034, 0.014)
    elif style == "ring":
        tube(metal, [(x + math.cos(a / 8 * math.tau) * 0.035, y - 0.018, z + math.sin(a / 8 * math.tau) * 0.035)
                     for a in range(9)], 0.006, 6)
    elif style == "ball":
        ball(S["cloth2"] if S["key"] == "bubble" else metal, x, y - 0.035, z, 0.04)
    elif style == "drop":
        ball(metal, x, y - 0.012, z + 0.025, 0.018)
        tube(metal, [(x - 0.035, y - 0.02, z + 0.02), (x, y - 0.03, z - 0.02), (x + 0.035, y - 0.02, z + 0.02)], 0.006, 6)
    elif style == "slot":
        box("black", x, y - 0.004, z + 0.02, 0.012 if tall else 0.14, 0.01, 0.14 if tall else 0.012, 0.001)


def front_panel(x, y, z, w, h, mat, pull=True, side=0):
    """One door or drawer front, its face towards -y, its bottom at z."""
    style = S["front"]
    box(mat, x, y, z, w, 0.022, h, min(S["edge"], 0.008))
    face = y - 0.014
    if style == "shaker":
        for s in (-1, 1):
            box(mat, x + s * (w / 2 - 0.022), face, z, 0.044, 0.012, h, 0.003)
        for base in (z, z + h - 0.044):
            box(mat, x, face, base, w - 0.088, 0.012, 0.044, 0.003)
    elif style in ("fluted", "reeded"):
        step = 0.045 if style == "fluted" else 0.028
        count = max(2, int((w - 0.03) / step))
        for i in range(count):
            px = x - w / 2 + 0.015 + (w - 0.03) * (i + 0.5) / count
            if style == "fluted":
                cyl(mat, px, face + 0.004, z + 0.012, step * 0.42, h - 0.024, sides=8)
            else:
                box(mat, px, face, z + 0.012, step * 0.55, 0.014, h - 0.024, 0.006)
    elif style == "cane":
        box("wicker", x, face + 0.004, z + 0.05, w - 0.1, 0.006, h - 0.1, 0.002)
        for s in (-1, 1):
            box(mat, x + s * (w / 2 - 0.025), face, z, 0.05, 0.012, h, 0.004)
        for base in (z, z + h - 0.05):
            box(mat, x, face, base, w - 0.1, 0.012, 0.05, 0.004)
    elif style == "louvre":
        count = max(2, int((h - 0.06) / 0.045))
        for i in range(count):
            pz = z + 0.035 + (h - 0.07) * i / count
            box(mat, x, face, pz, w - 0.08, 0.016, 0.022, 0.003, (math.radians(25), 0, 0))
    elif style == "arched":
        r = min(w * 0.36, h * 0.4)
        base, spring = z + h * 0.12, z + h * 0.88 - r
        points = [(x - r, face, base), (x - r, face, spring)]
        points += [(x - math.cos(math.radians(a)) * r, face, spring + math.sin(math.radians(a)) * r)
                   for a in range(20, 180, 20)]
        points += [(x + r, face, spring), (x + r, face, base), (x - r, face, base)]
        tube(mat, points, 0.01, 6)
    elif style == "raised":
        box(mat, x, face, z + 0.045, w - 0.09, 0.014, h - 0.09, 0.012)
        box(mat, x, face - 0.008, z + 0.08, w - 0.16, 0.01, max(0.02, h - 0.16), 0.008)
    elif style == "plank":
        count = max(2, int(w / 0.13))
        for i in range(count):
            px = x - w / 2 + w * (i + 0.5) / count
            box(mat, px, face + 0.004, z + 0.006, w / count - 0.01, 0.008, h - 0.012, 0.003)
        for base in (z + h * 0.16, z + h * 0.76):
            box(S["metal"], x, face - 0.004, base, w - 0.02, 0.006, 0.03, 0.002)
    elif style == "mesh":
        for s in (-1, 1):
            box("iron", x + s * (w / 2 - 0.02), face, z, 0.04, 0.012, h, 0.002)
        for base in (z, z + h - 0.035):
            box("iron", x, face, base, w - 0.08, 0.012, 0.035, 0.002)
        for i in range(1, 6):
            tube("iron", [(x - w / 2 + w * i / 6, face, z + 0.035), (x - w / 2 + w * i / 6, face, z + h - 0.035)], 0.004, 4)
    if pull:
        tall = side != 0
        handle_at(x + side * (w / 2 - 0.06), face - 0.004, z + h * (0.5 if tall else 0.55), tall)


def slab(mat, x, y, z, w, d, thick=None, round_top=False):
    """A table or cabinet top."""
    thick = thick or S["thick"]
    if round_top:
        cyl(mat, x, y, z, w / 2, thick, sides=36)
        if S["front"] in ("raised", "arched"):
            cyl(mat, x, y, z - 0.015, w / 2 - 0.03, 0.015, sides=36)
    else:
        box(mat, x, y, z, w, d, thick, min(max(S["edge"], 0.006), thick * 0.45, 0.04))
        if S["front"] in ("raised", "arched"):
            box(mat, x, y, z - 0.018, w - 0.04, d - 0.04, 0.018, 0.006)


def case(w, d, h, cols, rows, base=0.12, top_mat=None, open_above=0, y=0.0, z=0.0):
    """A cabinet on legs with doors or drawers, and open shelves over them if asked."""
    body = S["accent"] if S["front"] in ("flat", "slot") and S["accent"] not in ("black_marble", "terrazzo", "concrete", "iron", "bark") else S["wood"]
    face_mat = S["wood"] if body == S["accent"] else (S["accent"] if S["accent"] not in ("black_marble", "terrazzo", "concrete", "iron", "bark") else S["wood"])
    if z == 0.0:
        legs_under(w, d, base, 0.0, y)
    bottom = z + base
    closed = (h - base) * (1.0 - open_above)
    box(body, 0, y, bottom, w, d, closed, min(S["edge"], 0.02))
    cw = (w - 0.04) / cols
    rh = (closed - 0.04) / rows
    for c in range(cols):
        for r in range(rows):
            side = 0 if rows > 1 or cols == 1 else (1 if c % 2 == 0 else -1)
            front_panel(-w / 2 + 0.02 + cw * (c + 0.5), y - d / 2 - 0.008, bottom + 0.02 + rh * r + 0.006,
                        cw - 0.014, rh - 0.012, face_mat, True, side)
    top_z = bottom + closed
    if open_above > 0:
        rest = h - top_z + z
        shelves = max(1, round(rest / 0.36))
        box(body, 0, y + d / 2 - 0.012, top_z, w, 0.024, rest, 0.004)
        for s in (-1, 1):
            box(body, s * (w / 2 - 0.02), y, top_z, 0.04, d, rest, 0.006)
        for i in range(1, shelves + 1):
            sz = top_z + rest * i / shelves - 0.035
            box(body, 0, y, sz, w, d, 0.035, 0.006)
        for i in range(shelves):
            fill_shelf(w - 0.12, y, top_z + rest * i / shelves + (0.0 if i == 0 else 0.0), rest / shelves - 0.05)
        top_z = h + z
    if top_mat:
        slab(top_mat, 0, y - 0.01, top_z, w + 0.04, d + 0.04, min(S["thick"], 0.05))
    elif S["front"] in ("raised", "shaker", "arched"):
        box(body, 0, y - 0.012, top_z, w + 0.06, d + 0.04, 0.035, 0.012)


def fill_shelf(w, y, z, room):
    """A few books and pots on a shelf."""
    x = -w / 2
    while x < w / 2 - 0.08:
        roll = random.random()
        if roll < 0.22:
            x += random.uniform(0.07, 0.16)
        elif roll < 0.36:
            r = random.uniform(0.035, 0.055)
            lathe(random.choice(["ceramic", "terracotta", "glaze_blue", "glaze_green", S["metal"]]), x + r, y, z,
                  [(r * 0.6, 0), (r, r), (r * 0.7, r * 2), (r * 0.45, r * 2.4)], 10)
            x += r * 2 + 0.02
        else:
            t, tall = random.uniform(0.025, 0.05), random.uniform(room * 0.5, room * 0.85)
            box(random.choice(["teal", "rust", "cream", "navy", "sage", "mustard", "white"]), x + t / 2, y, z, t, 0.18, tall, 0.003)
            x += t + 0.004


def arm_at(x, depth, seat_z, sign):
    """One arm of a seat, its inner face near x."""
    style, cloth, wood, metal = S["arm"], S["cloth"], S["wood"], S["metal"]
    if style == "track":
        box(cloth, x, -0.02, seat_z - 0.14, 0.13, depth - 0.04, 0.36, 0.04)
    elif style == "rolled":
        box(cloth, x, -0.02, seat_z - 0.14, 0.14, depth - 0.04, 0.3, 0.05)
        cyl(cloth, x + sign * 0.025, -0.02, seat_z + 0.17 - (depth - 0.1) / 2, 0.095, depth - 0.1, turn=(math.pi / 2, 0, 0), sides=16)
    elif style == "tuxedo":
        box(cloth, x, -0.01, seat_z - 0.14, 0.12, depth - 0.02, 0.56, 0.035)
    elif style == "chunky":
        cushion(cloth, x + sign * 0.03, -0.02, seat_z - 0.16, 0.24, depth - 0.02, 0.4, 0.2)
    elif style == "bolster":
        box(cloth, x, -0.02, seat_z - 0.14, 0.1, depth - 0.08, 0.2, 0.05)
        cyl(S["cloth2"], x, -0.02, seat_z + 0.14 - (depth - 0.1) / 2, 0.11, depth - 0.1, turn=(math.pi / 2, 0, 0), sides=18)
    elif style == "barrel":
        for i in range(5):
            tall = 0.3 + i * 0.075
            cushion(cloth, x, -depth / 2 + 0.1 + (depth - 0.16) * i / 5, seat_z - 0.14, 0.13, (depth - 0.16) / 4.4, tall, 0.1)
    elif style == "wing":
        box(cloth, x, -0.02, seat_z - 0.14, 0.12, depth - 0.04, 0.34, 0.05)
        box(cloth, x + sign * 0.02, depth / 2 - 0.2, seat_z + 0.2, 0.09, 0.3, 0.42, 0.05)
    elif style == "plank":
        box(wood, x + sign * 0.02, -0.02, seat_z + 0.14, 0.17, depth - 0.02, 0.04, 0.012)
        for y in (-depth / 2 + 0.07, depth / 2 - 0.1):
            box(wood, x, y, seat_z - 0.14, 0.07, 0.07, 0.29, 0.008)
    elif style == "slope":
        tube(wood, [(x, -depth / 2 + 0.06, seat_z - 0.14), (x, -depth / 2 + 0.05, seat_z + 0.13),
                    (x, -depth / 2 + 0.14, seat_z + 0.18), (x, depth / 2 - 0.08, seat_z + 0.2)], 0.03, 8)
    elif style == "tube":
        tube(metal, [(x, -depth / 2 + 0.05, seat_z - 0.16), (x, -depth / 2 + 0.05, seat_z + 0.18),
                     (x, depth / 2 - 0.05, seat_z + 0.18), (x, depth / 2 - 0.05, seat_z - 0.16)], 0.018, 8)
    elif style == "wicker":
        tube("wicker", arc_down(x, depth, seat_z), 0.035, 8)
        for i in range(4):
            y = -depth / 2 + 0.1 + (depth - 0.2) * i / 3
            tube("wicker", [(x, y, seat_z - 0.14), (x, y, seat_z + 0.17)], 0.016, 6)
    elif style == "log":
        cyl(S["accent"], x, -0.01, seat_z + 0.16 - (depth - 0.06) / 2, 0.06, depth - 0.06, turn=(math.pi / 2, 0, 0), sides=10)
        for y in (-depth / 2 + 0.09, depth / 2 - 0.12):
            cyl(S["accent"], x, y, seat_z - 0.16, 0.045, 0.3, sides=10)


def arc_down(x, depth, seat_z):
    return [(x, -depth / 2 + 0.06, seat_z - 0.14), (x, -depth / 2 + 0.07, seat_z + 0.14),
            (x, -depth / 2 + 0.2, seat_z + 0.2), (x, depth / 2 - 0.06, seat_z + 0.22)]


def backrest(width, y, seat_z, height, seats=1):
    """The back of a seat: width across, its middle at y."""
    style, cloth, wood, metal = S["back"], S["cloth"], S["wood"], S["metal"]
    lean = (math.radians(-9), 0, 0)
    each = width / seats
    if style in ("cushion", "button", "wing", "tufted"):
        box(wood if style == "button" else cloth, 0, y + 0.07, seat_z - 0.1, width, 0.08, height + 0.04, 0.03)
        for i in range(seats):
            x = -width / 2 + each * (i + 0.5)
            cushion(cloth, x, y - 0.02, seat_z + 0.03, each - 0.02, 0.15, height, 0.25, lean)
            if style == "button":
                for bx in (-0.22, 0.22):
                    ball(S["cloth2"], x + bx * each, y - 0.1, seat_z + height * 0.68, 0.016)
            elif style == "tufted":
                for row in range(2):
                    for k in range(3 - row):
                        ball(cloth if S["key"] == "parlour" else metal, x + (k - (2 - row) / 2) * each * 0.27,
                             y - 0.1 - 0.012 * row, seat_z + height * (0.42 + row * 0.3), 0.014)
    elif style == "channel":
        count = max(4, int(width / 0.11))
        for i in range(count):
            x = -width / 2 + width * (i + 0.5) / count
            rise = height + (0.06 * math.sin(math.pi * (i + 0.5) / count) if S["key"] != "foundry" else 0)
            cushion(cloth, x, y + 0.02, seat_z - 0.02, width / count - 0.006, 0.14, rise, 0.15)
    elif style == "round":
        for i in range(seats):
            x = -width / 2 + each * (i + 0.5)
            r = min(each, height * 2) / 2
            cyl(S["cloth2"] if i % 2 else cloth, x, y + 0.05, seat_z + max(height * 0.45, r * 0.8) - 0.08, r, 0.16, turn=(math.pi / 2, 0, 0), sides=24)
    elif style == "curved":
        for i in range(9):
            a = -1.0 + i / 4
            x = a * (width / 2 - 0.02)
            cushion(cloth, x, y + 0.06 - 0.1 * a * a, seat_z + 0.02, width / 8.4, 0.1, height - 0.05 * a * a, 0.1, (0, 0, -0.35 * a))
    elif style in ("slats", "spindle", "cane", "logs"):
        rail = S["accent"] if style == "logs" else wood
        for s in (-1, 1):
            box(rail, s * (width / 2 - 0.035), y + 0.07, seat_z - 0.1, 0.055, 0.055, height + 0.14, 0.012)
        if style == "logs":
            for k in (0.25, 0.6, 0.95):
                cyl(rail, 0, y + 0.07, seat_z + height * k - width / 2, 0.038, width, turn=(0, math.pi / 2, 0), sides=10)
        else:
            box(rail, 0, y + 0.07, seat_z + height - 0.01, width, 0.05, 0.075, 0.016)
        if style == "slats":
            count = max(3, int(width / 0.12))
            for i in range(count):
                x = -width / 2 + 0.07 + (width - 0.14) * (i + 0.5) / count
                box(wood, x, y + 0.07, seat_z - 0.05, 0.05, 0.02, height + 0.05, 0.004)
        elif style == "spindle":
            count = max(5, int(width / 0.085))
            for i in range(count):
                x = -width / 2 + 0.07 + (width - 0.14) * (i + 0.5) / count
                cyl(wood, x, y + 0.07, seat_z - 0.05, 0.012, height + 0.06, sides=8)
        elif style == "cane":
            box("wicker", 0, y + 0.07, seat_z + 0.05, width - 0.1, 0.018, height - 0.1, 0.004)
        for i in range(seats):
            x = -width / 2 + each * (i + 0.5)
            cushion(cloth, x, y - 0.03, seat_z + 0.04, each - 0.1, 0.1, height * 0.62, 0.35, lean)
    elif style == "ladder":
        for s in (-1, 1):
            box(wood, s * (width / 2 - 0.035), y + 0.07, seat_z - 0.1, 0.055, 0.055, height + 0.18, 0.012)
            ball(wood, s * (width / 2 - 0.035), y + 0.07, seat_z + height + 0.1, 0.035)
        for k in (0.22, 0.52, 0.84):
            box(wood, 0, y + 0.07, seat_z + height * k, width - 0.08, 0.025, 0.08, 0.02)
        for i in range(seats):
            x = -width / 2 + each * (i + 0.5)
            cushion(cloth, x, y - 0.02, seat_z + 0.04, each - 0.14, 0.09, height * 0.55, 0.3, lean)
    elif style == "strap":
        for s in (-1, 1):
            tube(metal, [(s * (width / 2 - 0.03), y + 0.02, seat_z - 0.1), (s * (width / 2 - 0.03), y + 0.1, seat_z + height)], 0.016, 8)
        for k in (0.34, 0.74):
            box(cloth, 0, y + 0.06 + 0.04 * k, seat_z + height * k, width - 0.03, 0.035, 0.17, 0.015)


# ---------------------------------------------------------------- seats

def sofa(width, seats):
    w, d, seat_z = width, 0.92, 0.3
    arms = S["arm"] != "none"
    inner = w - (0.28 if arms else 0.04)
    legs_under(w, d - 0.04, 0.16)
    base = S["wood"] if S["arm"] in ("plank", "slope", "tube", "wicker", "log", "none") else S["cloth"]
    box(base, 0, 0, 0.14, inner + 0.02, d - 0.04, seat_z - 0.14, 0.02 if base != S["cloth"] else 0.05)
    each = inner / seats
    for i in range(seats):
        x = -inner / 2 + each * (i + 0.5)
        cushion(S["cloth"], x, -0.07, seat_z, each - 0.012, d - 0.22, 0.16, 0.2)
    if arms:
        for s in (-1, 1):
            arm_at(s * (w / 2 - 0.08), d, seat_z, s)
    backrest(inner, d / 2 - 0.16, seat_z + 0.12, 0.42, seats)
    cushion(S["cloth2"], -inner / 2 + 0.2, d / 2 - 0.36, seat_z + 0.15, 0.32, 0.13, 0.3, 0.6, (math.radians(-16), 0, 0.2))


def chaise():
    w, d = 0.82, 1.65
    legs_under(w, d, 0.18)
    box(S["wood"], 0, 0, 0.17, w, d, 0.11, 0.015)
    cushion(S["cloth"], 0, -0.03, 0.27, w - 0.05, d - 0.12, 0.15, 0.2)
    backrest(w - 0.08, d / 2 - 0.16, 0.34, 0.44, 1)
    cushion(S["cloth2"], 0, d / 2 - 0.34, 0.44, 0.4, 0.14, 0.3, 0.6, (math.radians(-18), 0, 0))


def ottoman(w, d):
    legs_under(w, d, 0.16)
    box(S["wood"], 0, 0, 0.15, w - 0.02, d - 0.02, 0.07, 0.012)
    cushion(S["cloth"], 0, 0, 0.21, w, d, 0.2, 0.35)
    if S["back"] in ("button", "tufted", "channel"):
        for x in (-w / 5, w / 5):
            ball(S["cloth2"], x, 0, 0.43, 0.018)


def bench():
    w, d = 1.25, 0.42
    legs_under(w, d, 0.4)
    slab(S["wood"], 0, 0, 0.39, w, d, 0.05)
    cushion(S["cloth"], 0, 0, 0.44, w - 0.06, d - 0.05, 0.08, 0.3)


def dining_chair():
    w, d, seat_z = 0.48, 0.5, 0.44
    legs_under(w, d, seat_z - 0.02)
    box(S["wood"], 0, 0, seat_z - 0.04, w, d - 0.02, 0.045, 0.012)
    cushion(S["cloth"], 0, -0.015, seat_z + 0.005, w - 0.04, d - 0.08, 0.055, 0.3)
    backrest(w - 0.02, d / 2 - 0.09, seat_z + 0.04, 0.4, 1)


def bar_stool():
    w, seat_z = 0.4, 0.72
    legs_under(w, w, seat_z - 0.02)
    for z in (0.24,):
        for a, b in (((-1, -1), (1, -1)), ((-1, 1), (1, 1))):
            tube(S["metal"], [(a[0] * 0.14, a[1] * 0.14, z), (b[0] * 0.14, b[1] * 0.14, z)], 0.011, 6)
    if S["arm"] in ("rolled", "bolster", "chunky", "barrel"):
        cyl(S["wood"], 0, 0, seat_z - 0.03, w / 2, 0.04)
        cushion(S["cloth"], 0, 0, seat_z, w - 0.04, w - 0.04, 0.08, 0.4)
    else:
        box(S["wood"], 0, 0, seat_z - 0.03, w, w - 0.04, 0.045, 0.014)
        cushion(S["cloth"], 0, -0.01, seat_z + 0.01, w - 0.05, w - 0.09, 0.05, 0.3)
    if S["back"] not in ("cushion", "round"):
        backrest(w - 0.05, w / 2 - 0.08, seat_z + 0.01, 0.24, 1)


def office_chair():
    for i in range(5):
        a = i / 5 * math.tau
        tip = (math.cos(a) * 0.3, math.sin(a) * 0.3, 0.07)
        tube(S["metal"], [(0, 0, 0.12), tip], 0.022, 8)
        ball("black", tip[0], tip[1], 0.035, 0.035)
    cyl(S["metal"], 0, 0, 0.1, 0.035, 0.34, sides=12)
    box(S["wood"], 0, 0, 0.42, 0.5, 0.48, 0.05, 0.02)
    cushion(S["cloth"], 0, -0.01, 0.465, 0.48, 0.46, 0.08, 0.25)
    backrest(0.46, 0.17, 0.5, 0.5, 1)
    if S["arm"] != "none":
        for s in (-1, 1):
            tube(S["metal"], [(s * 0.26, 0.05, 0.45), (s * 0.29, 0.05, 0.66), (s * 0.29, -0.14, 0.66)], 0.018, 8)
            box(S["wood"], s * 0.29, -0.05, 0.66, 0.06, 0.26, 0.028, 0.012)


# ---------------------------------------------------------------- tables and storage

def coffee_table():
    w, d, h = 1.1, 0.6, 0.42
    round_top = S["arm"] in ("barrel", "bolster", "chunky")
    if round_top:
        w = d = 0.85
    legs_under(w * (0.82 if round_top else 1), d * (0.82 if round_top else 1), h - S["thick"])
    slab(S["top"], 0, 0, h - S["thick"], w, d, None, round_top)
    if not round_top and S["legs"] in ("square", "block", "farm", "trestle", "bracket"):
        box(S["wood"], 0, 0, 0.13, w - 0.18, d - 0.16, 0.025, 0.008)
    lathe("ceramic", 0.2, 0.05, h, [(0.04, 0), (0.07, 0.04), (0.05, 0.09)], 14)
    box(S["cloth2"], -0.22, -0.04, h, 0.24, 0.17, 0.035, 0.006, (0, 0, 0.2))


def side_table():
    w, h = 0.46, 0.55
    round_top = S["front"] not in ("shaker", "plank", "louvre", "mesh")
    legs_under(w * 0.86, w * 0.86, h - S["thick"])
    slab(S["top"], 0, 0, h - S["thick"], w, w, None, round_top)
    if not round_top:
        box(S["wood"], 0, 0, h - S["thick"] - 0.13, w - 0.06, w - 0.06, 0.13, 0.008)
        handle_at(0, -(w - 0.06) / 2, h - S["thick"] - 0.065)


def console_table():
    w, d, h = 1.3, 0.36, 0.82
    legs_under(w, d, h - S["thick"])
    box(S["wood"], 0, 0, h - S["thick"] - 0.14, w - 0.1, d - 0.05, 0.14, 0.008)
    for s in (-1, 1):
        front_panel(s * (w - 0.12) / 4, -(d - 0.05) / 2 - 0.006, h - S["thick"] - 0.132, (w - 0.14) / 2, 0.124, S["wood"])
    slab(S["top"], 0, 0, h - S["thick"], w, d)


def dining_table(w, d, round_top=False):
    h = 0.76
    if round_top:
        legs_under(w * 0.7, w * 0.7, h - S["thick"])
    else:
        legs_under(w - 0.06, d - 0.06, h - S["thick"])
        box(S["wood"], 0, 0, h - S["thick"] - 0.07, w - 0.2, d - 0.2, 0.07, 0.006)
    slab(S["top"], 0, 0, h - S["thick"], w, d, None, round_top)


def desk():
    w, d, h = 1.45, 0.66, 0.76
    legs_under(w, d, h - S["thick"])
    box(S["wood"], w / 2 - 0.27, 0, h - S["thick"] - 0.3, 0.4, d - 0.08, 0.3, 0.01)
    for k in range(2):
        front_panel(w / 2 - 0.27, -(d - 0.08) / 2 - 0.006, h - S["thick"] - 0.292 + k * 0.148, 0.38, 0.14, S["wood"])
    box(S["wood"], -0.2, d / 2 - 0.05, h - S["thick"] - 0.18, w - 0.62, 0.025, 0.18, 0.004)
    slab(S["top"], 0, 0, h - S["thick"], w, d)


def storage(w, d, h, cols, rows, open_above=0.0, top=False, base=0.12):
    case(w, d, h, cols, rows, base, S["top"] if top else None, open_above)


def bookcase(w, h):
    d = 0.34
    legs_under(w, d, 0.1)
    body = S["wood"]
    box(body, 0, d / 2 - 0.012, 0.1, w, 0.024, h - 0.1, 0.004)
    style = S["legs"]
    if style in ("sled", "hairpin", "blade", "needle"):
        for s in (-1, 1):
            for y in (-d / 2 + 0.02, d / 2 - 0.02):
                box(S["metal"], s * (w / 2 - 0.012), y, 0.1, 0.024, 0.024, h - 0.1, 0.004)
    else:
        for s in (-1, 1):
            box(body, s * (w / 2 - 0.022), 0, 0.1, 0.044, d, h - 0.1, min(S["edge"], 0.015))
    shelves = max(2, round((h - 0.1) / 0.36))
    for i in range(shelves + 1):
        z = 0.1 + (h - 0.14) * i / shelves
        box(body, 0, 0, z, w, d, 0.035, 0.006)
        if i < shelves:
            fill_shelf(w - 0.12, 0, z + 0.035, (h - 0.14) / shelves - 0.06)
    if S["arm"] in ("rolled", "wing", "tuxedo"):
        box(body, 0, -0.01, h - 0.02, w + 0.07, d + 0.05, 0.05, 0.02)
    elif S["back"] == "curved" or S["front"] == "arched":
        cyl(body, 0, d / 2 - 0.012, h - 0.06, w / 2, 0.024, turn=(math.pi / 2, 0, 0), sides=32)


def wardrobe():
    case(1.25, 0.6, 2.05, 2, 1, 0.12)


def bed(w, d):
    frame_z = 0.2
    legs_under(w, d, frame_z)
    box(S["wood"], 0, 0, frame_z, w, d, 0.13, min(S["edge"], 0.03))
    head_y = d / 2 - 0.05
    back = S["back"]
    if back in ("cushion", "button", "tufted", "wing", "channel", "round", "curved"):
        box(S["wood"], 0, head_y + 0.02, 0.1, w + 0.04, 0.06, 0.55, 0.02)
        backrest(w - 0.02, head_y - 0.08, 0.5, 0.55, 3 if back == "round" else 1)
    elif back in ("slats", "spindle", "cane", "ladder", "logs", "strap"):
        for s in (-1, 1):
            box(S["accent"] if back == "logs" else S["wood"], s * (w / 2 - 0.03), head_y, 0, 0.07, 0.07, 1.14, 0.016)
        box(S["wood"], 0, head_y, 1.02, w - 0.04, 0.05, 0.09, 0.02)
        count = max(5, int(w / 0.14))
        if back == "cane":
            box("wicker", 0, head_y, 0.45, w - 0.14, 0.02, 0.55, 0.004)
        elif back in ("ladder", "logs"):
            for z in (0.5, 0.72, 0.9):
                cyl(S["accent"] if back == "logs" else S["wood"], 0, head_y, z - w / 2, 0.028, w, turn=(0, math.pi / 2, 0), sides=10)
        elif back == "strap":
            for z in (0.55, 0.8):
                box(S["cloth"], 0, head_y - 0.02, z, w - 0.1, 0.05, 0.18, 0.02)
        else:
            for i in range(count):
                x = -w / 2 + 0.09 + (w - 0.18) * (i + 0.5) / count
                if back == "slats":
                    box(S["wood"], x, head_y, 0.3, 0.06, 0.025, 0.74, 0.004)
                else:
                    cyl(S["wood"], x, head_y, 0.3, 0.014, 0.74, sides=8)
    box("white", 0, -0.02, frame_z + 0.1, w - 0.08, d - 0.12, 0.18, 0.07)
    cushion(S["cloth"], 0, -0.3, frame_z + 0.22, w - 0.02, d - 0.66, 0.13, 0.12)
    box("white", 0, d / 2 - 0.66, frame_z + 0.3, w - 0.04, 0.2, 0.065, 0.028)
    box(S["cloth2"], 0, -d / 2 + 0.38, frame_z + 0.345, w + 0.01, 0.4, 0.035, 0.016)
    pillows = 2 if w > 1.2 else 1
    for i in range(pillows):
        x = 0 if pillows == 1 else (i - 0.5) * w * 0.46
        cushion("white", x, d / 2 - 0.3, frame_z + 0.28, min(0.62, w / pillows - 0.16), 0.34, 0.13, 0.6, (math.radians(10), 0, 0))


def blanket_chest():
    w, d = 1.05, 0.46
    legs_under(w, d, 0.1)
    box(S["wood"], 0, 0, 0.1, w, d, 0.36, min(S["edge"], 0.03))
    front_panel(0, -d / 2 - 0.008, 0.13, w - 0.1, 0.29, S["accent"] if S["accent"] not in ("black_marble", "terrazzo", "concrete", "iron", "bark") else S["wood"])
    slab(S["wood"], 0, 0, 0.46, w + 0.03, d + 0.03, 0.05)
    cushion(S["cloth2"], 0.18, 0, 0.51, 0.45, d - 0.06, 0.09, 0.2)


def dressing_table():
    w, d, h = 1.05, 0.46, 0.75
    legs_under(w, d, h - 0.17)
    box(S["wood"], 0, 0, h - 0.17, w, d, 0.13, 0.01)
    for s in (-1, 1):
        front_panel(s * w / 4, -d / 2 - 0.006, h - 0.162, w / 2 - 0.04, 0.114, S["wood"])
    slab(S["top"], 0, 0, h - 0.04, w + 0.02, d + 0.02, 0.04)
    mirror_shape(0.55, 0.62, h + 0.02, d / 2 - 0.05)
    for i in range(3):
        lathe(S["metal"] if i else "glass", -0.32 + i * 0.08, -0.02, h, [(0.025, 0), (0.03, 0.05), (0.01, 0.08), (0.012, 0.11)], 10)


def mirror_shape(w, h, z, y):
    """A framed mirror whose outline follows the collection."""
    frame = S["metal"] if S["handle"] in ("ring", "drop", "ball", "bar", "slot") else S["wood"]
    style = S["front"]
    if style in ("fluted", "slot") or S["back"] == "round":
        r = min(w, h) / 2
        cyl(frame, 0, y + 0.018, z + h / 2, r, 0.035, turn=(math.pi / 2, 0, 0), sides=40)
        cyl("chrome", 0, y - 0.018, z + h / 2, r - 0.035, 0.006, turn=(math.pi / 2, 0, 0), sides=40)
    elif style == "arched" or S["back"] == "curved":
        box(frame, 0, y, z, w, 0.035, h - w / 2, 0.006)
        cyl(frame, 0, y + 0.018, z + h - w / 2, w / 2, 0.035, turn=(math.pi / 2, 0, 0), sides=40)
        box("chrome", 0, y - 0.02, z + 0.03, w - 0.07, 0.006, h - w / 2 - 0.03, 0.001)
        cyl("chrome", 0, y - 0.018, z + h - w / 2, w / 2 - 0.035, 0.006, turn=(math.pi / 2, 0, 0), sides=40)
    else:
        rounding = max(S["edge"] * 3, 0.01)
        box(frame, 0, y, z, w, 0.035, h, rounding)
        t = 0.09 if style in ("raised", "plank", "louvre") else 0.045
        box("chrome", 0, y - 0.022, z + t / 2, w - t, 0.006, h - t, rounding)
        if style == "raised":
            for cx in (-w / 2, w / 2):
                for cz in (z, z + h):
                    ball(frame, cx, y - 0.01, cz, 0.04)


def mirror_piece():
    mirror_shape(0.62, 0.88, 0.0, 0.0)


def wall_clock():
    r = 0.24
    frame = S["metal"] if S["key"] not in ("lookout", "timber", "shaker", "farmhouse") else S["wood"]
    sides = {"lookout": 8, "timber": 10, "gatsby": 8, "foundry": 36, "loft": 4, "japandi": 4}.get(S["key"], 36)
    turn = (math.pi / 2, math.pi / 4 if sides == 4 else 0, 0)
    cyl(frame, 0, 0.018, r, r * (1.3 if sides == 4 else 1), 0.04, turn=turn, sides=sides)
    cyl("white" if S["key"] != "loft" else "concrete", 0, -0.024, r, r * (1.3 if sides == 4 else 1) - 0.035, 0.008, turn=turn, sides=sides)
    for i in range(12):
        a = i / 12 * math.tau
        long = 0.035 if i % 3 == 0 else 0.016
        box("black", math.sin(a) * (r - 0.065), -0.032, r + math.cos(a) * (r - 0.065) - long / 2, 0.01, 0.004, long, 0.001)
    box("black", 0, -0.036, r, 0.014, 0.004, r * 0.45, 0.002)
    box("black", r * 0.28, -0.038, r - 0.006, r * 0.56, 0.004, 0.012, 0.002)
    if S["front"] in ("fluted", "arched", "raised"):
        for i in range(20):
            a = i / 20 * math.tau
            tube(S["metal"], [(math.sin(a) * r, 0, r + math.cos(a) * r), (math.sin(a) * r * 1.45, 0, r + math.cos(a) * r * 1.45)],
                 0.008 if i % 2 else 0.012, 4)


def wall_shelf():
    w = 0.95
    wood = S["wood"]
    for z in (0.0, 0.34):
        box(wood, 0, -0.02, z + 0.1, w if z == 0 else w * 0.7, 0.19, 0.03, min(S["edge"], 0.012))
        for s in (-1, 1):
            x = s * ((w if z == 0 else w * 0.7) / 2 - 0.1)
            if S["legs"] in ("sled", "hairpin", "blade", "needle", "plinth"):
                tube(S["metal"], [(x, 0.07, z), (x, 0.07, z + 0.1), (x, -0.1, z + 0.1)], 0.009, 6)
            else:
                box(wood, x, 0.04, z + 0.02, 0.028, 0.08, 0.08, 0.012)
        fill_shelf((w if z == 0 else w * 0.7) - 0.1, -0.02, z + 0.13, 0.19)


def coat_rack():
    h = 1.75
    wood = S["wood"]
    legs_under(0.46, 0.46, 0.16, mat=wood)
    if S["legs"] in ("sled", "hairpin", "blade", "needle", "plinth"):
        cyl(S["metal"], 0, 0, 0.12, 0.022, h - 0.12, sides=12)
    else:
        lathe(wood, 0, 0, 0.14, [(0.04, 0), (0.026, 0.3), (0.034, h - 0.5), (0.022, h - 0.2), (0.022, h - 0.14)], 12)
    for i in range(6):
        a = i / 6 * math.tau
        z = h - 0.16 - (i % 2) * 0.14
        end = (math.cos(a) * 0.17, math.sin(a) * 0.17, z + 0.08)
        tube(S["metal"], [(0, 0, z - 0.04), (end[0] * 0.7, end[1] * 0.7, z - 0.01), end], 0.012, 6)
        ball(S["metal"], end[0], end[1], end[2], 0.022)
    ball(wood, 0, 0, h + 0.02, 0.045)
    cushion(S["cloth"], 0.13, 0.07, h - 0.72, 0.17, 0.12, 0.56, 0.3)


def divider():
    h, panel = 1.7, 0.5
    wood = S["wood"]
    for i, angle in enumerate((0.4, -0.4, 0.4)):
        x = (i - 1) * panel * 0.92
        turn = (0, 0, angle)
        along = (math.cos(angle), math.sin(angle))
        for s in (-1, 1):
            box(wood, x + s * along[0] * (panel / 2 - 0.022), s * along[1] * (panel / 2 - 0.022), 0, 0.044, 0.044, h, 0.008, turn)
        for z in (0.12, h - 0.07):
            box(wood, x, 0, z, panel - 0.04, 0.035, 0.06, 0.006, turn)
        style = S["back"]
        if style in ("slats", "spindle", "ladder", "logs"):
            for k in range(1, 6):
                t = (k / 6 - 0.5) * (panel - 0.05)
                box(wood, x + along[0] * t, along[1] * t, 0.16, 0.03, 0.018, h - 0.23, 0.003, turn)
        elif style == "cane":
            box("wicker", x, 0, 0.17, panel - 0.08, 0.012, h - 0.24, 0.002, turn)
        elif style == "channel":
            for k in range(1, 5):
                t = (k / 5 - 0.5) * panel
                cyl(S["cloth"], x + along[0] * t, along[1] * t, 0.17, panel / 11, h - 0.24, sides=10)
        else:
            box(S["cloth"] if i != 1 else S["cloth2"], x, 0, 0.17, panel - 0.07, 0.022, h - 0.24, 0.006, turn)
        if S["front"] == "arched":
            cyl(wood, x, 0, h - 0.04, panel / 2 - 0.02, 0.035, turn=(math.pi / 2, 0, angle), sides=28)


# ---------------------------------------------------------------- kitchen and bathroom

def counter(w, sink=False, stove=False):
    d, h = 0.62, 0.86
    body = S["accent"] if S["accent"] not in ("black_marble", "terrazzo", "concrete", "iron", "bark") else S["wood"]
    box("black", 0, 0.03, 0, w - 0.02, d - 0.09, 0.1, 0.004)
    box(body, 0, 0, 0.1, w, d, h - 0.1, 0.006)
    cols = max(1, round(w / 0.45))
    cw = (w - 0.02) / cols
    for c in range(cols):
        x = -w / 2 + 0.01 + cw * (c + 0.5)
        front_panel(x, -d / 2 - 0.008, 0.115, cw - 0.012, 0.52, body, True, 1 if c % 2 == 0 else -1)
        front_panel(x, -d / 2 - 0.008, 0.65, cw - 0.012, 0.19, body)
    slab(S["top"], 0, -0.015, h, w, d + 0.03, max(0.03, min(S["thick"], 0.05)))
    top_z = h + max(0.03, min(S["thick"], 0.05))
    if sink:
        box("steel", 0, -0.02, top_z - 0.004, 0.46, 0.36, 0.008, 0.02)
        box("chrome", 0, -0.02, top_z, 0.4, 0.3, 0.004, 0.03)
        tube(S["metal"], [(0, 0.2, top_z), (0, 0.2, top_z + 0.26), (0, 0.13, top_z + 0.3), (0, 0.06, top_z + 0.24)], 0.016, 8)
    if stove:
        box("screen", 0, -0.01, top_z, 0.56, 0.48, 0.012, 0.01)
        for x in (-0.13, 0.13):
            for y in (-0.12, 0.11):
                cyl("iron", x, y - 0.01, top_z + 0.012, 0.085, 0.006, sides=20)
        for i in range(4):
            ball(S["metal"], -0.18 + i * 0.12, -d / 2 - 0.035, 0.81, 0.022)


def kitchen_island():
    case(1.5, 0.82, 0.9, 3, 2, 0.1, S["top"])


def pantry():
    case(0.82, 0.6, 2.05, 2, 2, 0.1)


def wall_cabinet():
    w, d, h = 0.9, 0.34, 0.68
    body = S["accent"] if S["accent"] not in ("black_marble", "terrazzo", "concrete", "iron", "bark") else S["wood"]
    box(body, 0, 0, 0, w, d, h, 0.008)
    for s in (-1, 1):
        front_panel(s * w / 4, -d / 2 - 0.008, 0.012, w / 2 - 0.016, h - 0.024, body, True, -s)


def range_hood():
    w, d = 0.8, 0.46
    style = S["front"]
    mat = S["metal"]
    if style in ("arched", "raised", "louvre"):
        lathe(mat, 0, 0, 0, [(w / 2, 0), (w / 2, 0.07), (0.3, 0.2), (0.17, 0.36), (0.14, 0.75)], 4 if style == "louvre" else 24, smooth=False)
    else:
        box(mat, 0, 0, 0, w, d, 0.12, 0.01)
        box(mat, 0, 0.05, 0.11, w * 0.62, d * 0.62, 0.09, 0.02)
        box(mat, 0, 0.09, 0.19, 0.26, 0.24, 0.56, 0.008)
    box(S["top"], 0, 0, 0.0, w + 0.04, d + 0.03, 0.03, 0.006)


def vanity_unit():
    w, d, h = 0.95, 0.5, 0.8
    case(w, d, h, 2, 1, 0.16, S["top"])
    top_z = h + min(S["thick"], 0.05)
    lathe("ceramic", 0, -0.02, top_z, [(0.13, 0), (0.19, 0.06), (0.21, 0.13), (0.185, 0.13), (0.13, 0.04), (0.02, 0.03)],
          4 if S["edge"] < 0.007 else 28, caps=False)
    tube(S["metal"], [(0, 0.19, top_z), (0, 0.19, top_z + 0.24), (0, 0.12, top_z + 0.26), (0, 0.08, top_z + 0.22)], 0.014, 8)


def bath_cabinet():
    case(0.6, 0.34, 1.5, 1, 1, 0.14, None, 0.4)


def towel_stand():
    w = 0.6
    mat = S["metal"] if S["legs"] in ("sled", "hairpin", "blade", "needle", "plinth", "flute") else S["wood"]
    for s in (-1, 1):
        x = s * w / 2
        tube(mat, [(x, -0.14, 0), (x, 0, 0.92)], 0.02, 8)
        tube(mat, [(x, 0.14, 0), (x, 0, 0.92)], 0.02, 8)
    for z, y in ((0.92, 0.0), (0.62, -0.047), (0.62, 0.047)):
        tube(mat, [(-w / 2, y, z), (w / 2, y, z)], 0.016, 8)
    box(S["cloth"], -0.07, 0, 0.52, 0.3, 0.075, 0.43, 0.03)
    box(S["cloth2"], 0.18, -0.047, 0.34, 0.16, 0.05, 0.31, 0.022)


# ---------------------------------------------------------------- lamps

def shade_at(x, y, z, r):
    """A lamp shade with its bottom at z, in the collection's shape. The bulb sits inside."""
    style, metal = S["shade"], S["metal"]
    if style == "drum":
        lathe("shade", x, y, z, [(r, 0), (r, r * 1.2)], 24, caps=False)
    elif style == "cone":
        lathe("shade", x, y, z, [(r * 1.15, 0), (r * 0.45, r * 1.25)], 24, caps=False)
    elif style == "dome":
        lathe(S["accent"] if S["accent"] != "black_marble" else metal, x, y, z,
              [(r * 1.2, 0), (r * 1.1, r * 0.45), (r * 0.7, r * 0.82), (r * 0.12, r)], 24, caps=False)
        ball("bulb", x, y, z + r * 0.3, r * 0.32)
    elif style == "globe":
        ball("shade", x, y, z + r * 0.9, r * 0.92)
        cyl(metal, x, y, z + r * 1.76, r * 0.25, r * 0.14, sides=16)
    elif style == "pleat":
        for i in range(24):
            a = i / 24 * math.tau
            tube("shade", [(x + math.cos(a) * r * 1.1, y + math.sin(a) * r * 1.1, z),
                           (x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.55, z + r * 1.15)], r * 0.1, 4)
    elif style == "bell":
        lathe("shade", x, y, z, [(r * 1.25, 0), (r * 0.95, r * 0.18), (r * 0.72, r * 0.7), (r * 0.5, r), (r * 0.18, r * 1.15)], 24, caps=False)
    elif style == "lantern":
        lathe("shade", x, y, z + 0.015, [(r * 0.62, 0), (r * 0.62, r * 1.2)], 4, False, False)
        for i in range(4):
            a = i / 4 * math.tau
            px, py = x + math.cos(a) * r * 0.66, y + math.sin(a) * r * 0.66
            tube(metal, [(px, py, z), (px, py, z + r * 1.25)], 0.008, 4)
        lathe(metal, x, y, z + r * 1.22, [(r * 0.85, 0), (r * 0.15, r * 0.4)], 4, False)
    elif style == "mushroom":
        lathe("shade", x, y, z, [(r * 1.3, 0), (r * 1.22, r * 0.4), (r * 0.8, r * 0.78), (r * 0.05, r * 0.92)], 28)
    elif style == "tiered":
        for k, rr in enumerate((1.25, 0.95, 0.62)):
            lathe("shade", x, y, z + k * r * 0.38, [(r * rr, 0), (r * rr * 0.86, r * 0.3)], 8, False)
            lathe(metal, x, y, z + k * r * 0.38 + r * 0.3, [(r * rr * 0.9, 0), (r * rr * 0.9, r * 0.05)], 8, False)
    elif style == "paper":
        for k in range(6):
            t = (k + 0.5) / 6
            rr = r * (0.55 + math.sin(t * math.pi) * 0.6)
            lathe("shade", x, y, z + k * r * 0.27, [(rr * 0.92, 0), (rr, r * 0.13), (rr * 0.92, r * 0.27)], 20, True, False)
    elif style == "cage":
        ball("bulb", x, y, z + r * 0.55, r * 0.34)
        for i in range(8):
            a = i / 8 * math.tau
            tube(metal, [(x + math.cos(a) * r * s, y + math.sin(a) * r * s, z + r * h)
                         for s, h in ((0.45, 0), (0.95, 0.55), (0.3, 1.2))], 0.006, 4)
    elif style == "weave":
        for k in range(5):
            rr = r * (1.2 - k * 0.14)
            tube("wicker", [(x + math.cos(a / 16 * math.tau) * rr, y + math.sin(a / 16 * math.tau) * rr, z + k * r * 0.3)
                            for a in range(17)], 0.012, 4)
        lathe("shade", x, y, z, [(r * 0.95, 0), (r * 0.45, r * 1.15)], 16, caps=False)
    elif style == "tube":
        cyl("shade", x, y, z, r * 0.55, r * 1.9, sides=20)
        cyl(metal, x, y, z + r * 1.9, r * 0.6, r * 0.12, sides=20)


def lamp_base(height):
    """The stand of a lamp, from the floor or table up to height."""
    style, metal, wood = S["legs"], S["metal"], S["wood"]
    foot = 0.09 if height < 0.6 else 0.18
    if style in ("turned", "farm", "curve", "flute", "bracket"):
        lathe(wood if style != "flute" else metal, 0, 0, 0, [(foot * 0.8, 0), (foot * 0.7, 0.025), (0.02, 0.07), (0.045, height * 0.35),
                                     (0.018, height * 0.55), (0.028, height * 0.62), (0.012, height)], 14)
    elif style in ("hairpin", "sled", "cross", "trestle"):
        for i in range(3):
            a = i / 3 * math.tau
            tube(metal if style in ("hairpin", "sled") else wood,
                 [(math.cos(a) * foot, math.sin(a) * foot, 0.008), (0, 0, height * 0.8)], 0.012, 8)
        cyl(metal, 0, 0, height * 0.75, 0.011, height * 0.27, sides=10)
    elif style in ("bun", "chunky", "arch"):
        ball("glaze_green" if style == "arch" else wood, 0, 0, foot * 0.9, foot, foot, foot * 0.9)
        cyl(metal, 0, 0, foot * 1.6, 0.012, height - foot * 1.6, sides=10)
    elif style in ("block", "blade", "square", "plinth"):
        box(S["top"] if style == "plinth" else wood, 0, 0, 0, foot * 1.4, foot * 1.4, 0.045, 0.006)
        box(wood if style != "blade" else metal, 0, 0, 0.04, 0.035, 0.035, height - 0.04, 0.004)
    else:
        cyl(metal, 0, 0, 0, foot * 0.75, 0.022, sides=28)
        cyl(metal if style == "needle" else wood, 0, 0, 0.02, 0.012 if height > 0.6 else 0.01, height - 0.02, sides=10)


def floor_lamp():
    lamp_base(1.38)
    shade_at(0, 0, 1.34, 0.19)


def table_lamp():
    lamp_base(0.3)
    shade_at(0, 0, 0.27, 0.13)


def pendant():
    cyl(S["metal"], 0, 0, 0.72, 0.05, 0.03, sides=16)
    cyl("black", 0, 0, 0.26, 0.007, 0.47, sides=6)
    shade_at(0, 0, 0.0, 0.22)


def chandelier():
    cyl(S["metal"], 0, 0, 0.72, 0.06, 0.03, sides=16)
    cyl(S["metal"], 0, 0, 0.22, 0.014, 0.52, sides=8)
    arms = {"gatsby": 8, "parlour": 6, "paris": 6, "japandi": 3, "loft": 4}.get(S["key"], 5)
    for i in range(arms):
        a = i / arms * math.tau
        end = (math.cos(a) * 0.34, math.sin(a) * 0.34)
        tube(S["metal"], [(0, 0, 0.3), (end[0] * 0.55, end[1] * 0.55, 0.16), (end[0], end[1], 0.22)], 0.012, 6)
        shade_at(end[0], end[1], 0.2, 0.075)
    ball(S["metal"], 0, 0, 0.22, 0.05)


def wall_sconce():
    box(S["metal"], 0, 0.05, 0.04, 0.09, 0.022, 0.2, 0.01 if S["edge"] > 0.008 else 0.001)
    tube(S["metal"], [(0, 0.04, 0.12), (0, -0.05, 0.1), (0, -0.08, 0.13)], 0.011, 6)
    shade_at(0, -0.08, 0.12, 0.075)


# ---------------------------------------------------------------- small things and outdoors

def rug(w, d):
    main, border, third = S["cloth"], S["cloth2"], "cream"
    look = S["front"]
    if S["arm"] in ("barrel", "bolster"):
        for k, mat in enumerate((border, main, third, main)):
            cyl(mat, 0, 0, 0.002 + k * 0.002, d / 2 - k * d * 0.1, 0.012, sides=48)
        return
    box(border, 0, 0, 0.002, w, d, 0.012, 0.004)
    box(main, 0, 0, 0.004, w - 0.14, d - 0.14, 0.012, 0.004)
    if look in ("shaker", "plank", "louvre", "mesh"):
        for i in range(1, 7):
            box(border if i % 2 else third, -w / 2 + w * i / 7, 0, 0.006, w / 22, d - 0.14, 0.012, 0.002)
    elif look in ("fluted", "arched", "raised"):
        box(third, 0, 0, 0.006, w - 0.36, d - 0.36, 0.012, 0.003)
        box(main, 0, 0, 0.008, w - 0.44, d - 0.44, 0.012, 0.003)
        side = min(w, d) * 0.3
        box(border, 0, 0, 0.01, side, side, 0.012, 0.002, (0, 0, math.pi / 4))
        box(third, 0, 0, 0.012, side * 0.55, side * 0.55, 0.012, 0.002, (0, 0, math.pi / 4))
    elif look in ("flat", "slot"):
        box(border, -w * 0.18, d * 0.1, 0.006, w * 0.3, d * 0.5, 0.012, 0.002)
        box(third, w * 0.2, -d * 0.16, 0.008, w * 0.24, d * 0.3, 0.012, 0.002)
        cyl(S["wood"] if S["wood"] != "white" else "black", w * 0.16, d * 0.18, 0.008, d * 0.14, 0.012, sides=32)
    else:
        for i in range(-3, 4):
            for j in range(-2, 3):
                if (i + j) % 2 == 0:
                    box(third, i * w / 9, j * d / 6.5, 0.006, 0.06, 0.06, 0.012, 0.001, (0, 0, math.pi / 4))
    if look in ("reeded", "cane", "shaker", "plank"):
        for s in (-1, 1):
            for i in range(int(d / 0.06)):
                box(third, s * (w / 2 + 0.025), -d / 2 + 0.03 + i * 0.06, 0.002, 0.05, 0.012, 0.005, 0.001)


def vase_group():
    mats = ["ceramic", "terracotta", "glaze_blue", "glaze_green", S["metal"], "stone"]
    seed = [c[0] for c in COLLECTIONS].index(S["key"])
    main = mats[seed % len(mats)]
    belly = 0.06 + (seed % 5) * 0.012
    neck = 0.018 + (seed % 3) * 0.012
    tall = 0.2 + (seed % 7) * 0.028
    sides = 6 if S["edge"] < 0.007 else 24
    lathe(main, -0.06, 0.03, 0, [(belly * 0.6, 0), (belly, tall * 0.3), (belly * (0.5 + (seed % 4) * 0.12), tall * 0.62),
                                 (neck, tall * 0.84), (neck * 1.35, tall)], sides, sides > 8)
    lathe(mats[(seed + 2) % len(mats)], 0.09, -0.03, 0,
          [(belly * 0.55, 0), (belly * 0.72, tall * 0.18), (neck, tall * 0.42), (neck * 1.5, tall * 0.5)], sides, sides > 8)
    for i in range(5):
        a = i * 1.3 + seed
        tip = (-0.06 + math.cos(a) * 0.09, 0.03 + math.sin(a) * 0.09, tall + 0.14 + (i % 3) * 0.05)
        tube("grass_tuft", [(-0.06, 0.03, tall * 0.7), ((tip[0] - 0.06) / 2, (tip[1] + 0.03) / 2, tall + 0.08), tip], 0.004, 4)
        ball(["blossom", "yellow", "white", "autumn", "pink"][(seed + i) % 5], tip[0], tip[1], tip[2], 0.022)


def planter():
    style = S["legs"]
    h = 0.32 if style in ("chunky", "bun", "block") else 0.42
    legs_under(0.34, 0.34, h - 0.2)
    sides = 4 if S["edge"] < 0.007 else 8 if S["front"] in ("fluted", "plank", "mesh", "raised") else 28
    mat = S["accent"] if S["accent"] not in ("iron", "bark") else "terracotta"
    lathe(mat, 0, 0, h - 0.2, [(0.13, 0), (0.19, 0.14), (0.2, 0.28)], sides, sides > 8)
    cyl("soil", 0, 0, h + 0.07, 0.185, 0.015, sides=sides)
    kind = [c[0] for c in COLLECTIONS].index(S["key"]) % 4
    if kind == 0:
        for i in range(22):
            blade("leaf2" if i % 3 else "leaf", 0, 0, h + 0.08, i * 0.9, 0.1 + (i % 5) * 0.12, 0.38 + (i % 4) * 0.07, 0.05, 0.45)
    elif kind == 1:
        tube("bark", [(0, 0, h + 0.06), (0.02, 0, h + 0.5), (-0.02, 0.01, h + 0.8)], 0.016, 6)
        for c in ((0, 0, h + 0.92), (0.13, 0.04, h + 0.72), (-0.13, -0.03, h + 0.78)):
            leaves(c[0], c[1], c[2], 0.17, 90, 0.085, "leaf")
    elif kind == 2:
        for i, (x, y, tall) in enumerate(((0, 0, 0.62), (0.09, 0.05, 0.36), (-0.08, -0.04, 0.45), (0.02, -0.09, 0.27))):
            cyl("cactus", x, y, h + 0.07, 0.04, tall, sides=10)
            ball("cactus", x, y, h + 0.07 + tall, 0.04)
            if i == 0:
                ball("blossom", x, y, h + 0.11 + tall, 0.022)
    else:
        for i in range(14):
            a = i * 2.4
            end = (math.cos(a) * (0.1 + i % 3 * 0.06), math.sin(a) * (0.1 + i % 3 * 0.06), h + 0.3 + (i % 4) * 0.09)
            tube("leaf3", [(0, 0, h + 0.07), (end[0] * 0.5, end[1] * 0.5, end[2] - 0.02), end], 0.006, 4)
            ball("leaf2", end[0], end[1], end[2], 0.075, 0.055, 0.012)


def picture():
    w, h = 0.66, 0.86
    frame = S["wood"] if S["handle"] in ("knob", "cup", "drop", "none") else S["metal"]
    box(frame, 0, 0, 0, w, 0.04, h, min(S["edge"], 0.01))
    t = 0.1 if S["front"] in ("raised", "arched") else 0.05
    box("paper", 0, -0.022, t / 2, w - t, 0.006, h - t, 0.001)
    seed = [c[0] for c in COLLECTIONS].index(S["key"])
    colours = [S["cloth"], S["cloth2"], "sky", "mustard", "sage", "rust", "navy", "forest"]
    base = seed % 3
    if base == 0:  # mountains under a sun
        cyl(colours[(seed + 3) % 8], w * 0.12, -0.028, h * 0.66, 0.08, 0.004, turn=(math.pi / 2, 0, 0))
        for k, (x, s, z) in enumerate(((-0.1, 0.26, 0.2), (0.12, 0.2, 0.19), (0.0, 0.3, 0.12))):
            cyl(colours[(seed + k) % 8], x, -0.027 - k * 0.002, h * z + s / 3, s / 1.6, 0.004, turn=(math.pi / 2, math.pi / 2 * 0, 0), sides=3)
    elif base == 1:  # blocks of colour
        for k in range(4):
            box(colours[(seed + k) % 8], -0.13 + (k % 2) * 0.22 + 0.02 * k, -0.027 - k * 0.001, 0.14 + k * 0.14, 0.18 + 0.03 * (k % 3), 0.003, 0.2, 0.001)
    else:  # rings
        for k in range(4):
            cyl(colours[(seed + k) % 8] if k % 2 else "white", 0, -0.027 - k * 0.002, h * 0.5, 0.2 - k * 0.045, 0.003, turn=(math.pi / 2, 0, 0), sides=36)


def patio_chair():
    w, d = 0.6, 0.62
    legs_under(w, d, 0.36)
    for i in range(4):
        box(S["wood"], 0, -d / 2 + 0.08 + i * 0.14, 0.36, w, 0.11, 0.03, 0.008)
    cushion(S["cloth"], 0, -0.03, 0.385, w - 0.07, d - 0.12, 0.08, 0.3)
    backrest(w - 0.04, d / 2 - 0.1, 0.42, 0.42, 1)
    if S["arm"] != "none":
        for s in (-1, 1):
            box(S["wood"], s * (w / 2 - 0.01), 0, 0.6, 0.08, d - 0.06, 0.028, 0.01)
            box(S["wood"], s * (w / 2 - 0.01), -d / 2 + 0.09, 0.36, 0.045, 0.045, 0.24, 0.006)


def patio_table():
    legs_under(0.66, 0.66, 0.7)
    round_top = S["edge"] >= 0.01
    slab(S["top"], 0, 0, 0.7, 0.86, 0.86, 0.035, round_top)
    cyl(S["metal"], 0, 0, 0.73, 0.022, 1.45, sides=10)
    sides = {"square": 4, "block": 4, "slim": 6, "farm": 8, "trestle": 4, "blade": 4}.get(S["legs"], 10)
    lathe(S["cloth"], 0, 0, 1.92, [(1.0, 0), (0.55, 0.22), (0.03, 0.34)], sides, False, False)
    lathe(S["cloth2"], 0, 0, 1.86, [(1.02, 0), (1.0, 0.07)], sides, False, False)


def garden_box():
    w, d = 1.1, 0.42
    legs_under(w, d, 0.12)
    body = S["wood"]
    box(body, 0, 0, 0.12, w, d, 0.3, min(S["edge"], 0.03))
    front_panel(-w / 4, -d / 2 - 0.006, 0.14, w / 2 - 0.05, 0.25, body, False)
    front_panel(w / 4, -d / 2 - 0.006, 0.14, w / 2 - 0.05, 0.25, body, False)
    box("soil", 0, 0, 0.42, w - 0.08, d - 0.08, 0.015, 0.002)
    seed = [c[0] for c in COLLECTIONS].index(S["key"])
    for i in range(9):
        x = -w / 2 + 0.12 + i * (w - 0.24) / 8
        leaves(x, random.uniform(-0.06, 0.06), 0.5, 0.09, 36, 0.055, "leaf2" if i % 2 else "leaf")
        ball(["blossom", "yellow", "white", "autumn", "pink", "red"][(seed + i // 2) % 6], x, random.uniform(-0.08, 0.08), 0.6, 0.032)


def garden_lantern():
    lamp_base(0.62)
    shade_at(0, 0, 0.6, 0.11)


def cells(w, d):
    return (max(1, math.ceil(w / 0.4 - 0.15)), max(1, math.ceil(d / 0.4 - 0.15)))


# key, what it is called, category, width, depth, price, builder, arguments, extra settings
PIECES = [
    ("sofa", "sofa", "Furniture", 2.0, 0.95, 620, sofa, (2.0, 3), dict(sound=FABRIC, tags=["living_room"])),
    ("loveseat", "loveseat", "Furniture", 1.5, 0.95, 480, sofa, (1.5, 2), dict(sound=FABRIC, tags=["living_room"])),
    ("armchair", "armchair", "Furniture", 0.95, 0.95, 310, sofa, (0.95, 1), dict(sound=FABRIC, tags=["living_room"])),
    ("chaise", "chaise", "Furniture", 0.85, 1.65, 420, chaise, (), dict(sound=FABRIC, tags=["living_room"])),
    ("ottoman", "ottoman", "Furniture", 0.6, 0.6, 120, ottoman, (0.6, 0.6), dict(sound=FABRIC)),
    ("bench", "bench", "Furniture", 1.25, 0.42, 160, bench, (), dict()),
    ("coffee_table", "coffee table", "Furniture", 1.1, 0.65, 180, coffee_table, (), dict(tags=["living_room"])),
    ("side_table", "side table", "Furniture", 0.46, 0.46, 90, side_table, (), dict(surfaces=[top(0.55, 0.34, 0.34)])),
    ("console", "console table", "Furniture", 1.3, 0.38, 210, console_table, (), dict(surfaces=[top(0.82, 1.2, 0.3)])),
    ("sideboard", "sideboard", "Furniture", 1.6, 0.45, 390, storage, (1.6, 0.45, 0.78, 3, 1, 0.0, True), dict(surfaces=[top(0.83, 1.5, 0.38)])),
    ("media", "media unit", "Furniture", 1.8, 0.42, 340, storage, (1.8, 0.42, 0.52, 4, 1, 0.0, True, 0.14), dict(tags=["living_room"], surfaces=[top(0.57, 1.7, 0.34)])),
    ("cabinet", "display cabinet", "Furniture", 0.95, 0.4, 430, storage, (0.95, 0.4, 1.8, 2, 1, 0.55), dict()),
    ("bookcase", "bookcase", "Furniture", 1.1, 0.36, 290, bookcase, (1.1, 1.9), dict()),
    ("shelving", "low shelves", "Furniture", 1.2, 0.36, 180, bookcase, (1.2, 0.86), dict(surfaces=[top(0.9, 1.1, 0.3)])),
    ("dining_table", "dining table", "Furniture", 1.8, 0.95, 440, dining_table, (1.8, 0.95), dict(tags=["dining_room"], surfaces=[top(0.76, 1.65, 0.8)])),
    ("round_table", "round table", "Furniture", 1.1, 1.1, 300, dining_table, (1.1, 1.1, True), dict(tags=["dining_room"], surfaces=[top(0.76, 0.8, 0.8)])),
    ("dining_chair", "dining chair", "Furniture", 0.5, 0.52, 110, dining_chair, (), dict(tags=["dining_room"])),
    ("desk", "desk", "Furniture", 1.45, 0.66, 290, desk, (), dict(tags=["office"], surfaces=[top(0.76, 1.3, 0.55)])),
    ("office_chair", "desk chair", "Furniture", 0.62, 0.62, 170, office_chair, (), dict(sound=FABRIC, tags=["office"])),
    ("coat_rack", "coat stand", "Decor", 0.46, 0.46, 80, coat_rack, (), dict()),
    ("divider", "folding screen", "Decor", 1.4, 0.4, 190, divider, (), dict()),
    ("bed_double", "double bed", "Bedroom", 1.65, 2.2, 640, bed, (1.65, 2.15), dict(sound=FABRIC, tags=["bedroom"], surfaces=[top(0.55, 1.3, 1.2, 0.3)])),
    ("bed_single", "single bed", "Bedroom", 1.05, 2.2, 390, bed, (1.05, 2.15), dict(sound=FABRIC, tags=["bedroom"], surfaces=[top(0.55, 0.8, 1.2, 0.3)])),
    ("nightstand", "nightstand", "Bedroom", 0.52, 0.44, 110, storage, (0.52, 0.42, 0.55, 1, 2, 0.0, True), dict(tags=["bedroom"], surfaces=[top(0.6, 0.44, 0.34)])),
    ("dresser", "chest of drawers", "Bedroom", 1.15, 0.48, 360, storage, (1.15, 0.48, 0.9, 2, 3, 0.0, True), dict(tags=["bedroom"], surfaces=[top(0.95, 1.05, 0.4)])),
    ("tallboy", "tall chest", "Bedroom", 0.66, 0.46, 320, storage, (0.66, 0.46, 1.3, 1, 5, 0.0, True), dict(tags=["bedroom"], surfaces=[top(1.35, 0.58, 0.38)])),
    ("wardrobe", "wardrobe", "Bedroom", 1.25, 0.62, 520, wardrobe, (), dict(tags=["bedroom"])),
    ("blanket_chest", "blanket chest", "Bedroom", 1.1, 0.48, 180, blanket_chest, (), dict(tags=["bedroom"])),
    ("dressing_table", "dressing table", "Bedroom", 1.05, 0.48, 330, dressing_table, (), dict(tags=["bedroom"])),
    ("counter", "kitchen counter", "Kitchen", 0.8, 0.65, 260, counter, (0.8,), dict(tags=["kitchen"], surfaces=[top(0.91, 0.72, 0.5)])),
    ("sink", "kitchen sink", "Kitchen", 0.8, 0.65, 320, counter, (0.8, True), dict(tags=["kitchen"])),
    ("range", "cooker", "Kitchen", 0.8, 0.65, 520, counter, (0.8, False, True), dict(sound=METAL, tags=["kitchen"])),
    ("island", "kitchen island", "Kitchen", 1.55, 0.88, 560, kitchen_island, (), dict(tags=["kitchen"], surfaces=[top(0.95, 1.4, 0.7)])),
    ("pantry", "pantry cupboard", "Kitchen", 0.82, 0.62, 380, pantry, (), dict(tags=["kitchen"])),
    ("upper", "wall cupboard", "Kitchen", 0.9, 0.36, 190, wall_cabinet, (), dict(place=WALL, mount=1.45, tags=["kitchen"])),
    ("hood", "range hood", "Kitchen", 0.8, 0.48, 230, range_hood, (), dict(place=WALL, mount=1.65, sound=METAL, tags=["kitchen"])),
    ("bar_stool", "bar stool", "Kitchen", 0.42, 0.42, 100, bar_stool, (), dict()),
    ("vanity", "washstand", "Bathroom", 0.95, 0.52, 360, vanity_unit, (), dict(sound=CERAMIC, tags=["bathroom"])),
    ("bath_cabinet", "linen cupboard", "Bathroom", 0.6, 0.36, 210, bath_cabinet, (), dict(tags=["bathroom"])),
    ("towel_stand", "towel stand", "Bathroom", 0.62, 0.3, 70, towel_stand, (), dict(sound=FABRIC, tags=["bathroom"])),
    ("mirror", "mirror", "Bathroom", 0.62, 0.1, 110, mirror_piece, (), dict(place=WALL, mount=1.05, sound=CERAMIC)),
    ("floor_lamp", "floor lamp", "Lighting", 0.4, 0.4, 130, floor_lamp, (), dict(sound=METAL, light=(1.6, (0, 1.45, 0)))),
    ("table_lamp", "table lamp", "Lighting", 0.3, 0.3, 70, table_lamp, (), dict(place=SURFACE, sound=CERAMIC, light=(0.9, (0, 0.38, 0)))),
    ("pendant", "pendant light", "Lighting", 0.5, 0.5, 120, pendant, (), dict(place=CEILING, mount=2.03, sound=METAL, light=(2.0, (0, 0.12, 0)))),
    ("chandelier", "chandelier", "Lighting", 0.85, 0.85, 360, chandelier, (), dict(place=CEILING, mount=2.03, sound=METAL, light=(2.6, (0, 0.24, 0)))),
    ("sconce", "wall light", "Lighting", 0.3, 0.2, 80, wall_sconce, (), dict(place=WALL, mount=1.6, sound=METAL, light=(0.9, (0, 0.18, 0.12)))),
    ("rug", "rug", "Decor", 2.4, 1.7, 150, rug, (2.3, 1.6), dict(flat=True, sound=FABRIC)),
    ("runner", "hall runner", "Decor", 2.4, 0.8, 80, rug, (2.4, 0.75), dict(flat=True, sound=FABRIC)),
    ("clock", "wall clock", "Decor", 0.5, 0.1, 60, wall_clock, (), dict(place=WALL, mount=1.55)),
    ("wall_shelf", "wall shelves", "Decor", 0.95, 0.22, 90, wall_shelf, (), dict(place=WALL, mount=1.25)),
    ("picture", "picture", "Decor", 0.66, 0.08, 70, picture, (), dict(place=WALL, mount=1.15)),
    ("vases", "vases", "Small props", 0.3, 0.3, 45, vase_group, (), dict(place=SURFACE, sound=CERAMIC)),
    ("plant", "planter", "Plants", 0.45, 0.45, 75, planter, (), dict(sound=CERAMIC, outdoor=True)),
    ("patio_chair", "garden chair", "Outdoor", 0.66, 0.66, 130, patio_chair, (), dict(outdoor=True)),
    ("patio_table", "parasol table", "Outdoor", 1.0, 1.0, 240, patio_table, (), dict(outdoor=True)),
    ("garden_box", "flower box", "Garden", 1.1, 0.45, 90, garden_box, (), dict(outdoor=True)),
    ("garden_lantern", "garden lantern", "Garden", 0.3, 0.3, 85, garden_lantern, (), dict(outdoor=True, sound=METAL, light=(0.9, (0, 0.7, 0)))),
]

# The player level each collection opens at.
LEVELS = dict(lookout=2, lakeside=3, bubble=4, scandi=6, farmhouse=8, shaker=10, coastal=12,
              timber=14, midcentury=16, seventies=18, japandi=20, foundry=22, atelier=25,
              colonial=28, riviera=31, loft=34, parlour=37, paris=40, gatsby=44, glamour=48)

# Grander collections cost more.
PRICES = dict(lookout=0.9, lakeside=1.0, midcentury=1.15, scandi=1.0, farmhouse=1.05, foundry=1.2,
              gatsby=1.7, japandi=1.25, shaker=1.1, atelier=1.35, coastal=1.1, parlour=1.6,
              seventies=1.15, loft=1.45, glamour=1.8, timber=0.95, bubble=1.0, colonial=1.3,
              riviera=1.4, paris=1.65)


def styled(entry, builder, args):
    """Sets the collection, then builds the piece."""
    pick(entry)
    random.seed(sum(map(ord, entry[0] + builder.__name__)))
    builder(*args)


def catalog():
    made = []
    for entry in COLLECTIONS:
        for key, noun, category, w, d, price, builder, args, extra in PIECES:
            made.append(item("%s_%s" % (entry[0], key), "%s %s" % (entry[1], noun), category, cells(w, d),
                             int(round(price * PRICES[entry[0]] / 5) * 5), styled, (entry, builder, args),
                             collection=entry[1], level=LEVELS[entry[0]], **extra))
    return made
