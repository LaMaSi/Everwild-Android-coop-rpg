"""More world pixel art: snow-capped trees, pines, rock and log variants, harvestable
plants, ground dressing, the merchant camp, a coin and the long sword.

Usage: python3 make_world_art_extra.py <assets_dir>
Same rules as make_world_art.py: one art pixel is 2x2 screen units, images are centred
horizontally, and the bottom edge is the object's base.
"""
import os
import random
import sys

from PIL import Image

out = sys.argv[1]
for folder in ("world", "weapons", "ui"):
    os.makedirs(f"{out}/{folder}", exist_ok=True)


def c(r, g, b):
    return (int(r * 255), int(g * 255), int(b * 255))


def dark(col, amount):
    return tuple(int(v * (1 - amount)) for v in col)


def light(col, amount):
    return tuple(min(255, int(v + (255 - v) * amount)) for v in col)


def disc(cx, cy, r):
    return {(x, y) for x in range(int(cx - r - 1), int(cx + r + 2)) for y in range(int(cy - r - 1), int(cy + r + 2)) if (x - cx) ** 2 + (y - cy) ** 2 <= r * r}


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


def save(name, pixels, size, edge, folder="world", outline=True):
    w, h = size
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for (x, y), col in pixels.items():
        if 0 <= x < w and 0 <= y < h:
            im.putpixel((x, y), col + (255,))
    if outline:
        solid = {p for p in pixels if 0 <= p[0] < w and 0 <= p[1] < h}
        for (x, y) in solid:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                q = (x + dx, y + dy)
                if q not in solid and 0 <= q[0] < w and 0 <= q[1] < h:
                    im.putpixel(q, edge + (255,))
    im.resize((w * 2, h * 2), Image.NEAREST).save(f"{out}/{folder}/{name}.png", optimize=True)


SNOW = c(0.95, 0.97, 1.0)
SNOW_SHADE = c(0.78, 0.86, 0.95)

# ---------------------------------------------------------------- trees
# Snow-biome round tree: a snow cap on the top of EACH leaf sphere.
canopy = [c(0.16, 0.36, 0.30), c(0.19, 0.41, 0.33), c(0.13, 0.31, 0.26)]
trunk_col = c(0.30, 0.22, 0.16)
px = {}
trunk = rect(9, 14, 10, 17) | rect(8, 18, 11, 18) | rect(7, 19, 12, 19) | {(6, 20), (7, 20), (12, 20), (13, 20)}
paint(px, trunk, trunk_col)
paint(px, rect(10, 14, 10, 17) | rect(11, 18, 11, 18) | rect(11, 19, 12, 19) | {(12, 20), (13, 20)}, dark(trunk_col, 0.25))
paint(px, {(9, 19), (10, 19)}, dark(trunk_col, 0.35))
for (cx, cy, r), col in zip([(10, 8, 6.5), (5, 11, 4), (15, 11, 4)], canopy):
    sphere = disc(cx, cy, r)
    paint(px, sphere, col)
    for (x, y) in sphere:
        ragged = ((x * 5 + y * 3) % 3 - 1) * 0.5
        if y - cy < -r * 0.30 + ragged:
            px[(x, y)] = SNOW
        elif y - cy < -r * 0.30 + ragged + 1.2 and (x + y) % 2 == 0:
            px[(x, y)] = SNOW_SHADE
save("tree_snow", px, (20, 22), dark(canopy[0], 0.6))

# ---------------------------------------------------------------- pines (needle trees)


def pine(name, needles, snowy):
    px = {}
    trunk_c = c(0.33, 0.22, 0.13)
    trunk = rect(8, 22, 9, 24) | {(7, 25), (8, 25), (9, 25), (10, 25)}
    paint(px, trunk, trunk_c)
    paint(px, {(9, 22), (9, 23), (9, 24), (10, 25)}, dark(trunk_c, 0.25))
    # three stacked tiers, each wider than the one above
    tiers = [(1, 9, 3), (7, 15, 4), (13, 21, 6)]  # (top y, bottom y, half-width at bottom)
    for index, (top, bottom, half) in enumerate(tiers):
        for y in range(top, bottom + 1):
            width = 1 + (half - 1) * (y - top) / max(1, bottom - top)
            for x in range(int(9 - width), int(9 + width) + 1):
                shade = needles[index % len(needles)]
                if (x + y) % 3 == 0:
                    shade = dark(shade, 0.12)
                px[(x, y)] = shade
        if snowy:
            # snow lying on the upper part of every tier
            for y in range(top, top + 3):
                width = 1 + (half - 1) * (y - top) / max(1, bottom - top)
                for x in range(int(9 - width), int(9 + width) + 1):
                    if abs(x - 9) <= width - 0.3:
                        px[(x, y)] = SNOW if y < top + 2 else SNOW_SHADE
    save(name, px, (18, 27), dark(needles[0], 0.6))


