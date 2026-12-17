# Ways up to the next story. Every set of stairs climbs 2.9 m, one story, and stops at the edge of
# its footprint on the side the item file calls the exit. The straight flights rise toward
# the back of the model (the north side in the game); the others say where they end.
import math

from kit import *

C = "Stairs"
STORY = 2.9
NORTH = (0, 1)    # the game's exit direction for a flight that ends at the model's back
SOUTH = (0, -1)
EAST = (1, 0)


def prism(mat, bottom, top):
    """A solid with two matching corner lists, the bottom one counter-clockwise from above."""
    n = len(bottom)
    verts = list(bottom) + list(top)
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    return mesh_part(mat, verts, faces, smooth=False)


def wedge(mat, r0, r1, a0, a1, z0, z1, cx=0.0, cy=0.0, parts_n=3):
    """A slice of a ring, from radius r0 to r1 and angle a0 to a1 in degrees, from z0 to z1."""
    outer = [(cx + r1 * math.cos(math.radians(a0 + (a1 - a0) * k / parts_n)),
              cy + r1 * math.sin(math.radians(a0 + (a1 - a0) * k / parts_n))) for k in range(parts_n + 1)]
    inner = [(cx + r0 * math.cos(math.radians(a0 + (a1 - a0) * k / parts_n)),
              cy + r0 * math.sin(math.radians(a0 + (a1 - a0) * k / parts_n))) for k in reversed(range(parts_n + 1))]
    ring = outer + inner
    return prism(mat, [(x, y, z0) for x, y in ring], [(x, y, z1) for x, y in ring])


