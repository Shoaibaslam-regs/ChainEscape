#!/usr/bin/env python3
"""Hero art and title lettering for the two twist-failure pop-ups.

Original art, pure code, lit as 3D like the crest frames and Legend Crown
(height map -> normals -> reflection ramps), with glowing fire drawn on top:

  BOOM!    the game's dark bomb (red screen, gold collar, burnt fuse) bursting
           open: glowing cracks, flying shell shards, a jagged fire starburst,
           speed lines, billowing smoke and sparks.
  BURNED!  a charred arrow snapped in two, glowing at the break and along its
           cracks, over a bed of embers and tall layered flames, with smoke
           and floating embers.

SEALED IN!'s hero is vector art (sealed_hero.svg, rendered by Godot) and
its title is carved sandstone lettering made here.
Writes art_sources/fail/{boom,burned}_hero.png (1200 x 1200, transparent) and
{boom,burned}_title.png (3D fire lettering in the Outfit font).
Run: python3 art_sources/fail/make_fail_heroes.py [boom] [burned] [titles]
"""
import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, os.path.join(HERE, "..", "frames"))
sys.path.insert(0, os.path.join(HERE, "..", "crown"))
from make_crest_frames import ME, N, blur, colorize, distance, dome, shape  # noqa: E402
from make_legend_crown import glow_layer, sparkle, strap  # noqa: E402

CX = 600
FONT = os.path.join(ROOT, "assets", "fonts", "Outfit-Variable.ttf")

RAMPS = {
    "iron": ["#05070C", "#121722", "#262E40", "#4E5A74", "#9EAAC2", "#F0F4FF"],
    "gold": ["#2A1803", "#6A400C", "#B47A20", "#E8B64A", "#FFE08E", "#FFF8E2"],
    "char": ["#030303", "#0A0909", "#161414", "#262222", "#433C3A", "#857A74"],
    "copper": ["#240B03", "#5E2008", "#A84616", "#E47C34", "#FFC08A", "#FFF0E0"],
    "smoke": ["#151214", "#2C2729", "#4A4446", "#726A6C", "#A49C9C"],
    "screen": ["#160103", "#44050E", "#8E0E1C", "#F0303C", "#FFB8BE", "#FFFFFF"],
}
MATS = list(RAMPS)
METALS = ("iron", "gold", "copper", "char")


# --- Lit relief --------------------------------------------------------------
class Art:
    def __init__(self):
        self.h = Image.new("F", (N, N), 0.0)
        self.w = {m: Image.new("F", (N, N), 0.0) for m in MATS}
        self.cover = Image.new("L", (N, N), 0)

    def paint(self, a, hr, mat):
        self.h = ME("h * (1 - a) + r * a", h=self.h, a=a, r=hr)
        for m in MATS:
            self.w[m] = ME("w * (1 - a) + %g * a" % (1.0 if m == mat else 0.0), w=self.w[m], a=a)
        self.cover = ImageChops.lighter(self.cover, ME("convert(a * 255.0, 'L')", a=a))

    def relief(self, mask, bevel, base, height, mat):
        if mask.getbbox() is None:
            return
        d = distance(mask, bevel)
        hr = ME("%g + %g * (1 - (1 - min(d / %g, 1.0)) ** 2)" % (base, height, bevel), d=d)
        self.paint(ME("float(m) / 255.0", m=mask), hr, mat)

    def groove(self, mask, depth):
        self.h = ME("h - a * %g" % depth, h=self.h, a=ME("float(m) / 255.0", m=mask))

    def dome(self, cx, cy, r, base, height, mat, squash=1.0):
        size = int(2 * r + 6)
        f, m = dome(size, r)
        if squash != 1.0:
            sz = (size, max(4, int(size * squash)))
            f, m = f.resize(sz, Image.BILINEAR), m.resize(sz, Image.BILINEAR)
        o = (int(round(cx - f.width / 2)), int(round(cy - f.height / 2)))
        hr = Image.new("F", (N, N), 0.0)
        hr.paste(ME("f * %g + %g" % (height, base), f=f), o, m)
        mk = Image.new("L", (N, N), 0)
        mk.paste(m.filter(ImageFilter.SMOOTH), o, m)
        self.paint(ME("float(m) / 255.0", m=mk), hr, mat)


