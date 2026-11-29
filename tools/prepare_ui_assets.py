"""Cuts the supplied UI art into the small files the game uses.

Usage: python3 prepare_ui_assets.py <ornament_sheet.png> <parchment.png> <out_dir>
(The leather background and attribute icons come from tools/make_ui_art.py.)
"""
import sys
from PIL import Image

sheet_path, parchment_path, out = sys.argv[1:4]
sheet = Image.open(sheet_path).convert("RGBA")

# Regions of the ornament sheet (x0, y0, x1, y1), trimmed to their visible pixels.
REGIONS = {
    "corner": (15, 5, 440, 375),
    "divider_long": (205, 305, 1335, 380),
    "flourish": (575, 485, 970, 600),
    "diamond": (405, 630, 475, 725),
    "star": (265, 625, 360, 725),
}


def trim(img):
    alpha = img.split()[3].point(lambda v: 255 if v > 40 else 0)
    box = alpha.getbbox()
    return img.crop(box) if box else img


def fit_width(img, width):
    ratio = width / img.width
    return img.resize((width, max(1, round(img.height * ratio))), Image.LANCZOS)


widths = {"corner": 110, "divider_long": 560, "flourish": 200, "diamond": 20, "star": 26}
for name, box in REGIONS.items():
    region = sheet.crop(box)
    if name == "corner":
        # Remove neighbouring pieces that fall inside the crop box.
        px = region.load()
        for y in range(region.height):
            for x in range(region.width):
                ax, ay = x + box[0], y + box[1]
                if (ax > 260 and ay > 90) or (ax > 80 and ay > 270):
                    px[x, y] = (0, 0, 0, 0)
    piece = trim(region)
    fit_width(piece, widths[name]).save(f"{out}/{name}.png", optimize=True)

# A small seamless parchment tile with a darkened edge ring, used as a
# repeating panel background (stretching the tall original would smear it).
import numpy as np

parchment = Image.open(parchment_path).convert("RGB")
cx, cy = parchment.width // 2, parchment.height // 2
crop = parchment.crop((cx - 300, cy - 300, cx + 300, cy + 300)).resize((200, 200), Image.LANCZOS)
a = np.asarray(crop, dtype=float)
n = a.shape[0]
ramp = 1 - np.abs(np.linspace(-1, 1, n))
weight = ramp[:, None, None] * ramp[None, :, None]
shifted = np.roll(np.roll(a, n // 2, 0), n // 2, 1)
seamless = a * weight + shifted * (1 - weight)
RING = 6
padded = np.pad(seamless, ((RING, RING), (RING, RING), (0, 0)), mode="wrap")
size = n + 2 * RING
yy, xx = np.mgrid[0:size, 0:size]
edge = np.minimum(np.minimum(xx, size - 1 - xx), np.minimum(yy, size - 1 - yy))
shade = np.where(edge < RING, 0.40 + 0.60 * (edge / float(RING)), 1.0)
tile = np.clip(padded * shade[..., None], 0, 255).astype(np.uint8)
Image.fromarray(tile).save(f"{out}/parchment_tile.png", optimize=True)