def panel(mat, a, b, height, thick=0.02):
    """A thin upright sheet along a line from a to b, which may climb."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / length * thick / 2, dx / length * thick / 2
    bottom = [(a[0] - nx, a[1] - ny, a[2]), (b[0] - nx, b[1] - ny, b[2]),
              (b[0] + nx, b[1] + ny, b[2]), (a[0] + nx, a[1] + ny, a[2])]
    return prism(mat, bottom, [(x, y, z + height) for x, y, z in bottom])


def flight(x, y, dx, dy, steps, rise, run, width, z0, solid="white", tread="oak", thick=0.045):
    """Steps climbing from (x, y), one run each in direction (dx, dy), the first top at z0 + rise."""
    for i in range(steps):
        cx, cy = x + dx * (i + 0.5) * run, y + dy * (i + 0.5) * run
        top = z0 + (i + 1) * rise
        along_x = run if dx else width
        along_y = run if dy else width
        if solid:
            box(solid, cx, cy, 0, along_x - (0.0 if dx else 0.14), along_y - (0.0 if dy else 0.14),
                    top - thick, 0.004)
        box(tread, cx + dx * 0.012, cy + dy * 0.012, top - thick,
                along_x + (0.03 if dx else 0.0) - (0.0 if dx else 0.08),
                along_y + (0.03 if dy else 0.0) - (0.0 if dy else 0.08), thick, 0.008)


def handrail(points, mat="walnut", post="white", height=0.9, radius=0.032, every=1):
    """A rail along the points (each at step height) with a post under every few of them."""
    for n, (px, py, pz) in enumerate(points):
        if n % every == 0 or n == len(points) - 1:
            box(post, px, py, pz, 0.035, 0.035, height, 0.005)
    tube(mat, [(px, py, pz + height) for px, py, pz in points], radius)


def straight(w, d, h, steps, solid, tread, rail, post, glass=False, rails=(-1, 1)):
    run = d / steps
    rise = h / steps
    flight(0, d / 2, 0, -1, steps, rise, run, w, 0, solid, tread)
    for s in rails:
        x = s * (w / 2 - 0.04)
        pts = [(x, d / 2 - (i + 0.5) * run, (i + 1) * rise) for i in range(steps)]
        if glass:
            panel("glass", pts[0], pts[-1], 0.9, 0.018)
            tube(rail, [(px, py, pz + 0.9) for px, py, pz in (pts[0], pts[-1])], 0.03)
            for px, py, pz in (pts[0], pts[-1]):
                box(rail, px, py, pz, 0.05, 0.05, 0.92, 0.006)
        else:
            handrail(pts, rail, post, every=2)


def stairs_wide(w, d, h):
    """A broad oak staircase with glass sides, for a hall."""
    straight(w, d, h, 15, "white", "oak", "steel", "steel", glass=True)


def stairs_compact(w, d, h):
    """A steep, narrow flight with open treads, for tight spots."""
    steps = 14
    run = d / steps
    rise = h / steps
    for i in range(steps):
        y = d / 2 - (i + 0.5) * run
        box("pine", 0, y, (i + 1) * rise - 0.04, w - 0.06, run + 0.05, 0.04, 0.006)
        box("white", 0, y + run * 0.4, i * rise, w - 0.12, 0.02, rise, 0.002)
    for s in (-1, 1):
        panel("pine", (s * (w / 2 - 0.03), d / 2, 0.0), (s * (w / 2 - 0.03), -d / 2, h - 0.04), 0.26, 0.04)
    pts = [(w / 2 - 0.03, d / 2 - (i + 0.5) * run, (i + 1) * rise) for i in range(steps)]
    handrail(pts, "pine", "pine", every=3)


def stairs_l(w, d, h):
    """A quarter turn: up the left, over a landing and along the back to the right."""
    half = w / 2
    lane = 1.0
    steps_a, steps_b = 6, 7
    rise = h / (steps_a + 1 + steps_b)
    run_a = (d - lane) / steps_a
    run_b = (w - lane) / steps_b
    flight(-half + lane / 2, d / 2, 0, -1, steps_a, rise, run_a, lane, 0)
    top = (steps_a + 1) * rise
    box("white", -half + lane / 2, -half + lane / 2, 0, lane - 0.14, lane, top - 0.05, 0.004)
    box("oak", -half + lane / 2, -half + lane / 2, top - 0.05, lane, lane, 0.05, 0.008)
    flight(-half + lane, -half + lane / 2, 1, 0, steps_b, rise, run_b, lane, top - rise + rise)
    outer_a = [(-half + 0.04, d / 2 - (i + 0.5) * run_a, (i + 1) * rise) for i in range(steps_a)]
    landing = [(-half + 0.04, -half + lane / 2, top), (-half + 0.04, -half + 0.04, top)]
    back = [(-half + lane + (i + 0.5) * run_b, -half + 0.04, top + (i + 1) * rise) for i in range(steps_b)]
    handrail(outer_a + landing + back, "walnut", "white", every=2)
    inner = [(-half + lane - 0.04, d / 2 - (i + 0.5) * run_a, (i + 1) * rise) for i in range(steps_a)]
    handrail(inner + [(-half + lane - 0.04, -half + lane + 0.04, top)], "walnut", "white", every=3)
    front = [(-half + lane + (i + 0.5) * run_b, -half + lane - 0.04, top + (i + 1) * rise) for i in range(steps_b)]
    handrail(front, "walnut", "white", every=3)


def stairs_u(w, d, h):
    """A switchback: up one side, round a landing and back down the other lane's length."""
    half_w, half_d = w / 2, d / 2
    lane = (w - 0.2) / 2
    landing_depth = 1.0
    steps_a, steps_b = 6, 7
    rise = h / (steps_a + 1 + steps_b)
    run = (d - landing_depth) / steps_a
    run_b = (d - landing_depth) / steps_b
    left, right = -half_w + lane / 2, half_w - lane / 2
    flight(left, half_d, 0, -1, steps_a, rise, run, lane, 0)
    top = (steps_a + 1) * rise
    box("white", 0, -half_d + landing_depth / 2, 0, w - 0.14, landing_depth, top - 0.05, 0.004)
    box("oak", 0, -half_d + landing_depth / 2, top - 0.05, w, landing_depth, 0.05, 0.008)
    # The second flight starts at the landing and comes back toward the front.
    flight(right, -half_d + landing_depth, 0, 1, steps_b, rise, run_b, lane, top)
    box("white", 0, -half_d + landing_depth + (d - landing_depth) / 2, 0.0, 0.2, d - landing_depth, 0.5, 0.004)
    outer_l = [(-half_w + 0.04, half_d - (i + 0.5) * run, (i + 1) * rise) for i in range(steps_a)]
    handrail(outer_l + [(-half_w + 0.04, -half_d + 0.04, top), (half_w - 0.04, -half_d + 0.04, top)]
             + [(half_w - 0.04, -half_d + landing_depth + (i + 0.5) * run_b, top + (i + 1) * rise) for i in range(steps_b)],
             "walnut", "white", every=2)


