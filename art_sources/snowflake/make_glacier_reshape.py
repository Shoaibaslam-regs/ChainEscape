#!/usr/bin/env python3
"""Snowflake theme: the Glacier arrow, reshaped.

Keeps the Glacier arrow's own ice (the painted texture of
assets/arrow_skins/glacier_arrow.png: frosted surface, frost patterns, the
glowing core) and cuts it into a new outline, the Icicle Spear: a long
crystal head with two ice barbs swept back, a slim shaft and three crystal
shards as fletching (the same silhouette as make_glacier_spear.py).

  head + barbs  <- the original head (its glowing core lands on the new one)
  shaft         <- the original stem, stacked twice (mirrored at the seam)
  fletching     <- the same stem ice, turned on its side

Edges get the original's bright icy rim. Points up, 340 x 512 frame, drawn
at 2x. Writes art_sources/snowflake/glacier_reshape.png. Run:
  python3 art_sources/snowflake/make_glacier_reshape.py
"""
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageMath

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "assets", "arrow_skins", "glacier_arrow.png")
OUT = os.path.join(HERE, "glacier_reshape.png")
S = 2  # supersample
W, H, CX = 340, 512, 170


def mirror(pts):
    return [(2 * CX - x, y) for x, y in pts]


HEAD = [(170, 14), (226, 120), (214, 196), (170, 222), (126, 196), (114, 120)]
BARB_R = [(214, 132), (300, 232), (276, 238), (246, 222), (206, 192)]
BARB_L = mirror(BARB_R)
SHAFT = [(150, 206), (190, 206), (196, 224), (196, 440), (170, 452), (144, 440), (144, 224)]
FLETCH_C = [(170, 404), (190, 450), (170, 500), (150, 450)]
FLETCH_R = [(186, 396), (248, 470), (232, 494), (178, 440)]
FLETCH_L = mirror(FLETCH_R)


def mask(parts):
    m = Image.new("L", (W * S, H * S), 0)
    d = ImageDraw.Draw(m)
    for p in parts:
        d.polygon([(x * S, y * S) for x, y in p], fill=255)
    return m


def place(canvas, img, box, part_mask):
    x0, y0, x1, y1 = box
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    layer.paste(img.resize(((x1 - x0) * S, (y1 - y0) * S), Image.LANCZOS), (x0 * S, y0 * S))
    # Fill the texture's transparent gaps with its own nearby colour (a
    # blur weighted by alpha, so no dark fringe), then cut to the outline.
    a = layer.split()[3]
    premult = Image.composite(layer, Image.new("RGBA", layer.size, (0, 0, 0, 0)), a)
    near = None
    for radius in (4, 12, 30):
        rgb = premult.convert("RGB").filter(ImageFilter.GaussianBlur(radius * S))
        wa = a.filter(ImageFilter.GaussianBlur(radius * S))
        r, g, b = rgb.split()
        safe = wa.point(lambda v: max(v, 1))
        un = Image.merge("RGB", [ImageMath.unsafe_eval("convert(min(c * 255 / w, 255), 'L')", c=ch, w=safe) if hasattr(ImageMath, "unsafe_eval") else ImageMath.eval("convert(min(c * 255 / w, 255), 'L')", c=ch, w=safe) for ch in (r, g, b)])
        lay = un.convert("RGBA")
        near = lay if near is None else Image.composite(near, lay, wa.point(lambda v: 255 if v > 40 else 0))
    filled = layer.copy()
    filled.putalpha(255)
    base = Image.composite(filled, near, a.point(lambda v: 255 if v > 200 else int(v * 1.2)))
    base.putalpha(255)
    solid = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    solid.paste(base, (0, 0), part_mask)
    canvas.alpha_composite(solid)


src = Image.open(SRC).convert("RGBA")
head_tex = src.crop((0, 0, 206, 165))
stem = src.crop((82, 188, 124, 214))
stem_tex = Image.new("RGBA", (42, 52))
stem_tex.paste(stem, (0, 0))
stem_tex.paste(stem.transpose(Image.FLIP_TOP_BOTTOM), (0, 26))

canvas = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
place(canvas, stem_tex.rotate(90, expand=True), (92, 396, 248, 500), mask([FLETCH_L, FLETCH_R, FLETCH_C]))
place(canvas, stem_tex, (144, 206, 196, 452), mask([SHAFT]))
place(canvas, head_tex, (40, 14, 300, 242), mask([HEAD, BARB_L, BARB_R]))

# The original's icy rim: a bright edge and a soft cyan glow outside.
parts = [FLETCH_L, FLETCH_R, FLETCH_C, SHAFT, BARB_L, BARB_R, HEAD]
union = mask(parts)
outline = ImageChops.subtract(union, union.filter(ImageFilter.MinFilter(2 * 3 * S + 1)))
rim = Image.new("RGBA", canvas.size, (214, 246, 255, 0))
rim.putalpha(outline.point(lambda a: int(a * 0.85)))
glow_mask = mask(parts).filter(ImageFilter.GaussianBlur(5 * S))
glow = Image.new("RGBA", canvas.size, (120, 210, 255, 0))
glow.putalpha(glow_mask.point(lambda a: int(a * 0.55)))
out = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
out.alpha_composite(glow)
out.alpha_composite(canvas)
inside = mask(parts)
rim_in = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
rim_in.paste(rim, (0, 0), inside)
out.alpha_composite(rim_in)
out.save(OUT)
print("wrote", OUT, out.size)
