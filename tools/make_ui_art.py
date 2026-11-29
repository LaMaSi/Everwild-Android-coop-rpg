"""Draws the leather background tile and the attribute icons.

Usage: python3 make_ui_art.py <out_dir>   (writes leather.png and icons/*.png)
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

out = sys.argv[1]
OUTLINE = (30, 24, 34, 255)

# --- Seamless dark leather tile -------------------------------------------
rng = np.random.default_rng(7)
N = 256


def blur(a, k):
    acc = np.zeros_like(a)
    for dx in range(-k, k + 1):
        for dy in range(-k, k + 1):
            acc += np.roll(np.roll(a, dx, 0), dy, 1)
    return acc / ((2 * k + 1) ** 2)


noise = blur(rng.random((N, N)), 1) * 0.6 + blur(rng.random((N, N)), 4) * 0.8
noise = (noise - noise.min()) / (noise.max() - noise.min())
lo, hi = np.array([30, 21, 16]), np.array([52, 38, 28])
rgb = (lo + (hi - lo) * noise[..., None]).astype(np.uint8)
Image.fromarray(rgb).save(f"{out}/leather.png", optimize=True)

# --- Attribute icons (drawn at 16x16, shown at 32x32) ----------------------


def canvas():
    return Image.new("RGBA", (16, 16), (0, 0, 0, 0))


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
    img = canvas()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in palette:
                img.putpixel((x, y), palette[ch] + (255,))
    return img


heart = from_map(
    [
        "................",
        "................",
        "..RRRR....RRRR..",
        ".RHHRRR..RRRRRR.",
        ".RHRRRRRRRRRRRR.",
        ".RRRRRRRRRRRRRR.",
        ".RRRRRRRRRRRRRR.",
        "..RRRRRRRRRRRR..",
        "...RRRRRRRRRR...",
        "....RRRRRRRR....",
        ".....RRRRRR.....",
        "......RRRR......",
        ".......RR.......",
        "................",
        "................",
        "................",
    ],
    {"R": (205, 40, 55), "H": (255, 130, 140)},
)

crown = from_map(
    [
        "................",
        "................",
        "................",
        "..Y....Y....Y...",
        "..YY..YYY..YY...",
        "..YYYYYYYYYYY...",
        "..YYYYYYYYYYY...",
        "..YYRYYYYYRYY...",
        "..YYYYYYYYYYY...",
        "..OOOOOOOOOOO...",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    {"Y": (240, 200, 70), "O": (200, 140, 40), "R": (200, 40, 60)},
)
# shift the crown to the middle of the canvas
crown = Image.fromarray(np.roll(np.array(crown), 1, 1))

# Sword: drawn with lines.
sword = canvas()
d = ImageDraw.Draw(sword)
d.line([(3, 12), (12, 3)], fill=(215, 220, 230, 255), width=2)
d.line([(12, 3), (13, 2)], fill=(255, 255, 255, 255), width=1)
d.line([(2, 8), (7, 13)], fill=(150, 100, 40, 255), width=2)
d.line([(2, 14), (4, 12)], fill=(110, 70, 30, 255), width=2)

# Feather for dexterity.
feather = canvas()
d = ImageDraw.Draw(feather)
d.polygon([(3, 13), (4, 8), (8, 4), (13, 2), (12, 7), (8, 11)], fill=(120, 200, 140, 255))
d.line([(3, 13), (12, 3)], fill=(235, 245, 235, 255), width=1)
d.line([(3, 13), (2, 14)], fill=(150, 110, 60, 255), width=1)

# Four-pointed star for intelligence.
star = canvas()
d = ImageDraw.Draw(star)
d.polygon(
    [(8, 1), (10, 6), (15, 8), (10, 10), (8, 15), (6, 10), (1, 8), (6, 6)],
    fill=(150, 90, 210, 255),
)
d.polygon([(8, 4), (9, 7), (12, 8), (9, 9), (8, 12), (7, 9), (4, 8), (7, 7)], fill=(205, 160, 245, 255))

# Eye for wisdom.
eye = canvas()
d = ImageDraw.Draw(eye)
d.ellipse([1, 4, 14, 11], fill=(240, 240, 245, 255))
d.ellipse([5, 4, 10, 11], fill=(70, 130, 210, 255))
d.ellipse([7, 6, 8, 9], fill=(20, 20, 40, 255))
d.point([(6, 5)], fill=(255, 255, 255, 255))

names = {
    "constitution": heart,
    "strength": sword,
    "dexterity": feather,
    "intelligence": star,
    "wisdom": eye,
    "charisma": crown,
}
sheet = Image.new("RGBA", (6 * 40, 40), (60, 45, 35, 255))
for i, (name, icon) in enumerate(names.items()):
    big = outline(icon).resize((32, 32), Image.NEAREST)
    big.save(f"{out}/icons/{name}.png", optimize=True)
    sheet.alpha_composite(big, (i * 40 + 4, 4))
sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save(f"{out}/icons_preview.png")