pine("pine_grass", [c(0.12, 0.34, 0.20), c(0.15, 0.40, 0.23), c(0.10, 0.29, 0.17)], False)
pine("pine_snow", [c(0.13, 0.31, 0.27), c(0.16, 0.36, 0.30), c(0.11, 0.27, 0.23)], True)

# ---------------------------------------------------------------- rocks and logs
for biome, rock_cols in {"grass": (c(0.50, 0.50, 0.52), c(0.64, 0.64, 0.66)), "snow": (c(0.58, 0.62, 0.68), c(0.88, 0.92, 0.97))}.items():
    base, hi = rock_cols
    # a tall boulder
    px = {}
    body = ellipse(7, 9, 5.2, 7.2)
    paint(px, body, base)
    paint(px, ellipse(5.3, 6, 2.6, 3.2), hi)
    for p in body:
        if p[1] >= 14:
            px[p] = dark(base, 0.2)
    for p in [(8, 8), (9, 9), (9, 10), (10, 11)]:
        px[p] = dark(base, 0.35)
    if biome == "snow":
        for p in body:
            if p[1] < 5:
                px[p] = SNOW
    save(f"rock2_{biome}", px, (14, 18), dark(base, 0.5))
    # a cluster of three small stones
    px = {}
    for (cx, cy, rx, ry) in [(4, 6, 3.2, 2.4), (10, 5, 3.4, 2.8), (13, 7, 2.2, 1.8)]:
        s = ellipse(cx, cy, rx, ry)
        paint(px, s, base)
        paint(px, ellipse(cx - 1, cy - 1, rx * 0.5, ry * 0.45), hi)
    save(f"rock3_{biome}", px, (17, 10), dark(base, 0.5))
    # a fallen log
    px = {}
    bark = c(0.38, 0.25, 0.15)
    paint(px, rect(3, 3, 17, 7), bark)
    paint(px, rect(3, 6, 17, 7), dark(bark, 0.25))
    for x in range(5, 17, 3):
        px[(x, 4)] = dark(bark, 0.3)
    paint(px, ellipse(3, 5, 2.2, 2.8), c(0.74, 0.58, 0.36))
    paint(px, ellipse(3, 5, 1.0, 1.4), c(0.58, 0.42, 0.24))
    if biome == "snow":
        paint(px, rect(5, 2, 17, 3), SNOW)
    save(f"log_{biome}", px, (21, 10), c(0.20, 0.12, 0.07))

# ---------------------------------------------------------------- harvestable plants (12 x 12)


def plant(name, shapes):
    px = {}
    for shape, colour in shapes:
        paint(px, shape, colour)
    save(name, px, (12, 12), (25, 30, 22))


