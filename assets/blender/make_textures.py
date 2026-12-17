# Paints the tileable surface textures the models and the game share: a tint map, a bump
# (normal) map and a roughness map for each kind of material. Everything is computed here.
import os

import bpy
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "textures")
N = 512
rng = np.random.default_rng(11)


def noise(cells_x, cells_y=None):
    """Smooth noise that repeats at the edges, 0 to 1. Cells are features across the tile."""
    cells_y = cells_y or cells_x
    fx = np.fft.fftfreq(N) * N
    gx, gy = np.meshgrid(fx, fx)
    spread = np.exp(-((gx / max(cells_x, 0.5)) ** 2 + (gy / max(cells_y, 0.5)) ** 2))
    out = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * spread))
    out -= out.mean()
    return np.clip(out / (out.std() * 5.0) + 0.5, 0, 1)


def fbm(cells, octaves=4):
    total, weight = 0, 0
    for i in range(octaves):
        total = total + noise(cells * 2 ** i) * 0.5 ** i
        weight += 0.5 ** i
    return total / weight


def cells(count):
    """Distance to the nearest and second nearest of scattered points, wrapping at the edges."""
    pts = rng.random((count, 2)) * N
    y, x = np.mgrid[0:N, 0:N]
    first = np.full((N, N), 1e9)
    second = np.full((N, N), 1e9)
    which = np.zeros((N, N), int)
    for i, (px, py) in enumerate(pts):
        dx = np.abs(x - px)
        dy = np.abs(y - py)
        d = np.hypot(np.minimum(dx, N - dx), np.minimum(dy, N - dy))
        closer = d < first
        second = np.where(closer, first, np.minimum(second, d))
        which = np.where(closer, i, which)
        first = np.where(closer, d, first)
    scale = N / np.sqrt(count)
    return first / scale, second / scale, which


def save(name, rgb):
    if rgb.ndim == 2:
        rgb = np.dstack([rgb] * 3)
    image = bpy.data.images.new(name, N, N, alpha=True)
    rgba = np.ones((N, N, 4), np.float32)
    rgba[..., :3] = np.clip(rgb, 0, 1)
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw = os.path.join(OUT, name + ".png")
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)


