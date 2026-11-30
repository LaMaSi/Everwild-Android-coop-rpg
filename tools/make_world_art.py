"""Draws the world's props as pixel art at the same pixel size as the characters
(one art pixel = 2x2 screen units), so everything in the world matches.

Usage: python3 make_world_art.py <assets_dir>
Writes <assets_dir>/world/*.png and <assets_dir>/weapons/short_sword_held.png.
Every image is centred horizontally and its bottom edge is the object's base.
"""
import os
import sys

from PIL import Image

out = sys.argv[1]
os.makedirs(f"{out}/world", exist_ok=True)
os.makedirs(f"{out}/weapons", exist_ok=True)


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


def save(name, pixels, size, edge, folder="world"):
    w, h = size
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for (x, y), col in pixels.items():
        if 0 <= x < w and 0 <= y < h:
            im.putpixel((x, y), col + (255,))
    # One art-pixel outline in a dark tone of the object's own colour.
    solid = {p for p, col in pixels.items() if 0 <= p[0] < w and 0 <= p[1] < h}
    for (x, y) in solid:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if q not in solid and 0 <= q[0] < w and 0 <= q[1] < h:
                im.putpixel(q, edge + (255,))
    im.resize((w * 2, h * 2), Image.NEAREST).save(f"{out}/{folder}/{name}.png", optimize=True)


BIOMES = {
    "grass": {
        "trunk": c(0.35, 0.24, 0.14),
        "canopy": [c(0.15, 0.38, 0.18), c(0.18, 0.43, 0.20), c(0.13, 0.34, 0.16)],
        "rock": [c(0.50, 0.50, 0.52), c(0.62, 0.62, 0.64)],
        "roof": c(0.60, 0.25, 0.20),
        "roof_light": c(0.74, 0.36, 0.28),
    },
    "snow": {
        "trunk": c(0.30, 0.22, 0.16),
        "canopy": [c(0.18, 0.34, 0.30), c(0.86, 0.91, 0.96), c(0.22, 0.38, 0.34)],
        "rock": [c(0.58, 0.62, 0.68), c(0.90, 0.93, 0.97)],
        "roof": c(0.88, 0.92, 0.97),
        "roof_light": c(1.0, 1.0, 1.0),
    },
}

previews = []
for biome, pal in BIOMES.items():
    # --- tree (20 x 22) ---
    px = {}
    # A trunk that widens into roots at the base.
    trunk = rect(9, 14, 10, 17) | rect(8, 18, 11, 18) | rect(7, 19, 12, 19) | {(6, 20), (7, 20), (12, 20), (13, 20)}
    main, left, right = disc(10, 8, 6.5), disc(5, 11, 4), disc(15, 11, 4)
    paint(px, trunk, pal["trunk"])
    paint(px, rect(10, 14, 10, 17) | rect(11, 18, 11, 18) | rect(11, 19, 12, 19) | {(12, 20), (13, 20)}, dark(pal["trunk"], 0.25))
    paint(px, {(9, 19), (10, 19)}, dark(pal["trunk"], 0.35))
    paint(px, main, pal["canopy"][0])
    paint(px, left, pal["canopy"][1])
    paint(px, right, pal["canopy"][2])
    for p in main - left - right:
        if (p[0] - 10) + (p[1] - 8) < -5:
            px[p] = light(pal["canopy"][0], 0.18)
    save(f"tree_{biome}", px, (20, 22), dark(pal["canopy"][0], 0.55))

    # --- rock (16 x 12) ---
    px = {}
    body = ellipse(8, 7, 6.5, 4.2)
    paint(px, body, pal["rock"][0])
    paint(px, ellipse(6, 5.5, 3, 2), pal["rock"][1])
    for p in body:
        if p[1] >= 10:
            px[p] = dark(pal["rock"][0], 0.2)
    save(f"rock_{biome}", px, (16, 12), dark(pal["rock"][0], 0.5))

    # --- house (18 x 18) ---
    px = {}
    wall = c(0.78, 0.66, 0.48)
    paint(px, rect(2, 8, 15, 16), wall)
    paint(px, rect(2, 15, 15, 16), dark(wall, 0.15))
    for y in range(2, 9):
        half = (y - 2) + 3
        for x in range(max(0, 9 - half), min(18, 9 + half)):
            px[(x, y)] = pal["roof"] if (x + y) % 5 else pal["roof_light"]
    paint(px, rect(8, 12, 9, 16), c(0.35, 0.22, 0.12))
    for wx in (4, 12):
        paint(px, rect(wx, 10, wx + 1, 11), c(0.72, 0.86, 0.95))
    save(f"house_{biome}", px, (18, 18), c(0.22, 0.14, 0.10))
    # --- stump (12 x 9), left behind when a tree is chopped down ---
    px = {}
    paint(px, rect(2, 3, 9, 6), pal["trunk"])
    paint(px, rect(8, 3, 9, 6), dark(pal["trunk"], 0.25))
    paint(px, {(1, 6), (2, 7), (9, 7), (10, 6), (3, 7), (8, 7)}, dark(pal["trunk"], 0.2))
    paint(px, ellipse(5.5, 3, 4.2, 2.2), c(0.74, 0.58, 0.36))
    paint(px, ellipse(5.5, 3, 2.2, 1.0), c(0.60, 0.44, 0.26))
    save(f"stump_{biome}", px, (12, 9), c(0.20, 0.12, 0.07))
    previews.append((f"tree_{biome}", f"rock_{biome}", f"house_{biome}"))

