#!/usr/bin/env python3
"""Snowflake theme: the Glacier arrow, regal shape (the Frost Regalia).

A bold arrow in the family of the premium skins (Master, Emerald, Rocket):
a broad head, a wide body as strong as the head, ice fins at the tail, all
framed in frosted silver. Inside the frame is the Glacier arrow's own ice
(the frosted texture of assets/arrow_skins/glacier_arrow.png, tiled with
mirrored seams), with its glowing core set in the head and a snowflake
medallion on the body.

Points up, 340 x 512 frame, drawn at 3x and reduced. Writes
art_sources/snowflake/glacier_regal.png. Run:
  python3 art_sources/snowflake/make_glacier_regal.py
"""
import math
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "assets", "arrow_skins", "glacier_arrow.png")
OUT = os.path.join(HERE, "glacier_regal.png")
S = 3
W, H, CX = 340, 512, 170
OUT_SCALE = 2  # saved at 2x (680 x 1024)

EDGE = (18, 48, 82, 255)
SILVER = [(248, 253, 255), (200, 226, 244), (138, 180, 214), (84, 128, 170)]


def mirror(pts):
    return [(2 * CX - x, y) for x, y in pts]


def sc(p):
    return [(x * S, y * S) for x, y in p]


def mask_of(*parts):
    m = Image.new("L", (W * S, H * S), 0)
    d = ImageDraw.Draw(m)
    for p in parts:
        d.polygon(sc(p), fill=255)
    return m


def hexagon(cx, cy, r, turn=90):
    return [(cx + r * math.cos(math.radians(turn + 60 * k)), cy + r * math.sin(math.radians(turn + 60 * k))) for k in range(6)]


def vgrad(colors, y0, y1):
    """A vertical gradient over the frame (RGBA)."""
    g = Image.new("RGBA", (1, H * S))
    for y in range(H * S):
        t = min(1.0, max(0.0, (y / S - y0) / max(1, y1 - y0)))
        f = t * (len(colors) - 1)
        i = min(int(f), len(colors) - 2)
        u = f - i
        c = tuple(int(colors[i][k] + (colors[i + 1][k] - colors[i][k]) * u) for k in range(3))
        g.putpixel((0, y), c + (255,))
    return g.resize((W * S, H * S))


def hgrad(colors):
    g = Image.new("RGBA", (W * S, 1))
    for x in range(W * S):
        t = x / (W * S - 1)
        f = t * (len(colors) - 1)
        i = min(int(f), len(colors) - 2)
        u = f - i
        c = tuple(int(colors[i][k] + (colors[i + 1][k] - colors[i][k]) * u) for k in range(3))
        g.putpixel((x, 0), c + (255,))
    return g.resize((W * S, H * S))


# --- Shapes --------------------------------------------------------------
# Outer (silver frame) and inner (ice) of each part.
HEAD_O = [(170, 10), (322, 228), (300, 238), (234, 212), (106, 212), (40, 238), (18, 228)]
HEAD_I = [(170, 44), (284, 206), (56, 206)]
BODY_O = [(108, 200), (232, 200), (222, 452), (170, 504), (118, 452)]
BODY_I = [(124, 230), (216, 230), (208, 440), (170, 480), (132, 440)]
FIN_O = [(220, 318), (298, 404), (304, 494), (226, 446)]
FIN_I = [(232, 346), (284, 406), (288, 468), (234, 430)]
COLLAR_O = [(98, 206), (242, 206), (236, 234), (104, 234)]
MEDAL_O = hexagon(170, 324, 44)
MEDAL_I = hexagon(170, 324, 33)

OUTER = [mirror(FIN_O), FIN_O, BODY_O, HEAD_O, COLLAR_O]

