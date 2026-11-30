"""Draws the slime enemy and the short sword used for the player's attack.

Usage: python3 make_enemy_sprites.py <assets_dir>
Writes <assets_dir>/sprites/slime.png and <assets_dir>/weapons/short_sword.png
(16x16 pixel art shown at 32x32, like the character sprites).
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

out = sys.argv[1]
OUTLINE = (30, 24, 34, 255)


def outline(img):
    a = np.array(img)
    solid = a[..., 3] > 0
    res = a.copy()
    for y in range(16):
        for x in range(16):
            if solid[y, x]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < 16 and 0 <= ny < 16 and solid[ny, nx]:
                    res[y, x] = OUTLINE
                    break
    return Image.fromarray(res)


def from_map(rows, palette):
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in palette:
                img.putpixel((x, y), palette[ch] + (255,))
    return img


slime = from_map(
    [
        "................",
        "................",
        "................",
        "................",
        "................",
        "......GGGG......",
        "....GGGGGGGG....",
        "...GHHGGGGGGG...",
        "..GGHHGGGGGGGG..",
        "..GGGGGGGGGGGG..",
        ".GGGWWGGGGWWGGG.",
        ".GGGWKGGGGWKGGG.",
        ".GGGGGGGGGGGGGG.",
        ".GDGGGGGGGGGGDG.",
        "..DDDDDDDDDDDD..",
        "................",
    ],
    {
        "G": (90, 205, 100),
        "H": (180, 245, 170),
        "D": (55, 140, 70),
        "W": (255, 255, 255),
        "K": (30, 30, 40),
    },
)
outline(slime).resize((32, 32), Image.NEAREST).save(f"{out}/sprites/slime.png", optimize=True)

# A short sword pointing up (the game rotates it during a swing).
sword = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
d = ImageDraw.Draw(sword)
d.rectangle([7, 2, 8, 10], fill=(215, 220, 232, 255))
d.point([(7, 1), (8, 1)], fill=(240, 244, 250, 255))
d.line([(7, 3), (7, 9)], fill=(250, 252, 255, 255))
d.rectangle([4, 11, 11, 11], fill=(190, 150, 60, 255))
d.rectangle([7, 12, 8, 13], fill=(120, 80, 40, 255))
d.point([(7, 14), (8, 14)], fill=(190, 150, 60, 255))
outline(sword).resize((32, 32), Image.NEAREST).save(f"{out}/weapons/short_sword.png", optimize=True)

# The frost slime: the same picture in light blue.
FROST = {(90, 205, 100): (120, 195, 240), (180, 245, 170): (205, 238, 255), (55, 140, 70): (70, 125, 195)}
frost = Image.open(f"{out}/sprites/slime.png").convert("RGBA")
pixels = frost.load()
for fy in range(frost.height):
    for fx in range(frost.width):
        r, g, b, a = pixels[fx, fy]
        if a and (r, g, b) in FROST:
            pixels[fx, fy] = FROST[(r, g, b)] + (a,)
frost.save(f"{out}/sprites/slime_frost.png", optimize=True)

sheet = Image.new("RGBA", (120, 64), (60, 90, 60, 255))
sheet.alpha_composite(Image.open(f"{out}/sprites/slime.png"), (8, 16))
sheet.alpha_composite(Image.open(f"{out}/weapons/short_sword.png"), (70, 16))
sheet.resize((360, 192), Image.NEAREST).save("/tmp/enemy_preview.png")