def normal_map(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, -dy, np.ones_like(dx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def material(name, albedo, height, rough, strength):
    save(name + "_albedo", albedo)
    save(name + "_normal", normal_map(height, strength))
    save(name + "_rough", rough)


y, x = np.mgrid[0:N, 0:N] / N


def wood():
    warp = fbm(3) * 2.2 + noise(2, 6) * 1.5
    rings = np.abs(np.sin((y * 14 + warp * 3.0) * np.pi)) ** 0.35
    fibres = noise(5, 150)
    pores = np.clip((noise(40, 220) - 0.62) * 4, 0, 1)
    tone = 0.66 + rings * 0.2 + fibres * 0.2 + noise(2) * 0.1 - pores * 0.18
    material("wood", tone, rings * 0.25 + fibres * 0.5 - pores * 0.8, 0.8 + pores * 0.2 - rings * 0.1, 1.6)


def weave(name, threads, slub, depth):
    u = x * threads + noise(6, 60) * slub
    v = y * threads + noise(60, 6) * slub
    over = (np.floor(u) + np.floor(v)) % 2
    a = np.abs(np.sin(u * np.pi)) ** 0.6
    b = np.abs(np.sin(v * np.pi)) ** 0.6
    height = np.where(over > 0, a, b)
    tone = 0.72 + height * 0.22 + (noise(90) - 0.5) * 0.25 + (noise(4) - 0.5) * 0.1
    material(name, tone, height + noise(150) * 0.4, 0.93 + height * 0.07, depth)


def velvet():
    nap = fbm(7)
    fuzz = noise(220)
    material("velvet", 0.74 + nap * 0.32 + (fuzz - 0.5) * 0.12, fuzz, 0.85 + nap * 0.15, 1.2)


def boucle():
    first, second, _ = cells(2600)
    loops = np.clip(1.0 - first * 1.5, 0, 1) ** 0.5
    material("boucle", 0.66 + loops * 0.36 + (noise(5) - 0.5) * 0.08, loops, np.full((N, N), 0.97), 5.0)


def leather():
    first, second, _ = cells(1100)
    crease = np.clip((second - first) * 3.0, 0, 1)
    fine = noise(200)
    tone = 0.78 + crease * 0.14 + (fbm(4) - 0.5) * 0.28
    material("leather", tone, crease + fine * 0.3, 0.75 + (1 - crease) * 0.25, 2.5)


def marble():
    warp = fbm(3) * 4 + fbm(9) * 1.2
    vein = 1 - np.abs(np.sin((x * 2 + y * 1 + warp) * np.pi))
    thin = 1 - np.abs(np.sin((x * 3 - y * 4 + warp * 1.7) * np.pi))
    tone = 0.97 - vein ** 6 * 0.3 - thin ** 18 * 0.25 - (fbm(5) - 0.5) * 0.12
    material("marble", tone, np.zeros((N, N)), 0.85 + noise(8) * 0.15, 0.0)


def stone():
    grain = fbm(30, 3)
    speck = noise(180)
    pits = np.clip((noise(60) - 0.66) * 5, 0, 1)
    tone = 0.62 + grain * 0.35 + (speck - 0.5) * 0.3 + (fbm(3) - 0.5) * 0.25 - pits * 0.15
    material("stone", tone, grain + speck * 0.3 - pits, 0.88 + speck * 0.12, 3.0)


def terrazzo():
    first, second, which = cells(520)
    shade = rng.random(520)[which]
    chip = (first < 0.42 + shade * 0.2) & (second - first > 0.12)
    tone = np.where(chip, 0.45 + shade * 0.55, 0.93) + (noise(120) - 0.5) * 0.08
    material("terrazzo", tone, np.zeros((N, N)), 0.9 + noise(20) * 0.1, 0.0)


def metal():
    streak = noise(2, 190)
    material("metal", 0.9 + (streak - 0.5) * 0.18, streak, 0.7 + streak * 0.6, 0.5)


def gloss():
    ripple = fbm(5)
    material("gloss", 0.95 + (ripple - 0.5) * 0.08, ripple, 0.8 + noise(30) * 0.3, 0.7)


def paint():
    grain = noise(130)
    material("paint", 0.95 + (fbm(5) - 0.5) * 0.1, grain + noise(30), 0.9 + grain * 0.2, 0.8)


def wicker():
    u, v = x * 16, y * 16
    over = (np.floor(u) + np.floor(v)) % 2
    a = np.abs(np.sin(u * np.pi * 3)) ** 0.5 * np.abs(np.sin(v * np.pi)) ** 0.3
    b = np.abs(np.sin(v * np.pi * 3)) ** 0.5 * np.abs(np.sin(u * np.pi)) ** 0.3
    height = np.where(over > 0, a, b)
    material("wicker", 0.5 + height * 0.45 + (noise(20) - 0.5) * 0.2, height, 0.8 + height * 0.1, 5.0)


def bark():
    furrow = np.abs(np.sin((x * 9 + fbm(5) * 2.5) * np.pi)) ** 0.3
    crack = noise(30, 8)
    height = furrow * 0.8 + crack * 0.5
    material("bark", 0.45 + height * 0.45 + (noise(90) - 0.5) * 0.2, height, np.full((N, N), 0.95), 6.0)


def leafy():
    first, second, which = cells(900)
    shade = rng.random(900)[which]
    tone = 0.55 + shade * 0.5 - first * 0.2
    material("leafy", tone, shade + 1 - first, np.full((N, N), 0.8), 2.5)


def make():
    os.makedirs(OUT, exist_ok=True)
    wood()
    weave("linen", 64, 0.55, 2.2)
    weave("canvas", 110, 0.3, 1.6)
    velvet()
    boucle()
    leather()
    marble()
    stone()
    terrazzo()
    metal()
    gloss()
    paint()
    wicker()
    bark()
    leafy()


if __name__ == "__main__":
    make()
    print("TEXTURES OK")
