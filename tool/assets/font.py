"""Makes assets/fonts/AlanSans.ttf from the variable font of Google Fonts (SIL Open Font License 1.1).

    python tool/assets/font.py AlanSans[wght].ttf

What it changes: the weights below 400 and the stylistic sets go, and the invisible characters of bidirectional text get an empty
glyph. Without that glyph Flutter would look for them in a font from the internet.
"""

import sys

from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._g_l_y_f import Glyph
from fontTools.varLib.hvar import add_HVAR
from fontTools.varLib.instancer import instantiateVariableFont

INVISIBLE = [0x061C, *range(0x200B, 0x2010), *range(0x202A, 0x202F), *range(0x2060, 0x2065), *range(0x2066, 0x206A), 0xFE0E, 0xFE0F, 0xFEFF]
SPACES = [0x2002, 0x2003, 0x2009, 0x200A, 0x202F]
FEATURES = ["ccmp", "locl", "init", "medi", "fina", "rlig", "calt", "liga", "lnum", "tnum", "pnum", "kern", "mark", "mkmk", "curs"]

font = TTFont(sys.argv[1])
font = instantiateVariableFont(font, {"wght": (400, 400, 900)})

name = "invisible"
font.setGlyphOrder([*font.getGlyphOrder(), name])
font["glyf"].glyphs[name] = Glyph()
font["glyf"].glyphOrder = font.getGlyphOrder()
font["hmtx"].metrics[name] = (0, 0)
variations = font["gvar"].variations
for glyph in font.getGlyphOrder():
    if glyph not in variations:
        variations[glyph] = []
for table in font["cmap"].tables:
    if not table.isUnicode():
        continue
    table.cmap.update({code: name for code in INVISIBLE if code not in table.cmap})
    table.cmap.update({code: table.cmap[0x20] for code in SPACES if code not in table.cmap})
    table.cmap.setdefault(0x2011, table.cmap[0x2D])
del font["HVAR"]
add_HVAR(font)

options = Options()
options.layout_features = FEATURES
options.name_IDs = ["*"]
options.glyph_names = False
options.hinting = False
options.notdef_outline = True
subsetter = Subsetter(options)
subsetter.populate(unicodes=list(font.getBestCmap()))
subsetter.subset(font)
font.save("assets/fonts/AlanSans.ttf")
print(len(font.getGlyphOrder()), "glyphs,", len(font.getBestCmap()), "characters")