def stairs_spiral(w, d, h):
    """A spiral round a steel column, a full turn of wedge treads."""
    steps = 15
    rise = h / steps
    radius = w / 2 - 0.04
    turn = 24.0
    cyl("steel", 0, 0, 0, 0.09, h + 0.05)
    for i in range(steps):
        centre = 270 - (steps - 1 - i) * turn
        top = (i + 1) * rise
        wedge("oak", 0.07, radius, centre - turn / 2 - 1.5, centre + turn / 2 + 1.5, top - 0.05, top, parts_n=3)
    pts = []
    for i in range(steps):
        centre = 270 - (steps - 1 - i) * turn
        px, py = math.cos(math.radians(centre)) * (radius - 0.03), math.sin(math.radians(centre)) * (radius - 0.03)
        pts.append((px, py, (i + 1) * rise))
        box("steel", px, py, (i + 1) * rise, 0.025, 0.025, 0.9, 0.004)
    tube("steel", [(px, py, pz + 0.9) for px, py, pz in pts], 0.025)


def stairs_curved(w, d, h):
    """A grand curve in solid marble, sweeping a quarter turn from the front to the right."""
    lane = 1.1
    mid = 1.25
    inner, outer = mid - lane / 2, mid + lane / 2
    steps_in, steps_arc, steps_out = 2, 11, 2
    total = steps_in + steps_arc + steps_out
    rise = h / total
    half = w / 2
    lead = 0.28
    # The turn is centred to the right of the left lane, as far back as the lead-in reaches.
    cx, cy = -half + lane / 2 + mid, half - steps_in * lead
    # Lead in from the front along the left lane.
    left = cx - mid
    for i in range(steps_in):
        y = half - (i + 0.5) * lead
        top = (i + 1) * rise
        box("marble", left, y, 0, lane, lead, top, 0.004)
    for i in range(steps_arc):
        a0 = 180 + 90.0 * i / steps_arc
        a1 = 180 + 90.0 * (i + 1) / steps_arc
        top = (steps_in + i + 1) * rise
        wedge("marble", inner, outer, a0, a1, 0, top, cx, cy)
        wedge("stone", inner, outer + 0.02, a0 - 0.5, a1 + 0.5, top - 0.04, top, cx, cy, 2)
    end_y = cy - mid
    for i in range(steps_out):
        x = cx + (i + 0.5) * lead
        top = (steps_in + steps_arc + i + 1) * rise
        box("marble", x, end_y, 0, lead, lane, top, 0.004)
    pts = []
    for i in range(steps_in):
        pts.append((left - lane / 2 + 0.04, half - (i + 0.5) * lead, (i + 1) * rise))
    for i in range(steps_arc):
        a = math.radians(180 + 90.0 * (i + 0.5) / steps_arc)
        pts.append((cx + (outer - 0.04) * math.cos(a), cy + (outer - 0.04) * math.sin(a), (steps_in + i + 1) * rise))
    for i in range(steps_out):
        pts.append((cx + (i + 0.5) * lead, end_y - lane / 2 + 0.04, (steps_in + steps_arc + i + 1) * rise))
    handrail(pts, "brass", "black", every=2)
    inner_pts = []
    for i in range(steps_arc):
        a = math.radians(180 + 90.0 * (i + 0.5) / steps_arc)
        inner_pts.append((cx + (inner + 0.04) * math.cos(a), cy + (inner + 0.04) * math.sin(a), (steps_in + i + 1) * rise))
    handrail(inner_pts, "brass", "black", every=3)


