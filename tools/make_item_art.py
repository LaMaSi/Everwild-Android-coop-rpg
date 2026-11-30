"""Small icons for things bought in shops: bread, a healing draught, a mana tonic.

Usage: python3 make_item_art.py <assets_dir>
Writes <assets_dir>/world/item_*.png (12x12 art pixels shown at 24x24).
"""
import os
import sys

from PIL import Image

out = sys.argv[1]
os.makedirs(f"{out}/world", exist_ok=True)


def c(r, g, b):
    return (int(r * 255), int(g * 255), int(b * 255))


def dark(col, amount):
    return tuple(int(v * (1 - amount)) for v in col)


def ellipse(cx, cy, rx, ry):
    return {
        (x, y)
        for x in range(int(cx - rx - 1), int(cx + rx + 2))
        for y in range(int(cy - ry - 1), int(cy + ry + 2))
        if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1
    }


def rect(x0, y0, x1, y1):
    return {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}


def save(name, shapes):
    px = {}
    for shape, colour in shapes:
        for p in shape:
            px[p] = colour
    w = h = 12
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for (x, y), col in px.items():
        if 0 <= x < w and 0 <= y < h:
            im.putpixel((x, y), col + (255,))
    edge = (30, 24, 34)
    solid = {p for p in px if 0 <= p[0] < w and 0 <= p[1] < h}
    for (x, y) in solid:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + dx, y + dy)
            if q not in solid and 0 <= q[0] < w and 0 <= q[1] < h:
                im.putpixel(q, edge + (255,))
    im.resize((w * 2, h * 2), Image.NEAREST).save(f"{out}/world/{name}.png", optimize=True)


crust = c(0.80, 0.55, 0.28)
save("item_bread", [(ellipse(5.5, 6.5, 4.8, 3.2), crust), (ellipse(5, 5.5, 3, 1.6), c(0.92, 0.70, 0.40)), ({(3, 4), (5, 3), (7, 4)}, dark(crust, 0.3))])
glass = c(0.85, 0.90, 0.95)
cork = c(0.65, 0.45, 0.25)
save("item_draught", [(rect(4, 1, 7, 2), cork), (rect(5, 3, 6, 4), glass), (ellipse(5.5, 7, 3.4, 3.0), glass), (ellipse(5.5, 7.5, 2.6, 2.2), c(0.85, 0.20, 0.28)), ({(4, 6)}, c(1.0, 0.7, 0.75))])
save("item_tonic", [(rect(4, 1, 7, 2), cork), (rect(5, 3, 6, 4), glass), (ellipse(5.5, 7, 3.4, 3.0), glass), (ellipse(5.5, 7.5, 2.6, 2.2), c(0.25, 0.45, 0.90)), ({(4, 6)}, c(0.75, 0.88, 1.0))])