leaf = c(0.30, 0.62, 0.30)
plant(
    "plant_herb",
    [
        (rect(5, 6, 6, 10), c(0.22, 0.50, 0.24)),
        (ellipse(3, 6, 2.2, 1.3) | ellipse(8, 6, 2.2, 1.3) | ellipse(4, 3, 1.6, 1.8) | ellipse(7, 3, 1.6, 1.8), leaf),
        ({(5, 1), (6, 1), (5, 2), (6, 2)}, c(0.98, 0.98, 0.92)),
    ],
)
plant(
    "plant_mushroom",
    [
        (rect(5, 6, 6, 10), c(0.90, 0.86, 0.76)),
        (ellipse(5.5, 5, 4.2, 2.8) & {(x, y) for x in range(12) for y in range(0, 6)}, c(0.80, 0.22, 0.20)),
        ({(3, 3), (6, 2), (8, 4)}, c(0.97, 0.95, 0.90)),
    ],
)
plant(
    "plant_berries",
    [
        (ellipse(5.5, 6.5, 4.8, 3.6), c(0.24, 0.52, 0.26)),
        (ellipse(4, 5, 2, 1.4), c(0.32, 0.62, 0.32)),
        ({(3, 7), (6, 5), (8, 7), (5, 8), (7, 4)}, c(0.85, 0.15, 0.25)),
    ],
)
plant(
    "plant_frostbloom",
    [
        (rect(5, 6, 6, 10), c(0.45, 0.62, 0.62)),
        (ellipse(5.5, 3.5, 3.6, 3.0), c(0.70, 0.88, 0.98)),
        (ellipse(5.5, 3.5, 1.4, 1.2), c(0.95, 0.99, 1.0)),
        ({(2, 7), (3, 7), (8, 7), (9, 7)}, c(0.45, 0.62, 0.62)),
    ],
)
plant(
    "plant_snow_mushroom",
    [
        (rect(5, 6, 6, 10), c(0.86, 0.90, 0.94)),
        (ellipse(5.5, 5, 4.2, 2.8) & {(x, y) for x in range(12) for y in range(0, 6)}, c(0.45, 0.58, 0.78)),
        ({(3, 3), (6, 2), (8, 4)}, c(0.92, 0.96, 1.0)),
        (rect(2, 1, 9, 1), SNOW),
    ],
)
plant(
    "plant_winterberry",
    [
        (ellipse(5.5, 6.5, 4.8, 3.6), c(0.16, 0.38, 0.32)),
        (rect(2, 3, 9, 3), SNOW),
        ({(3, 7), (6, 5), (8, 7), (5, 8), (7, 4)}, c(0.45, 0.35, 0.80)),
    ],
)

# ---------------------------------------------------------------- ground dressing atlas (8 cells of 32x32)
rng = random.Random(11)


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


g1, g2 = c(0.20, 0.46, 0.22), c(0.26, 0.55, 0.28)
grass_cells = [
    decor_cell([({(0, 2), (1, 1), (1, 2), (2, 0), (2, 1), (2, 2), (3, 1), (3, 2), (4, 2)}, g1)], (6, 6)),
    decor_cell([({(0, 3), (1, 1), (1, 2), (1, 3), (2, 2), (2, 3), (3, 0), (3, 1), (3, 2), (3, 3)}, g2)], (5, 5)),
    decor_cell([({(0, 3), (0, 2)}, g1), ({(1, 0), (1, 1)}, c(0.95, 0.85, 0.25)), ({(0, 1)}, c(0.95, 0.85, 0.25)), ({(1, 2), (1, 3)}, g1)], (7, 6)),
    decor_cell([({(0, 3), (0, 2)}, g1), ({(0, 0), (0, 1), (1, 1), (-1, 1)}, c(0.97, 0.97, 0.95)), ({(0, 1)}, c(0.95, 0.85, 0.25))], (8, 6)),
    decor_cell([(ellipse(1, 1, 1.4, 1.0), c(0.60, 0.60, 0.62)), (ellipse(4, 2, 1.0, 0.8), c(0.50, 0.50, 0.52)), ({(0, 0)}, c(0.75, 0.75, 0.77))], (6, 7)),
    decor_cell([({(0, 2), (0, 1)}, c(0.88, 0.84, 0.74)), ({(-1, 0), (0, 0), (1, 0)}, c(0.78, 0.25, 0.22)), ({(3, 2), (3, 1)}, c(0.88, 0.84, 0.74)), ({(2, 0), (3, 0), (4, 0)}, c(0.78, 0.25, 0.22))], (6, 7)),
    decor_cell([({(0, 0), (1, 0), (2, 0), (1, 1), (0, 1), (2, 1)}, c(0.36, 0.60, 0.30)), ({(1, 2)}, g1)], (7, 7)),
    decor_cell([({(0, 0), (1, 1), (2, 2), (3, 3), (4, 3)}, c(0.42, 0.30, 0.18)), ({(2, 1), (3, 0)}, c(0.42, 0.30, 0.18))], (5, 6)),
]
atlas("decor_grass", grass_cells)

