"""Draws the desert biome's props: cacti, sandstone, a dry log, a cut cactus stump, an
adobe house, two harvestable plants and the ground dressing, plus the scorpion enemy.

Usage: python3 make_desert_art.py <assets_dir>
Same rules as the other art scripts: one art pixel is 2x2 screen units, images are
centred horizontally and the bottom edge is the object's base.
"""
import os
import random
import sys

import numpy as np
from PIL import Image

out = sys.argv[1]
for folder in ("world", "sprites"):
    os.makedirs(f"{out}/{folder}", exist_ok=True)


def c(r, g, b):
    return (int(r * 255), int(g * 255), int(b * 255))


def dark(col, amount):
    return tuple(int(v * (1 - amount)) for v in col)


def light(col, amount):
    return tuple(min(255, int(v + (255 - v) * amount)) for v in col)


def ellipse(cx, cy, rx, ry):
    return {
        (x, y)
        for x in range(int(cx - rx - 1), int(cx + rx + 2))
        for y in range(int(cy - ry - 1), int(cy + ry + 2))
        if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1
    }


def rect(x0, y0, x1, y1):
    return {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}


def paint(pixels, shape, color):
    for p in shape:
        pixels[p] = color


def save(name, pixels, size, edge, folder="world"):
    w, h = size
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for (x, y), col in pixels.items():
        if 0 <= x < w and 0 <= y < h:
            im.putpixel((x, y), col + (255,))
    solid = {p for p in pixels if 0 <= p[0] < w and 0 <= p[1] < h}
    for (x, y) in solid:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if q not in solid and 0 <= q[0] < w and 0 <= q[1] < h:
                im.putpixel(q, edge + (255,))
    im.resize((w * 2, h * 2), Image.NEAREST).save(f"{out}/{folder}/{name}.png", optimize=True)


GREEN = c(0.36, 0.58, 0.32)
GREEN_DARK = dark(GREEN, 0.28)
GREEN_LIGHT = light(GREEN, 0.18)
SAND_DARK = c(0.62, 0.48, 0.32)


