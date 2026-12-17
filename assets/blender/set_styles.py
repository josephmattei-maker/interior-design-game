# Matching furniture sets: five looks, each with a sofa, armchair, coffee table, storage, bed, floor
# lamp and dining chair. Pieces of one set placed in one room earn a style bonus (FurnitureSets).
import math

from kit import *

C, B, L = "Furniture", "Furniture", "Lighting"
LIV, BED = ["living_room"], ["bedroom"]


def legs_for(kind, w, d, h, mat, accent=None):
    """Four legs of one style under a piece, h tall, w by d apart."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (w / 2 - 0.08), sy * (d / 2 - 0.08)
            if kind == "splay":
                tube(mat, [(x, y, h), (x + sx * 0.07, y + sy * 0.05, 0.0)], 0.017)
            elif kind == "hairpin":
                tube(mat, [(x - sx * 0.03, y, h), (x, y, 0.0)], 0.007)
                tube(mat, [(x + sx * 0.03, y, h), (x, y, 0.0)], 0.007)
            elif kind == "block":
                box(mat, x, y, 0, 0.07, 0.07, h, 0.008)
            elif kind == "pipe":
                cyl(mat, x, y, 0, 0.022, h)
            elif kind == "peg":
                cyl(mat, x, y, 0, 0.012, h, 0.03)
            elif kind == "gold":
                box(accent or "brass", x, y, 0, 0.03, 0.03, h, 0.006)


def seat_piece(w, d, cover, frame, leg, seats, rise=0.0, arm=0.12, trim=None, back_h=0.42, leg_mat=None):
    """A sofa or armchair. rise lifts it on taller legs, arm is the arm width."""
    h = 0.17 + rise
    legs_for(leg, w, d, h, leg_mat or frame, trim)
    box(frame, 0, 0, h, w, d, 0.1, 0.012)
    for s in (-1, 1):
        box(frame, s * (w / 2 - arm / 2), 0, h + 0.1, arm, d, 0.26, 0.015)
        if trim:
            box(trim, s * (w / 2 - arm / 2), 0, h + 0.36, arm + 0.005, d + 0.005, 0.014, 0.004)
    box(frame, 0, d / 2 - 0.05, h + 0.1, w, 0.1, back_h + 0.2, 0.02)
    inner = (w - arm * 2) / seats
    for i in range(seats):
        x = -(w / 2 - arm) + inner * (i + 0.5)
        cushion(cover, x, -0.04, h + 0.1, inner - 0.012, d - 0.2, 0.16, 0.25)
        cushion(cover, x, d / 2 - 0.2, h + 0.26, inner - 0.012, 0.15, back_h, 0.25, (math.radians(-9), 0, 0))
    if trim:
        box(trim, 0, d / 2 - 0.0, h + 0.1 + back_h + 0.2, w, 0.1, 0.014, 0.004)


def coffee(w, d, h, top, frame, leg, round_top=False, shelf=None, trim=None):
    if round_top:
        cyl(top, 0, 0, h - 0.04, w / 2, 0.04)
    else:
        box(top, 0, 0, h - 0.04, w, d, 0.04, 0.012)
    legs_for(leg, w * (0.8 if round_top else 1.0), d * (0.8 if round_top else 1.0), h - 0.04, frame, trim)
    if shelf:
        box(shelf, 0, 0, 0.12, w - 0.2, d - 0.2, 0.025, 0.006)


def storage(w, d, h, body, door, leg, rows, cols, trim=None, top=None):
    lift = 0.16
    legs_for(leg, w, d, lift, door, trim)
    box(body, 0, 0, lift, w, d, h - lift, 0.012)
    cw, rh = (w - 0.04) / cols, (h - lift - 0.04) / rows
    for c in range(cols):
        for r in range(rows):
            x = -w / 2 + 0.02 + cw * (c + 0.5)
            z = lift + 0.02 + rh * r
            box(door, x, -d / 2, z, cw - 0.014, 0.025, rh - 0.014, 0.006)
            box(trim or "brass", x + (cw / 2 - 0.05) * (1 if c % 2 == 0 else -1), -d / 2 - 0.018, z + rh * 0.5,
                0.016, 0.016, 0.08, 0.004)
    if top:
        box(top, 0, 0, h, w + 0.02, d + 0.02, 0.03, 0.008)


def bed_piece(w, d, frame, cover, head, sheet="white", head_h=0.95, leg="block", trim=None, slats=False):
    legs_for(leg, w, d, 0.2, frame, trim)
    box(frame, 0, 0, 0.2, w, d, 0.12, 0.015)
    box(head, 0, d / 2 - 0.04, 0.2, w, 0.08, head_h, 0.02)
    if slats:
        for i in range(-3, 4):
            box(frame, i * (w / 8), d / 2 - 0.09, 0.4, 0.035, 0.03, head_h - 0.3, 0.006)
    if trim:
        box(trim, 0, d / 2 - 0.04, 0.2 + head_h, w + 0.01, 0.09, 0.02, 0.004)
    box("white", 0, -0.02, 0.32, w - 0.08, d - 0.14, 0.18, 0.06)
    box(sheet, 0, -0.3, 0.38, w - 0.03, d - 0.65, 0.14, 0.06)
    for i in range(2):
        box("white", (i - 0.5) * w * 0.46, d / 2 - 0.3, 0.46, min(0.62, w / 2 - 0.1), 0.32, 0.13, 0.06,
            (math.radians(11), 0, 0))
    box(cover, 0, -d / 2 + 0.36, 0.46, w - 0.01, 0.3, 0.035, 0.015)


def dining_chair(seat, frame, leg="splay", back="slat", trim=None):
    legs_for(leg, 0.42, 0.42, 0.44, frame, trim)
    box(frame, 0, 0, 0.42, 0.44, 0.44, 0.035, 0.01)
    box(seat, 0, -0.005, 0.455, 0.4, 0.4, 0.05, 0.02)
    for s in (-1, 1):
        box(frame, s * 0.19, 0.2, 0.44, 0.03, 0.03, 0.5, 0.006)
    if back == "slat":
        for z in (0.62, 0.74, 0.86):
            box(frame, 0, 0.2, z, 0.38, 0.025, 0.07, 0.006)
    elif back == "curve":
        box(frame, 0, 0.2, 0.62, 0.42, 0.03, 0.3, 0.015, (math.radians(-6), 0, 0))
    elif back == "pad":
        cushion(seat, 0, 0.2, 0.62, 0.4, 0.07, 0.3, 0.3)
    elif back == "ladder":
        for z in (0.55, 0.68, 0.81, 0.94):
            box(frame, 0, 0.2, z, 0.38, 0.025, 0.05, 0.006)


def shade_lamp(base_mat, pole_mat, shade, h=1.5, foot=0.17, legs3=False, top_r=0.13):
    if legs3:
        for i in range(3):
            a = math.tau * i / 3
            tube(pole_mat, [(0, 0, h * 0.62), (math.cos(a) * 0.24, math.sin(a) * 0.24, 0.0)], 0.014)
        cyl(pole_mat, 0, 0, h * 0.6, 0.02, h * 0.38)
    else:
        cyl(base_mat, 0, 0, 0, foot, 0.03)
        cyl(pole_mat, 0, 0, 0.03, 0.013, h - 0.2)
    cyl(shade, 0, 0, h - 0.34, 0.2, 0.3, top_r)


# ---------------------------------------------------------------- mid-century

def mc_sofa():
    seat_piece(1.95, 0.85, "teal", "walnut", "splay", 3, 0.1, 0.1, None, 0.34)

def mc_armchair():
    seat_piece(0.82, 0.8, "mustard", "walnut", "splay", 1, 0.1, 0.09, None, 0.32)

def mc_coffee_table():
    coffee(1.1, 0.55, 0.42, "walnut", "walnut", "splay", False, "oak")

def mc_credenza():
    storage(1.6, 0.42, 0.74, "walnut", "walnut", "splay", 1, 4, "brass", "oak")

def mc_bed():
    bed_piece(1.6, 2.15, "walnut", "mustard", "walnut", "teal", 0.85, "splay", None, True)

def mc_floor_lamp():
    shade_lamp("walnut", "brass", "shade", 1.5, 0.0, True, 0.1)

def mc_dining_chair():
    dining_chair("mustard", "walnut", "splay", "curve")


# ---------------------------------------------------------------- scandinavian

def sc_sofa():
    seat_piece(1.9, 0.9, "grey_cloth", "white", "peg", 3, 0.08, 0.14, None, 0.4, "oak")

def sc_armchair():
    seat_piece(0.85, 0.85, "cream", "white", "peg", 1, 0.08, 0.1, None, 0.38, "oak")

def sc_coffee_table():
    coffee(0.9, 0.9, 0.38, "white", "oak", "peg", True, None)

def sc_shelf():
    h, w, d = 1.5, 0.9, 0.32
    for s in (-1, 1):
        box("pine", s * (w / 2 - 0.016), 0, 0, 0.032, d, h, 0.006)
    for z in (0.0, 0.36, 0.72, 1.08, h - 0.032):
        box("pine", 0, 0, z, w, d, 0.032, 0.006)
    box("white", 0, d / 2 - 0.01, 0.03, w - 0.06, 0.012, h - 0.06, 0.002)

def sc_bed():
    bed_piece(1.55, 2.1, "pine", "grey_cloth", "pine", "cream", 0.78, "peg", None, True)

def sc_floor_lamp():
    shade_lamp("oak", "oak", "shade", 1.45, 0.16, False, 0.2)

def sc_dining_chair():
    dining_chair("cream", "pine", "peg", "slat")


# ---------------------------------------------------------------- industrial

def ind_sofa():
    seat_piece(2.0, 0.92, "leather_black", "steel", "pipe", 3, 0.0, 0.12, None, 0.38, "steel")

def ind_armchair():
    seat_piece(0.9, 0.88, "leather_tan", "steel", "pipe", 1, 0.0, 0.1, None, 0.36, "steel")

def ind_coffee_table():
    coffee(1.05, 0.55, 0.42, "pine", "black", "pipe", False, "steel")

def ind_shelf():
    h, w, d = 1.9, 1.0, 0.34
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl("black", sx * (w / 2 - 0.02), sy * (d / 2 - 0.02), 0, 0.016, h)
    for z in (0.12, 0.6, 1.08, 1.56):
        box("pine", 0, 0, z, w, d, 0.04, 0.006)
        box("black", 0, 0, z - 0.02, w - 0.04, 0.02, 0.02, 0.003)

def ind_bed():
    bed_piece(1.6, 2.15, "black", "grey_cloth", "steel", "leather_black", 0.85, "pipe", None, True)

def ind_floor_lamp():
    shade_lamp("black", "steel", "black", 1.6, 0.0, True, 0.17)

def ind_dining_chair():
    dining_chair("leather_tan", "black", "pipe", "pad")


# ---------------------------------------------------------------- rustic cabin

def rus_sofa():
    seat_piece(2.0, 0.95, "rust", "pine", "block", 3, 0.0, 0.16, None, 0.4)

def rus_armchair():
    seat_piece(0.95, 0.9, "denim", "pine", "block", 1, 0.0, 0.14, None, 0.38)

def rus_coffee_table():
    coffee(1.0, 0.6, 0.45, "pine", "oak", "block", False, "oak")

def rus_hutch():
    h, w, d = 1.8, 1.2, 0.42
    storage(w, d, 0.85, "pine", "oak", "block", 2, 2, "black", "oak")
    for s in (-1, 1):
        box("pine", s * (w / 2 - 0.02), 0, 0.88, 0.04, d - 0.08, h - 0.88, 0.006)
    for z in (0.88, 1.3, h - 0.03):
        box("pine", 0, 0, z, w, d - 0.08, 0.03, 0.006)
    box("pine", 0, d / 2 - 0.08, 0.88, w, 0.02, h - 0.88, 0.003)
    for x in (-0.3, 0.1, 0.4):
        cyl("cream", x, 0, 1.3, 0.08, 0.03)

def rus_bed():
    bed_piece(1.65, 2.15, "oak", "red", "pine", "cream", 1.0, "block", None, True)

def rus_floor_lamp():
    shade_lamp("oak", "oak", "shade", 1.5, 0.18, False, 0.16)

def rus_dining_chair():
    dining_chair("pine", "oak", "block", "ladder")


# ---------------------------------------------------------------- art deco

def deco_sofa():
    seat_piece(2.0, 0.92, "emerald", "black", "gold", 3, 0.0, 0.18, "brass", 0.5)

def deco_armchair():
    seat_piece(0.92, 0.88, "blush", "black", "gold", 1, 0.0, 0.14, "brass", 0.48)

def deco_coffee_table():
    coffee(1.0, 0.6, 0.44, "black_marble", "brass", "gold", False, "brass", "brass")

def deco_cabinet():
    storage(1.3, 0.45, 0.95, "black", "black_marble", "gold", 2, 3, "brass", "marble")

def deco_bed():
    bed_piece(1.7, 2.2, "black", "emerald", "emerald", "cream", 1.25, "gold", "brass", False)

def deco_floor_lamp():
    shade_lamp("brass", "brass", "shade", 1.55, 0.19, False, 0.1)

def deco_dining_chair():
    dining_chair("emerald", "black", "gold", "pad", "brass")


def set_items(tag, name, sofa, armchair, coffee_t, storage_t, bed_t, lamp, chair_b, prices, storage_name,
              storage_cells=(4, 1), sound_fabric=2):
    p = prices
    return [
        item(f"{tag}_sofa", f"{name} sofa", C, (5, 3), p[0], sofa, sound=FABRIC, tags=LIV),
        item(f"{tag}_armchair", f"{name} armchair", C, (3, 3), p[1], armchair, sound=FABRIC, tags=LIV),
        item(f"{tag}_coffee_table", f"{name} coffee table", C, (3, 2), p[2], coffee_t,
             surfaces=[top(0.44, 0.9, 0.45)]),
        item(f"{tag}_{storage_name[0]}", f"{name} {storage_name[1]}", C, storage_cells, p[3], storage_t,
             surfaces=[top(0.8, storage_cells[0] * 0.4 - 0.2, 0.3)]),
        item(f"{tag}_bed", f"{name} bed", C, (4, 6), p[4], bed_t, sound=FABRIC, tags=BED,
             surfaces=[top(0.52, 1.3, 1.3, 0.2)]),
        item(f"{tag}_floor_lamp", f"{name} floor lamp", L, (1, 1), p[5], lamp, sound=METAL,
             light=(1.6, (0, 1.4, 0))),
        item(f"{tag}_dining_chair", f"{name} dining chair", C, (1, 1), p[6], chair_b),
    ]


CATALOG = (
    set_items("mc", "Mid-century", mc_sofa, mc_armchair, mc_coffee_table, mc_credenza, mc_bed,
              mc_floor_lamp, mc_dining_chair, (680, 380, 190, 420, 560, 150, 110), ("credenza", "credenza"))
    + set_items("sc", "Nordic", sc_sofa, sc_armchair, sc_coffee_table, sc_shelf, sc_bed,
                sc_floor_lamp, sc_dining_chair, (560, 300, 150, 230, 480, 90, 85), ("shelf", "shelf"), (3, 1))
    + set_items("ind", "Loft", ind_sofa, ind_armchair, ind_coffee_table, ind_shelf, ind_bed,
                ind_floor_lamp, ind_dining_chair, (720, 400, 170, 260, 520, 100, 90), ("shelf", "shelf"), (3, 1))
    + set_items("rus", "Cabin", rus_sofa, rus_armchair, rus_coffee_table, rus_hutch, rus_bed,
                rus_floor_lamp, rus_dining_chair, (540, 320, 160, 360, 500, 85, 80), ("hutch", "hutch"), (3, 1))
    + set_items("deco", "Deco", deco_sofa, deco_armchair, deco_coffee_table, deco_cabinet, deco_bed,
                deco_floor_lamp, deco_dining_chair, (1150, 640, 380, 720, 980, 260, 190), ("cabinet", "cabinet"), (3, 1))
)
