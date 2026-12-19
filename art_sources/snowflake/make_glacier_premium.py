#!/usr/bin/env python3
"""Snowflake theme: the Glacier arrow, premium shape (the Glacier Crown Spear).

Glacier is the last theme to unlock, so its arrow gets a silhouette no other
theme has: a long crystal blade with a crown of four ice spikes, a
six-point snowflake guard holding the glowing core, ice rings on the shaft
and a crystal-cluster pommel.

The ice itself is the Glacier arrow's own (assets/arrow_skins/glacier_arrow.png):
its frosted texture is tiled (mirrored, no seams) across the shapes, its
glowing core is set into the snowflake guard, and the edges get its bright
icy rim. Facets are lit on the left and shaded on the right, so each part
reads as cut crystal. Points up, 340 x 512 frame, drawn at 2x.

Writes art_sources/snowflake/glacier_premium.png. Run:
  python3 art_sources/snowflake/make_glacier_premium.py
"""
import math
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "assets", "arrow_skins", "glacier_arrow.png")
OUT = os.path.join(HERE, "glacier_premium.png")
S = 2
W, H, CX = 340, 512, 170


def mirror(pts):
    return [(2 * CX - x, y) for x, y in pts]


def star(cx, cy, r_out, r_in, points=6, turn=-90):
    pts = []
    for k in range(points * 2):
        r = r_out if k % 2 == 0 else r_in
        a = math.radians(turn + 180 * k / points)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def diamond(cx, top, bottom, half, mid=None):
    mid = (top + bottom) / 2 if mid is None else mid
    return [(cx, top), (cx + half, mid), (cx, bottom), (cx - half, mid)]


# --- The silhouette ------------------------------------------------------
BLADE = [(170, 6), (206, 92), (198, 164), (170, 188), (142, 164), (134, 92)]


def spike(base, angle, length, half):
    """An ice spike from base, pointing angle degrees off vertical (right)."""
    a = math.radians(angle)
    ux, uy = math.sin(a), -math.cos(a)
    px, py = -uy, ux
    bx, by = base
    tip = (bx + ux * length, by + uy * length)
    mid = (bx + ux * length * 0.42, by + uy * length * 0.42)
    return [(bx + px * half, by + py * half), (mid[0] + px * half * 1.25, mid[1] + py * half * 1.25), tip,
            (mid[0] - px * half * 1.25, mid[1] - py * half * 1.25), (bx - px * half, by - py * half)]


# The crown: four ice spikes fanning up from the guard around the blade.
CROWN_IN_R = spike((178, 206), 30, 128, 11)
CROWN_OUT_R = spike((182, 214), 58, 104, 10)
GUARD_C = (170, 214)
GUARD = star(GUARD_C[0], GUARD_C[1], 56, 24)
SHAFT = [(160, 236), (180, 236), (184, 408), (156, 408)]
RINGS = [diamond(170, 278, 302, 22), diamond(170, 340, 364, 22)]
POMMEL_C = diamond(170, 392, 504, 22, 438)
POMMEL_R = [(178, 404), (228, 446), (218, 474), (176, 444)]
PARTS = [mirror(CROWN_OUT_R), CROWN_OUT_R, mirror(CROWN_IN_R), CROWN_IN_R, SHAFT, mirror(POMMEL_R), POMMEL_R, POMMEL_C, *RINGS, BLADE, GUARD]


def scaled(p):
    return [(x * S, y * S) for x, y in p]


def mask_of(parts):
    m = Image.new("L", (W * S, H * S), 0)
    d = ImageDraw.Draw(m)
    for p in parts:
        d.polygon(scaled(p), fill=255)
    return m