def column(px, x0, x1, y0, y1):
    """A cactus arm: green with a light ridge on the left, a shadow on the right."""
    paint(px, rect(x0, y0, x1, y1), GREEN)
    paint(px, rect(x0, y0, x0, y1), GREEN_LIGHT)
    paint(px, rect(x1, y0, x1, y1), GREEN_DARK)
    for y in range(y0 + 1, y1, 3):
        px[(x0 + (x1 - x0) // 2, y)] = light(GREEN, 0.55)  # a spine


# ---------------------------------------------------------------- cacti
px = {}
column(px, 8, 11, 3, 21)
paint(px, {(8, 3), (11, 3), (8, 2), (11, 2), (9, 2), (10, 2)}, GREEN)
column(px, 3, 4, 7, 12)
paint(px, rect(3, 12, 8, 13), GREEN)
paint(px, rect(3, 13, 8, 13), GREEN_DARK)
column(px, 15, 16, 10, 15)
paint(px, rect(11, 15, 16, 16), GREEN)
paint(px, rect(11, 16, 16, 16), GREEN_DARK)
paint(px, rect(6, 21, 13, 21), SAND_DARK)
save("cactus_desert", px, (20, 22), dark(GREEN, 0.6))

px = {}
column(px, 6, 8, 2, 29)
paint(px, {(6, 2), (8, 2), (7, 1)}, GREEN)
column(px, 2, 3, 12, 18)
paint(px, rect(2, 18, 6, 19), GREEN)
paint(px, rect(2, 19, 6, 19), GREEN_DARK)
paint(px, {(9, 21), (10, 21), (11, 21)}, GREEN)
column(px, 10, 11, 14, 21)
paint(px, {(7, 15), (7, 16)}, c(0.95, 0.62, 0.70))
paint(px, rect(4, 29, 10, 29), SAND_DARK)
save("cactus_tall_desert", px, (14, 31), dark(GREEN, 0.6))

# a cut cactus stump (12 x 9)
px = {}
paint(px, rect(3, 3, 8, 7), GREEN)
paint(px, rect(3, 3, 3, 7), GREEN_LIGHT)
paint(px, rect(8, 3, 8, 7), GREEN_DARK)
paint(px, ellipse(5.5, 3, 3.2, 1.8), c(0.80, 0.86, 0.60))
paint(px, ellipse(5.5, 3, 1.6, 0.8), c(0.66, 0.74, 0.44))
paint(px, rect(2, 8, 9, 8), SAND_DARK)
save("stump_desert", px, (12, 9), dark(GREEN, 0.6))

# ---------------------------------------------------------------- sandstone and a dry log
base, hi = c(0.72, 0.54, 0.38), c(0.86, 0.72, 0.54)
px = {}
body = ellipse(8, 7, 6.5, 4.2)
paint(px, body, base)
paint(px, ellipse(6, 5.5, 3, 2), hi)
for p in body:
    if p[1] >= 10:
        px[p] = dark(base, 0.2)
paint(px, rect(4, 8, 11, 8), dark(base, 0.12))
save("rock_desert", px, (16, 12), dark(base, 0.5))

px = {}
body = ellipse(7, 9, 5.2, 7.2)
paint(px, body, base)
paint(px, ellipse(5.3, 6, 2.6, 3.2), hi)
for p in body:
    if p[1] >= 14:
        px[p] = dark(base, 0.2)
for y in (7, 10, 13):
    paint(px, {(x, y) for x in range(3, 12) if (x, y) in body}, dark(base, 0.14))
save("rock2_desert", px, (14, 18), dark(base, 0.5))

px = {}
for (cx, cy, rx, ry) in [(4, 6, 3.2, 2.4), (10, 5, 3.4, 2.8), (13, 7, 2.2, 1.8)]:
    s = ellipse(cx, cy, rx, ry)
    paint(px, s, base)
    paint(px, ellipse(cx - 1, cy - 1, rx * 0.5, ry * 0.45), hi)
save("rock3_desert", px, (17, 10), dark(base, 0.5))

px = {}
wood = c(0.62, 0.50, 0.36)
paint(px, rect(3, 3, 17, 7), wood)
paint(px, rect(3, 6, 17, 7), dark(wood, 0.25))
for x in range(5, 17, 3):
    px[(x, 4)] = dark(wood, 0.3)
paint(px, ellipse(3, 5, 2.2, 2.8), c(0.82, 0.70, 0.50))
paint(px, ellipse(3, 5, 1.0, 1.4), c(0.66, 0.52, 0.34))
paint(px, {(9, 2), (10, 1), (11, 2), (10, 2)}, wood)
save("log_desert", px, (21, 10), c(0.30, 0.20, 0.11))

# ---------------------------------------------------------------- adobe house (18 x 18)
px = {}
wall = c(0.84, 0.68, 0.46)
paint(px, rect(2, 6, 15, 16), wall)
paint(px, rect(2, 15, 15, 16), dark(wall, 0.15))
paint(px, rect(1, 4, 16, 6), light(wall, 0.15))
paint(px, rect(1, 6, 16, 6), dark(wall, 0.2))
for x in (2, 6, 10, 14):
    paint(px, {(x, 3), (x + 1, 3)}, light(wall, 0.15))
paint(px, rect(8, 11, 9, 16), c(0.40, 0.25, 0.14))
for wx in (4, 12):
    paint(px, rect(wx, 9, wx + 1, 10), c(0.30, 0.40, 0.50))
paint(px, rect(3, 8, 5, 8), c(0.70, 0.30, 0.22))
save("house_desert", px, (18, 18), c(0.28, 0.18, 0.10))

# ---------------------------------------------------------------- harvestable plants (12 x 12)


def plant(name, shapes):
    px = {}
    for shape, colour in shapes:
        paint(px, shape, colour)
    save(name, px, (12, 12), (25, 30, 22))


aloe = c(0.46, 0.68, 0.52)
plant(
    "plant_aloe",
    [
        (ellipse(5.5, 9, 4, 1.4), c(0.30, 0.50, 0.36)),
        ({(5, 1), (5, 2), (5, 3), (6, 2), (6, 3), (5, 4), (6, 4), (5, 5), (6, 5), (5, 6), (6, 6), (5, 7), (6, 7), (5, 8), (6, 8)}, aloe),
        ({(2, 3), (3, 4), (3, 5), (4, 6), (4, 7), (3, 6)}, aloe),
        ({(9, 3), (8, 4), (8, 5), (7, 6), (7, 7), (8, 6)}, aloe),
        ({(1, 6), (2, 7), (3, 8), (10, 6), (9, 7), (8, 8)}, c(0.38, 0.58, 0.44)),
    ],
)
plant(
    "plant_prickly_pear",
    [
        (ellipse(4, 7, 2.6, 2.2) | ellipse(7.5, 5, 2.4, 2.0) | ellipse(6, 8.5, 2.6, 1.6), c(0.38, 0.60, 0.34)),
        ({(3, 5), (3, 6), (4, 8), (7, 7), (8, 3), (7, 4)}, c(0.85, 0.22, 0.40)),
        ({(4, 6), (7, 5), (6, 8), (8, 5)}, light(c(0.38, 0.60, 0.34), 0.5)),
    ],
)

# ---------------------------------------------------------------- ground dressing atlas (8 cells of 32x32)


def decor_cell(shapes, offset):
    cell = {}
    for shape, colour in shapes:
        paint(cell, {(x + offset[0], y + offset[1]) for x, y in shape}, colour)
    return cell


def atlas(name, cells):
    img = Image.new("RGBA", (32 * len(cells), 32), (0, 0, 0, 0))
    for i, cell in enumerate(cells):
        for (x, y), col in cell.items():
            if 0 <= x < 16 and 0 <= y < 16:
                img.paste(col + (255,), (i * 32 + x * 2, y * 2, i * 32 + x * 2 + 2, y * 2 + 2))
    img.save(f"{out}/world/{name}.png", optimize=True)


ripple, ripple_hi = c(0.80, 0.68, 0.48), c(0.94, 0.86, 0.68)
tuft = c(0.62, 0.58, 0.28)
desert_cells = [
    decor_cell([({(0, 2), (1, 1), (2, 1), (3, 1), (4, 2)}, ripple), ({(1, 0), (2, 0), (3, 0)}, ripple_hi)], (5, 6)),
    decor_cell([({(0, 1), (1, 0), (2, 0), (3, 1), (4, 1), (5, 0), (6, 0)}, ripple)], (4, 7)),
    decor_cell([({(0, 3), (0, 2)}, tuft), ({(1, 3), (1, 1), (1, 2)}, tuft), ({(2, 3), (2, 2)}, tuft), ({(3, 3)}, tuft)], (7, 6)),
    decor_cell([(ellipse(1, 1, 1.4, 1.0), c(0.70, 0.58, 0.44)), (ellipse(4, 2, 1.0, 0.8), c(0.60, 0.48, 0.36)), ({(0, 0)}, c(0.88, 0.78, 0.62))], (6, 7)),
    decor_cell([({(1, 1), (1, 2), (1, 3), (0, 2), (2, 1)}, GREEN), ({(1, 0)}, c(0.95, 0.70, 0.78))], (7, 6)),
    decor_cell([({(0, 0), (1, 0), (2, 0), (3, 0), (1, 1), (2, 1)}, c(0.92, 0.88, 0.78)), ({(0, 1), (3, 1)}, c(0.92, 0.88, 0.78))], (6, 8)),
    decor_cell([({(0, 0), (1, 1), (2, 2), (3, 3)}, SAND_DARK), ({(2, 1), (3, 0), (1, 2)}, SAND_DARK)], (6, 6)),
    decor_cell([({(0, 1), (1, 0), (2, 1), (1, 2)}, c(0.90, 0.78, 0.60)), ({(1, 1)}, c(0.78, 0.64, 0.46))], (7, 7)),
]
atlas("decor_desert", desert_cells)

# ---------------------------------------------------------------- the scorpion (16 x 16 shown at 32 x 32)
OUTLINE = (30, 24, 34, 255)
body, shine, shade = c(0.80, 0.50, 0.24), c(0.94, 0.70, 0.38), c(0.52, 0.28, 0.14)
img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
px = {}
# legs
for x in (4, 6, 8, 10):
    px[(x, 14)] = shade
    px[(x - 1, 15)] = shade
# body and head
paint(px, ellipse(8, 11, 5.0, 2.7), body)
paint(px, {(x, 9) for x in range(5, 11)}, shine)
paint(px, {(x, 13) for x in range(4, 12)}, shade)
paint(px, ellipse(12, 10.5, 2.0, 1.6), body)
px[(13, 10)] = (30, 30, 40)
# claws
paint(px, {(14, 8), (15, 8), (15, 9)}, body)
paint(px, {(14, 13), (15, 13), (15, 12)}, body)
paint(px, {(15, 7)}, shine)
# the tail curls up over the back
for p in [(3, 10), (2, 9), (2, 8), (2, 7), (3, 6), (4, 5), (5, 4), (6, 4), (7, 4), (8, 5), (9, 6)]:
    px[p] = body
for p in [(3, 9), (3, 8), (3, 7), (4, 6)]:
    px[p] = body
for p in [(5, 4), (6, 4), (7, 4)]:
    px[p] = shine
px[(9, 7)] = c(0.85, 0.20, 0.16)
px[(9, 6)] = c(0.85, 0.20, 0.16)
for (x, y), col in px.items():
    if 0 <= x < 16 and 0 <= y < 16:
        img.putpixel((x, y), col + (255,))
arr = np.array(img)
solid = arr[..., 3] > 0
res = arr.copy()
for y in range(16):
    for x in range(16):
        if solid[y, x]:
            continue
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < 16 and 0 <= ny < 16 and solid[ny, nx]:
                res[y, x] = OUTLINE
                break
Image.fromarray(res).resize((32, 32), Image.NEAREST).save(f"{out}/sprites/scorpion.png", optimize=True)
