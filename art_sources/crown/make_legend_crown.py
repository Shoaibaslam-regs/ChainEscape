#!/usr/bin/env python3
"""The Legend Crown: the highest achievement reward. Original art, pure code.

A gold crown lit as 3D (height map -> normals -> reflection ramps):
  * a curved band engraved with a scrolling vine, edged with pearls, set with
    a big oval ruby, emeralds and sapphires;
  * five lancet points (engraved inner outline) each holding a gem, pearl tips,
    small fleurons between them;
  * two beaded arches over a crimson velvet cap, crowned by a glowing sapphire
    orb with a gold collar and a star finial;
  * magic: a golden aura with rays, glowing gem cores, an energy ring orbiting
    the crown (behind at the back, in front at the front) and sparkles.

Writes art_sources/crown/legend_crown.png (1200 x 1200, transparent).
Run: python3 art_sources/crown/make_legend_crown.py
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "frames"))
from make_crest_frames import (ME, N, blur, colorize, distance, dome, leaf_pts,  # noqa: E402
                               mask_from, shape, star_pts)

CX = 600
OUT = os.path.join(HERE, "legend_crown.png")

RAMPS = {
    "gold": ["#2A1803", "#6A400C", "#B47A20", "#E8B64A", "#FFE08E", "#FFF8E2"],
    "velvet": ["#1A0207", "#4A0716", "#7E0F28", "#B02040", "#D8506A"],
    "ruby": ["#2A0209", "#6E0A1C", "#C01C3A", "#FF5A74", "#FFD0D8", "#FFFFFF"],
    "emerald": ["#021E10", "#06532E", "#14985A", "#4EE09A", "#CCFFE6", "#FFFFFF"],
    "sapphire": ["#030F30", "#0A2C80", "#1E62D8", "#6AAEFF", "#D6EAFF", "#FFFFFF"],
    "pearl": ["#7A7068", "#B8AEA4", "#E2DAD0", "#F6F0E8", "#FFFFFF"],
}
GLOW = {"ruby": (255, 70, 100), "emerald": (60, 255, 150), "sapphire": (90, 170, 255)}
MATS = list(RAMPS)


def band_y(x, base):
    u = (x - CX) / 340.0
    return base + 30 * (1 - u * u)


class Crown:
    def __init__(self):
        self.h = Image.new("F", (N, N), 0.0)
        self.w = {m: Image.new("F", (N, N), 0.0) for m in MATS}
        self.cover = Image.new("L", (N, N), 0)
        self.gems = []  # (x, y, r, kind) for glows

    def paint(self, a, hr, mat):
        self.h = ME("h * (1 - a) + r * a", h=self.h, a=a, r=hr)
        for m in MATS:
            self.w[m] = ME("w * (1 - a) + %g * a" % (1.0 if m == mat else 0.0), w=self.w[m], a=a)
        self.cover = ImageChops.lighter(self.cover, ME("convert(a * 255.0, 'L')", a=a))

    def relief(self, mask, bevel, base, height, mat="gold", grooves=(), depth=3.0):
        if mask.getbbox() is None:
            return
        d = distance(mask, max([bevel] + [g + 3 for g in grooves]))
        hr = ME("%g + %g * (1 - (1 - min(d / %g, 1.0)) ** 2)" % (base, height, bevel), d=d)
        for g in grooves:  # engraved lines following the outline
            hr = ME("h - (abs(d - %g) < 1.7) * %g" % (g, depth), h=hr, d=d)
        self.paint(ME("float(m) / 255.0", m=mask), hr, mat)

    def groove(self, mask, depth):
        a = ME("float(m) / 255.0", m=mask)
        self.h = ME("h - a * %g" % depth, h=self.h, a=a)

    def dome(self, cx, cy, r, base, height, mat):
        size = int(2 * r + 6)
        o = (int(round(cx - size / 2)), int(round(cy - size / 2)))
        f, m = dome(size, r)
        hr = Image.new("F", (N, N), 0.0)
        hr.paste(ME("f * %g + %g" % (height, base), f=f), o, m)
        mk = Image.new("L", (N, N), 0)
        mk.paste(m.filter(ImageFilter.SMOOTH), o, m)
        self.paint(ME("float(m) / 255.0", m=mk), hr, mat)

    def gem(self, cx, cy, r, kind, base=24, setting=True, ry=None):
        """A set gem: gold collet with beads, then the stone (oval if ry)."""
        ry = ry or r
        if setting:
            self.relief(shape(lambda d: d.ellipse([cx - r - 9, cy - ry - 9, cx + r + 9, cy + ry + 9])), 6, base - 6, 8)
            n = max(10, int((r + ry) * 0.5))
            for k in range(n):
                a = math.radians(360 / n * k)
                self.dome(cx + (r + 5) * math.cos(a), cy + (ry + 5) * math.sin(a), 3.2, base + 2, 2.5, "gold")
        mask = shape(lambda d: d.ellipse([cx - r, cy - ry, cx + r, cy + ry]))
        d = distance(mask, int(min(r, ry)))
        hr = ME("%g + %g * (1 - (1 - min(d / %g, 1.0)) ** 2) ** 0.5" % (base, min(r, ry) * 0.7, min(r, ry)), d=d)
        self.paint(ME("float(m) / 255.0", m=mask), hr, kind)
        self.gems.append((cx, cy, max(r, ry), kind))


def lancet(cx, base_y, half, tip_y, n=24):
    """A tall pointed crown point with concave sides."""
    left, right = [], []
    for i in range(n + 1):
        t = i / n
        y = base_y + (tip_y - base_y) * t
        w = half * ((1 - t) ** 1.5 + 0.32 * math.sin(math.pi * t) * (1 - t))
        left.append((cx - w, y))
        right.append((cx + w, y))
    return left + right[::-1]


def strap(p0, p1, p2, w, n=40):
    """A curved strap (quadratic Bezier) of width w."""
    pts = []
    for i in range(n + 1):
        t = i / n
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]
        pts.append((x, y))
    left, right = [], []
    for i, (x, y) in enumerate(pts):
        a, b = pts[min(i + 1, n)], pts[max(i - 1, 0)]
        dx, dy = a[0] - b[0], a[1] - b[1]
        ln = math.hypot(dx, dy) or 1
        left.append((x - dy / ln * w / 2, y + dx / ln * w / 2))
        right.append((x + dy / ln * w / 2, y - dx / ln * w / 2))
    return left + right[::-1], pts


def build():
    C = Crown()
    # Velvet cap behind everything.
    cap = ImageChops.subtract(shape(lambda d: d.ellipse([CX - 268, 380, CX + 268, 1000])),
                              shape(lambda d: d.polygon([(0, 790), (N, 790), (N, N), (0, N)])))
    C.relief(cap, 90, 2, 26, "velvet")
    # Arches with pearls, meeting under the orb.
    for sg in (-1, 1):
        outline, path = strap((CX + sg * 250, 720), (CX + sg * 250, 330), (CX, 318), 34)
        C.relief(shape(lambda d: d.polygon(outline)), 12, 8, 14, grooves=(6,), depth=2.5)
        for i in range(3, len(path) - 2, 3):
            C.dome(path[i][0], path[i][1], 8, 20, 5, "pearl")
    # Five lancet points.
    pts = [(0, 106, 330), (-150, 92, 400), (150, 92, 400), (-292, 78, 478), (292, 78, 478)]
    for dx, half, tip in pts:
        x = CX + dx
        by = band_y(x, 712)
        C.relief(shape(lambda d: d.polygon(lancet(x, by, half, tip))), 22, 8, 18, grooves=(9, 15), depth=2.5)
    # Engraved diamond lattice inside each point's inner border.
    pmask = shape(lambda d: [d.polygon(lancet(CX + dx, band_y(CX + dx, 712), half, tip)) for dx, half, tip in pts])
    inner = ME("convert((d > 20) * 255, 'L')", d=distance(pmask, 22))
    lat = Image.new("L", (N, N), 0)
    ld = ImageDraw.Draw(lat)
    for k in range(-N, 2 * N, 18):
        ld.line([(k, 0), (k + N, N)], fill=255, width=2)
        ld.line([(k, 0), (k - N, N)], fill=255, width=2)
    C.groove(ImageChops.multiply(lat, inner), 1.8)
    # Fleurons between the points.
    for dx in (-222, -76, 76, 222):
        x = CX + dx
        by = band_y(x, 706)
        C.relief(shape(lambda d: [d.polygon(leaf_pts(x, by, 74, 14, -90)), d.polygon(leaf_pts(x, by, 56, 11, -125)),
                                  d.polygon(leaf_pts(x, by, 56, 11, -55))]), 6, 10, 9)
        C.dome(x, by - 76, 7, 20, 5, "pearl")
    # Gems in the points, pearls on the tips.
    for (dx, half, tip), kind in zip(pts, ("ruby", "emerald", "emerald", "sapphire", "sapphire")):
        x = CX + dx
        by = band_y(x, 712)
        gy = by + (tip - by) * 0.36
        C.gem(x, gy, half * 0.30, kind, ry=half * 0.42)
        C.dome(x, tip - 6, 12, 22, 9, "pearl")
    # The band: engraved vine, pearl edges, gems.
    top = [(x, band_y(x, 700)) for x in range(CX - 340, CX + 341, 4)]
    bot = [(x, band_y(x, 830)) for x in range(CX + 340, CX - 341, -4)]
    C.relief(shape(lambda d: d.polygon(top + bot)), 44, 8, 26)
    for y0 in (700, 812):  # rounded gold mouldings along both edges
        mt = [(x, band_y(x, y0)) for x in range(CX - 346, CX + 347, 4)]
        mb = [(x, band_y(x, y0 + 20)) for x in range(CX + 346, CX - 347, -4)]
        C.relief(shape(lambda d: d.polygon(mt + mb)), 10, 22, 12)
    vine = []
    for x in range(CX - 300, CX + 301, 3):
        vine.append((x, band_y(x, 765) + 16 * math.sin((x - CX) / 34.0)))
    C.groove(shape(lambda d: [d.polygon([(x - 1.6, y - 1.6), (x + 1.6, y - 1.6), (x + 1.6, y + 1.6), (x - 1.6, y + 1.6)]) for x, y in vine]), 3.0)
    for i, (x, y) in enumerate(vine[::14]):
        a = -60 if i % 2 else 60
        C.groove(shape(lambda d: d.polygon(leaf_pts(x, y, 26, 6, a + (180 if i % 4 >= 2 else 0)))), 2.5)
    for x in range(CX - 324, CX + 325, 18):
        C.dome(x, band_y(x, 710), 7, 32, 5, "pearl")
        C.dome(x, band_y(x, 822), 7, 32, 5, "pearl")
    C.gem(CX, band_y(CX, 765), 44, "ruby", base=34, ry=32)
    for dx, kind, r in ((-120, "sapphire", 22), (120, "sapphire", 22), (-228, "emerald", 19), (228, "emerald", 19), (-312, "ruby", 12), (312, "ruby", 12)):
        C.gem(CX + dx, band_y(CX + dx, 765), r, kind, base=34)
    # The orb and its finial.
    C.relief(shape(lambda d: d.ellipse([CX - 44, 300, CX + 44, 340])), 8, 20, 10)
    C.gem(CX, 248, 52, "sapphire", base=26)
    C.relief(shape(lambda d: d.polygon(star_pts(CX, 152, 44, 12, 4, -90))), 10, 22, 14)
    C.dome(CX, 152, 9, 34, 6, "pearl")
    return C


def shade(C):
    hs = blur(C.h, 4)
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
    yg = ME("float(y) / 255.0", y=Image.linear_gradient("L").resize((N, N), Image.BILINEAR))
    vs = {
        "gold": ME("0.12 + 0.62 * d + 0.95 * (-ny) - 0.10 * y", d=diff, ny=ny, y=yg),
        "velvet": ME("0.10 + 0.55 * d + 0.25 * (-ny)", d=diff, ny=ny),
        "pearl": ME("0.30 + 0.55 * d + 0.35 * (-ny)", d=diff, ny=ny),
    }
    gemv = ME("0.05 + 0.62 * d + 0.45 * (-ny) + 0.30 * max(nx * 0.6 + ny * 0.6, 0.0) + 0.25 * i ** 12", d=diff, nx=nx, ny=ny, i=inv)
    spec = {"gold": ME("s ** 40 * 0.9", s=ndh), "velvet": ME("s ** 8 * 0.05", s=ndh), "pearl": ME("s ** 30 * 0.6", s=ndh)}
    glass = ME("s ** 160 * 1.5 + s ** 16 * 0.12", s=ndh)
    chans = [Image.new("F", (N, N), 0.0) for _ in range(3)]
    for m in MATS:
        v = vs.get(m, gemv)
        cols = colorize(v, RAMPS[m])
        sp = spec.get(m, glass)
        for c in range(3):
            chans[c] = ME("acc + (float(k) + 255.0 * s) * w", acc=chans[c], k=cols[c], s=sp, w=C.w[m])
    rgb = Image.merge("RGB", [ME("convert(min(max(c, 0.0), 255.0), 'L')", c=ch) for ch in chans])
    out = rgb.convert("RGBA")
    out.putalpha(C.cover)
    return out


def glow_layer(color, mask, radius, strength):
    a = mask.filter(ImageFilter.GaussianBlur(radius)).point(lambda v: min(255, int(v * strength)))
    g = Image.new("RGBA", (N, N), color + (0,))
    g.putalpha(a)
    return g


def sparkle(img, x, y, r, col=(255, 255, 255)):
    m = Image.new("L", (N, N), 0)
    ImageDraw.Draw(m).polygon([(x, y - r), (x + r * 0.1, y - r * 0.1), (x + r, y), (x + r * 0.1, y + r * 0.1),
                               (x, y + r), (x - r * 0.1, y + r * 0.1), (x - r, y), (x - r * 0.1, y - r * 0.1)], fill=255)
    img.alpha_composite(glow_layer(col, m, r * 0.35, 1.6))
    s = Image.new("RGBA", (N, N), col + (0,))
    s.putalpha(m.filter(ImageFilter.GaussianBlur(1)))
    img.alpha_composite(s)


def ring_mask(front, width):
    """Half of a tilted elliptical energy ring."""
    m = Image.new("L", (N * 2, N * 2), 0)
    d = ImageDraw.Draw(m)
    cx, cy, rx, ry, tilt = CX, 760, 500, 150, math.radians(-6)
    pts = []
    for k in range(0, 361):
        a = math.radians(k)
        x, y = rx * math.cos(a), ry * math.sin(a)
        X = cx + x * math.cos(tilt) - y * math.sin(tilt)
        Y = cy + x * math.sin(tilt) + y * math.cos(tilt)
        if (math.sin(a) > 0) == front:
            pts.append((X * 2, Y * 2))
        elif pts:
            d.line(pts, fill=255, width=width * 2, joint="curve")
            pts = []
    if pts:
        d.line(pts, fill=255, width=width * 2, joint="curve")
    return m.resize((N, N), Image.LANCZOS)


def main(emblem=False):
    C = build()
    crown = shade(C)
    canvas = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    if not emblem:
        # Aura and rays.
        aura = Image.new("L", (N, N), 0)
        ImageDraw.Draw(aura).ellipse([CX - 430, 160, CX + 430, 1000], fill=170)
        canvas.alpha_composite(glow_layer((255, 200, 90), aura, 120, 1.0))
        rays = Image.new("L", (N, N), 0)
        rd = ImageDraw.Draw(rays)
        for k in range(18):
            a = math.radians(-90 + (k - 8.5) * 11)
            w = math.radians(2.2 if k % 2 else 3.6)
            L = 560 if k % 2 else 640
            ox, oy = CX, 560
            rd.polygon([(ox, oy), (ox + L * math.cos(a - w), oy + L * math.sin(a - w)), (ox + L * math.cos(a + w), oy + L * math.sin(a + w))], fill=120)
        rays = ImageChops.multiply(rays, aura.filter(ImageFilter.GaussianBlur(80)).point(lambda v: min(255, v * 2)))
        canvas.alpha_composite(glow_layer((255, 228, 150), rays, 10, 1.4))
        # The back of the energy ring, behind the crown.
        for col, w, r, s in (((255, 200, 90), 16, 16, 1.5), ((140, 225, 255), 6, 6, 1.8), ((255, 255, 255), 3, 1, 1.3)):
            canvas.alpha_composite(glow_layer(col, ring_mask(False, w), r, s))
    # Soft shadow, then the crown.
    sh = crown.getchannel("A").filter(ImageFilter.GaussianBlur(16)).point(lambda v: int(v * 0.4))
    shadow = Image.new("RGBA", (N, N), (30, 16, 0, 0))
    shadow.putalpha(sh)
    canvas.alpha_composite(shadow, (0, 14))
    canvas.alpha_composite(crown)
    # Glowing gem cores.
    for x, y, r, kind in C.gems:
        m = Image.new("L", (N, N), 0)
        ImageDraw.Draw(m).ellipse([x - r * 0.55, y - r * 0.55, x + r * 0.55, y + r * 0.55], fill=255)
        canvas.alpha_composite(glow_layer(GLOW[kind], m, r * 0.6, 0.9))
    if not emblem:
        # The front of the energy ring.
        for col, w, r, s in (((255, 200, 90), 16, 16, 1.5), ((140, 225, 255), 6, 6, 1.8), ((255, 255, 255), 3, 1, 1.3)):
            canvas.alpha_composite(glow_layer(col, ring_mask(True, w), r, s))
        # Particles riding the front of the ring.
        tilt = math.radians(-6)
        for k, deg in enumerate(range(20, 170, 16)):
            a = math.radians(deg)
            x, y = 500 * math.cos(a), 150 * math.sin(a)
            X = CX + x * math.cos(tilt) - y * math.sin(tilt)
            Y = 760 + x * math.sin(tilt) + y * math.cos(tilt)
            sparkle(canvas, X, Y, 10 + 8 * (k % 3), (255, 240, 200) if k % 2 else (200, 240, 255))
    # Sparkles.
    spk = ((CX - 18, 226, 46), (CX, 140, 34), (CX - 300, 470, 26), (CX + 160, 392, 22), (CX - 14, 752, 38),
           (CX + 420, 560, 20), (CX - 470, 700, 18), (CX + 520, 760, 26), (CX - 260, 300, 14), (CX + 300, 260, 16))
    for x, y, r in (spk[:5] if emblem else spk):
        sparkle(canvas, x, y, r)
    # Fade the glow out well before the image edges (no square cut-off).
    fade = Image.new("L", (N, N), 0)
    ImageDraw.Draw(fade).ellipse([60, 40, N - 60, N - 80], fill=255)
    fade = fade.filter(ImageFilter.GaussianBlur(70))
    canvas.putalpha(ImageChops.multiply(canvas.getchannel("A"), ImageChops.lighter(fade, C.cover)))
    out = OUT.replace(".png", "_emblem.png") if emblem else OUT
    canvas.save(out)
    print("wrote", out)


if __name__ == "__main__":
    main(emblem="--emblem" in sys.argv)
