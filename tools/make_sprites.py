"""Draws all character sprites and their colour masks.

Usage: python3 make_sprites.py <assets_dir>
Writes <assets_dir>/sprites/<id>.png (32x32, drawn at 16x16 and doubled) and
<assets_dir>/sprites/masks/<id>.png. In a mask, the red channel marks pixels of
colour region A and the green channel marks region B; the game shifts the hue of
those pixels when the player moves the colour sliders. No weapons are drawn: the
game shows the equipped weapon in the hand.
"""
import os
import sys

import numpy as np
from PIL import Image

out = sys.argv[1]
os.makedirs(f"{out}/sprites/masks", exist_ok=True)
N = 16
OUTLINE = (30, 24, 34, 255)
SKIN = (240, 200, 160)
EYE = (40, 30, 40)


def rect(g, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[(x, y)] = c


def px(g, pts, c):
    for p in pts:
        g[p] = c


def area(*rects):
    s = set()
    for x0, y0, x1, y1 in rects:
        s |= {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}
    return s


def outline(g):
    o = dict(g)
    for (x, y) in g:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if q not in g and 0 <= q[0] < N and 0 <= q[1] < N:
                o[q] = OUTLINE
    return o


def base(skin, outfit, belt, legs, boots):
    g = {}
    rect(g, 5, 3, 10, 7, skin)
    rect(g, 4, 8, 11, 11, outfit)
    rect(g, 4, 11, 11, 11, belt)
    rect(g, 3, 8, 3, 10, skin)
    rect(g, 12, 8, 12, 10, skin)
    rect(g, 5, 12, 6, 13, legs)
    rect(g, 9, 12, 10, 13, legs)
    rect(g, 5, 14, 6, 14, boots)
    rect(g, 9, 14, 10, 14, boots)
    px(g, [(6, 5), (9, 5)], EYE)
    return g


# Each sprite function returns (pixels, region_a, region_b).


def adventurer():
    hair = (110, 70, 40)
    g = base(SKIN, (70, 120, 70), (110, 70, 40), (90, 70, 50), (60, 40, 30))
    rect(g, 5, 2, 10, 3, hair)
    px(g, [(5, 4), (10, 4)], hair)
    return g, area((4, 8, 11, 10)), area((5, 2, 10, 3), (5, 4, 5, 4), (10, 4, 10, 4))


def long_hair():
    hair = (230, 200, 90)
    g = base(SKIN, (150, 60, 90), (240, 200, 90), (70, 60, 90), (50, 40, 60))
    rect(g, 5, 2, 10, 3, hair)
    rect(g, 4, 3, 4, 10, hair)
    rect(g, 11, 3, 11, 10, hair)
    px(g, [(5, 4), (10, 4)], hair)
    b = area((5, 2, 10, 3), (4, 3, 4, 10), (11, 3, 11, 10), (5, 4, 5, 4), (10, 4, 10, 4))
    return g, area((4, 8, 11, 10)) - b, b


def wizard():
    robe = (80, 70, 160)
    g = base(SKIN, robe, (240, 200, 90), robe, (50, 40, 60))
    rect(g, 4, 8, 11, 14, robe)
    rect(g, 4, 11, 11, 11, (240, 200, 90))
    px(g, [(5, 14), (6, 14), (9, 14), (10, 14)], (60, 50, 130))
    rect(g, 4, 3, 11, 3, (60, 50, 130))
    rect(g, 5, 2, 10, 2, robe)
    rect(g, 6, 1, 9, 1, robe)
    rect(g, 7, 0, 8, 0, robe)
    px(g, [(8, 2)], (240, 200, 90))
    rect(g, 5, 4, 10, 7, SKIN)
    px(g, [(6, 5), (9, 5)], EYE)
    rect(g, 6, 7, 9, 9, (230, 230, 235))
    a = area((4, 0, 11, 3), (4, 8, 11, 10), (4, 12, 11, 14)) - {(8, 2)}
    return g, a, area((6, 7, 9, 9))


def witch():
    hat = (40, 30, 60)
    robe = (75, 50, 115)
    hair = (45, 30, 65)
    g = base(SKIN, robe, (110, 200, 120), robe, (40, 30, 50))
    rect(g, 4, 8, 11, 14, robe)
    rect(g, 4, 11, 11, 11, (110, 200, 120))
    px(g, [(5, 14), (6, 14), (9, 14), (10, 14)], (55, 35, 90))
    rect(g, 4, 3, 4, 10, hair)
    rect(g, 11, 3, 11, 10, hair)
    rect(g, 3, 3, 12, 3, hat)
    rect(g, 5, 2, 10, 2, (130, 60, 170))
    rect(g, 6, 1, 9, 1, hat)
    rect(g, 7, 0, 8, 0, hat)
    rect(g, 5, 4, 10, 7, SKIN)
    px(g, [(6, 5), (9, 5)], EYE)
    px(g, [(7, 7), (8, 7)], (200, 90, 100))
    b = area((4, 4, 4, 10), (11, 4, 11, 10))
    a = area((3, 0, 12, 3), (4, 8, 11, 10), (4, 12, 11, 14)) - b
    return g, a, b


def rogue(female):
    hood = (95, 55, 85) if female else (62, 78, 72)
    dark = (40, 40, 45)
    scarf = (70, 140, 150) if female else (150, 50, 50)
    g = {}
    rect(g, 5, 2, 10, 7, hood)
    rect(g, 6, 1, 9, 1, hood)
    rect(g, 4, 3, 4, 8, hood)
    rect(g, 11, 3, 11, 8, hood)
    rect(g, 6, 4, 9, 6, (200, 160, 125))
    px(g, [(6, 5), (9, 5)], EYE)
    rect(g, 6, 7, 9, 7, scarf)
    rect(g, 4, 8, 11, 13 if female else 12, hood)
    rect(g, 4, 11, 11, 11, (70, 50, 35))
    rect(g, 3, 8, 3, 9, hood)
    rect(g, 12, 8, 12, 9, hood)
    px(g, [(3, 10), (12, 10)], SKIN)
    rect(g, 5, 13 if not female else 14, 6, 14, dark)
    rect(g, 9, 13 if not female else 14, 10, 14, dark)
    b = area((6, 7, 9, 7))
    if female:
        braid = (130, 75, 40)
        px(g, [(11, 8), (11, 9), (11, 10), (11, 11)], braid)
        b |= area((11, 8, 11, 11))
    a = area((4, 1, 11, 6), (4, 7, 5, 7), (10, 7, 11, 7), (4, 8, 11, 10), (3, 8, 3, 9), (12, 8, 12, 9), (4, 12, 11, 13)) - b
    return g, a, b


def knight():
    steel = (175, 180, 195)
    steel_d = (120, 126, 142)
    red = (170, 45, 50)
    g = {}
    rect(g, 5, 2, 10, 7, steel)
    rect(g, 7, 0, 8, 1, red)
    rect(g, 6, 5, 9, 5, (30, 30, 40))
    rect(g, 5, 8, 10, 8, steel_d)
    rect(g, 4, 8, 11, 11, steel)
    rect(g, 6, 9, 9, 12, red)
    rect(g, 4, 11, 5, 11, steel_d)
    rect(g, 10, 11, 11, 11, steel_d)
    rect(g, 3, 8, 4, 9, steel_d)
    rect(g, 11, 8, 12, 9, steel_d)
    rect(g, 3, 10, 3, 11, steel)
    rect(g, 12, 10, 12, 11, steel)
    rect(g, 5, 12, 6, 14, steel_d)
    rect(g, 9, 12, 10, 14, steel_d)
    rect(g, 5, 14, 6, 14, (70, 70, 85))
    rect(g, 9, 14, 10, 14, (70, 70, 85))
    a = area((6, 9, 9, 12), (7, 0, 8, 1))
    b = area((5, 2, 10, 7), (4, 8, 11, 11), (3, 8, 4, 9), (11, 8, 12, 9), (3, 10, 3, 11), (12, 10, 12, 11), (5, 12, 6, 14), (9, 12, 10, 14))
    b = b - a - area((6, 5, 9, 5))
    return g, a, b


def bard(female):
    s1 = (60, 160, 160) if female else (200, 50, 50)
    s2 = (235, 225, 200) if female else (235, 200, 70)
    hat = (120, 60, 150) if female else (50, 130, 70)
    feather = (90, 210, 200) if female else (220, 80, 80)
    hair = (170, 80, 40) if female else (100, 60, 30)
    g = base(SKIN, s1, (150, 100, 50), (120, 80, 50), (70, 45, 30))
    bottom = 14 if female else 11
    for x in range(4, 12):
        for y in range(8, bottom + 1):
            if y == 11:
                continue
            g[(x, y)] = s1 if x % 2 == 0 else s2
    for y in (8, 9):
        g[(3, y)] = s1
        g[(12, y)] = s2
    if female:
        rect(g, 4, 11, 11, 11, (150, 100, 50))
        rect(g, 4, 3, 4, 9, hair)
        rect(g, 11, 3, 11, 9, hair)
        for x in range(4, 12):
            g[(x, 14)] = (40, 120, 120) if x % 2 == 0 else (200, 190, 165)
    px(g, [(5, 4), (10, 4)], hair)
    rect(g, 5, 2, 10, 3, hat)
    rect(g, 4, 3, 11, 3, tuple(int(c * 0.8) for c in hat))
    px(g, [(11, 2), (12, 1), (12, 0), (13, 0)], feather)
    px(g, [(12, 2)], (240, 235, 210))
    px(g, [(6, 5), (9, 5)], EYE)
    a = area((4, 8, 11, 10), (3, 8, 3, 9), (12, 8, 12, 9))
    if female:
        a |= area((4, 12, 11, 14))
    b = area((4, 0, 13, 3))
    return g, a, b


def demon():
    red = (190, 50, 60)
    g = base(red, (50, 40, 60), (200, 160, 60), (50, 40, 60), (30, 25, 35))
    rect(g, 5, 3, 10, 7, red)
    px(g, [(6, 5), (9, 5)], (255, 230, 80))
    px(g, [(5, 2), (4, 1), (10, 2), (11, 1)], (235, 225, 200))
    rect(g, 3, 8, 3, 10, red)
    rect(g, 12, 8, 12, 10, red)
    rect(g, 6, 7, 9, 7, (150, 35, 45))
    px(g, [(12, 12), (13, 12), (13, 13), (14, 13), (14, 12)], red)
    a = area((4, 8, 11, 10), (5, 12, 6, 13), (9, 12, 10, 13))
    b = area((5, 3, 10, 7), (3, 8, 3, 10), (12, 8, 12, 10), (12, 12, 14, 13)) - {(6, 5), (9, 5)}
    return g, a, b


def werewolf():
    fur = (130, 110, 95)
    light = (190, 170, 150)
    g = {}
    rect(g, 4, 3, 11, 7, fur)
    px(g, [(4, 2), (5, 1), (5, 2), (10, 1), (10, 2), (11, 2)], fur)
    rect(g, 6, 6, 9, 8, light)
    px(g, [(7, 7), (8, 7)], (40, 30, 40))
    px(g, [(5, 5), (10, 5)], (255, 60, 40))
    rect(g, 3, 8, 12, 12, fur)
    rect(g, 6, 9, 9, 11, light)
    rect(g, 2, 9, 2, 12, fur)
    rect(g, 13, 9, 13, 12, fur)
    px(g, [(1, 12), (2, 13), (13, 13), (14, 12)], (235, 230, 220))
    rect(g, 4, 12, 6, 14, fur)
    rect(g, 9, 12, 11, 14, fur)
    px(g, [(4, 14), (5, 14), (10, 14), (11, 14)], (80, 65, 55))
    a = area((6, 6, 9, 8), (6, 9, 9, 11)) - {(7, 7), (8, 7)}
    b = area((4, 1, 11, 7), (3, 8, 12, 12), (2, 9, 2, 12), (13, 9, 13, 12), (4, 12, 6, 14), (9, 12, 11, 14))
    b = b - a - {(5, 5), (10, 5)}
    return g, a, b


def merchant():
    hat = (110, 70, 40)
    g = base(SKIN, (60, 110, 70), (110, 70, 40), (90, 70, 50), (60, 40, 30))
    rect(g, 4, 3, 11, 3, hat)
    rect(g, 5, 2, 10, 2, hat)
    px(g, [(10, 4), (5, 4)], (200, 180, 140))
    rect(g, 6, 7, 9, 8, (190, 170, 135))  # a bushy moustache and beard
    rect(g, 6, 9, 9, 12, (225, 215, 190))  # an apron
    return g, area((4, 8, 5, 10), (10, 8, 11, 10)), area((4, 2, 11, 3))


SPRITES = {
    "adventurer": adventurer,
    "long_hair": long_hair,
    "wizard": wizard,
    "witch": witch,
    "rogue_m": lambda: rogue(False),
    "rogue_f": lambda: rogue(True),
    "knight": knight,
    "bard_m": lambda: bard(False),
    "bard_f": lambda: bard(True),
    "demon": demon,
    "werewolf": werewolf,
    "merchant": merchant,
}

previews = []
for name, make in SPRITES.items():
    g, region_a, region_b = make()
    solid = set(g.keys())
    region_a = (region_a & solid) - region_b
    region_b = region_b & solid
    full = outline(g)
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    for (x, y), c in full.items():
        if 0 <= x < N and 0 <= y < N:
            im.putpixel((x, y), tuple(c) + (255,) if len(c) == 3 else tuple(c))
    big = im.resize((32, 32), Image.NEAREST)
    big.save(f"{out}/sprites/{name}.png", optimize=True)
    mask = np.zeros((N, N, 4), dtype=np.uint8)
    mask[..., 3] = 255
    for (x, y) in region_a:
        mask[y, x, 0] = 255
    for (x, y) in region_b:
        mask[y, x, 1] = 255
    Image.fromarray(mask).resize((32, 32), Image.NEAREST).save(f"{out}/sprites/masks/{name}.png", optimize=True)
    previews.append(big)

sheet = Image.new("RGBA", (len(previews) * 40 + 8, 48), (60, 70, 60, 255))
for i, p in enumerate(previews):
    sheet.alpha_composite(p, (8 + i * 40, 8))
sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save("/tmp/characters_preview.png")