# --- The ice: the original texture tiled across the frame -----------------
src = Image.open(SRC).convert("RGBA")
patch = src.crop((48, 92, 158, 130)).convert("RGB")  # inside the head: solid ice
patch = patch.resize((patch.width * S * 3 // 2, patch.height * S * 3 // 2), Image.LANCZOS)
pw, ph = patch.size
quad = Image.new("RGB", (pw * 2, ph * 2))
quad.paste(patch, (0, 0))
quad.paste(patch.transpose(Image.FLIP_LEFT_RIGHT), (pw, 0))
quad.paste(patch.transpose(Image.FLIP_TOP_BOTTOM), (0, ph))
quad.paste(patch.transpose(Image.ROTATE_180), (pw, ph))
field = Image.new("RGB", (W * S, H * S))
for y in range(0, H * S, quad.height):
    for x in range(-quad.width // 3, W * S, quad.width):
        field.paste(quad, (x, y))
field = field.convert("RGBA")


def shade(part, light=0.22, dark=0.26):
    """Lit left half, shaded right half of a part (split at its centre line)."""
    xs = [x for x, _ in part]
    cx = sum(xs) / len(xs)
    left = Image.new("L", field.size, 0)
    d = ImageDraw.Draw(left)
    d.rectangle([0, 0, cx * S, H * S], fill=255)
    m = ImageChops.multiply(mask_of([part]), left)
    r = ImageChops.subtract(mask_of([part]), left)
    hi = Image.new("RGBA", field.size, (235, 252, 255, 0))
    hi.putalpha(m.point(lambda v: int(v * light)))
    lo = Image.new("RGBA", field.size, (10, 40, 80, 0))
    lo.putalpha(r.point(lambda v: int(v * dark)))
    return hi, lo


union = mask_of(PARTS)
art = Image.new("RGBA", field.size, (0, 0, 0, 0))
# Draw part by part so overlapping parts stack (each with its own facets).
for part in PARTS:
    m = mask_of([part])
    layer = Image.new("RGBA", field.size, (0, 0, 0, 0))
    layer.paste(field, (0, 0), m)
    hi, lo = shade(part)
    layer.alpha_composite(Image.composite(hi, Image.new("RGBA", field.size, (0, 0, 0, 0)), m))
    layer.alpha_composite(Image.composite(lo, Image.new("RGBA", field.size, (0, 0, 0, 0)), m))
    # The part's own bright edge (so stacked parts stay distinct).
    edge = ImageChops.subtract(m, m.filter(ImageFilter.MinFilter(2 * S + 1)))
    e = Image.new("RGBA", field.size, (205, 244, 255, 0))
    e.putalpha(edge.point(lambda v: int(v * 0.8)))
    layer.alpha_composite(e)
    art.alpha_composite(layer)

# Facet ridges: thin light lines down the blade, wings and pommel.
d = ImageDraw.Draw(art)
for a, b in [((170, 6), (170, 188)), ((134, 92), (170, 120)), ((206, 92), (170, 120)),
             ((170, 392), (170, 504)), ((150, 438), (190, 438))]:
    d.line(scaled([a, b]), fill=(230, 250, 255, 150), width=S)
for sp in (CROWN_IN_R, CROWN_OUT_R):
    for w in (sp, mirror(sp)):
        base = ((w[0][0] + w[4][0]) / 2, (w[0][1] + w[4][1]) / 2)
        d.line(scaled([base, w[2]]), fill=(230, 250, 255, 140), width=S)

# The original glowing core, set into the snowflake guard.
core = src.crop((70, 66, 136, 132))
core = core.resize((int(core.width * 1.7 * S), int(core.height * 1.7 * S)), Image.LANCZOS)
fade = Image.new("L", core.size, 0)
fd = ImageDraw.Draw(fade)
cw = core.width
for i in range(cw // 2, 0, -1):
    fd.ellipse([cw / 2 - i, cw / 2 - i, cw / 2 + i, cw / 2 + i], fill=int(255 * (1 - i / (cw / 2)) ** 0.7))
core.putalpha(ImageChops.multiply(core.split()[3], fade))
art.alpha_composite(core, (int(GUARD_C[0] * S - cw / 2), int(GUARD_C[1] * S - cw / 2)))
# A soft star of light over the core.
glow = Image.new("L", field.size, 0)
ImageDraw.Draw(glow).polygon(scaled(star(GUARD_C[0], GUARD_C[1], 30, 6, 4, -90)), fill=255)
glow = glow.filter(ImageFilter.GaussianBlur(2 * S))
g = Image.new("RGBA", field.size, (255, 255, 255, 0))
g.putalpha(glow.point(lambda v: int(v * 0.85)))
art.alpha_composite(g)

# Outer rim and glow (the original's icy halo).
rim = ImageChops.subtract(union, union.filter(ImageFilter.MinFilter(3 * S + 1)))
r = Image.new("RGBA", field.size, (220, 248, 255, 0))
r.putalpha(rim.point(lambda v: int(v * 0.9)))
halo = Image.new("RGBA", field.size, (110, 205, 255, 0))
halo.putalpha(union.filter(ImageFilter.GaussianBlur(6 * S)).point(lambda v: int(v * 0.6)))
out = Image.new("RGBA", field.size, (0, 0, 0, 0))
out.alpha_composite(halo)
out.alpha_composite(art)
out.alpha_composite(r)


def sparkle(x, y, s, alpha=230):
    sp = Image.new("L", field.size, 0)
    ImageDraw.Draw(sp).polygon(scaled(star(x, y, s, s * 0.18, 4, -90)), fill=alpha)
    w = Image.new("RGBA", field.size, (255, 255, 255, 0))
    w.putalpha(sp)
    out.alpha_composite(w)


sparkle(150, 52, 11)
sparkle(254, 158, 8)
sparkle(98, 108, 6, 180)
sparkle(160, 470, 7, 200)
out.save(OUT)
print("wrote", OUT, out.size)
