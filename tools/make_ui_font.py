"""Makes the UI body font from codeman38's "Return of Ganon".

- Bold: every glyph is smeared one font-pixel to the right (the original is a
  one-pixel-stroke pixel font that is hard to read at phone size).
- The glyphs that exist but are blank ("/", "+", "%", "&", "_", "bullet" and many accented
  letters) are removed from the character table, so the game falls back to
  DPComic for those instead of drawing nothing.
- Renamed to "Return of Ganon UI", as the font's license asks for modified versions.
  The original copyright notice stays in the file.

Usage: PYTHONPATH=<fonttools dir> python3 make_ui_font.py <original.ttf> <output.ttf>
"""
import sys

from fontTools.pens.pointInsidePen import PointInsidePen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

source, target = sys.argv[1:3]
font = TTFont(source)
glyph_set = font.getGlyphSet()
cmap = font.getBestCmap()
CELL = 128  # one font pixel, in font units (2048 units per em = 16 pixels)

hmtx = font["hmtx"]
glyf = font["glyf"]
order = font.getGlyphOrder()
inked = set()

for name in order:
    glyph = glyf[name]
    if glyph.numberOfContours == 0:
        continue
    glyph.recalcBounds(glyf)
    cols = range(int(glyph.xMin // CELL), int(-(-glyph.xMax // CELL)))
    rows = range(int(glyph.yMin // CELL), int(-(-glyph.yMax // CELL)))
    cells = set()
    for iy in rows:
        for ix in cols:
            pen = PointInsidePen(glyph_set, ((ix + 0.5) * CELL, (iy + 0.5) * CELL))
            glyph_set[name].draw(pen)
            if pen.getResult():
                cells.add((ix, iy))
    if not cells:
        continue
    inked.add(name)
    # Thicken a stroke by one pixel to the right, but never close a one-pixel gap
    # between two strokes (that would turn "m" and "M" into blobs).
    bold = set(cells)
    for (ix, iy) in cells:
        if (ix + 1, iy) not in cells and (ix + 2, iy) not in cells:
            bold.add((ix + 1, iy))
    pen = TTGlyphPen(glyph_set)
    for iy in sorted({iy for _, iy in bold}):
        xs = sorted(ix for ix, y in bold if y == iy)
        run_start = prev = xs[0]
        for ix in xs[1:] + [None]:
            if ix is not None and ix == prev + 1:
                prev = ix
                continue
            x0, x1 = run_start * CELL, (prev + 1) * CELL
            y0, y1 = iy * CELL, (iy + 1) * CELL
            pen.moveTo((x0, y0))
            pen.lineTo((x0, y1))
            pen.lineTo((x1, y1))
            pen.lineTo((x1, y0))
            pen.closePath()
            if ix is not None:
                run_start = prev = ix
    new_glyph = pen.glyph()
    glyf[name] = new_glyph
    new_glyph.recalcBounds(glyf)
    advance, _ = hmtx[name]
    hmtx[name] = (advance + CELL, new_glyph.xMin)

# Drop blank glyphs from the character table (keep the space characters).
removed = []
for table in font["cmap"].tables:
    for code in list(table.cmap.keys()):
        glyph_name = table.cmap[code]
        if glyph_name not in inked and code not in (0x20, 0xA0, 0x09):
            removed.append(code)
            del table.cmap[code]

for record in font["name"].names:
    if record.nameID in (1, 16):
        record.string = "Return of Ganon UI"
    elif record.nameID == 4:
        record.string = "Return of Ganon UI Regular"
    elif record.nameID == 6:
        record.string = "ReturnofGanonUI-Regular"
    elif record.nameID == 3:
        record.string = "ReturnofGanonUI-Regular (modified from codeman38's Return of Ganon)"

# Instructions and extra tables made for the old outlines no longer match.
for tag in ("hdmx", "VDMX", "LTSH", "gasp", "fpgm", "prep", "cvt "):
    if tag in font:
        del font[tag]
font.save(target)
print("saved", target, "| bold glyphs:", len(inked), "| blank characters removed from cmap:", len(set(removed)))