def shade(A):
    hs = blur(A.h, 3)
    gx = ME("(a - b) * 0.5", a=ImageChops.offset(hs, -1, 0), b=ImageChops.offset(hs, 1, 0))
    gy = ME("(a - b) * 0.5", a=ImageChops.offset(hs, 0, -1), b=ImageChops.offset(hs, 0, 1))
    inv = ME("1.0 / (gx * gx + gy * gy + 1.0) ** 0.5", gx=gx, gy=gy)
    nx, ny = ME("-gx * i", gx=gx, i=inv), ME("-gy * i", gy=gy, i=inv)
    L = (-0.45, -0.62, 0.64)
    ln = math.sqrt(sum(v * v for v in L))
    lx, ly, lz = (v / ln for v in L)
    hx, hy, hz = lx, ly, lz + 1
    hn = math.sqrt(hx * hx + hy * hy + hz * hz)
    hx, hy, hz = hx / hn, hy / hn, hz / hn
    diff = ME("nx * %g + ny * %g + i * %g" % (lx, ly, lz), nx=nx, ny=ny, i=inv)
    ndh = ME("max(nx * %g + ny * %g + i * %g, 0.0)" % (hx, hy, hz), nx=nx, ny=ny, i=inv)
    # Fire light from below and behind: a warm rim on surfaces facing down.
    rim = ME("max(ny, 0.0) * 0.9 + max(-i + 0.75, 0.0) * 0.8", ny=ny, i=inv)
    metal = ME("0.10 + 0.60 * d + 0.85 * (-ny)", d=diff, ny=ny)
    vs = {m: metal for m in METALS}
    vs["iron"] = ME("0.04 + 0.40 * d + 0.30 * (-ny)", d=diff, ny=ny)
    vs["char"] = ME("0.02 + 0.34 * d + 0.22 * (-ny)", d=diff, ny=ny)
    vs["smoke"] = ME("0.22 + 0.55 * d + 0.25 * (-ny)", d=diff, ny=ny)
    vs["screen"] = ME("0.02 + 0.30 * d + 0.20 * (-ny)", d=diff, ny=ny)
    spec = {"iron": ME("s ** 70 * 1.2 + s ** 10 * 0.10", s=ndh), "gold": ME("s ** 40 * 0.9", s=ndh),
            "copper": ME("s ** 40 * 0.7", s=ndh), "char": ME("s ** 30 * 0.18", s=ndh),
            "smoke": ME("s ** 6 * 0.04", s=ndh), "screen": ME("s ** 160 * 1.5 + s ** 16 * 0.12", s=ndh)}
    warm = {"iron": (1.0, 0.42, 0.10), "char": (1.0, 0.36, 0.06), "copper": (0.9, 0.4, 0.1),
            "smoke": (0.75, 0.30, 0.10), "gold": (0.6, 0.3, 0.05), "screen": (0.3, 0.05, 0.02)}
    chans = [Image.new("F", (N, N), 0.0) for _ in range(3)]
    for m in MATS:
        cols = colorize(vs[m], RAMPS[m])
        for c in range(3):
            chans[c] = ME("acc + (float(k) + 255.0 * s + r * %g) * w" % (90.0 * warm[m][c]),
                          acc=chans[c], k=cols[c], s=spec[m], r=rim, w=A.w[m])
    rgb = Image.merge("RGB", [ME("convert(min(max(c, 0.0), 255.0), 'L')", c=ch) for ch in chans])
    out = rgb.convert("RGBA")
    out.putalpha(A.cover)
    return out


# --- Flat fire helpers -------------------------------------------------------
def fill(mask, stops, v):
    """A flat layer coloured by ramp [stops] over the F image [v] (0..1)."""
    r, g, b = colorize(v, stops)
    img = Image.merge("RGBA", (r, g, b, mask))
    return img


def radial(cx, cy, radius):
    """F image: 0 at (cx, cy) rising to 1 at [radius]."""
    g = Image.radial_gradient("L")  # 256 x 256, 255 at 128 px from the centre
    side = int(radius * 2)
    g = g.resize((side, side), Image.BILINEAR)
    out = Image.new("L", (N, N), 255)
    out.paste(g, (int(cx - side / 2), int(cy - side / 2)))
    return ME("min(float(g) / 255.0, 1.0)", g=out)


def vertical(y0, y1):
    """F image: 0 at y0 rising to 1 at y1."""
    col = Image.new("F", (1, N), 0.0)
    col.putdata([min(max((y - y0) / float(y1 - y0), 0.0), 1.0) for y in range(N)])
    return col.resize((N, N), Image.NEAREST)


