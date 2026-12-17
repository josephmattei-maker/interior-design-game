# Windows, glass walls and doors for taller walls, and outdoor steps. Windows of every height
# stand at the bottom of their hole; their item files say how high they sit by default.
import math

from kit import *

DW = "Doors and windows"
O = "Outdoor"


def casing(w, h, mat="black", t=0.05, depth=0.2, sill=True):
    for s in (-1, 1):
        box(mat, s * (w / 2 - t / 2), 0, 0, t, depth, h, 0.008)
    box(mat, 0, 0, h - t, w, depth, t, 0.008)
    box(mat, 0, 0, 0, w, depth, t, 0.008)
    if sill:
        box("white", 0, -0.02, -0.0, w + 0.1, depth + 0.1, 0.04, 0.012)


def pane(w, h, inset=0.05, mat="glass"):
    box(mat, 0, 0, inset, w - inset * 2, 0.012, h - inset * 2, 0.002)


def picture_window(w, h):
    """One big fixed pane in a slim frame, with a thin glazing bar."""
    casing(w, h, "white", 0.06, 0.22)
    pane(w, h, 0.06)
    box("white", 0, 0, h * 0.5, w - 0.1, 0.04, 0.025, 0.004)


def floor_window(w, h):
    """Glass from floor to head, split by one mullion: a full-height window."""
    casing(w, h, "black", 0.05, 0.2, False)
    pane(w, h, 0.05)
    box("black", 0, 0, 0.05, 0.04, 0.05, h - 0.1, 0.004)
    box("black", 0, 0, h * 0.35, w - 0.1, 0.05, 0.03, 0.004)


def glass_wall(w, h):
    """A fixed wall of glass with thin black mullions every 80 cm."""
    casing(w, h, "black", 0.05, 0.2, False)
    pane(w, h, 0.05)
    n = max(1, int(round(w / 0.8)))
    for i in range(1, n):
        box("black", -w / 2 + w / n * i, 0, 0.05, 0.035, 0.05, h - 0.1, 0.004)
    box("black", 0, 0, h - 0.5, w - 0.1, 0.05, 0.03, 0.004)


def french_door(w, h):
    """Two glazed leaves with small panes, brass handles and a threshold."""
    casing(w, h, "white", 0.07, 0.22, False)
    leaf = (w - 0.14) / 2
    for s in (-1, 1):
        x = s * leaf / 2
        for side in (-1, 1):
            box("white", x + side * (leaf / 2 - 0.03), 0, 0.03, 0.06, 0.05, h - 0.1, 0.006)
        box("white", x, 0, 0.03, leaf, 0.05, 0.1, 0.006)
        box("white", x, 0, h - 0.17, leaf, 0.05, 0.1, 0.006)
        box("glass", x, 0, 0.13, leaf - 0.1, 0.012, h - 0.3, 0.002)
        for i in range(1, 3):
            box("white", x, 0, 0.13 + (h - 0.3) / 3 * i, leaf - 0.1, 0.03, 0.022, 0.003)
        box("white", x, 0, 0.13, 0.022, 0.03, h - 0.3, 0.003)
        box("brass", s * 0.05, 0.045, 1.0, 0.025, 0.02, 0.2, 0.006)
        box("brass", s * 0.05, -0.045, 1.0, 0.025, 0.02, 0.2, 0.006)


def clerestory(w, h):
    """A long thin window up under the ceiling."""
    casing(w, h, "black", 0.04, 0.2, False)
    pane(w, h, 0.04)
    n = max(1, int(round(w / 0.6)))
    for i in range(1, n):
        box("black", -w / 2 + w / n * i, 0, 0.04, 0.03, 0.04, h - 0.08, 0.003)


def slim_window(w, h):
    """A tall narrow window with a stone sill and a lintel."""
    casing(w, h, "white", 0.06, 0.24, True)
    pane(w, h, 0.06)
    box("white", 0, 0, h * 0.5, w - 0.1, 0.04, 0.025, 0.004)
    box("stone", 0, 0, h, w + 0.14, 0.26, 0.09, 0.01)


def porthole(w, h):
    """A round window in a square frame."""
    box("black", -w / 2 + 0.03, 0, 0, 0.06, 0.2, h, 0.006)
    box("black", w / 2 - 0.03, 0, 0, 0.06, 0.2, h, 0.006)
    box("black", 0, 0, 0, w, 0.2, 0.06, 0.006)
    box("black", 0, 0, h - 0.06, w, 0.2, 0.06, 0.006)
    box("glass", 0, 0, 0.06, w - 0.12, 0.012, h - 0.12, 0.002)
    box("black", 0, 0, h / 2 - 0.015, w - 0.12, 0.04, 0.03, 0.004)
    box("black", 0, 0, 0.06, 0.03, 0.04, h - 0.12, 0.004)


