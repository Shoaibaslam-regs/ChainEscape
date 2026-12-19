#!/usr/bin/env python3
"""Snowflake theme: the existing Glacier arrow with a slightly bigger body.

The head and the notched tail of assets/arrow_skins/glacier_arrow.png are
kept exactly; only the plain part of the stem between them is stretched
(its own ice, drawn out smoothly), so the body is a little longer.

Writes art_sources/snowflake/glacier_longer.png. Run:
  python3 art_sources/snowflake/make_glacier_longer.py [factor]
"""
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "assets", "arrow_skins", "glacier_arrow.png")
OUT = os.path.join(HERE, "glacier_longer.png")

STRETCH = (168, 210)  # the plain stem rows, between the head and the notch
FACTOR = float(sys.argv[1]) if len(sys.argv) > 1 else 1.8

src = Image.open(SRC).convert("RGBA")
w, h = src.size
a, b = STRETCH
mid = src.crop((0, a, w, b))
new_h = round((b - a) * FACTOR)
mid = mid.resize((w, new_h), Image.BICUBIC)
out = Image.new("RGBA", (w, h - (b - a) + new_h), (0, 0, 0, 0))
out.paste(src.crop((0, 0, w, a)), (0, 0))
out.paste(mid, (0, a))
out.paste(src.crop((0, b, w, h)), (0, a + new_h))
out.save(OUT)
print("wrote", OUT, out.size)