ice = c(0.72, 0.86, 0.96)
snow_cells = [
    decor_cell([({(0, 2), (1, 1), (1, 2), (2, 0), (2, 1), (2, 2), (3, 1), (3, 2), (4, 2)}, c(0.84, 0.90, 0.96))], (6, 6)),
    decor_cell([({(0, 1), (1, 0), (2, 1), (3, 0), (4, 1)}, c(0.80, 0.88, 0.96)), ({(0, 2), (1, 1), (2, 2), (3, 1), (4, 2)}, c(0.88, 0.93, 0.98))], (5, 6)),
    decor_cell([({(0, 2), (1, 1), (1, 2), (1, 3)}, ice), ({(1, 0)}, c(0.95, 0.99, 1.0)), ({(0, 1), (2, 1)}, ice)], (7, 6)),
    decor_cell([(ellipse(1, 1, 1.6, 1.1), c(0.62, 0.68, 0.76)), ({(0, 0), (1, 0), (2, 0)}, SNOW), (ellipse(4, 2, 1.0, 0.8), c(0.55, 0.62, 0.72))], (6, 7)),
    decor_cell([({(0, 2), (0, 1), (0, 0)}, ice), ({(2, 3), (2, 2), (2, 1)}, c(0.80, 0.92, 1.0)), ({(4, 2), (4, 1)}, ice)], (6, 6)),
    decor_cell([({(0, 0), (1, 1), (2, 2), (3, 3), (4, 3)}, c(0.40, 0.30, 0.22)), ({(2, 1), (3, 0)}, c(0.40, 0.30, 0.22)), ({(0, -1), (1, -1), (2, -1)}, SNOW)], (5, 6)),
    decor_cell([({(0, 1), (1, 0), (2, 1), (1, 2)}, c(0.86, 0.92, 0.98)), ({(1, 1)}, c(0.70, 0.82, 0.94))], (7, 7)),
    decor_cell([({(0, 2), (0, 1)}, c(0.50, 0.65, 0.55)), ({(1, 2), (1, 0), (1, 1)}, c(0.45, 0.60, 0.50)), ({(2, 2), (2, 1)}, c(0.50, 0.65, 0.55))], (7, 6)),
]
atlas("decor_snow", snow_cells)

# ---------------------------------------------------------------- merchant camp
wood = c(0.50, 0.34, 0.18)
# crates
px = {}
paint(px, rect(1, 1, 9, 9), wood)
paint(px, rect(1, 1, 9, 1), light(wood, 0.2))
paint(px, rect(1, 5, 9, 5), dark(wood, 0.25))
paint(px, {(x, x) for x in range(2, 9)}, dark(wood, 0.3))
paint(px, rect(1, 9, 9, 9), dark(wood, 0.3))
save("crate", px, (11, 11), c(0.22, 0.13, 0.07))
px = {}
paint(px, rect(1, 7, 9, 15), wood)
paint(px, rect(1, 7, 9, 7), light(wood, 0.2))
paint(px, rect(1, 11, 9, 11), dark(wood, 0.25))
paint(px, rect(3, 0, 10, 6), c(0.58, 0.40, 0.22))
paint(px, rect(3, 0, 10, 0), light(c(0.58, 0.40, 0.22), 0.2))
paint(px, rect(3, 3, 10, 3), dark(c(0.58, 0.40, 0.22), 0.25))
save("crates", px, (13, 17), c(0.22, 0.13, 0.07))

