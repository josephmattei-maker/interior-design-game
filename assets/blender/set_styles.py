# Matching furniture sets: five looks, each with a sofa, armchair, coffee table, storage, bed, floor
# lamp and dining chair. Every piece follows a real furniture classic, redrawn in the game's style,
# and each has its own construction and silhouette. Colours are natural; players recolour as they like.
# Pieces of one set placed in one room earn a style bonus (FurnitureSets).
import math

from kit import *

C, L = "Furniture", "Lighting"
LIV, BED = ["living_room"], ["bedroom"]


def pad(mat, x, y, z, w, d, h, puff=0.25, tilt=0.0, lean=0.0, spin=0.0):
    """A cushion; tilt leans its top back (degrees), lean tips it sideways, spin turns it."""
    cushion(mat, x, y, z, w, d, h, puff, (math.radians(-tilt), math.radians(lean), math.radians(spin)))


def rod(mat, a, b, r, sides=10):
    tube(mat, [a, b], r, sides)


def circle(x, y, z, r, upright=False, steps=28):
    """Points round a ring, flat or standing in the x-z plane."""
    turns = [math.tau * i / steps for i in range(steps + 1)]
    if upright:
        return [(x + math.cos(a) * r, y, z + math.sin(a) * r) for a in turns]
    return [(x + math.cos(a) * r, y + math.sin(a) * r, z) for a in turns]


def band(mat, rx, ry, start, end, low, high, thick, cy=0.0, steps=28):
    """A curved upright wall round (0, cy), angles in plan with 90 at the back. high(t) gives the
    height of its top edge, t running 0 to 1 along the wall."""
    verts, faces = [], []
    for i in range(steps + 1):
        t = i / steps
        a = math.radians(start + (end - start) * t)
        for grow, z in ((0.0, low), (thick, low), (thick, high(t)), (0.0, high(t))):
            verts.append(((rx + grow) * math.cos(a), cy + (ry + grow) * math.sin(a), z))
    for i in range(steps):
        for k in range(4):
            p, q = i * 4 + k, i * 4 + (k + 1) % 4
            faces.append((p, p + 4, q + 4, q))
    faces.append((0, 1, 2, 3))
    faces.append(tuple(steps * 4 + k for k in (3, 2, 1, 0)))
    mesh_part(mat, verts, faces, False)


def smoothed(values, parts=5):
    """More points along a list of numbers, on a soft curve through the ones given."""
    out = []
    for i in range(len(values) - 1):
        a, b, c, d = (values[max(i - 1, 0)], values[i], values[i + 1], values[min(i + 2, len(values) - 1)])
        for k in range(parts):
            t = k / parts
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [values[-1]]


def sheet(mat, profile, width, thick, x=0.0, waist=None):
    """A bent panel: a side view as (y, z) points, widened across x. waist scales each point."""
    profile = list(zip(smoothed([p[0] for p in profile]), smoothed([p[1] for p in profile])))
    waist = smoothed(waist) if waist else None
    verts, faces = [], []
    for n, (y, z) in enumerate(profile):
        a, b = profile[max(n - 1, 0)], profile[min(n + 1, len(profile) - 1)]
        ty, tz = b[0] - a[0], b[1] - a[1]
        length = math.hypot(ty, tz) or 1.0
        ny, nz = -tz / length * thick / 2, ty / length * thick / 2
        half = width / 2 * (waist[n] if waist else 1.0)
        verts += [(x - half, y - ny, z - nz), (x + half, y - ny, z - nz),
                  (x + half, y + ny, z + nz), (x - half, y + ny, z + nz)]
    for i in range(len(profile) - 1):
        for k in range(4):
            p, q = i * 4 + k, i * 4 + (k + 1) % 4
            faces.append((p, q, q + 4, p + 4))
    faces.append((3, 2, 1, 0))
    faces.append(tuple((len(profile) - 1) * 4 + k for k in range(4)))
    mesh_part(mat, verts, faces, False)