def jagged_line(p0, p1, rng, steps, wobble):
    pts = [p0]
    for i in range(1, steps):
        t = i / steps
        x = p0[0] + (p1[0] - p0[0]) * t + rng.uniform(-wobble, wobble)
        y = p0[1] + (p1[1] - p0[1]) * t + rng.uniform(-wobble, wobble)
        pts.append((x, y))
    pts.append(p1)
    return pts


def lines_mask(polylines, width):
    m = Image.new("L", (N * 2, N * 2), 0)
    d = ImageDraw.Draw(m)
    for pl in polylines:
        d.line([(x * 2, y * 2) for x, y in pl], fill=255, width=int(width * 2), joint="curve")
    return m.resize((N, N), Image.LANCZOS)


def ember_glow(canvas, mask, core=(255, 236, 160), hot=(255, 140, 40), outer=(255, 70, 20), r=10):
    canvas.alpha_composite(glow_layer(outer, mask, r * 2.2, 1.6))
    canvas.alpha_composite(glow_layer(hot, mask, r * 0.7, 1.8))
    c = Image.new("RGBA", (N, N), core + (0,))
    c.putalpha(mask.filter(ImageFilter.GaussianBlur(0.8)))
    canvas.alpha_composite(c)


def dots(canvas, pts, col, glow_col):
    m = Image.new("L", (N * 2, N * 2), 0)
    d = ImageDraw.Draw(m)
    for x, y, r in pts:
        d.ellipse([(x - r) * 2, (y - r) * 2, (x + r) * 2, (y + r) * 2], fill=255)
    m = m.resize((N, N), Image.LANCZOS)
    canvas.alpha_composite(glow_layer(glow_col, m, 7, 1.8))
    s = Image.new("RGBA", (N, N), col + (0,))
    s.putalpha(m)
    canvas.alpha_composite(s)