# wagon (32 x 22)
px = {}
bed = c(0.46, 0.31, 0.17)
paint(px, rect(3, 12, 27, 16), bed)
paint(px, rect(3, 12, 27, 12), light(bed, 0.2))
paint(px, rect(3, 16, 27, 16), dark(bed, 0.3))
cloth = c(0.90, 0.86, 0.74)
for x in range(5, 26):
    top = 3 + int(((x - 15.5) / 10.5) ** 2 * 5)
    for y in range(top, 12):
        px[(x, y)] = cloth if (x // 3) % 2 == 0 else light(cloth, 0.12)
paint(px, rect(25, 13, 30, 14), dark(bed, 0.1))
for wx in (8, 21):
    paint(px, disc(wx, 17, 3.4), c(0.30, 0.20, 0.11))
    paint(px, disc(wx, 17, 1.6), c(0.55, 0.42, 0.26))
save("wagon", px, (33, 22), c(0.20, 0.12, 0.07))

# merchant tent (22 x 16)
px = {}
blue, cream = c(0.22, 0.38, 0.62), c(0.92, 0.88, 0.76)
for y in range(1, 14):
    half = int(y * 0.82) + 1
    for x in range(11 - half, 11 + half):
        px[(x, y)] = blue if ((x + 40) // 3) % 2 == 0 else cream
paint(px, rect(10, 8, 11, 13), c(0.10, 0.07, 0.10))
paint(px, {(10, 0), (11, 0), (10, 1)}, c(0.75, 0.2, 0.2))
save("tent_merchant", px, (22, 16), c(0.12, 0.18, 0.30))

# ---------------------------------------------------------------- coin (12 x 12)
px = {}
gold = c(0.98, 0.80, 0.22)
paint(px, disc(5.5, 5.5, 5.0), gold)
paint(px, disc(5.5, 5.5, 3.4), dark(gold, 0.18))
paint(px, disc(5.5, 5.5, 2.6), gold)
paint(px, {(3, 2), (4, 1), (2, 3)}, c(1.0, 0.95, 0.65))
paint(px, rect(5, 3, 6, 8), dark(gold, 0.35))
save("coin", px, (12, 12), c(0.45, 0.28, 0.05), folder="ui")

# ---------------------------------------------------------------- long sword (swing 16x30, held 16x22)
px = {}
paint(px, rect(7, 3, 9, 20), c(0.84, 0.86, 0.91))
paint(px, rect(8, 3, 8, 19), c(0.96, 0.97, 0.99))
paint(px, {(8, 1), (8, 2), (7, 3), (9, 3)}, c(0.92, 0.94, 0.98))
paint(px, rect(4, 21, 12, 22), c(0.75, 0.59, 0.24))
paint(px, rect(7, 23, 9, 26), c(0.40, 0.26, 0.14))
paint(px, rect(6, 27, 10, 27), c(0.75, 0.59, 0.24))
save("long_sword", px, (16, 30), (30, 24, 34), folder="weapons")
px = {}
paint(px, rect(7, 3, 9, 12), c(0.84, 0.86, 0.91))
paint(px, rect(8, 3, 8, 11), c(0.96, 0.97, 0.99))
paint(px, {(8, 1), (8, 2), (7, 3), (9, 3)}, c(0.92, 0.94, 0.98))
paint(px, rect(5, 13, 11, 13), c(0.75, 0.59, 0.24))
paint(px, rect(7, 14, 9, 16), c(0.40, 0.26, 0.14))
paint(px, rect(6, 17, 10, 17), c(0.75, 0.59, 0.24))
save("long_sword_held", px, (16, 22), (30, 24, 34), folder="weapons")

# ---------------------------------------------------------------- contact sheet
names = [
    "tree_snow", "pine_grass", "pine_snow", "rock2_grass", "rock3_grass", "rock2_snow", "log_grass", "log_snow",
    "plant_herb", "plant_mushroom", "plant_berries", "plant_frostbloom", "plant_snow_mushroom", "plant_winterberry",
    "crate", "crates", "wagon", "tent_merchant",
]
sheet = Image.new("RGBA", (1300, 80), (80, 120, 80, 255))
x = 6
for n in names:
    im = Image.open(f"{out}/world/{n}.png")
    sheet.alpha_composite(im, (x, 76 - im.height))
    x += im.width + 6
for n, folder in [("coin", "ui"), ("long_sword", "weapons"), ("long_sword_held", "weapons")]:
    im = Image.open(f"{out}/{folder}/{n}.png")
    sheet.alpha_composite(im, (x, 76 - im.height))
    x += im.width + 6
sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save("/tmp/world_extra_preview.png")
atlas_sheet = Image.new("RGBA", (520, 150), (80, 120, 80, 255))
atlas_sheet.alpha_composite(Image.open(f"{out}/world/decor_grass.png"), (4, 4))
atlas_sheet.alpha_composite(Image.open(f"{out}/world/decor_snow.png"), (4, 44))
atlas_sheet.resize((atlas_sheet.width * 2, atlas_sheet.height * 2), Image.NEAREST).save("/tmp/decor_preview.png")