# --- The Glacier ice -------------------------------------------------------
src = Image.open(SRC).convert("RGBA")
patch = src.crop((48, 92, 158, 130)).convert("RGB")
patch = patch.resize((patch.width * S * 3, patch.height * S * 3), Image.LANCZOS)
pw, ph = patch.size
quad = Image.new("RGB", (pw * 2, ph * 2))
quad.paste(patch, (0, 0))
quad.paste(patch.transpose(Image.FLIP_LEFT_RIGHT), (pw, 0))
quad.paste(patch.transpose(Image.FLIP_TOP_BOTTOM), (0, ph))
quad.paste(patch.transpose(Image.ROTATE_180), (pw, ph))
ice = Image.new("RGB", (W * S, H * S))
for y in range(-ph // 2, H * S, quad.height):
    for x in range(-pw // 3, W * S, quad.width):
        ice.paste(quad, (x, y))
ice = ice.convert("RGBA")

canvas = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
clear = Image.new("RGBA", canvas.size, (0, 0, 0, 0))


def paint(fill, m):
    canvas.alpha_composite(Image.composite(fill, clear, m))


def tint(color, alpha, m):
    t = Image.new("RGBA", canvas.size, color + (0,))
    t.putalpha(m.point(lambda v: int(v * alpha)))
    canvas.alpha_composite(t)


def half(m, left=True, x=CX):
    side = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(side).rectangle([0, 0, x * S, H * S] if left else [x * S, 0, W * S, H * S], fill=255)
    return ImageChops.multiply(m, side)


# Dark outline (the whole silhouette, grown).
outer = mask_of(*OUTER)
paint(Image.new("RGBA", canvas.size, EDGE), outer.filter(ImageFilter.MaxFilter(6 * S + 1)))
# Frosted silver frame, lit from the upper left.
silver = vgrad(SILVER, 0, 512)
paint(silver, outer)
tint((255, 255, 255), 0.35, half(outer, True))
tint((20, 60, 100), 0.18, half(outer, False))

# Ice panels.
for part in (FIN_I, mirror(FIN_I), BODY_I, HEAD_I):
    m = mask_of(part)
    paint(Image.new("RGBA", canvas.size, EDGE), m.filter(ImageFilter.MaxFilter(2 * S + 1)))
    paint(ice, m)
    tint((235, 252, 255), 0.2, half(m, True, sum(x for x, _ in part) / len(part)))
    tint((8, 36, 76), 0.24, half(m, False, sum(x for x, _ in part) / len(part)))
# Head facets: a ridge from the tip, and two bevels to the base corners.
d = ImageDraw.Draw(canvas)
d.line(sc([(170, 40), (170, 206)]), fill=(232, 250, 255, 170), width=S)
d.line(sc([(170, 140), (48, 206)]), fill=(232, 250, 255, 120), width=S)
d.line(sc([(170, 140), (292, 206)]), fill=(232, 250, 255, 120), width=S)
d.line(sc([(170, 224), (170, 280)]), fill=(232, 250, 255, 110), width=S)
d.line(sc([(170, 368), (170, 478)]), fill=(232, 250, 255, 110), width=S)

# Collar: a silver band where head meets body, with ice studs.
cm = mask_of(COLLAR_O)
paint(Image.new("RGBA", canvas.size, EDGE), cm.filter(ImageFilter.MaxFilter(2 * S + 1)))
paint(vgrad([(252, 255, 255), (196, 222, 240), (122, 160, 192)], 206, 232), cm)
for x in (124, 216):
    stud = mask_of(hexagon(x, 219, 7))
    paint(Image.new("RGBA", canvas.size, (150, 226, 255, 255)), stud)
    tint((255, 255, 255), 0.6, half(stud, True, x))

# Snowflake medallion on the body.
mo = mask_of(MEDAL_O)
paint(Image.new("RGBA", canvas.size, EDGE), mo.filter(ImageFilter.MaxFilter(3 * S)))
paint(vgrad(SILVER, 280, 368), mo)
tint((255, 255, 255), 0.3, half(mo, True))
mi = mask_of(MEDAL_I)
paint(Image.new("RGBA", canvas.size, EDGE), mi.filter(ImageFilter.MaxFilter(S)))
gem = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
gd = ImageDraw.Draw(gem)
for r in range(33 * S, 0, -1):
    t = r / (33 * S)
    c = (int(40 + 200 * (1 - t) ** 1.4), int(140 + 110 * (1 - t)), 255, 255)
    gd.ellipse([170 * S - r, 318 * S - r, 170 * S + r, 318 * S + r], fill=c)
paint(gem, mi)
flake = Image.new("L", canvas.size, 0)
fd = ImageDraw.Draw(flake)
for k in range(6):
    a = math.radians(90 + 60 * k)
    ex, ey = 170 + 22 * math.cos(a), 324 - 22 * math.sin(a)
    fd.line(sc([(170, 324), (ex, ey)]), fill=255, width=3 * S)
    mx, my = 170 + 13 * math.cos(a), 324 - 13 * math.sin(a)
    for side in (-1, 1):
        b = a + side * math.radians(45)
        fd.line(sc([(mx, my), (mx + 8 * math.cos(b), my - 8 * math.sin(b))]), fill=255, width=2 * S)
fd.ellipse([(170 - 4) * S, (324 - 4) * S, (170 + 4) * S, (324 + 4) * S], fill=255)
tint((255, 255, 255), 1.0, flake)

# The original glowing core, set in the head.
core = src.crop((70, 66, 136, 132))
cw = int(core.width * 1.55 * S)
core = core.resize((cw, cw), Image.LANCZOS)
fade = Image.new("L", core.size, 0)
fdr = ImageDraw.Draw(fade)
for i in range(cw // 2, 0, -1):
    fdr.ellipse([cw / 2 - i, cw / 2 - i, cw / 2 + i, cw / 2 + i], fill=int(255 * (1 - i / (cw / 2)) ** 0.8))
core.putalpha(ImageChops.multiply(core.split()[3], fade))
head_ice = mask_of(HEAD_I)
layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
layer.alpha_composite(core, (int(170 * S - cw / 2), int(146 * S - cw / 2)))
canvas.alpha_composite(Image.composite(layer, clear, head_ice))

# Gloss: a long streak on the frame's lit edge and on the body.
gloss = Image.new("L", canvas.size, 0)
gl = ImageDraw.Draw(gloss)
gl.line(sc([(160, 34), (46, 200)]), fill=255, width=4 * S)
gl.line(sc([(116, 240), (116, 436)]), fill=255, width=4 * S)
gloss = ImageChops.multiply(gloss.filter(ImageFilter.GaussianBlur(S)), outer)
tint((255, 255, 255), 0.65, gloss)


def sparkle(x, y, s, alpha=1.0):
    pts = []
    for k in range(8):
        r = s if k % 2 == 0 else s * 0.2
        a = math.radians(-90 + 45 * k)
        pts.append((x + r * math.cos(a), y + r * math.sin(a)))
    tint((255, 255, 255), alpha, mask_of(pts))


sparkle(150, 74, 12)
sparkle(298, 226, 8, 0.9)
sparkle(208, 300, 7, 0.9)

# A soft icy halo outside (the original's glow).
halo = Image.new("RGBA", canvas.size, (120, 210, 255, 0))
halo.putalpha(outer.filter(ImageFilter.GaussianBlur(7 * S)).point(lambda v: int(v * 0.5)))
final = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
final.alpha_composite(halo)
final.alpha_composite(canvas)
final = final.resize((W * OUT_SCALE, H * OUT_SCALE), Image.LANCZOS)
final.save(OUT)
print("wrote", OUT, final.size)