def small_window(w, h, panes):
    """A small framed window, wide as a plain window but narrow and tall, with a sill."""
    casing(w, h, "white", 0.05, 0.22, True)
    pane(w, h, 0.05)
    for i in range(1, panes):
        box("white", 0, 0, 0.05 + (h - 0.1) / panes * i - 0.014, w - 0.1, 0.04, 0.028, 0.004)
    box("white", 0, 0, h, w + 0.08, 0.24, 0.04, 0.008)


def wall_sink(w, d):
    """A small ceramic basin hung straight on the wall, with a tap above it."""
    box("ceramic", 0, 0.0, 0.0, w, 0.04, 0.5, 0.015)
    box("ceramic", 0, -d / 2 + 0.02, 0.0, w, d, 0.13, 0.06)
    box("ceramic", 0, -d / 2 + 0.02, 0.11, w - 0.04, d - 0.04, 0.05, 0.04)
    box("water", 0, -d / 2 + 0.03, 0.155, w - 0.12, d - 0.12, 0.01, 0.01)
    cyl("steel", 0, -d / 2 + 0.03, 0.15, 0.022, 0.01)
    cyl("steel", 0, 0.05, 0.3, 0.02, 0.12, turn=(math.pi / 2, 0, 0))
    box("steel", 0, -0.05, 0.4, 0.03, 0.17, 0.025, 0.012)
    for s in (-1, 1):
        cyl("steel", s * 0.09, 0.05, 0.34, 0.016, 0.07, turn=(math.pi / 2, 0, 0))


def terrace_steps(w, d, h):
    """Broad concrete steps with a steel handrail, for getting up to a terrace."""
    steps = 15
    run = d / steps
    rise = h / steps
    for i in range(steps):
        y = d / 2 - (i + 0.5) * run
        box("concrete", 0, y, 0, w - 0.12, run, (i + 1) * rise - 0.04, 0.004)
        box("stone", 0, y + 0.01, (i + 1) * rise - 0.04, w - 0.06, run + 0.03, 0.04, 0.008)
    for s in (-1, 1):
        x = s * (w / 2 - 0.03)
        box("concrete", x, 0, 0, 0.06, d, rise, 0.004)
        for i in range(0, steps + 1, 3):
            y = d / 2 - (min(i, steps - 1) + 0.5) * run
            box("steel", x, y, (min(i, steps - 1) + 1) * rise, 0.025, 0.025, 0.9, 0.004)
        tube("steel", [(x, d / 2, rise + 0.9), (x, -d / 2 + run, h + 0.9)], 0.028)
        tube("steel", [(x, d / 2, rise + 0.45), (x, -d / 2 + run, h + 0.45)], 0.014)


CATALOG = [
    item("picture_window", "Picture window", DW, (8, 1), 380, picture_window, (2.4, 1.6), place=IN_WALL, mount=0.7, sound=CERAMIC),
    item("window_2x3", "Small window 2x3", DW, (2, 1), 90, small_window, (0.8, 1.2, 2), place=IN_WALL, mount=0.9, sound=CERAMIC),
    item("window_2x4", "Tall window 2x4", DW, (2, 1), 110, small_window, (0.8, 1.6, 3), place=IN_WALL, mount=0.7, sound=CERAMIC),
    item("window_3x4", "Tall window 3x4", DW, (3, 1), 130, small_window, (1.2, 1.6, 3), place=IN_WALL, mount=0.7, sound=CERAMIC),
    item("window_1x3", "Thin window 1x3", DW, (1, 1), 70, small_window, (0.4, 1.2, 2), place=IN_WALL, mount=0.9, sound=CERAMIC),
    item("slim_window", "Tall slim window", DW, (2, 1), 140, slim_window, (0.7, 1.9), place=IN_WALL, mount=0.5, sound=CERAMIC),
    item("clerestory_window", "Clerestory window", DW, (6, 1), 260, clerestory, (2.4, 0.5), place=IN_WALL, mount=1.9, sound=CERAMIC),
    item("porthole_window", "Square porthole", DW, (3, 1), 170, porthole, (1.0, 1.0), place=IN_WALL, mount=1.0, sound=CERAMIC),
    item("floor_window", "Floor-to-ceiling window", DW, (4, 1), 520, floor_window, (1.6, 2.5), place=IN_WALL, sound=CERAMIC),
    item("glass_wall", "Glass wall panel", DW, (8, 1), 780, glass_wall, (3.2, 2.5), place=IN_WALL, sound=CERAMIC),
    item("glass_wall_wide", "Wide glass wall", DW, (12, 1), 1150, glass_wall, (4.8, 2.5), place=IN_WALL, sound=CERAMIC),
    item("french_door", "French doors", DW, (5, 1), 560, french_door, (2.0, 2.3), place=IN_WALL, sound=CERAMIC),
    item("wall_sink", "Wall sink", "Bathroom", (2, 1), 45, wall_sink, (0.55, 0.4), place=WALL, mount=0.82, sound=CERAMIC, tags=["bathroom"]),
    item("terrace_steps", "Terrace steps", O, (3, 9), 520, terrace_steps, (1.2, 3.6, 2.9), stairs=True, outdoor=True, sound=STONE),
]