def clouds(canvas, puffs, light=(168, 140, 124), dark=(34, 30, 36)):
    """A billowing smoke cloud: the puffs merge into one silhouette, lit warm
    from above by the fire and dark below, each bump with its own soft top
    light and a soft shade where it tucks under the next."""
    union = shape(lambda d: [d.ellipse([x - r, y - r * 0.85, x + r, y + r * 0.85]) for x, y, r in puffs])
    top = min(y - r * 0.85 for x, y, r in puffs)
    bot = max(y + r * 0.85 for x, y, r in puffs)
    sh = Image.new("RGBA", (N, N), (14, 10, 12, 0))
    sh.putalpha(union.filter(ImageFilter.GaussianBlur(12)).point(lambda v: int(v * 0.5)))
    canvas.alpha_composite(sh, (0, 10))
    mid = tuple((a * 2 + b) // 3 for a, b in zip(light, dark))
    body = fill(union, ["#%02X%02X%02X" % mid, "#%02X%02X%02X" % tuple((a + b) // 2 for a, b in zip(mid, dark)), "#%02X%02X%02X" % dark], vertical(top, bot))
    lit = Image.new("L", (N, N), 0)
    shade_m = Image.new("L", (N, N), 0)
    for x, y, r in puffs:
        lit = ImageChops.lighter(lit, shape(lambda d: d.ellipse([x - r * 0.80, y - r * 0.80, x + r * 0.55, y + r * 0.05])).filter(ImageFilter.GaussianBlur(r * 0.22)))
        ring = ImageChops.subtract(shape(lambda d: d.ellipse([x - r, y - r * 0.85, x + r, y + r * 0.85])),
                                   shape(lambda d: d.ellipse([x - r + 7, y - r * 0.85 + 6, x + r - 7, y + r * 0.85 - 6])))
        shade_m = ImageChops.lighter(shade_m, ring)
    hl = Image.new("RGBA", (N, N), light + (0,))
    hl.putalpha(ImageChops.multiply(lit.point(lambda v: int(v * 0.85)), union))
    body.alpha_composite(hl)
    dk = Image.new("RGBA", (N, N), dark + (0,))
    dk.putalpha(ImageChops.multiply(shade_m.filter(ImageFilter.GaussianBlur(4)).point(lambda v: int(v * 0.45)), union))
    body.alpha_composite(dk)
    body.putalpha(union)
    canvas.alpha_composite(body)


def soft_shadow(canvas, art, dy, strength, radius=16):
    sh = art.getchannel("A").filter(ImageFilter.GaussianBlur(radius)).point(lambda v: int(v * strength))
    shadow = Image.new("RGBA", (N, N), (20, 6, 0, 0))
    shadow.putalpha(sh)
    canvas.alpha_composite(shadow, (0, dy))


def rot(pts, ang, ox=0.0, oy=0.0):
    a = math.radians(ang)
    ca, sa = math.cos(a), math.sin(a)
    return [(ox + x * ca - y * sa, oy + x * sa + y * ca) for x, y in pts]


# --- BOOM! --------------------------------------------------------------------
def star(cx, cy, n, r_out, r_in, rng, rot0=-90.0, jitter=0.18):
    pts = []
    for k in range(2 * n):
        a = math.radians(rot0 + k * 180.0 / n + rng.uniform(-4, 4))
        r = (r_out if k % 2 == 0 else r_in) * (1 + rng.uniform(-jitter, jitter))
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def seven_seg(x, y, w, h, t):
    """The segments of a 0 as polygons (a 7-segment digit, no middle bar)."""
    segs = []
    for (x0, y0, x1, y1) in ((x + t, y, x + w - t, y + t), (x + t, y + h - t, x + w - t, y + h),
                             (x, y + t, x + t, y + h / 2 - 2), (x + w - t, y + t, x + w, y + h / 2 - 2),
                             (x, y + h / 2 + 2, x + t, y + h - t), (x + w - t, y + h / 2 + 2, x + w, y + h - t)):
        segs.append([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
    return segs


def make_boom():
    rng = random.Random(11)
    BX, BY, BR = CX, 610, 196
    canvas = Image.new("RGBA", (N, N), (0, 0, 0, 0))

    # The blast behind: outer red-orange burst, inner gold burst, white core.
    outer = shape(lambda d: d.polygon(star(BX, BY - 20, 15, 470, 300, rng)))
    canvas.alpha_composite(glow_layer((255, 110, 30), outer, 46, 1.1))
    canvas.alpha_composite(fill(outer, ["#FFF4C0", "#FFC23A", "#FF8A1C", "#F04A18", "#B01C0C"], radial(BX, BY - 20, 470)))
    rim = ImageChops.subtract(outer, outer.filter(ImageFilter.MinFilter(13)))
    canvas.alpha_composite(fill(rim.point(lambda v: int(v * 0.8)), ["#7A1006", "#7A1006"], radial(BX, BY, 400)))
    inner = shape(lambda d: d.polygon(star(BX, BY - 30, 12, 360, 230, rng, rot0=-82)))
    canvas.alpha_composite(fill(inner.point(lambda v: int(v * 0.92)), ["#FFFFFF", "#FFF2B0", "#FFD04A", "#FFA62A", "#FF8A1C"], radial(BX, BY - 30, 360)))
    # Speed lines bursting out past the blast.
    sl = Image.new("L", (N, N), 0)
    sd = ImageDraw.Draw(sl)
    for k in range(14):
        a = math.radians(-90 + k * 360 / 14 + 12)
        r0, r1, w = 420 + rng.uniform(0, 30), 540 + rng.uniform(0, 40), math.radians(1.3)
        sd.polygon([(BX + r0 * math.cos(a - w), BY - 20 + r0 * math.sin(a - w)), (BX + r1 * math.cos(a), BY - 20 + r1 * math.sin(a)),
                    (BX + r0 * math.cos(a + w), BY - 20 + r0 * math.sin(a + w))], fill=200)
    canvas.alpha_composite(glow_layer((255, 220, 140), sl, 4, 1.2))

    # Shell shards flying out (with fiery trails).
    shards = [(300, 300, 40, -30), (920, 270, 46, 25), (210, 560, 34, -70), (1000, 560, 38, 60), (420, 170, 26, 10), (800, 150, 24, -15)]
    trails = Image.new("L", (N, N), 0)
    td = ImageDraw.Draw(trails)
    for x, y, s, _ in shards:
        dx, dy = BX - x, (BY - 20) - y
        dl = math.hypot(dx, dy)
        ux, uy = dx / dl, dy / dl
        L = s * 3.2
        td.polygon([(x - uy * s * 0.45, y + ux * s * 0.45), (x + ux * L, y + uy * L), (x + uy * s * 0.45, y - ux * s * 0.45)], fill=230)
    canvas.alpha_composite(glow_layer((255, 150, 40), trails, 8, 1.4))

    A = Art()
    for x, y, s, ang in shards:
        pts = rot([(-s, -s * 0.5), (s * 0.2, -s * 0.8), (s, -s * 0.1), (s * 0.5, s * 0.7), (-s * 0.6, s * 0.5)], ang, x, y)
        A.relief(shape(lambda d: d.polygon(pts)), 8, 30, 16, "iron")
    # Smoke billowing round the base and sides.
    # The bomb.
    A.dome(BX, BY, BR, 40, BR, "iron")
    # Collar and burnt fuse.
    A.relief(shape(lambda d: d.rounded_rectangle([BX - 62, BY - BR - 30, BX + 62, BY - BR + 30], 16)), 14, 200, 22, "gold")
    A.groove(shape(lambda d: d.rounded_rectangle([BX - 62, BY - BR - 4, BX + 62, BY - BR + 2], 2)), 8)
    A.relief(shape(lambda d: d.ellipse([BX - 34, BY - BR - 44, BX + 34, BY - BR - 18])), 8, 218, 10, "gold")
    fuse, fpath = strap((BX, BY - BR - 34), (BX - 14, BY - BR - 90), (BX + 40, BY - BR - 118), 22)
    A.relief(shape(lambda d: d.polygon(fuse)), 10, 220, 14, "char")
    fuse_tip = fpath[-1]
    # The red screen in a dark bezel (as on the game's bomb), cracked.
    sx0, sy0, sx1, sy1 = BX - 96, BY - 8, BX + 96, BY + 96
    A.relief(shape(lambda d: d.rounded_rectangle([sx0 - 14, sy0 - 14, sx1 + 14, sy1 + 14], 30)), 10, 228, 14, "iron")
    A.relief(shape(lambda d: d.rounded_rectangle([sx0, sy0, sx1, sy1], 20)), 8, 236, 6, "screen")
    # Cracks across the shell and the screen.
    crack_lines = [jagged_line((BX - 40, BY - 40), (BX - 175, BY - 110), rng, 6, 10),
                   jagged_line((BX - 40, BY - 40), (BX - 130, BY + 140), rng, 6, 10),
                   jagged_line((BX + 30, BY - 50), (BX + 160, BY - 130), rng, 6, 10),
                   jagged_line((BX + 30, BY - 50), (BX + 186, BY + 40), rng, 6, 10),
                   jagged_line((BX - 40, BY - 40), (BX + 30, BY - 50), rng, 3, 6),
                   jagged_line((BX + 120, BY + 80), (BX + 70, BY + 170), rng, 4, 8),
                   jagged_line((BX - 30, BY - 120), (BX - 40, BY - 40), rng, 3, 8)]
    sphere = shape(lambda d: d.ellipse([BX - BR + 6, BY - BR + 6, BX + BR - 6, BY + BR - 6]))
    cracks = ImageChops.multiply(lines_mask(crack_lines, 7), sphere)
    A.groove(cracks, 26)
    screen_cracks = lines_mask([jagged_line((sx0 + 30, sy0 + 6), (sx1 - 40, sy1 - 4), rng, 5, 8),
                                jagged_line((sx0 + 100, sy0 + 50), (sx1 - 6, sy0 + 20), rng, 4, 6)], 2.4)
    art = shade(A)
    clouds(canvas, [(238, 690, 44), (300, 752, 66), (364, 810, 84), (962, 680, 40), (904, 742, 62), (838, 806, 88)])
    soft_shadow(canvas, art, 16, 0.45)
    canvas.alpha_composite(art)
    clouds(canvas, [(452, 838, 62), (540, 872, 80), (668, 868, 70), (752, 836, 56), (600, 900, 52)])

    # The screen: a dim 00 and its cracks catching the light.
    segs = seven_seg(BX - 70, BY + 12, 56, 72, 11) + seven_seg(BX + 14, BY + 12, 56, 72, 11)
    seg = shape(lambda d: [d.polygon(p) for p in segs])
    canvas.alpha_composite(glow_layer((255, 50, 60), seg, 9, 1.3))
    sg = Image.new("RGBA", (N, N), (255, 120, 126, 0))
    sg.putalpha(seg.point(lambda v: int(v * 0.85)))
    canvas.alpha_composite(sg)
    scr = Image.new("RGBA", (N, N), (255, 220, 224, 0))
    scr.putalpha(screen_cracks.point(lambda v: int(v * 0.8)))
    canvas.alpha_composite(scr)
    # Fire bursting through the cracks, and the fuse's last spark.
    ember_glow(canvas, lines_mask(crack_lines, 3.2), r=12)
    sparkle(canvas, fuse_tip[0], fuse_tip[1], 46, (255, 236, 170))
    dots(canvas, [(fuse_tip[0], fuse_tip[1], 9)], (255, 250, 220), (255, 170, 60))
    # Sparks and embers flying out.
    sp = []
    for k in range(30):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(250, 470)
        sp.append((BX + r * math.cos(a), BY - 20 + r * math.sin(a) * 0.95, rng.uniform(3, 7)))
    dots(canvas, sp, (255, 244, 200), (255, 140, 40))
    for x, y, r in ((BX - 250, BY - 250, 30), (BX + 270, BY - 200, 24), (BX + 330, BY + 40, 18), (BX - 330, BY - 30, 20)):
        sparkle(canvas, x, y, r, (255, 240, 200))
    return canvas


# --- BURNED! ------------------------------------------------------------------
def flame_pts(cx, base, w, h, lean, wave, n=36):
    right, left = [], []
    for i in range(n + 1):
        t = i / n
        hw = w * math.sin(math.pi * (0.5 + 0.5 * t)) * (1 - 0.35 * t)
        mx = cx + lean * t * t + wave * math.sin(t * math.pi * 1.6) * t
        y = base - h * t
        right.append((mx + hw, y))
        left.append((mx - hw, y))
    bottom = [(cx + w * math.cos(math.radians(a)), base + w * 0.45 * math.sin(math.radians(a))) for a in range(0, 181, 10)]
    return right + left[::-1][1:] + bottom[::-1]  # right side up, left side down, round foot


FLAMES = [  # (x, height, half-width, lean, wave)
    (330, 300, 120, -70, 30), (870, 310, 120, 76, -30), (450, 450, 140, -46, -34), (760, 470, 140, 50, 36),
    (600, 600, 170, 14, 40), (380, 190, 90, -30, 16), (830, 200, 90, 30, -16)]
FLAME_LAYERS = [  # (width x, height x, colour ramp top -> base, alpha, softness)
    (1.0, 1.0, ["#4A0803", "#9A160A", "#DC2E0E", "#F25414"], 1.0, 1.5),
    (0.76, 0.82, ["#B8240C", "#EE5018", "#FF8424", "#FFA030"], 1.0, 2.0),
    (0.52, 0.60, ["#FF8A24", "#FFAE36", "#FFCC4C", "#FFDE70"], 0.95, 4.0),
    (0.30, 0.36, ["#FFD060", "#FFE69A", "#FFF6D4", "#FFFCEE"], 0.85, 9.0)]


def make_burned():
    rng = random.Random(23)
    canvas = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    base = 780
    # Heat glow behind everything.
    halo = Image.new("L", (N, N), 0)
    ImageDraw.Draw(halo).ellipse([CX - 400, 260, CX + 400, 900], fill=200)
    canvas.alpha_composite(glow_layer((255, 90, 20), halo, 110, 0.9))
    # Smoke rising from the fire (behind the flames' tips).
    smoke = []
    for k, x0 in enumerate((440, 560, 680, 780)):
        pts = []
        for i in range(30):
            t = i / 29
            pts.append((x0 + 50 * math.sin(t * 5 + k) * t + (k - 1.5) * 30 * t, 330 - 260 * t))
        smoke.append(pts)
    sm = lines_mask(smoke, 46).filter(ImageFilter.GaussianBlur(18))
    sm = ImageChops.multiply(sm, ME("convert((1 - v) * 210.0, 'L')", v=vertical(330, 60)))
    s = Image.new("RGBA", (N, N), (58, 50, 52, 0))
    s.putalpha(sm)
    canvas.alpha_composite(s)
    # Layered flames.
    v = vertical(base - 560, base + 40)
    for wx, hx, stops, alpha, soft in FLAME_LAYERS:
        fl = FLAMES if wx > 0.6 else FLAMES[2:5]
        m = shape(lambda d: [d.polygon(flame_pts(x, base, w * wx, h * hx, ln * hx, wv * hx)) for x, h, w, ln, wv in fl])
        m = m.filter(ImageFilter.GaussianBlur(soft))
        if wx == 1.0:
            canvas.alpha_composite(glow_layer((255, 80, 20), m, 30, 1.0))
        canvas.alpha_composite(fill(m.point(lambda a: int(a * alpha)), stops, v))

    # A bed of glowing embers and ash at the fire's foot.
    spots = [(rng.uniform(CX - 300, CX + 300), rng.uniform(base + 10, base + 50), rng.uniform(3, 8)) for _ in range(30)]
    dots(canvas, spots, (255, 214, 120), (255, 90, 20))
    # The charred arrow, snapped in two, lying across the embers.
    A = Art()
    tilt, cx, cy, gap = -14.0, CX, 690, 16
    body_l = [(-250, -34), (-14, -34), (-4, -18), (-20, -2), (-2, 14), (-12, 34), (-250, 34)]
    body_r = [(14, -34), (250, -34), (250, 34), (8, 34), (22, 16), (6, 0), (20, -18)]
    fins = [[(-150, -30), (-250, -106), (-336, -106), (-296, -30)], [(-150, 30), (-250, 106), (-336, 106), (-296, 30)]]
    nock = [(-300, -22), (-340, -22), (-352, 0), (-340, 22), (-300, 22)]
    head = [(232, -42), (196, -124), (430, 0), (196, 124), (232, 42)]
    collar = [(226, -48), (254, -48), (254, 48), (226, 48)]
    collar_t = [(-250, -44), (-228, -44), (-228, 44), (-250, 44)]

    def place(pts, side):
        ang = tilt + (6 if side < 0 else -5)
        ox, oy = side * gap, 8
        p = rot([(x - side * 2, y) for x, y in pts], ang - tilt)
        return rot([(x + ox, y + oy) for x, y in p], tilt, cx, cy)

    for f in fins:
        A.relief(shape(lambda d: d.polygon(place(f, -1))), 12, 40, 16, "copper")
    A.relief(shape(lambda d: d.polygon(place(nock, -1))), 10, 40, 14, "copper")
    A.relief(shape(lambda d: d.polygon(place(body_l, -1))), 22, 44, 30, "char")
    A.relief(shape(lambda d: d.polygon(place(head, 1))), 16, 44, 22, "copper")
    A.relief(shape(lambda d: d.polygon(place(body_r, 1))), 22, 44, 30, "char")
    A.relief(shape(lambda d: d.polygon(place(collar, 1))), 8, 60, 16, "gold")
    # Burnt cracks along the shaft.
    cr = []
    for side, (a, b) in ((-1, (-230, -30)), (1, (40, 216))):
        for row in (-14, 12):
            seg = []
            x = a
            while x < b:
                seg.append((x, row + rng.uniform(-9, 9)))
                x += rng.uniform(20, 34)
            cr.append(place(seg, side))
    cracks = lines_mask(cr, 4)
    A.groove(cracks, 10)
    art = shade(A)
    soft_shadow(canvas, art, 14, 0.5)
    canvas.alpha_composite(art)
    # Scorch: darken the copper toward the break.
    ember_glow(canvas, lines_mask(cr, 2.2), r=8)
    brk = lines_mask([place([(-14, -34), (-4, -18), (-20, -2), (-2, 14), (-12, 34)], -1),
                      place([(20, -18), (6, 0), (22, 16), (8, 34)], 1),
                      place([(14, -34), (20, -18)], 1)], 5)
    ember_glow(canvas, brk, r=16)
    # Glowing coals between the stones.

    # Floating embers and ash.
    em = [(rng.uniform(260, 940), rng.uniform(150, 700), rng.uniform(3, 7)) for _ in range(26)]
    dots(canvas, em, (255, 236, 170), (255, 110, 30))
    ash = Image.new("L", (N, N), 0)
    ad = ImageDraw.Draw(ash)
    for _ in range(18):
        x, y = rng.uniform(240, 960), rng.uniform(120, 560)
        ad.ellipse([x - 3, y - 2, x + 3, y + 2], fill=160)
    a = Image.new("RGBA", (N, N), (120, 112, 110, 0))
    a.putalpha(ash)
    canvas.alpha_composite(a)
    # Smoke curling off the break.
    bx, by = cx + 0, cy - 40
    curl = [[(bx + 30 * math.sin(t * 6) * t + 40 * t, by - 300 * t) for t in [i / 24 for i in range(25)]]]
    cm = lines_mask(curl, 26).filter(ImageFilter.GaussianBlur(10))
    cm = ImageChops.multiply(cm, ME("convert(v * 150.0, 'L')", v=vertical(by - 300, by)))
    c = Image.new("RGBA", (N, N), (70, 62, 62, 0))
    c.putalpha(cm)
    canvas.alpha_composite(c)
    for x, y, r in ((CX - 300, 360, 22), (CX + 290, 300, 26), (CX + 40, 210, 18)):
        sparkle(canvas, x, y, r, (255, 230, 170))
    return canvas


# --- Titles ---------------------------------------------------------------------
def title(text, face, extrude, outline, size=300, tilt=0.0):
    font = ImageFont.truetype(FONT, size)
    font.set_variation_by_axes([900])
    pad = 80
    l, t, r, b = font.getbbox(text)
    W, H = r - l + pad * 2, b - t + pad * 2 + 40
    org = (pad - l, pad - t)
    depth = 26
    def mask_at(dx, dy, stroke=0):
        m = Image.new("L", (W, H), 0)
        ImageDraw.Draw(m).text((org[0] + dx, org[1] + dy), text, font=font, fill=255, stroke_width=stroke, stroke_fill=255)
        return m
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Dark outline round face and extrusion, then the extrusion, then the face.
    ol = Image.new("L", (W, H), 0)
    for k in range(0, depth + 1, 2):
        ol = ImageChops.lighter(ol, mask_at(0, k, 16))
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sh.putalpha(ol.filter(ImageFilter.GaussianBlur(10)).point(lambda v: int(v * 0.5)))
    img.alpha_composite(sh, (0, 10))
    o = Image.new("RGBA", (W, H), outline + (0,))
    o.putalpha(ol)
    img.alpha_composite(o)
    for k in range(depth, 0, -1):
        f = k / depth
        col = tuple(int(c * (0.65 + 0.35 * (1 - f))) for c in extrude)
        e = Image.new("RGBA", (W, H), col + (0,))
        e.putalpha(mask_at(0, k))
        img.alpha_composite(e)
    fm = mask_at(0, 0)
    bb = fm.getbbox()
    grad = Image.new("F", (1, H), 0.0)
    grad.putdata([min(max((y - bb[1]) / float(bb[3] - bb[1]), 0.0), 1.0) for y in range(H)])
    grad = grad.resize((W, H), Image.NEAREST)
    r_, g_, b_ = [ME("convert(min(max(v, 0.0), 1.0) * 255.0, 'L')", v=grad).point(lut) for lut in _lut(face)]
    img.alpha_composite(Image.merge("RGBA", (r_, g_, b_, fm)))
    # Gloss on the upper half of each letter, and a thin bright top edge.
    gl = ImageChops.multiply(fm, Image.new("L", (W, H), 0))
    gd = Image.new("L", (W, H), 0)
    ImageDraw.Draw(gd).ellipse([-W * 0.2, bb[1] - (bb[3] - bb[1]) * 1.25, W * 1.2, bb[1] + (bb[3] - bb[1]) * 0.48], fill=95)
    gl = ImageChops.multiply(fm, gd)
    g = Image.new("RGBA", (W, H), (255, 255, 255, 0))
    g.putalpha(gl)
    img.alpha_composite(g)
    edge = ImageChops.subtract(fm, ImageChops.offset(fm, 0, 4))
    e = Image.new("RGBA", (W, H), (255, 252, 230, 0))
    e.putalpha(edge.point(lambda v: int(v * 0.9)))
    img.alpha_composite(e)
    if tilt:
        img = img.rotate(tilt, resample=Image.BICUBIC, expand=True)
    return img.crop(img.getbbox())


def _lut(stops):
    from make_crest_frames import ramp_lut
    return ramp_lut(stops)


def save(img, name):
    path = os.path.join(HERE, name)
    img.save(path)
    print("wrote", path, img.size)


if __name__ == "__main__":
    which = sys.argv[1:] or ["boom", "burned", "titles"]
    if "titles" in which:
        save(title("BOOM!", ["#FFFBE0", "#FFE070", "#FFB028", "#FF6A14", "#D8260C"], (120, 24, 8), (38, 8, 4), tilt=3.0), "boom_title.png")
        save(title("BURNED!", ["#FFE7A0", "#FFB040", "#FF7020", "#D8340E", "#8A1406"], (70, 30, 20), (26, 12, 8)), "burned_title.png")
        # SEALED IN! (a rock's stone sealed an arrow in): carved sandstone.
        save(title("SEALED IN!", ["#FFF8E6", "#EADBB8", "#C9B08A", "#9A8262", "#6A5640"], (64, 50, 36), (28, 20, 12)), "sealed_title.png")
    if "boom" in which:
        save(make_boom(), "boom_hero.png")
    if "burned" in which:
        save(make_burned(), "burned_hero.png")