def slab(mat, outline, z, thick):
    """A flat top of any outline, given as (x, y) points going round."""
    n = len(outline)
    verts = [(x, y, z) for x, y in outline] + [(x, y, z + thick) for x, y in outline]
    faces = [tuple(reversed(range(n))), tuple(range(n, n * 2))]
    faces += [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    mesh_part(mat, verts, faces, False)


def bedding(w, d, z, blanket, pillows="white", fold="white"):
    """Mattress, duvet, two pillows and a folded throw on a frame whose deck is at z."""
    pad("white", 0, -0.02, z, w - 0.08, d - 0.14, 0.2, 0.05)
    pad(fold, 0, -0.27, z + 0.09, w - 0.02, d - 0.62, 0.15, 0.08)
    for s in (-1, 1):
        pad(pillows, s * w * 0.23, d / 2 - 0.33, z + 0.17, min(0.62, w / 2 - 0.1), 0.34, 0.15, 0.5, 12)
    pad(blanket, 0, -d / 2 + 0.42, z + 0.2, w + 0.03, 0.42, 0.07, 0.1)


# ---------------------------------------------------------------- mid-century (walnut, chrome)

def mc_sofa():
    """After Florence Knoll: a crisp tufted box on a slim steel frame."""
    w, d = 1.94, 0.86
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("chrome", sx * (w / 2 - 0.05), sy * (d / 2 - 0.05), 0, 0.035, 0.035, 0.2, 0.004)
    for sy in (-1, 1):
        box("chrome", 0, sy * (d / 2 - 0.05), 0.175, w - 0.06, 0.03, 0.025, 0.004)
    box("linen", 0, 0, 0.2, w, d, 0.12, 0.012)
    for s in (-1, 1):
        box("linen", s * (w / 2 - 0.07), 0, 0.32, 0.14, d, 0.36, 0.018)
    box("linen", 0, d / 2 - 0.07, 0.32, w - 0.28, 0.14, 0.36, 0.018)
    seat = (w - 0.28) / 3
    for i in range(3):
        x = -seat + seat * i
        pad("linen", x, -0.07, 0.32, seat - 0.008, d - 0.16, 0.13, 0.08)
        pad("linen", x, d / 2 - 0.19, 0.44, seat - 0.008, 0.13, 0.27, 0.1, 5)
        for bx in (-0.13, 0.13):
            for by in (-0.22, 0.08):
                ball("grey_cloth", x + bx, by, 0.455, 0.012, 0.012, 0.006)


def mc_armchair():
    """After the Eames lounge chair: tall moulded walnut shells, black leather, a swivel star base."""
    for i in range(5):
        a = math.tau * i / 5 + math.pi / 2
        end = (math.cos(a) * 0.36, math.sin(a) * 0.36 + 0.05, 0.035)
        rod("black", (0, 0.05, 0.13), end, 0.024)
        ball("chrome", end[0], end[1], 0.025, 0.03, 0.03, 0.022)
    cyl("chrome", 0, 0.05, 0.12, 0.035, 0.26)
    sheet("walnut", [(-0.36, 0.42), (-0.3, 0.37), (0.18, 0.36), (0.3, 0.42)], 0.74, 0.04)
    sheet("walnut", [(0.2, 0.42), (0.32, 0.62), (0.4, 0.86)], 0.72, 0.04, waist=[1.0, 0.98, 0.9])
    sheet("walnut", [(0.4, 0.91), (0.47, 1.11), (0.5, 1.33)], 0.62, 0.04, waist=[1.0, 1.0, 0.85])
    pad("leather_black", 0, -0.05, 0.39, 0.58, 0.56, 0.14, 0.4, 5)
    pad("leather_black", 0, 0.255, 0.52, 0.58, 0.13, 0.35, 0.4, 19)
    pad("leather_black", 0, 0.39, 0.94, 0.5, 0.12, 0.32, 0.4, 15)
    for s in (-1, 1):
        sheet("walnut", [(-0.28, 0.42), (-0.26, 0.62), (0.24, 0.68)], 0.05, 0.03, s * 0.36)
        pad("leather_black", s * 0.35, -0.01, 0.66, 0.12, 0.48, 0.09, 0.4)


def mc_coffee_table():
    """After Noguchi: a rounded triangle of glass on two interlocking curved legs."""
    outline = []
    for cx, cy, a0 in ((0.38, -0.13, -70), (-0.02, 0.2, 60), (-0.4, -0.12, 170)):
        for i in range(9):
            a = math.radians(a0 + i * 15)
            outline.append((cx + math.cos(a) * 0.17, cy + math.sin(a) * 0.17))
    slab("glass", outline, 0.4, 0.028)
    for turn, reach in ((0.35, 0.34), (2.75, 0.3)):
        ux, uy = math.cos(turn), math.sin(turn)
        tube("ebony", [(ux * reach, uy * reach, 0.04), (ux * reach * 0.6, uy * reach * 0.6, 0.06),
                       (ux * 0.06, uy * 0.06, 0.14), (0, 0, 0.27), (-ux * 0.08, -uy * 0.08, 0.4)], 0.042, 12)


def mc_credenza():
    """After the Danish teak sideboard: a low case with a slatted sliding door and open drawers."""
    w, d = 1.58, 0.42
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (w / 2 - 0.12), sy * (d / 2 - 0.08)
            tube("walnut", [(x, y, 0.22), (x + sx * 0.05, y + sy * 0.02, 0.0)], 0.022)
    box("walnut", 0, 0, 0.22, w, d, 0.52, 0.03)
    box("oak", 0, 0, 0.74, w, d, 0.025, 0.008)
    for i in range(19):
        box("oak", -w / 2 + 0.06 + i * 0.049, -d / 2 - 0.006, 0.27, 0.028, 0.02, 0.43, 0.006)
    for r in range(3):
        z = 0.27 + r * 0.147
        box("walnut", 0.47, -d / 2 - 0.004, z, 0.56, 0.02, 0.132, 0.006)
        box("brass", 0.47, -d / 2 - 0.022, z + 0.085, 0.2, 0.016, 0.018, 0.006)


def mc_bed():
    """After the Nelson Thin Edge bed: a slim walnut frame with a leaning cane headboard."""
    w, d = 1.6, 2.15
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (w / 2 - 0.1), sy * (d / 2 - 0.14)
            tube("chrome", [(x, y, 0.26), (x + sx * 0.05, y + sy * 0.05, 0.0)], 0.014)
    box("walnut", 0, 0, 0.26, w, d, 0.07, 0.02)
    bedding(w, d, 0.32, "linen", "white", "cream")
    sheet("wicker", [(d / 2 - 0.03, 0.46), (d / 2 + 0.07, 0.94)], w - 0.14, 0.02)
    y_top = d / 2 + 0.072
    rod("walnut", (-w / 2 + 0.05, y_top, 0.95), (w / 2 - 0.05, y_top, 0.95), 0.028)
    rod("walnut", (-w / 2 + 0.07, d / 2 - 0.03, 0.46), (w / 2 - 0.07, d / 2 - 0.03, 0.46), 0.02)
    for s in (-1, 1):
        rod("walnut", (s * (w / 2 - 0.07), d / 2 - 0.05, 0.26), (s * (w / 2 - 0.07), y_top, 0.95), 0.026)


def mc_floor_lamp():
    """After the Grossman Grasshopper: a leaning black tripod with a tipped cone shade."""
    for foot in ((-0.16, -0.1, 0), (0.16, -0.1, 0)):
        rod("black", foot, (0, 0.02, 0.86), 0.011)
    rod("black", (0, 0.18, 0), (0, 0.1, 1.24), 0.012)
    rod("black", (0, 0.02, 0.86), (0, 0.1, 1.0), 0.012)
    rod("black", (0, 0.1, 1.24), (0, -0.01, 1.32), 0.012)
    lathe("black", 0, -0.01, 1.14, [(0.16, 0.0), (0.13, 0.05), (0.07, 0.13), (0.035, 0.2)], 24)
    ball("bulb", 0, -0.01, 1.155, 0.07, 0.07, 0.035)


def mc_dining_chair():
    """After the Eames shell side chair: one moulded seat on splayed dowel legs."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            rod("oak", (sx * 0.1, sy * 0.1, 0.43), (sx * 0.21, sy * 0.2, 0.0), 0.016)
        rod("black", (sx * 0.17, -0.16, 0.13), (sx * -0.13, 0.12, 0.34), 0.005)
    sheet("white", [(-0.22, 0.43), (-0.17, 0.465), (-0.02, 0.45), (0.12, 0.47), (0.19, 0.56),
                    (0.215, 0.72), (0.24, 0.82)], 0.44, 0.022,
          waist=[0.86, 1.0, 1.04, 0.92, 0.7, 0.9, 0.74])


# ---------------------------------------------------------------- nordic (oak, pale cloth, paper cord)

def sc_sofa():
    """After Finn Juhl's Poet sofa: a rounded, hugging shell on tapered oak legs."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube("oak", [(sx * 0.68, sy * 0.24 + 0.03, 0.24), (sx * 0.78, sy * 0.31 + 0.03, 0.0)], 0.026)
    pad("cream", 0, -0.03, 0.21, 1.72, 0.78, 0.2, 0.15)
    for s in (-1, 1):
        pad("cream", s * 0.4, -0.09, 0.36, 0.8, 0.64, 0.14, 0.4)
        pad("cream", s * 0.36, 0.3, 0.45, 0.82, 0.2, 0.46, 0.5, 10, s * -5, s * -6)
        pad("cream", s * 0.86, 0.02, 0.27, 0.2, 0.74, 0.36, 0.5, 0, s * 7)
        ball("cream", s * 0.87, -0.31, 0.57, 0.11, 0.09, 0.08)
        ball("oak", s * 0.3, 0.195, 0.66, 0.022, 0.012, 0.022)


def sc_armchair():
    """After Wegner's cord-woven lounge chair: an open oak frame with a woven seat and back."""
    for s in (-1, 1):
        rod("oak", (s * 0.35, -0.33, 0.0), (s * 0.34, -0.3, 0.58), 0.027)
        tube("oak", [(s * 0.33, 0.44, 0.0), (s * 0.33, 0.26, 0.34), (s * 0.31, 0.3, 0.6),
                     (s * 0.27, 0.42, 0.9)], 0.028)
        tube("oak", [(s * 0.37, -0.38, 0.575), (s * 0.375, -0.12, 0.605), (s * 0.34, 0.3, 0.6)], 0.033)
        rod("oak", (s * 0.33, -0.3, 0.3), (s * 0.33, 0.29, 0.27), 0.02)
    sheet("wicker", [(-0.31, 0.335), (-0.05, 0.305), (0.24, 0.285)], 0.64, 0.035)
    rod("oak", (-0.34, -0.31, 0.32), (0.34, -0.31, 0.32), 0.025)
    sheet("wicker", [(0.27, 0.36), (0.34, 0.62), (0.42, 0.86)], 0.54, 0.035)
    rod("oak", (-0.29, 0.425, 0.89), (0.29, 0.425, 0.89), 0.028)
    pad("cream", 0, 0.29, 0.66, 0.4, 0.1, 0.17, 0.6, 16)


def sc_coffee_table():
    """A round oak top with a soft edge on three turned legs."""
    lathe("oak", 0, 0, 0.36, [(0.36, 0.0), (0.39, 0.018), (0.395, 0.035), (0.38, 0.046)], 40)
    for i in range(3):
        a = math.tau * i / 3 + 0.5
        x, y = math.cos(a), math.sin(a)
        tube("oak", [(x * 0.31, y * 0.31, 0.0), (x * 0.22, y * 0.22, 0.37)], 0.032)
        rod("oak", (x * 0.265, y * 0.265, 0.17), (0, 0, 0.17), 0.015)
    lathe("ceramic", 0.14, -0.08, 0.406, [(0.04, 0), (0.07, 0.03), (0.05, 0.09), (0.022, 0.12), (0.028, 0.14)])


def sc_shelf():
    """After String shelving: thin white wire ladders carrying oak shelves and a cabinet."""
    w, d, h = 1.16, 0.32, 1.6
    for x in (-w / 2 + 0.02, 0.06, w / 2 - 0.02):
        for y in (-d / 2 + 0.02, d / 2 - 0.02):
            rod("white", (x, y, 0.0), (x, y, h), 0.009)
        for i in range(9):
            z = 0.12 + i * 0.18
            rod("white", (x, -d / 2 + 0.02, z), (x, d / 2 - 0.02, z), 0.007)
    for z, x0, x1 in ((0.3, -w / 2, 0.06), (0.66, -w / 2, w / 2), (1.02, -w / 2, 0.06),
                      (1.2, 0.06, w / 2), (1.38, -w / 2, 0.06)):
        box("oak", (x0 + x1) / 2, 0, z, x1 - x0, d, 0.025, 0.006)
    box("oak", 0.32, 0, 0.2, 0.52, d, 0.34, 0.01)
    for s in (-1, 1):
        box("white", 0.32 + s * 0.128, -d / 2 - 0.004, 0.22, 0.246, 0.014, 0.3, 0.004)
    for i, mat in enumerate(("linen", "white", "grey_cloth", "cream", "walnut")):
        box(mat, -0.5 + i * 0.045, 0, 0.685, 0.038, 0.2, 0.22 - (i % 3) * 0.025, 0.004)
    lathe("ceramic", 0.34, 0, 0.685, [(0.05, 0), (0.09, 0.07), (0.05, 0.16), (0.03, 0.2)])
    lathe("terracotta", -0.26, 0, 1.045, [(0.05, 0), (0.07, 0.1)])


def sc_bed():
    """A low oak platform with a ledge all round and a tall rounded-slat headboard."""
    w, d = 1.6, 2.2
    box("oak", 0, 0, 0.06, w - 0.3, d - 0.3, 0.1, 0.01)
    box("oak", 0, 0, 0.16, w, d, 0.11, 0.035)
    bedding(w - 0.12, d - 0.12, 0.26, "grey_cloth", "white", "cream")
    for i in range(15):
        x = -0.77 + i * 0.11
        tall = 0.72 + 0.14 * math.cos(x / 0.77 * math.pi / 2)
        rod("oak", (x, d / 2 - 0.02, 0.2), (x, d / 2 - 0.02, 0.2 + tall), 0.038)
        ball("oak", x, d / 2 - 0.02, 0.2 + tall, 0.038)


def sc_floor_lamp():
    """After Noguchi's Akari lanterns: a ribbed paper globe on wire legs."""
    profile = [(0.07, 0.0), (0.14, 0.05), (0.19, 0.14), (0.2, 0.26), (0.18, 0.38), (0.13, 0.46), (0.07, 0.5)]
    lathe("shade", 0, 0, 0.82, profile, 32)
    for radius, height in profile[1:-1]:
        tube("paper", circle(0, 0, 0.82 + height, radius + 0.003, steps=24), 0.004, 6)
    for i in range(3):
        x, y = math.cos(math.tau * i / 3), math.sin(math.tau * i / 3)
        rod("black", (x * 0.19, y * 0.19, 0.0), (x * 0.05, y * 0.05, 0.83), 0.008)


def sc_dining_chair():
    """After the Wishbone chair: a bent oak rail, a Y splat and a paper cord seat."""
    for s in (-1, 1):
        rod("oak", (s * 0.19, -0.19, 0.0), (s * 0.19, -0.18, 0.45), 0.02)
        tube("oak", [(s * 0.2, 0.22, 0.0), (s * 0.18, 0.18, 0.44), (s * 0.23, 0.12, 0.7)], 0.02)
        rod("oak", (s * 0.19, -0.17, 0.3), (s * 0.185, 0.18, 0.3), 0.012)
        rod("oak", (s * 0.19, -0.18, 0.43), (s * 0.18, 0.18, 0.43), 0.018)
    for y in (-0.18, 0.18):
        rod("oak", (-0.19, y, 0.43), (0.19, y, 0.43), 0.018)
    box("wicker", 0, 0, 0.425, 0.36, 0.34, 0.035, 0.015)
    rail = [(math.cos(a) * 0.25, 0.04 + math.sin(a) * 0.19, 0.76 - 0.06 * (1 - math.sin(a)))
            for a in [math.radians(-12 + i * 204 / 20) for i in range(21)]]
    tube("oak", rail, 0.024)
    rod("oak", (0, 0.185, 0.43), (0, 0.215, 0.6), 0.018)
    for s in (-1, 1):
        rod("oak", (0, 0.215, 0.59), (s * 0.06, 0.228, 0.755), 0.015)


# ---------------------------------------------------------------- loft (leather, iron, bare steel)

def ind_sofa():
    """After the LC2: deep leather cubes held inside an outside frame of chrome tube."""
    w, d = 1.9, 0.82
    for sx in (-1, 1):
        for sy in (-1, 1):
            rod("chrome", (sx * w / 2, sy * d / 2, 0.0), (sx * w / 2, sy * d / 2, 0.6), 0.024)
        rod("chrome", (sx * w / 2, -d / 2, 0.6), (sx * w / 2, d / 2, 0.6), 0.024)
        rod("chrome", (sx * w / 2, -d / 2, 0.17), (sx * w / 2, d / 2, 0.17), 0.024)
    for z in (0.17, 0.6):
        rod("chrome", (-w / 2, d / 2, z), (w / 2, d / 2, z), 0.024)
    rod("chrome", (-w / 2, -d / 2, 0.17), (w / 2, -d / 2, 0.17), 0.024)
    for s in (-1, 1):
        pad("leather_black", s * (w / 2 - 0.13), -0.01, 0.19, 0.22, d - 0.07, 0.5, 0.12)
    inner = (w - 0.48) / 3
    for i in range(3):
        x = -inner + inner * i
        pad("leather_black", x, -0.08, 0.19, inner - 0.006, d - 0.2, 0.17, 0.12)
        pad("leather_black", x, -0.08, 0.36, inner - 0.006, d - 0.2, 0.15, 0.3)
        pad("leather_black", x, d / 2 - 0.14, 0.36, inner - 0.006, 0.22, 0.38, 0.25, 4)


def ind_armchair():
    """After the butterfly chair: a tan leather sling hung from a bent iron frame."""
    n = 14
    front, seat, back = (-0.34, 0.55), (0.0, 0.26), (0.38, 0.94)
    verts, faces = [], []
    for j in range(n + 1):
        t = j / n
        y, z = [(1 - t) ** 2 * front[k] + 2 * t * (1 - t) * seat[k] + t * t * back[k] for k in (0, 1)]
        for i in range(n + 1):
            u = i / n * 2 - 1
            wide = 0.36 - 0.09 * math.sin(math.pi * t)
            verts.append((u * wide, y, z + 0.1 * u * u * math.sin(math.pi * t) - 0.06 * (1 - u * u) * t ** 3))
    for j in range(n):
        for i in range(n):
            a = j * (n + 1) + i
            faces.append((a, a + 1, a + n + 2, a + n + 1))
    mesh_part("leather_tan", verts, faces)
    mesh_part("leather_tan", [(x, y, z - 0.015) for x, y, z in verts], [tuple(reversed(f)) for f in faces])
    for s in (-1, 1):
        tube("black", [(s * 0.37, 0.39, 0.95), (s * 0.05, 0.02, 0.36), (-s * 0.32, -0.34, 0.012)], 0.013)
        tube("black", [(s * 0.37, -0.35, 0.56), (s * 0.04, -0.01, 0.34), (-s * 0.32, 0.34, 0.012)], 0.013)
    for y in (-0.34, 0.34):
        rod("black", (-0.32, y, 0.012), (0.32, y, 0.012), 0.013)


def ind_coffee_table():
    """After the factory cart: thick planks, iron bands and four spoked wheels."""
    w, d = 1.1, 0.62
    for i in range(4):
        box("pine", 0, -d / 2 + d / 8 + i * d / 4, 0.3, w, d / 4 - 0.012, 0.09, 0.006)
    for s in (-1, 1):
        box("black", s * (w / 2 - 0.07), 0, 0.292, 0.07, d + 0.012, 0.106, 0.004)
        for y in (-0.22, -0.08, 0.08, 0.22):
            ball("steel", s * (w / 2 - 0.07), y, 0.399, 0.014, 0.014, 0.008)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y, r = sx * 0.34, sy * (d / 2 + 0.02), 0.15
            tube("black", circle(x, y, r + 0.018, r, True, 24), 0.018)
            for k in range(3):
                a = math.pi * k / 3
                rod("black", (x - math.cos(a) * r, y, r + 0.018 - math.sin(a) * r),
                    (x + math.cos(a) * r, y, r + 0.018 + math.sin(a) * r), 0.008, 8)
            rod("black", (x, sy * 0.24, 0.3), (x, y, r + 0.018), 0.016)


def ind_shelf():
    """A steel works locker: three vented doors on short feet."""
    w, d = 1.14, 0.4
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube("black", [(sx * 0.5, sy * 0.14, 0.14), (sx * 0.53, sy * 0.16, 0.0)], 0.016)
    box("steel", 0, 0, 0.14, w, d, 1.56, 0.012)
    box("black", 0, 0, 1.7, w + 0.03, d + 0.03, 0.03, 0.006)
    for i in range(3):
        x = -0.372 + i * 0.372
        box("steel", x, -d / 2 - 0.006, 0.18, 0.35, 0.016, 1.48, 0.008)
        for k in range(4):
            for z in (1.46, 0.28):
                box("black", x, -d / 2 - 0.015, z + k * 0.035, 0.18, 0.006, 0.012, 0.002)
        box("brass", x, -d / 2 - 0.016, 1.33, 0.1, 0.006, 0.055, 0.002)
        box("black", x + 0.12, -d / 2 - 0.028, 0.86, 0.025, 0.03, 0.13, 0.008)


def ind_bed():
    """After the iron hospital bed: hooped pipe head and foot rails with straight spindles."""
    w, d = 1.56, 2.14
    for y, tall in ((d / 2, 1.15), (-d / 2, 0.72)):
        hoop = [(-w / 2, y, 0.0), (-w / 2, y, tall - 0.14)]
        hoop += [(-w / 2 + 0.14 - math.cos(a) * 0.14, y, tall - 0.14 + math.sin(a) * 0.14)
                 for a in [math.radians(i * 15) for i in range(1, 7)]]
        hoop += [(w / 2 - 0.14 + math.sin(a) * 0.14, y, tall - 0.14 + math.cos(a) * 0.14)
                 for a in [math.radians(i * 15) for i in range(0, 7)]]
        hoop.append((w / 2, y, 0.0))
        tube("black", hoop, 0.028)
        rod("black", (-w / 2, y, 0.36), (w / 2, y, 0.36), 0.018)
        for i in range(1, 8):
            x = -w / 2 + i * w / 8
            rod("black", (x, y, 0.36), (x, y, tall), 0.011)
            ball("brass", x, y, (tall + 0.36) / 2, 0.024)
        for s in (-1, 1):
            ball("brass", s * w / 2, y, tall - 0.14, 0.042)
    for s in (-1, 1):
        rod("black", (s * w / 2, -d / 2, 0.3), (s * w / 2, d / 2, 0.3), 0.024)
    box("black", 0, 0, 0.27, w - 0.04, d - 0.04, 0.04, 0.004)
    bedding(w - 0.06, d - 0.04, 0.3, "leather_tan", "white", "linen")


def ind_floor_lamp():
    """A plain floor lamp in the loft finish: iron base and stem, brass collars, a linen drum shade."""
    lathe("black", 0, 0, 0, [(0.18, 0.0), (0.18, 0.025), (0.05, 0.045)], 32)
    rod("black", (0, 0, 0.04), (0, 0, 1.45), 0.016)
    for z in (0.05, 0.75, 1.27):
        cyl("brass", 0, 0, z, 0.028, 0.035)
    lathe("shade", 0, 0, 1.3, [(0.22, 0.0), (0.17, 0.3)], 40)
    for radius, z in ((0.222, 1.3), (0.172, 1.6)):
        tube("black", circle(0, 0, z, radius, steps=36), 0.008)
    ball("brass", 0, 0, 1.62, 0.022)


def ind_dining_chair():
    """After the Tolix cafe chair: pressed steel, flared legs and a hooped back."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube("steel", [(sx * 0.16, sy * 0.16, 0.45), (sx * 0.19, sy * 0.19, 0.2), (sx * 0.22, sy * 0.22, 0.0)],
                 0.023, 6)
        rod("steel", (sx * 0.19, -0.19, 0.19), (sx * 0.19, 0.19, 0.19), 0.01)
    rod("steel", (-0.19, 0, 0.19), (0.19, 0, 0.19), 0.01)
    box("steel", 0, 0, 0.43, 0.39, 0.39, 0.035, 0.015)
    box("steel", 0, 0, 0.462, 0.33, 0.33, 0.008, 0.004)
    hoop = [(-0.17, 0.17, 0.45), (-0.175, 0.205, 0.72)]
    hoop += [(-0.175 * math.cos(a), 0.205 + 0.02 * math.sin(a), 0.72 + 0.12 * math.sin(a))
             for a in [math.radians(i * 15) for i in range(1, 12)]]
    hoop += [(0.175, 0.205, 0.72), (0.17, 0.17, 0.45)]
    tube("steel", hoop, 0.019, 8)
    sheet("steel", [(0.185, 0.46), (0.21, 0.65), (0.225, 0.83)], 0.085, 0.012)


# ---------------------------------------------------------------- cabin (timber, rush, oatmeal cloth)

def log(a, b, r, mat="pine"):
    """A round timber with paler sawn ends."""
    rod(mat, a, b, r, 14)
    a, b = Vector(a), Vector(b)
    along = (b - a).normalized()
    for end, out in ((a, -along), (b, along)):
        rod("oak", tuple(end), tuple(end + out * 0.006), r * 0.78, 14)


def rus_sofa():
    """A lodge sofa: a frame of whole round logs with deep loose cushions."""
    w, d = 1.98, 0.94
    for s in (-1, 1):
        x = s * (w / 2 - 0.08)
        for sy, tall in ((-1, 0.66), (1, 0.94)):
            y = sy * (d / 2 - 0.08)
            log((x, y, 0.0), (x, y, tall), 0.072)
        log((x, -d / 2, 0.66), (x, d / 2 - 0.02, 0.66), 0.068)
        log((x, -d / 2 + 0.08, 0.44), (x, d / 2 - 0.08, 0.44), 0.036)
    log((-w / 2 + 0.08, -d / 2 + 0.08, 0.22), (w / 2 - 0.08, -d / 2 + 0.08, 0.22), 0.062)
    log((-w / 2 + 0.04, d / 2 - 0.08, 0.86), (w / 2 - 0.04, d / 2 - 0.08, 0.86), 0.062)
    log((-w / 2 + 0.08, d / 2 - 0.08, 0.3), (w / 2 - 0.08, d / 2 - 0.08, 0.3), 0.045)
    box("walnut", 0, 0, 0.2, w - 0.24, d - 0.2, 0.06, 0.006)
    for i in range(3):
        x = -0.55 + i * 0.55
        pad("linen", x, -0.07, 0.26, 0.54, 0.74, 0.21, 0.35)
        pad("linen", x, 0.25, 0.46, 0.53, 0.2, 0.42, 0.6, 11)
    for s in (-1, 1):
        pad("leather_tan", s * 0.62, 0.11, 0.48, 0.34, 0.13, 0.3, 0.9, 18, s * -12)


def rus_armchair():
    """After the Windsor rocker: curved runners, a spindle back and a seat pad."""
    for s in (-1, 1):
        tube("walnut", [(s * 0.3, y, 0.03 + 0.23 * y * y) for y in [-0.54 + i * 1.08 / 16 for i in range(17)]], 0.028)
        rod("pine", (s * 0.29, -0.24, 0.05), (s * 0.27, -0.21, 0.4), 0.025)
        rod("pine", (s * 0.29, 0.24, 0.05), (s * 0.27, 0.21, 0.4), 0.025)
        rod("pine", (s * 0.29, -0.23, 0.18), (s * 0.29, 0.23, 0.18), 0.015)
        rod("pine", (s * 0.29, 0.23, 0.4), (s * 0.27, 0.41, 1.12), 0.024)
        rod("pine", (s * 0.34, -0.24, 0.4), (s * 0.36, -0.25, 0.65), 0.02)
        rod("pine", (s * 0.34, 0.0, 0.4), (s * 0.36, -0.02, 0.65), 0.014)
        tube("walnut", [(s * 0.37, -0.33, 0.655), (s * 0.37, -0.1, 0.665), (s * 0.29, 0.29, 0.66)], 0.032)
    rod("pine", (-0.29, -0.23, 0.18), (0.29, -0.23, 0.18), 0.015)
    sheet("pine", [(-0.3, 0.41), (0.0, 0.395), (0.26, 0.41)], 0.66, 0.05)
    pad("linen", 0, -0.04, 0.42, 0.54, 0.46, 0.09, 0.5)
    for i in range(7):
        x = -0.2 + i * 0.4 / 6
        rod("pine", (x, 0.24, 0.42), (x * 0.95, 0.415, 1.1), 0.012)
    tube("walnut", [(x, 0.42 - 0.03 * (x / 0.3) ** 2, 1.14 - 0.03 * (x / 0.3) ** 2)
                    for x in [-0.3 + i * 0.05 for i in range(13)]], 0.047)


def rus_coffee_table():
    """A live-edge slab of one tree on two log rounds."""
    outline = []
    for i in range(36):
        a = math.tau * i / 36
        c, s = math.cos(a), math.sin(a)
        ripple = 1.0 + 0.05 * math.sin(a * 5 + 1) + 0.035 * math.sin(a * 11)
        outline.append((math.copysign(abs(c) ** 0.45, c) * 0.54 * (1.0 + 0.03 * math.sin(a * 7)),
                        math.copysign(abs(s) ** 0.6, s) * 0.29 * ripple))
    slab("bark", [(x * 1.025, y * 1.05) for x, y in outline], 0.34, 0.045)
    slab("oak", outline, 0.383, 0.042)
    for x in (-0.3, 0.3):
        cyl("bark", x, 0, 0, 0.15, 0.34, 0.135, sides=16)
    for r in (0.035, 0.07):
        tube("walnut", [(0.2 + (px - 0.2) * 1.6, py, pz) for px, py, pz in circle(0.2, 0, 0.425, r, steps=20)],
             0.003, 6)


def rus_hutch():
    """A farmhouse dresser: panelled doors below, an open plate rack and cornice above."""
    w, d = 1.14, 0.42
    for s in (-1, 1):
        box("walnut", s * (w / 2 - 0.08), 0, 0, 0.1, d - 0.06, 0.09, 0.02)
    box("pine", 0, 0, 0.09, w, d, 0.76, 0.012)
    for s in (-1, 1):
        x = s * 0.27
        box("pine", x, -d / 2 - 0.006, 0.14, 0.5, 0.02, 0.46, 0.008)
        box("oak", x, -d / 2 - 0.016, 0.2, 0.36, 0.014, 0.34, 0.012)
        ball("black", x - s * 0.19, -d / 2 - 0.035, 0.4, 0.022)
        box("pine", x, -d / 2 - 0.006, 0.65, 0.5, 0.02, 0.16, 0.008)
        ball("black", x, -d / 2 - 0.035, 0.73, 0.022)
    box("oak", 0, -0.01, 0.85, w + 0.05, d + 0.04, 0.045, 0.01)
    for s in (-1, 1):
        sheet("pine", [(0.02, 0.89), (0.06, 1.2), (0.06, 1.78)], 0.035, 0.24, s * (w / 2 - 0.035))
    for i in range(9):
        box("cream", -0.5 + i * 0.125, d / 2 - 0.035, 0.89, 0.118, 0.016, 0.9, 0.002)
    for z in (1.24, 1.54):
        box("pine", 0, 0.07, z, w - 0.06, 0.28, 0.03, 0.006)
        rod("oak", (-w / 2 + 0.05, -0.045, z + 0.075), (w / 2 - 0.05, -0.045, z + 0.075), 0.009)
        for x in (-0.33, 0.0, 0.33):
            rod("ceramic", (x, 0.15, z + 0.14), (x, 0.135, z + 0.138), 0.11, 24)
            rod("glaze_blue", (x, 0.135, z + 0.138), (x, 0.128, z + 0.137), 0.065, 24)
    box("oak", 0, 0.05, 1.78, w + 0.05, 0.36, 0.035, 0.006)
    box("oak", 0, 0.035, 1.815, w + 0.1, 0.4, 0.035, 0.012)
    lathe("glaze_green", 0.3, -0.04, 0.895, [(0.05, 0), (0.1, 0.08), (0.06, 0.17), (0.045, 0.2), (0.055, 0.22)])


def rus_bed():
    """A log cabin bed: fat posts, rails and short upright logs in the head and foot."""
    w, d = 1.62, 2.16
    for y, post, rail in ((d / 2 - 0.02, 1.25, 1.04), (-d / 2 + 0.02, 0.76, 0.6)):
        for s in (-1, 1):
            log((s * w / 2, y, 0.0), (s * w / 2, y, post), 0.085)
            ball("oak", s * w / 2, y, post, 0.07, 0.07, 0.05)
        log((-w / 2, y, rail), (w / 2, y, rail), 0.06)
        log((-w / 2, y, 0.34), (w / 2, y, 0.34), 0.055)
        for i in range(1, 7):
            x = -w / 2 + i * w / 7
            rod("pine", (x, y, 0.34), (x, y, rail), 0.032)
    for s in (-1, 1):
        log((s * w / 2, -d / 2, 0.31), (s * w / 2, d / 2, 0.31), 0.065)
    box("walnut", 0, 0, 0.24, w - 0.08, d - 0.08, 0.07, 0.004)
    bedding(w - 0.14, d - 0.12, 0.3, "leather_tan", "white", "linen")


def rus_floor_lamp():
    """A country floor lamp: a barley-twist oak column on a turned foot under a pleated shade."""
    lathe("walnut", 0, 0, 0, [(0.19, 0.0), (0.2, 0.03), (0.16, 0.055), (0.07, 0.075), (0.045, 0.12),
                              (0.065, 0.17), (0.035, 0.22)], 32)
    for k in range(2):
        twist = [(math.cos(a) * 0.022, math.sin(a) * 0.022, 0.21 + i * 0.9 / 60)
                 for i in range(61) for a in [math.pi * k + i / 60 * math.tau * 4]]
        tube("pine", twist, 0.022, 10)
    lathe("walnut", 0, 0, 1.1, [(0.045, 0.0), (0.062, 0.04), (0.03, 0.08), (0.018, 0.14), (0.015, 0.34)], 20)
    pleats = 36
    verts, faces = [], []
    for radius, z in ((0.25, 1.22), (0.205, 1.37), (0.13, 1.52)):
        for i in range(pleats * 2):
            a = math.pi * i / pleats
            r = radius * (1.0 if i % 2 else 0.91)
            verts.append((math.cos(a) * r, math.sin(a) * r, z))
    n = pleats * 2
    for ring in range(2):
        for i in range(n):
            a, b = ring * n + i, ring * n + (i + 1) % n
            faces.append((a, b, b + n, a + n))
    mesh_part("shade", verts, faces, False)
    mesh_part("shade", verts, [tuple(reversed(f)) for f in faces], False)
    ball("brass", 0, 0, 1.53, 0.026)


def rus_dining_chair():
    """After the Shaker ladderback: turned posts with finials, three slats and a rush seat."""
    for s in (-1, 1):
        rod("walnut", (s * 0.19, -0.18, 0.0), (s * 0.19, -0.18, 0.47), 0.022)
        rod("walnut", (s * 0.18, 0.18, 0.0), (s * 0.18, 0.2, 1.02), 0.022)
        ball("walnut", s * 0.18, 0.2, 1.045, 0.028, 0.028, 0.038)
        for z in (0.12, 0.24):
            rod("walnut", (s * 0.19, -0.18, z), (s * 0.18, 0.18, z), 0.011)
    rod("walnut", (-0.19, -0.18, 0.2), (0.19, -0.18, 0.2), 0.011)
    box("wicker", 0, 0, 0.42, 0.41, 0.39, 0.045, 0.018)
    for z, tall in ((0.62, 0.055), (0.76, 0.065), (0.9, 0.075)):
        bow = [(x, 0.2 + 0.025 * (1 - (x / 0.18) ** 2)) for x in [-0.18 + i * 0.045 for i in range(9)]]
        for (x0, y0), (x1, y1) in zip(bow, bow[1:]):
            box("walnut", (x0 + x1) / 2, (y0 + y1) / 2, z, x1 - x0 + 0.004, 0.016, tall, 0.003,
                (0, 0, math.atan2(y1 - y0, x1 - x0)))


# ---------------------------------------------------------------- deco (curves, cherry, brass, marble)

def deco_sofa():
    """A channel-back sofa: a sweep of upright flutes that curve round into the arms."""
    box("brass", 0, 0.02, 0, 1.76, 0.7, 0.07, 0.01)
    pad("ivory_boucle", 0, 0.0, 0.07, 1.94, 0.86, 0.2, 0.05)
    for i in range(3):
        pad("ivory_boucle", -0.53 + i * 0.53, -0.09, 0.26, 0.53, 0.68, 0.17, 0.25)
    # Evenly spaced flutes along a U: up one arm, round the corner, across the back and down.
    corner = 0.26
    path = [(-0.88, -0.36), (-0.88, 0.36 - corner)]
    path += [(-0.88 + corner - math.cos(a) * corner, 0.36 - corner + math.sin(a) * corner)
             for a in [math.radians(i * 15) for i in range(1, 7)]]
    path += [(-x, y) for x, y in reversed(path)]
    lengths = [math.dist(p, q) for p, q in zip(path, path[1:])]
    count = 25
    for i in range(count):
        left = sum(lengths) * i / (count - 1)
        n = 0
        while n < len(lengths) - 1 and left > lengths[n]:
            left -= lengths[n]
            n += 1
        (x0, y0), (x1, y1) = path[n], path[n + 1]
        t = min(left / lengths[n], 1.0)
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        tall = 0.62 + 0.3 * max(y, 0.0) / 0.36
        rod("ivory_boucle", (x, y, 0.22), (x, y, tall), 0.074, 14)
        ball("ivory_boucle", x, y, tall, 0.074)


def deco_armchair():
    """After the French club chair: a low, round leather chair with rolled arms and nailheads."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            lathe("walnut", sx * 0.33, sy * 0.3, 0, [(0.035, 0), (0.06, 0.04), (0.05, 0.09)], 16)
    pad("leather_tan", 0, 0, 0.09, 0.92, 0.84, 0.22, 0.05)
    pad("leather_tan", 0, -0.08, 0.3, 0.52, 0.66, 0.17, 0.55)

    def rise(t):
        return 0.62 + 0.24 * max(math.sin(math.pi * t), 0.0) ** 1.5

    band("leather_tan", 0.3, 0.27, -5, 185, 0.28, rise, 0.15, 0.03)
    tube("leather_tan", [(math.cos(a) * 0.375, 0.03 + math.sin(a) * 0.345, rise(i / 24))
                         for i, a in [(i, math.radians(-5 + i * 190 / 24)) for i in range(25)]], 0.082, 14)
    for s in (-1, 1):
        rod("leather_tan", (s * 0.37, -0.39, 0.55), (s * 0.37, 0.06, 0.57), 0.12, 20)
        box("leather_tan", s * 0.37, -0.17, 0.25, 0.2, 0.44, 0.3, 0.03)
        for i in range(13):
            a = math.tau * i / 13
            ball("brass", s * 0.37 + math.cos(a) * 0.095, -0.393, 0.55 + math.sin(a) * 0.095, 0.011)


def deco_coffee_table():
    """Two round tiers: black marble over a brass shelf, on a fluted drum."""
    lathe("black_marble", 0, 0, 0.39, [(0.4, 0.0), (0.405, 0.025), (0.4, 0.05)], 48)
    lathe("brass", 0, 0, 0.375, [(0.405, 0.0), (0.41, 0.015)], 48)
    lathe("brass", 0, 0, 0.14, [(0.31, 0.0), (0.315, 0.022)], 48)
    lathe("black", 0, 0, 0, [(0.23, 0.0), (0.23, 0.04)], 40)
    for i in range(22):
        x, y = math.cos(math.tau * i / 22) * 0.14, math.sin(math.tau * i / 22) * 0.14
        rod("brass", (x, y, 0.03), (x, y, 0.39), 0.021)


def deco_cabinet():
    """After Ruhlmann's sideboards: a dark, quiet case raised on tall fluted legs with brass shoes,
    an ivory diamond across the middle doors and a fine line of ivory dots round the top."""
    w, d = 1.16, 0.4
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (w / 2 - 0.07), sy * (d / 2 - 0.06)
            lathe("ebony", x, y, 0.06, [(0.014, 0.0), (0.032, 0.25), (0.042, 0.29)], 16)
            cyl("brass", x, y, 0, 0.018, 0.065)
    box("walnut", 0, 0, 0.34, w, d, 0.5, 0.02)
    box("ebony", 0, 0, 0.84, w + 0.04, d + 0.03, 0.03, 0.008)
    box("ebony", 0, 0, 0.33, w + 0.01, d + 0.01, 0.025, 0.006)
    front = -d / 2 - 0.004
    for x in (-0.19, 0.19):
        box("ebony", x, front, 0.38, 0.006, 0.006, 0.43, 0.001)
    for i in range(29):
        ball("white", -0.546 + i * 0.039, front, 0.812, 0.007, 0.004, 0.007)
    for size, mat, deep in ((0.17, "white", 0.0), (0.135, "ebony", 0.003), (0.06, "white", 0.006)):
        y = front - deep
        points = [(-size, 0.595), (0.0, 0.595 - size * 1.15), (size, 0.595), (0.0, 0.595 + size * 1.15)]
        verts = [(x, y - 0.004, z) for x, z in points] + [(x, y + 0.004, z) for x, z in points]
        faces = [(0, 1, 2, 3), (7, 6, 5, 4)] + [(k, k + 4, (k + 1) % 4 + 4, (k + 1) % 4) for k in range(4)]
        mesh_part(mat, verts, faces, False)
    for s in (-1, 1):
        for x0 in (0.23, 0.53):
            box("brass", s * x0, front, 0.41, 0.008, 0.008, 0.37, 0.002)
        for z in (0.41, 0.772):
            box("brass", s * 0.38, front, z, 0.308, 0.008, 0.008, 0.002)
        ball("brass", s * 0.215, front - 0.014, 0.595, 0.016)


def deco_bed():
    """A sunburst bed: a tall fan headboard of padded rays in a brass rim."""
    w, d = 1.68, 2.2
    box("black", 0, -0.02, 0, w - 0.2, d - 0.2, 0.09, 0.01)
    box("cherry", 0, 0, 0.09, w, d, 0.22, 0.09)
    box("brass", 0, -0.02, 0.17, w + 0.008, d - 0.14, 0.016, 0.004)
    bedding(w - 0.1, d - 0.08, 0.3, "grey_cloth", "white", "cream")
    y, rays = d / 2 - 0.02, 11
    for i in range(rays):
        a0, a1 = math.pi * i / rays, math.pi * (i + 1) / rays
        outline = [(0.0, 0.42)] + [(math.cos(a0 + (a1 - a0) * k / 4) * 0.84,
                                    0.42 + math.sin(a0 + (a1 - a0) * k / 4) * 0.96) for k in range(5)]
        deep = 0.07 if i % 2 else 0.1
        n = len(outline)
        verts = [(x, y - deep, z) for x, z in outline] + [(x, y + 0.02, z) for x, z in outline]
        faces = [tuple(range(n)), tuple(reversed(range(n, n * 2)))]
        faces += [(k, k + n, (k + 1) % n + n, (k + 1) % n) for k in range(n)]
        mesh_part("ivory_boucle", verts, faces, False)
        rod("brass", (0, y - 0.1, 0.42), (math.cos(a0) * 0.84, y - 0.1, 0.42 + math.sin(a0) * 0.96), 0.008, 6)
    tube("brass", [(math.cos(a) * 0.85, y - 0.05, 0.42 + math.sin(a) * 0.97)
                   for a in [math.pi * i / 32 for i in range(33)]], 0.022)
    box("cherry", 0, y - 0.03, 0.09, 1.72, 0.1, 0.34, 0.02)


def deco_floor_lamp():
    """A torchiere: stepped marble foot, a fluted brass column and an upward glass bowl."""
    cyl("black_marble", 0, 0, 0, 0.19, 0.035, sides=8)
    cyl("black_marble", 0, 0, 0.035, 0.14, 0.035, sides=8)
    cyl("brass", 0, 0, 0.07, 0.08, 0.05, sides=8)
    for i in range(6):
        x, y = math.cos(math.tau * i / 6) * 0.022, math.sin(math.tau * i / 6) * 0.022
        rod("brass", (x, y, 0.11), (x, y, 1.56), 0.011, 8)
    for z in (0.45, 1.05, 1.54):
        cyl("brass", 0, 0, z, 0.045, 0.025)
    lathe("brass", 0, 0, 1.56, [(0.04, 0.0), (0.09, 0.03)], 32)
    lathe("shade", 0, 0, 1.59, [(0.09, 0.0), (0.16, 0.05), (0.19, 0.11), (0.2, 0.14)], 32)
    tube("brass", circle(0, 0, 1.73, 0.202, steps=36), 0.01)


def deco_dining_chair():
    """After Ruhlmann's dining chairs: a tall gondola back framed in cherry with a brass fan,
    fluted front legs and sweeping sabre legs behind."""
    for s in (-1, 1):
        lathe("cherry", s * 0.17, -0.16, 0.05, [(0.014, 0.0), (0.03, 0.34), (0.034, 0.37)], 12)
        cyl("brass", s * 0.17, -0.16, 0, 0.017, 0.055)
        for k in range(8):
            a = math.tau * k / 8
            x, y = s * 0.17 + math.cos(a), -0.16 + math.sin(a)
            rod("cherry", (x - math.cos(a) * 0.983, y - math.sin(a) * 0.983, 0.07),
                (x - math.cos(a) * 0.97, y - math.sin(a) * 0.97, 0.38), 0.006, 6)
        tube("cherry", [(s * 0.18, 0.3, 0.0), (s * 0.17, 0.21, 0.18), (s * 0.165, 0.17, 0.43)], 0.024)
        cyl("brass", s * 0.18, 0.3, 0, 0.022, 0.035)
    box("cherry", 0, 0, 0.4, 0.43, 0.41, 0.055, 0.02)
    box("brass", 0, -0.207, 0.424, 0.39, 0.006, 0.008, 0.002)
    pad("linen", 0, -0.01, 0.45, 0.4, 0.38, 0.07, 0.55)

    def lean(z):
        return 0.17 + (z - 0.45) * 0.14

    # The outline of the back: narrow at the seat, widening to an arched crown.
    half = [(0.1, 0.56), (0.125, 0.66), (0.165, 0.76), (0.19, 0.86)]
    crown = [(0.19 * math.cos(a), 0.86 + 0.16 * math.sin(a)) for a in [math.pi * i / 16 for i in range(17)]]
    outline = half[:-1] + crown + [(-x, z) for x, z in reversed(half[:-1])]
    n = len(outline)
    verts = [(x, lean(z) - 0.022, z) for x, z in outline] + [(x, lean(z) + 0.012, z) for x, z in outline]
    faces = [tuple(range(n)), tuple(reversed(range(n, n * 2)))]
    faces += [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    mesh_part("linen", verts, faces, False)
    tube("cherry", [(x, lean(z), z) for x, z in outline + outline[:1]], 0.022)
    for s in (-1, 1):
        rod("cherry", (s * 0.165, 0.17, 0.43), (s * 0.1, lean(0.56), 0.56), 0.022)
    # A brass fan on the back face, the side you see from across a dining table.
    for i in range(7):
        a = math.radians(30 + i * 20)
        end = (math.cos(a) * 0.14, 0.7 + math.sin(a) * 0.25)
        rod("brass", (0, lean(0.64) + 0.018, 0.64), (end[0], lean(end[1]) + 0.018, end[1]), 0.005, 6)
    ball("brass", 0, lean(0.64) + 0.018, 0.64, 0.032, 0.01, 0.032)
    ball("brass", 0, lean(0.93) - 0.024, 0.93, 0.022, 0.008, 0.022)


# ---------------------------------------------------------------- catalog

def set_items(tag, name, builds, prices, storage_name, storage_cells, storage_top, coffee_top, lamp_height):
    sofa, armchair, coffee, storage, bed, lamp, chair_b = builds
    p = prices
    return [
        item(f"{tag}_sofa", f"{name} sofa", C, (5, 3), p[0], sofa, sound=FABRIC, tags=LIV),
        item(f"{tag}_armchair", f"{name} armchair", C, (3, 3), p[1], armchair, sound=FABRIC, tags=LIV),
        item(f"{tag}_coffee_table", f"{name} coffee table", C, (3, 2), p[2], coffee,
             surfaces=[top(coffee_top, 0.6, 0.4)]),
        item(f"{tag}_{storage_name}", f"{name} {storage_name}", C, storage_cells, p[3], storage,
             surfaces=[top(storage_top, storage_cells[0] * 0.4 - 0.3, 0.3)]),
        item(f"{tag}_bed", f"{name} bed", C, (4, 6), p[4], bed, sound=FABRIC, tags=BED,
             surfaces=[top(0.55, 1.2, 1.2, 0.2)]),
        item(f"{tag}_floor_lamp", f"{name} floor lamp", L, (1, 1), p[5], lamp, sound=METAL,
             light=(1.6, (0, lamp_height, 0))),
        item(f"{tag}_dining_chair", f"{name} dining chair", C, (1, 1), p[6], chair_b),
    ]


CATALOG = (
    set_items("mc", "Mid-century", (mc_sofa, mc_armchair, mc_coffee_table, mc_credenza, mc_bed, mc_floor_lamp,
                                    mc_dining_chair), (680, 380, 190, 420, 560, 150, 110),
              "credenza", (4, 1), 0.765, 0.43, 1.1)
    + set_items("sc", "Nordic", (sc_sofa, sc_armchair, sc_coffee_table, sc_shelf, sc_bed, sc_floor_lamp,
                                 sc_dining_chair), (560, 300, 150, 230, 480, 90, 85),
                "shelf", (3, 1), 0.685, 0.406, 1.1)
    + set_items("ind", "Loft", (ind_sofa, ind_armchair, ind_coffee_table, ind_shelf, ind_bed, ind_floor_lamp,
                                ind_dining_chair), (720, 400, 170, 260, 520, 100, 90),
                "shelf", (3, 1), 1.73, 0.39, 1.45)
    + set_items("rus", "Cabin", (rus_sofa, rus_armchair, rus_coffee_table, rus_hutch, rus_bed, rus_floor_lamp,
                                 rus_dining_chair), (540, 320, 160, 360, 500, 85, 80),
                "hutch", (3, 1), 0.895, 0.425, 1.3)
    + set_items("deco", "Deco", (deco_sofa, deco_armchair, deco_coffee_table, deco_cabinet, deco_bed,
                                 deco_floor_lamp, deco_dining_chair), (1150, 640, 380, 720, 980, 260, 190),
                "cabinet", (3, 1), 0.87, 0.44, 1.75)
)