# --- tent (16 x 13) ---
px = {}
cloth = c(0.55, 0.22, 0.18)
for y in range(1, 12):
    half = int(y * 0.7) + 1
    for x in range(8 - half, 8 + half):
        px[(x, y)] = cloth if x != 7 and x != 8 else light(cloth, 0.2)
paint(px, rect(7, 8, 8, 11), c(0.12, 0.06, 0.06))
save("tent", px, (16, 13), c(0.20, 0.08, 0.07))

# --- campfire (8 x 8) ---
px = {}
paint(px, {(1, 6), (2, 6), (3, 6), (4, 6), (5, 6), (6, 6), (2, 5), (5, 5)}, c(0.36, 0.22, 0.12))
paint(px, {(3, 3), (4, 3), (3, 4), (4, 4), (3, 5), (4, 5), (2, 4), (5, 4)}, c(1.0, 0.55, 0.15))
paint(px, {(3, 4), (4, 4), (3, 5), (4, 5)}, c(1.0, 0.85, 0.3))
paint(px, {(3, 2), (4, 2), (4, 1)}, c(1.0, 0.65, 0.2))
save("campfire", px, (8, 8), c(0.25, 0.10, 0.05))

# --- dungeon entrance (18 x 16) ---
px = {}
stone = c(0.46, 0.46, 0.50)
paint(px, rect(1, 4, 16, 14), stone)
for y in (6, 9, 12):
    paint(px, rect(1, y, 16, y), dark(stone, 0.15))
paint(px, rect(6, 9, 11, 14), c(0.05, 0.04, 0.06))
paint(px, disc(8.5, 9, 3.2) | rect(6, 9, 11, 14), c(0.05, 0.04, 0.06))
paint(px, rect(5, 3, 12, 3), light(stone, 0.12))
save("dungeon", px, (18, 16), dark(stone, 0.55))

# --- dock / exit gate (24 x 14) ---
px = {}
wood = c(0.45, 0.31, 0.18)
paint(px, rect(2, 5, 21, 11), wood)
for x in range(3, 21, 4):
    paint(px, rect(x, 5, x, 11), dark(wood, 0.25))
paint(px, rect(2, 5, 21, 5), light(wood, 0.15))
for post_x in (1, 21):
    paint(px, rect(post_x, 1, post_x + 1, 11), c(0.30, 0.20, 0.11))
    paint(px, rect(post_x, 1, post_x + 1, 1), c(0.45, 0.32, 0.18))
save("dock", px, (24, 14), c(0.18, 0.11, 0.06))

# --- the sword as carried in the hand (16 x 16, small) ---
px = {}
paint(px, rect(7, 6, 8, 10), c(0.84, 0.86, 0.91))
paint(px, {(7, 5), (8, 5)}, c(0.94, 0.96, 0.98))
paint(px, rect(5, 11, 10, 11), c(0.75, 0.59, 0.24))
paint(px, rect(7, 12, 8, 13), c(0.47, 0.31, 0.16))
paint(px, {(7, 14), (8, 14)}, c(0.75, 0.59, 0.24))
save("short_sword_held", px, (16, 16), (30, 24, 34), folder="weapons")

# contact sheet for a quick look
names = ["tree_grass", "tree_snow", "stump_grass", "rock_grass", "rock_snow", "house_grass", "house_snow", "tent", "campfire", "dungeon", "dock"]
sheet = Image.new("RGBA", (len(names) * 56 + 8 + 40, 70), (80, 120, 80, 255))
x = 8
for n in names:
    im = Image.open(f"{out}/world/{n}.png")
    sheet.alpha_composite(im, (x, 70 - im.height - 4))
    x += im.width + 8
held = Image.open(f"{out}/weapons/short_sword_held.png")
sheet.alpha_composite(held, (x, 70 - held.height - 4))
sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save("/tmp/world_preview.png")