def stairs_floating(w, d, h):
    """Thick oak slabs standing out from a steel spine, with a glass side."""
    steps = 14
    run = d / steps
    rise = h / steps
    tube("steel", [(w / 2 - 0.1, d / 2, 0.12), (w / 2 - 0.1, -d / 2 + run, h - 0.05)], 0.065, 12)
    for i in range(steps):
        y = d / 2 - (i + 0.5) * run
        box("oak", -0.04, y, (i + 1) * rise - 0.06, w - 0.12, run + 0.06, 0.06, 0.01)
        box("steel", w / 2 - 0.1, y, (i + 1) * rise - 0.09, 0.14, 0.12, 0.03, 0.004)
    a = (-w / 2 + 0.01, d / 2 - run / 2, rise)
    b = (-w / 2 + 0.01, -d / 2 + run / 2, h)
    panel("glass", a, b, 0.95, 0.016)
    tube("steel", [(a[0], a[1], a[2] + 0.95), (b[0], b[1], b[2] + 0.95)], 0.026)
    for p in (a, b):
        box("steel", p[0], p[1], p[2] - 0.03, 0.04, 0.04, 0.99, 0.005)


def ladder(w, d, h):
    """A plain wooden ladder against a hatch, for a loft."""
    for s in (-1, 1):
        box("pine", s * (w / 2 - 0.04), 0, 0, 0.05, 0.05, h + 0.9, 0.008)
    for i in range(1, int(h / 0.27) + 1):
        box("pine", 0, 0, i * 0.27 - 0.02, w - 0.06, 0.035, 0.035, 0.006)


def stairs_marble(w, d, h):
    """White marble steps with a brass rail and black balusters, for a grand house."""
    steps = 15
    run = d / steps
    rise = h / steps
    for i in range(steps):
        y = d / 2 - (i + 0.5) * run
        box("marble", 0, y, 0, w - 0.1, run, (i + 1) * rise - 0.05, 0.004)
        box("marble", 0, y + 0.012, (i + 1) * rise - 0.05, w - 0.04, run + 0.04, 0.05, 0.01)
    for s in (-1, 1):
        x = s * (w / 2 - 0.04)
        pts = [(x, d / 2 - (i + 0.5) * run, (i + 1) * rise) for i in range(steps)]
        for px, py, pz in pts:
            box("black", px, py, pz, 0.025, 0.025, 0.88, 0.004)
        tube("brass", [(px, py, pz + 0.9) for px, py, pz in pts], 0.04)
        box("brass", pts[0][0], pts[0][1], pts[0][2], 0.07, 0.07, 0.95, 0.01)
        box("brass", pts[-1][0], pts[-1][1], pts[-1][2], 0.07, 0.07, 0.95, 0.01)


CATALOG = [
    item("stairs_compact", "Compact stairs", C, (2, 6), 380, stairs_compact, (0.8, 2.4, STORY), stairs=True),
    item("stairs_ladder", "Loft ladder", C, (2, 2), 220, ladder, (0.8, 0.8, STORY), stairs=True, exit=NORTH),
    item("stairs_wide", "Wide glass stairs", C, (5, 9), 980, stairs_wide, (2.0, 3.6, STORY), stairs=True),
    item("stairs_l", "L-shaped stairs", C, (6, 6), 900, stairs_l, (2.4, 2.4, STORY), stairs=True, exit=EAST),
    item("stairs_u", "U-shaped stairs", C, (6, 8), 1100, stairs_u, (2.4, 3.2, STORY), stairs=True, exit=SOUTH),
    item("stairs_spiral", "Spiral stairs", C, (5, 5), 1000, stairs_spiral, (2.0, 2.0, STORY), stairs=True, exit=NORTH),
    item("stairs_curved", "Curved marble stairs", C, (6, 6), 2200, stairs_curved, (2.4, 2.4, STORY), stairs=True, exit=EAST),
    item("stairs_floating", "Floating stairs", C, (3, 9), 1200, stairs_floating, (1.2, 3.6, STORY), stairs=True),
    item("stairs_marble", "Marble stairs", C, (4, 9), 2600, stairs_marble, (1.6, 3.6, STORY), stairs=True),
]
