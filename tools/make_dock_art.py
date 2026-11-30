"""Draws the docks (where you leave an island): a wooden pier that reaches into the
water, posts at its end and a small rowing boat tied up beside it. Four versions, for a
pier that reaches south, north, east or west.

Usage: python3 make_dock_art.py <assets_dir>
Writes <assets_dir>/world/dock_s.png, dock_n.png, dock_e.png and dock_w.png.
The pier's start (where it meets the land) is at the middle of the top edge of the south
picture; the other pictures are that one turned.
"""
import os
import random
import sys

from PIL import Image

out = sys.argv[1]
os.makedirs(f"{out}/world", exist_ok=True)
rng = random.Random(5)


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


W, H = 28, 32  # art pixels
px = {}


def paint(shape, colour):
    for p in shape:
        px[p] = colour


# the pier: 14 wide (x 0..13), planks across, 4 rows each
wood = [c(0.66, 0.46, 0.26), c(0.72, 0.52, 0.30), c(0.60, 0.42, 0.24), c(0.69, 0.49, 0.28)]
for index, y in enumerate(range(0, 28, 4)):
    base = wood[index % len(wood)]
    paint(rect(0, y, 13, y + 2), base)
    paint(rect(0, y + 3, 13, y + 3), dark(base, 0.45))
    paint(rect(0, y, 13, y), light(base, 0.15))
    # a nail at each side and a crack here and there
    paint({(1, y + 1), (12, y + 1)}, dark(base, 0.55))
    if rng.random() < 0.5:
        paint({(rng.randint(3, 10), y + 1)}, dark(base, 0.3))
# the side beams
beam = c(0.45, 0.30, 0.17)
paint(rect(0, 0, 0, 27), beam)
paint(rect(13, 0, 13, 27), dark(beam, 0.2))
# the end of the pier
paint(rect(0, 28, 13, 28), dark(beam, 0.1))
# posts at the end (round, with a lighter top)
for x in (0, 12):
    paint(rect(x, 26, x + 1, 31), c(0.40, 0.27, 0.15))
    paint(rect(x, 26, x + 1, 27), c(0.62, 0.46, 0.28))
# and a pair of posts where the pier meets the land
for x in (0, 12):
    paint(rect(x, 0, x + 1, 2), c(0.40, 0.27, 0.15))
    paint(rect(x, 0, x + 1, 0), c(0.62, 0.46, 0.28))
# the rowing boat: a long oval beside the pier, with an inside, a seat and a rope to the post
hull = c(0.48, 0.30, 0.16)
inside = c(0.74, 0.55, 0.34)
paint(ellipse(21.5, 21, 4.4, 8.2), hull)
paint(ellipse(21.5, 21, 3.0, 6.6), inside)
paint(rect(19, 20, 24, 20), dark(inside, 0.3))
paint(rect(19, 24, 24, 24), dark(inside, 0.3))
paint({(14, 28), (15, 27), (16, 26), (17, 25), (18, 24)}, c(0.80, 0.72, 0.52))

im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
for (x, y), col in px.items():
    if 0 <= x < W and 0 <= y < H:
        im.putpixel((x, y), col + (255,))
edge = (36, 22, 12)
solid = {p for p in px if 0 <= p[0] < W and 0 <= p[1] < H}
for (x, y) in solid:
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q = (x + dx, y + dy)
        if q not in solid and 0 <= q[0] < W and 0 <= q[1] < H:
            im.putpixel(q, edge + (255,))
big = im.resize((W * 2, H * 2), Image.NEAREST)
big.save(f"{out}/world/dock_s.png", optimize=True)
big.rotate(180, expand=True).save(f"{out}/world/dock_n.png", optimize=True)
big.rotate(90, expand=True).save(f"{out}/world/dock_e.png", optimize=True)
big.rotate(-90, expand=True).save(f"{out}/world/dock_w.png", optimize=True)
