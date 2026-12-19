#!/usr/bin/env python3
"""The five square Vault crest frames (Mythic prizes), rendered with real lighting.

Design rules (from the brief):
  * a perfect square frame; the centre window is empty and transparent and is
    exactly the same in every frame;
  * every frame has its own top-edge silhouette, cut into the frame itself
    (no crown or badge stuck on top);
  * two-tone materials: a polished metal rim and lip around a glass-enamel band,
    with set gems; lit as 3D (bevels, reflections, specular, drop shadow).

  golden_royal     Royal Crown      gold + ruby       top rises in five crown points
  nature_emerald   Emerald Crest    gold + emerald    a leaf arch with two side lobes
  mystic_magic     Mystic Crest     silver + amethyst a dome cut by a crescent
  bronze_warrior   Bronze Warrior   bronze + teal     battlements round a shield peak
  golden_champion  Golden Champion  gold + sapphire   a stepped podium to a star point

How it is lit: each zone (rim, enamel, lip, gem bezel, gem) gets a height
profile from distance fields; normals come from the height; metal uses a
reflection ramp (sky above, ground below), enamel and gems are glossy glass.

Original art (pure code, PIL only). 1200 x 1200 PNG, window (194,268)-(1006,1090);
avatar hole 0.5, 0.566, 0.334 as before. Writes art_sources/frames/crest/<id>.png.
The earlier SVG version is make_crest_frames_v1_svg.py.
Run: python3 art_sources/frames/make_crest_frames.py [id ...]
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageMath

ME = getattr(ImageMath, "unsafe_eval", None) or ImageMath.eval
HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(HERE, "crest")
N = 1200
CX = 600
OUT_R = (104, 176, 1096, 1176)
OUT_RAD = 64
WIN_R = (194, 268, 1006, 1090)
WIN_RAD = 30
RIM, LIP = 30, 24  # widths of the outer metal rim and the inner metal lip

GOLD = ["#2E1C04", "#6E440E", "#B97F24", "#E9B94F", "#FFE29A", "#FFF8E4"]
SILVER = ["#1C2030", "#4A5270", "#8C96B4", "#C9D0E4", "#EEF1FA", "#FFFFFF"]
CRYSTAL = ["#41608F", "#7FA4D4", "#BCD8F4", "#E6F2FF", "#FFFFFF", "#FFFFFF"]
BRONZE = ["#221005", "#55270E", "#94512A", "#CF8552", "#F2BC8C", "#FFEAD6"]

THEMES = {
    "golden_royal": {"tier": 4, "metal": GOLD, "enamel": ["#2A0209", "#6E0A1C", "#B81E38", "#F0566E", "#FFC2CC"], "top": "crown"},
    "nature_emerald": {"tier": 2, "metal": GOLD, "enamel": ["#021E10", "#06512D", "#159457", "#4ED894", "#C6FFE0"], "top": "leaf"},
    "mystic_magic": {"tier": 3, "metal": SILVER, "enamel": ["#12062E", "#331478", "#6A3BCC", "#A784F5", "#E6DAFF"], "top": "crescent"},
    "bronze_warrior": {"tier": 1, "metal": BRONZE, "enamel": ["#03181A", "#083E40", "#147674", "#3FB3AC", "#BFF4EE"], "top": "battlement"},
    "golden_champion": {"tier": 5, "metal": GOLD, "enamel": ["#030F30", "#0A2C78", "#1E5CCB", "#5C9BFF", "#D2E4FF"], "top": "podium"},
}


# --- Top silhouettes: height above the frame's top edge (y = 176) at x ----
def clamp(v, a=0.0, b=1.0):
    return max(a, min(b, v))


def peak(dx, h, w, p=1.0):
    return h * max(0.0, 1 - abs(dx) / w) ** p


def tier(dx, h, half, ch=14):
    return h * clamp((half - abs(dx)) / ch)


CROWN_POINTS = ((0, 150, 132), (-172, 118, 112), (172, 118, 112), (-306, 88, 92), (306, 88, 92))  # (dx, height, half-width)


def top_crown(x):
    """Five broad crown points rising out of a raised plateau, cast in the frame."""
    dx = x - CX
    h = tier(dx, 50, 352, 40)
    for xc, H, w in CROWN_POINTS:
        h = max(h, peak(dx - xc, H, w, 0.9))
    return h


def top_leaf(x):
    dx = x - CX
    u = dx / 330
    h = 140 * (0.5 + 0.5 * math.cos(math.pi * u)) ** 1.1 if abs(u) < 1 else 0
    for s in (-1, 1):
        h = max(h, 62 * max(0.0, 1 - ((dx - s * 228) / 74) ** 2) ** 0.6)
    return h


def top_crescent(x):
    dx = x - CX
    h = 124 * math.sqrt(max(0.0, 1 - (dx / 300) ** 2))
    if abs(dx) < 74:
        h -= 54 * math.sqrt(max(0.0, 1 - (dx / 74) ** 2))
    return h


def top_battlement(x):
    dx = x - CX
    h = tier(dx, 40, 340, 10)
    for xc in (-300, -192, 192, 300):
        h = max(h, tier(dx - xc, 90, 42, 6))
    shield = tier(dx, 140 - 52 * abs(dx) / 100, 100, 6)
    return max(h, shield)


def top_podium(x):
    dx = x - CX
    return max(tier(dx, 32, 330, 22), tier(dx, 72, 214, 22), tier(dx, 110, 116, 22), peak(dx, 150, 190, 1.0))


TOPS = {"crown": top_crown, "leaf": top_leaf, "crescent": top_crescent, "battlement": top_battlement, "podium": top_podium}


# --- Geometry ---------------------------------------------------------------
def arc(cx, cy, r, a0, a1, n=20):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def outline(top):
    x0, y0, x1, y1 = OUT_R
    r = OUT_RAD
    pts = arc(x0 + r, y0 + r, r, 180, 270)
    pts += [(x, y0 - top(x)) for x in range(x0 + r, x1 - r + 1)]
    pts += arc(x1 - r, y0 + r, r, 270, 360)
    pts += arc(x1 - r, y1 - r, r, 0, 90)
    pts += arc(x0 + r, y1 - r, r, 90, 180)
    return pts


def mask_from(draw_fn):
    im = Image.new("L", (N * 2, N * 2), 0)
    draw_fn(ImageDraw.Draw(im), 2)
    return im.resize((N, N), Image.LANCZOS)


def rrect_mask(rect, rad):
    return mask_from(lambda d, s: d.rounded_rectangle([v * s for v in rect], rad * s, fill=255))


def hard(m):
    return m.point(lambda v: 255 if v >= 128 else 0)


def distance(mask, maxd):
    """Approximate (octagonal) distance from the mask's edge, inside it."""
    m = hard(mask)
    acc = Image.new("F", m.size, 0.0)
    for i in range(maxd):
        acc = ME("a + float(m) / 255.0", a=acc, m=m)
        if i % 2 == 0:
            m = m.filter(ImageFilter.MinFilter(3))
        else:
            m = ImageChops.darker(ImageChops.darker(ImageChops.offset(m, 1, 0), ImageChops.offset(m, -1, 0)),
                                  ImageChops.darker(ImageChops.offset(m, 0, 1), ImageChops.offset(m, 0, -1)))
    return acc


def blur(f, passes=2):
    for _ in range(passes):
        s = f
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            s = ME("a + b", a=s, b=ImageChops.offset(f, dx, dy))
        f = ME("a / 9.0", a=s)
    return f


def ramp_lut(stops):
    cols = [tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in stops]
    lut = [[], [], []]
    for v in range(256):
        t = v / 255 * (len(cols) - 1)
        i = min(int(t), len(cols) - 2)
        f = t - i
        for ch in range(3):
            lut[ch].append(int(cols[i][ch] + (cols[i + 1][ch] - cols[i][ch]) * f))
    return lut


def colorize(v, stops):
    """v: F image in 0..1 -> three L channels through a colour ramp."""
    L = ME("convert(min(max(v, 0.0), 1.0) * 255.0, 'L')", v=v)
    lut = ramp_lut(stops)
    return [L.point(lut[c]) for c in range(3)]


def dome(size, r):
    """A dome height tile (F, 0..1) and its mask (L) of radius r."""
    f = Image.new("F", (size, size), 0.0)
    m = Image.new("L", (size, size), 0)
    c = (size - 1) / 2
    fd, md = [], []
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - c, y - c) / r
            fd.append(math.sqrt(max(0.0, 1 - d * d)) if d < 1 else 0.0)
            md.append(255 if d < 1 else 0)
    f.putdata(fd)
    m.putdata(md)
    return f, m


def gem_spots(top):
    ytop = OUT_R[1] - top(CX)
    span = (WIN_R[1] - LIP) - (ytop + RIM)
    ex = (OUT_R[0] + RIM + WIN_R[0] - LIP) / 2
    ey = (OUT_R[1] + RIM + WIN_R[1] - LIP) / 2
    eb = (OUT_R[3] - RIM + WIN_R[3] + LIP) / 2
    return [(CX, round(ytop + RIM + span / 2), min(30, int(span / 2) - 26)),
            (ex, ey, 12), (N - ex, ey, 12), (ex, eb, 12), (N - ex, eb, 12),
            (ex, 679, 10), (N - ex, 679, 10), (CX, eb, 10)]


def _fields():
    """An engraved basket-weave guilloche (0..1) and a diagonal sheen band (0..1)."""
    g = Image.new("F", (N, N), 0.0)
    sh = Image.new("F", (N, N), 0.0)
    gd, sd = [], []
    for y in range(N):
        for x in range(N):
            a = ((x + y) % 14) / 14.0
            b = ((x - y) % 14) / 14.0
            gd.append(0.5 * (abs(a - 0.5) * 2) + 0.5 * (abs(b - 0.5) * 2))
            u = (x + y) / (2.0 * N)
            sd.append(max(0.0, 1 - abs(u - 0.30) / 0.10) ** 2 + 0.5 * max(0.0, 1 - abs(u - 0.44) / 0.04) ** 2)
    g.putdata(gd)
    sh.putdata(sd)
    return g, sh


GUILLOCHE, SHEEN = _fields()


# --- Relief layers -----------------------------------------------------------
def shape(draw_fn):
    """A mask drawn at 2x (draw_fn gets a drawer that scales coordinates)."""
    class D:
        def __init__(self, d):
            self.d = d

        def polygon(self, pts):
            self.d.polygon([(x * 2, y * 2) for x, y in pts], fill=255)

        def rounded_rectangle(self, r, rad):
            self.d.rounded_rectangle([v * 2 for v in r], rad * 2, fill=255)

        def ellipse(self, r):
            self.d.ellipse([v * 2 for v in r], fill=255)

    return mask_from(lambda d, s: draw_fn(D(d)))


def diamond(x, y, w, h):
    return [(x, y - h), (x + w, y), (x, y + h), (x - w, y)]


def leaf_pts(cx, cy, length, width, angle, n=18):
    a = math.radians(angle)
    ux, uy, px, py = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
    left, right = [], []
    for i in range(n + 1):
        t = i / n
        w = width * math.sin(math.pi * t) * (1 - 0.35 * t)
        x, y = cx + ux * length * t, cy + uy * length * t
        left.append((x + px * w, y + py * w))
        right.append((x - px * w, y - py * w))
    return left + right[::-1]


def star_pts(cx, cy, r1, r2, n=5, rot=-90):
    return [(cx + (r1 if k % 2 == 0 else r2) * math.cos(math.radians(rot + 180 / n * k)),
             cy + (r1 if k % 2 == 0 else r2) * math.sin(math.radians(rot + 180 / n * k))) for k in range(2 * n)]


class Layers:
    """Height + material weights; each relief paints over what is below it."""

    def __init__(self, h, metal, enamel):
        self.h, self.metal, self.enamel = h, metal, enamel
        self.gem = Image.new("F", (N, N), 0.0)
        self.crystal = Image.new("F", (N, N), 0.0)
        self.cover = Image.new("L", (N, N), 0)

    def _paint(self, a, hr, mat):
        self.h = ME("h * (1 - a) + r * a", h=self.h, a=a, r=hr)
        self.cover = ImageChops.lighter(self.cover, ME("convert(a * 255.0, 'L')", a=a))
        for name in ("metal", "enamel", "gem", "crystal"):
            v = 1.0 if name == mat else 0.0
            setattr(self, name, ME("m * (1 - a) + %g * a" % v, m=getattr(self, name), a=a))

    xf = None  # (cx, cy, k): scale emblem shapes about a point

    def _xmask(self, mask):
        if not self.xf:
            return mask
        cx, cy, k = self.xf
        # output (x, y) samples input ((x - cx) / k + cx, ...)
        return mask.transform(mask.size, Image.AFFINE, (1 / k, 0, cx - cx / k, 0, 1 / k, cy - cy / k), Image.BICUBIC)

    def relief(self, mask, bevel, base, height, mat, facet=False):
        mask = self._xmask(mask)
        if mask.getbbox() is None:
            return
        if self.xf:
            bevel = max(2, int(round(bevel * self.xf[2])))
        d = distance(mask, bevel)
        if facet:  # straight bevel to a sharp ridge: cut-crystal facets
            hr = ME("%g + %g * min(d / %g, 1.0)" % (base, height, bevel), d=d)
        else:
            hr = ME("%g + %g * (1 - (1 - min(d / %g, 1.0)) ** 2)" % (base, height, bevel), d=d)
        self._paint(ME("float(m) / 255.0", m=mask), hr, mat)

    def dome(self, cx, cy, r, base, height, mat):
        if self.xf:
            ox, oy, k = self.xf
            cx, cy, r = ox + (cx - ox) * k, oy + (cy - oy) * k, r * k
        r = max(2, r)
        size = int(2 * r + 6)
        o = (int(round(cx - size / 2)), int(round(cy - size / 2)))
        f, m = dome(size, r)
        hr = Image.new("F", (N, N), 0.0)
        hr.paste(ME("f * %g + %g" % (height, base), f=f), o, m)
        mk = Image.new("L", (N, N), 0)
        mk.paste(m.filter(ImageFilter.SMOOTH), o, m)
        self._paint(ME("float(m) / 255.0", m=mk), hr, mat)


def emblem_crown(L, x, y):
    """A cut-crystal crown with three splayed points, \\ | /, set in a gold band."""
    def blade(bx0, bx1, by, tx, ty):
        mx = (bx0 + bx1) / 2
        return [(x + bx0, y + by), (x + tx + (bx0 - mx) * 0.35, y + ty + 34), (x + tx, y + ty),
                (x + tx + (bx1 - mx) * 0.35, y + ty + 34), (x + bx1, y + by)]

    def kite(cx, cy, w, h):
        return [(x + cx, y + cy - h), (x + cx + w, y + cy), (x + cx, y + cy + h * 0.6), (x + cx - w, y + cy)]

    body = [(x - 110, y + 28), (x - 126, y - 30), (x - 58, y - 2), (x, y - 50), (x + 58, y - 2), (x + 126, y - 30), (x + 110, y + 28)]
    L.relief(shape(lambda d: d.polygon(body)), 26, 10, 34, "crystal", facet=True)
    for bl in (blade(-110, -56, 12, -160, -86), blade(56, 110, 12, 160, -86)):
        L.relief(shape(lambda d: d.polygon(bl)), 18, 12, 30, "crystal", facet=True)
    L.relief(shape(lambda d: d.polygon(blade(-30, 30, 6, 0, -100))), 20, 12, 36, "crystal", facet=True)
    # Diamond-cut crystal finials on the points.
    for cx, cy, w, hh in ((-164, -96, 14, 22), (164, -96, 14, 22), (0, -112, 17, 27)):
        L.relief(shape(lambda d: d.polygon(kite(cx, cy, w, hh))), 12, 16, 22, "crystal", facet=True)
    # Gold band with rubies and gold collars where the points meet it.
    L.relief(shape(lambda d: d.rounded_rectangle([x - 118, y + 20, x + 118, y + 52], 10)), 6, 14, 8, "metal")
    for gx in (-83, 0, 83):
        L.relief(shape(lambda d: d.rounded_rectangle([x + gx - 30, y + 10, x + gx + 30, y + 24], 6)), 4, 14, 6, "metal")
    for gx in (-78, 78):
        L.dome(x + gx, y + 36, 9, 18, 5, "gem")
    for gx in (-122, -38, 38, 122):
        L.dome(x + gx, y + 36, 4, 20, 3, "metal")


def emblem_leaf(L, x, y):
    for sg in (-1, 1):
        for ang, ln, wd in ((-20, 150, 30), (-55, 120, 24), (15, 110, 20)):
            a = ang if sg > 0 else 180 - ang
            L.relief(shape(lambda d: d.polygon(leaf_pts(x + sg * 20, y + 10, ln, wd, a))), 6, 8, 9, "metal")


def emblem_crescent(L, x, y):
    m = shape(lambda d: d.ellipse([x - 66, y - 56, x + 66, y + 56]))
    cut = shape(lambda d: d.ellipse([x - 60, y - 84, x + 60, y + 30]))
    L.relief(ImageChops.subtract(m, cut), 6, 8, 10, "metal")
    for sx in (-1, 1):
        L.relief(shape(lambda d: d.polygon(star_pts(x + sx * 118, y - 10, 22, 6, 4))), 4, 8, 8, "metal")


def emblem_shield(L, x, y):
    for sg in (-1, 1):
        a = math.radians(-90 + sg * 52)
        ux, uy, px, py = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
        b0 = (x - ux * 110, y - uy * 110 + 10)
        tip = (x + ux * 150, y + uy * 150 + 10)
        blade = [(b0[0] + px * 9, b0[1] + py * 9), (tip[0] + px * 7 - ux * 22, tip[1] + py * 7 - uy * 22), tip,
                 (tip[0] - px * 7 - ux * 22, tip[1] - py * 7 - uy * 22), (b0[0] - px * 9, b0[1] - py * 9)]
        L.relief(shape(lambda d: d.polygon(blade)), 4, 8, 8, "metal")
    sh = [(x - 62, y - 52), (x + 62, y - 52), (x + 62, y + 4), (x, y + 64), (x - 62, y + 4)]
    L.relief(shape(lambda d: d.polygon(sh)), 8, 10, 10, "metal")


def emblem_star(L, x, y):
    for sg in (-1, 1):
        for ang, ln, wd in ((-6, 120, 20), (-34, 96, 17), (22, 84, 15)):
            a = ang if sg > 0 else 180 - ang
            L.relief(shape(lambda d: d.polygon(leaf_pts(x + sg * 40, y + 26, ln, wd, a))), 5, 8, 8, "metal")
    L.relief(shape(lambda d: d.polygon(star_pts(x, y, 80, 34))), 8, 10, 12, "metal")


EMBLEM_SCALE = 1.4
EMBLEMS = {"crown": emblem_crown, "leaf": emblem_leaf, "crescent": emblem_crescent, "battlement": emblem_shield, "podium": emblem_star}


LEGEND_PNG = os.path.join(HERE, "..", "crown", "legend_crown_emblem.png")
BIG = 1600  # the Royal Crown frame image is taller so the crown can rise above it
BIG_OFF = (200, 380)  # where the 1200 frame sits in it; hole (0.5, 0.6619, 0.25)


def with_legend_crown(frame):
    """Seat the Legend Crown (make_legend_crown.py --emblem) on the frame's top."""
    big = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    big.paste(frame, BIG_OFF)
    k = 0.8
    em = Image.open(LEGEND_PNG).convert("RGBA")
    em = em.resize((round(em.width * k), round(em.height * k)), Image.LANCZOS)
    cx = BIG_OFF[0] + CX          # crown centre over the frame centre
    band_bottom = BIG_OFF[1] + 262  # the crown's band rests on the frame's top band
    layer = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    layer.paste(em, (round(cx - 600 * k), round(band_bottom - 870 * k)), em)
    big.alpha_composite(layer)
    return big


def make(fid, t):
    top = TOPS[t["top"]]
    sil = mask_from(lambda d, s: d.polygon([(x * s, y * s) for x, y in outline(top)], fill=255))
    win = rrect_mask(WIN_R, WIN_RAD)
    alpha = ImageChops.subtract(sil, win)
    d_out = distance(sil, 90)
    d_win = distance(ImageChops.invert(win), 40)

    # Zones and heights: rim tube, recessed enamel with an inlaid wire, lip tube.
    h = ME("(d < %d) * 16.0 * 4 * (d / %d.0) * (1 - d / %d.0)" % (RIM, RIM, RIM), d=d_out)
    h = ME("h - (abs(d - %g) < 1.6) * 3.5" % (RIM / 2), h=h, d=d_out)  # engraved groove
    h = ME("h + (w < %d) * (d >= %d) * 12.0 * 4 * (w / %d.0) * (1 - w / %d.0)" % (LIP, RIM, LIP, LIP), h=h, d=d_out, w=d_win)
    en_edge = ME("min(d - %d, w - %d)" % (RIM, LIP), d=d_out, w=d_win)
    enamel = ME("(e > 0) * 1.0", e=en_edge)
    h = ME("h + (e > 0) * (2.0 + min(e, 4.0) * 0.5)", h=h, e=en_edge)
    wire = ME("(e > 0) * (abs((d - %d) - (w - %d)) < 1.7) * 1.0" % (RIM, LIP), e=en_edge, d=d_out, w=d_win)
    h = ME("h + wire * 2.5", h=h, wire=wire)
    metal = ME("min((1.0 - en) + wire * en, 1.0)", en=enamel, wire=wire)

    # --- Ornaments, all in relief on the frame, richer at each tier -------
    # Tier 1 Bronze Warrior (plain) .. tier 5 Golden Champion (full mythic).
    T = t["tier"]
    L = Layers(h, metal, enamel)
    gx0, gy0, gr = gem_spots(top)[0]
    ex = (OUT_R[0] + RIM + WIN_R[0] - LIP) / 2
    ey = (OUT_R[1] + RIM + WIN_R[1] - LIP) / 2
    eb = (OUT_R[3] - RIM + WIN_R[3] + LIP) / 2
    glints = []

    # Tier 5: a beaded outer rim all round.
    if T >= 5:
        rc = OUT_R[0] + RIM / 2
        beads = [(rc, y) for y in range(300, 1080, 26)] + [(N - rc, y) for y in range(300, 1080, 26)]
        beads += [(x, OUT_R[3] - RIM / 2) for x in range(260, 950, 26)]
        beads += [(x, OUT_R[1] + RIM / 2) for x in range(260, 950, 26) if top(x - 14) < 1 and top(x + 14) < 1]
        L.relief(shape(lambda d: [d.ellipse([x - 6, y - 6, x + 6, y + 6]) for x, y in beads]), 4, 13, 5, "metal")

    # Studs along the enamel band (tier 2 sparse, tier 3+ dense).
    if T >= 2:
        step = 84 if T == 2 else 42
        studs = []
        for y in range(int(ey) + 110, int(eb) - 100, step):
            if T < 3 or abs(y - 679) > 70:
                studs += [(ex, y), (N - ex, y)]
        for x in range(int(ex) + 110, int(N - ex) - 100, step):
            if T < 4 or abs(x - CX) > 190:
                studs.append((x, eb))
            if top(x) < 1 and top(x - 30) < 1 and top(x + 30) < 1:
                studs.append((x, ey))
        L.relief(shape(lambda d: [d.polygon(diamond(x, y, 8, 11)) for x, y in studs]), 3, 9, 6, "metal")

    # Corners: rivets -> set gems -> beaded medallions -> medallions with flourishes.
    MED = {1: (22, 0, 0), 2: (30, 10, 17), 3: (52, 14, 31), 4: (56, 16, 35), 5: (68, 18, 43)}[T]
    for qx, qy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        cx_ = ex if qx < 0 else N - ex
        cy_ = ey if qy < 0 else eb
        R, nb, gr_c = MED
        if T >= 4:
            ang_x = 0 if qx < 0 else 180
            ang_y = 90 if qy < 0 else 270
            diag = math.degrees(math.atan2(qy, qx))
            ln = 124 if T == 4 else 156
            L.relief(shape(lambda d: [d.polygon(leaf_pts(cx_, cy_, ln, ln * 0.2, a)) for a in (ang_x, ang_y)]), 7, 10, 11, "metal")
            L.relief(shape(lambda d: [d.polygon(leaf_pts(cx_, cy_, ln * 0.66, ln * 0.16, diag))]), 7, 10, 11, "metal")
        if T == 1:  # a square boss with a domed rivet
            L.relief(shape(lambda d: [d.polygon(diamond(cx_, cy_, 44, 44))]), 8, 10, 10, "metal")
        elif T == 2:  # two small leaves along the edges
            for a in ((0 if qx < 0 else 180), (90 if qy < 0 else 270)):
                L.relief(shape(lambda d: [d.polygon(leaf_pts(cx_, cy_, 84, 15, a))]), 5, 9, 8, "metal")
        elif T == 3:  # a four-point star behind the medallion
            L.relief(shape(lambda d: [d.polygon(star_pts(cx_, cy_, 90, 22, 4, -90))]), 6, 9, 9, "metal")
            L.relief(shape(lambda d: [d.polygon(star_pts(cx_, cy_, 72, 20, 4, -45))]), 6, 9, 8, "metal")
        L.dome(cx_, cy_, R, 12, min(12, R * 0.4), "metal")
        for k in range(nb):
            a = math.radians(360 / nb * k)
            L.dome(cx_ + (R - (7 if T == 2 else 11)) * math.cos(a), cy_ + (R - (7 if T == 2 else 11)) * math.sin(a), 6 if T == 5 else (3.5 if T == 2 else 5), 22, 4, "metal")
        if gr_c:
            L.dome(cx_, cy_, gr_c, 20, gr_c * 0.42, "gem")
            glints.append((cx_ - gr_c * 0.35, cy_ - gr_c * 0.4, gr_c * 0.9))

    # Side gems in diamond mounts (tier 3+).
    if T == 1:
        for x in (ex, N - ex):
            L.relief(shape(lambda d: [d.polygon(diamond(x, 679, 22, 36))]), 6, 10, 9, "metal")
            L.dome(x, 679, 11, 18, 5, "metal")
    if T == 2:
        for x in (ex, N - ex):
            L.dome(x, 679, 17, 12, 8, "metal")
            L.dome(x, 679, 10, 18, 5, "gem")
    if T >= 3:
        sw, sh_, sg = {3: (28, 50, 15), 4: (30, 54, 16), 5: (34, 62, 20)}[T]
        for x in (ex, N - ex):
            L.relief(shape(lambda d: [d.polygon(diamond(x, 679, sw, sh_))]), 7, 10, 11, "metal")
            L.dome(x, 679, sg, 18, sg * 0.5, "gem")

    if T == 4:  # a beaded gold line along the lip, round the window
        x0, y0, x1, y1 = WIN_R[0] - 12, WIN_R[1] - 12, WIN_R[2] + 12, WIN_R[3] + 12
        bl = [(x, y0) for x in range(x0 + 40, x1 - 39, 22)] + [(x, y1) for x in range(x0 + 40, x1 - 39, 22)]
        bl += [(x0, y) for y in range(y0 + 40, y1 - 39, 22)] + [(x1, y) for y in range(y0 + 40, y1 - 39, 22)]
        bl = [(x, y) for x, y in bl if abs(y - 679) > 64 and not (y == y1 and abs(x - CX) < 200)]
        L.relief(shape(lambda d: [d.ellipse([x - 4.5, y - 4.5, x + 4.5, y + 4.5]) for x, y in bl]), 3, 13, 4, "metal")

    # Bottom plaque (tier 4+), three gems; five at tier 5.
    if T >= 4:
        w = 170 if T == 4 else 210
        L.relief(shape(lambda d: [d.rounded_rectangle([CX - w, eb - 34, CX + w, eb + 34], 18)]), 7, 10, 12, "metal")
        L.relief(shape(lambda d: [d.rounded_rectangle([CX - w + 18, eb - 20, CX + w - 18, eb + 20], 10)]), 3, 14, 2, "enamel")
        spots = ((-100, 10), (0, 15), (100, 10)) if T == 4 else ((-150, 9), (-76, 11), (0, 16), (76, 11), (150, 9))
        for dx, r in spots:
            L.dome(CX + dx, eb, r + 4, 16, 4, "metal")
            L.dome(CX + dx, eb, r, 18, 6, "gem")

    if t["top"] == "battlement":
        for dx in (-300, -192, 192, 300):
            L.dome(CX + dx, OUT_R[1] - 62, 9, 12, 5, "metal")
    # The emblem in the top (tier 2+), then the top gem.
    gy0 = min(gy0, 186)
    legend = t.get("legend")  # a separate crown picture sits on this frame instead
    if t["top"] == "crown":  # a set ruby in each side point, a gold ball on every tip
        for xc, H, w in CROWN_POINTS:
            tx, ty = CX + xc, OUT_R[1] - H
            L.dome(tx, ty + 4, 15 if xc else 18, 14, 10, "metal")
            glints.append((tx - 5, ty + 2, 20 if xc else 22))
            if xc:
                r = 15 if abs(xc) < 200 else 12
                gy = OUT_R[1] - H * 0.22
                L.dome(tx, gy, r + 6, 12, 8, "metal")
                for k in range(10):
                    a = math.radians(36 * k)
                    L.dome(tx + (r + 3) * math.cos(a), gy + (r + 3) * math.sin(a), 2.6, 20, 2, "metal")
                L.dome(tx, gy, r, 18, r * 0.5, "gem")
    elif T >= 2 and not legend:
        L.xf = (gx0, gy0, {2: 1.15, 3: 1.32, 4: 1.35, 5: 1.55}[T])
        EMBLEMS[t["top"]](L, gx0, gy0)
        L.xf = None
    if not legend:
        gr = {1: 26, 2: 30, 3: 34, 4: 36, 5: 40}[T]
        L.dome(gx0, gy0, gr + 9, 14, 10, "metal")
        for k in range(16 if T >= 3 else 12):
            a = math.radians(360 / 16 * k)
            L.dome(gx0 + (gr + 4) * math.cos(a), gy0 + (gr + 4) * math.sin(a), 4, 22, 3, "metal")
        L.dome(gx0, gy0, gr, 20, gr * 0.5, "gem")
        glints.append((gx0 - gr * 0.35, gy0 - gr * 0.4, gr * 1.2))
    h, metal, enamel, gemf, cryf = L.h, L.metal, L.enamel, L.gem, L.crystal
    alpha = ImageChops.subtract(ImageChops.lighter(sil, L.cover), win)
    if T < 3:
        glints = glints[-1:]
    elif T == 3:
        glints = glints[-1:] + glints[:2]
    elif T == 4:
        glints = glints[-6:] if t["top"] == "crown" else glints[-1:]
    if legend:
        glints = []
    if False:  # (old crystal crown finial sparkles)
        k = 1.35
        for cx, cy, r in ((-164, -104, 30), (164, -104, 30), (0, -122, 40)):
            glints.append((gx0 + cx * k, gy0 + cy * k, r))

    # Normals and light (from the upper left).
    hs = blur(h, 2)
    gx = ME("(a - b) * 0.5", a=ImageChops.offset(hs, -1, 0), b=ImageChops.offset(hs, 1, 0))
    gy = ME("(a - b) * 0.5", a=ImageChops.offset(hs, 0, -1), b=ImageChops.offset(hs, 0, 1))
    inv = ME("1.0 / (gx * gx + gy * gy + 1.0) ** 0.5", gx=gx, gy=gy)
    nx = ME("-gx * i", gx=gx, i=inv)
    ny = ME("-gy * i", gy=gy, i=inv)
    nz = inv
    lx, ly, lz = -0.45, -0.62, 0.64
    ln = math.sqrt(lx * lx + ly * ly + lz * lz)
    lx, ly, lz = lx / ln, ly / ln, lz / ln
    hx, hy, hz = lx, ly, lz + 1
    hn = math.sqrt(hx * hx + hy * hy + hz * hz)
    hx, hy, hz = hx / hn, hy / hn, hz / hn
    diff = ME("nx * %g + ny * %g + nz * %g" % (lx, ly, lz), nx=nx, ny=ny, nz=nz)
    ndh = ME("max(nx * %g + ny * %g + nz * %g, 0.0)" % (hx, hy, hz), nx=nx, ny=ny, nz=nz)
    ygrad = ME("float(y) / 255.0", y=Image.linear_gradient("L").resize((N, N), Image.BILINEAR))

    v_metal = ME("0.12 + 0.62 * d + 0.95 * (-ny) - 0.10 * y", d=diff, ny=ny, y=ygrad)
    # Enamel: deep glass over an engraved guilloche, with a soft diagonal sheen.
    v_en = ME("0.06 + 0.42 * d + 0.30 * (-ny) - 0.16 * y + 0.10 * (g - 0.5) + 0.30 * sh",
              d=diff, ny=ny, y=ygrad, g=GUILLOCHE, sh=SHEEN)
    v_gem = ME("0.02 + 0.62 * d + 0.45 * (-ny) + 0.30 * max(nx * 0.6 + ny * 0.6, 0.0)", d=diff, nx=nx, ny=ny)
    sp_metal = ME("s ** 40 * 0.9", s=ndh)
    sp_glass = ME("s ** 160 * 1.4 + s ** 16 * 0.10", s=ndh)

    cm = colorize(v_metal, t["metal"])
    ce = colorize(v_en, t["enamel"])
    cg = colorize(v_gem, t["enamel"] + ["#FFFFFF"])
    # Crystal: pale, high-contrast facets with a cool-to-rose fire.
    v_cry = ME("0.22 + 0.70 * d + 0.40 * (-ny)", d=diff, nx=nx, ny=ny)
    cc = colorize(v_cry, CRYSTAL)
    out = []
    for c in range(3):
        tint = (0.22, 0.0, -0.22)[c]  # rose fire on right-facing facets, cyan on left
        ch = ME("float(a) * m + float(b) * e + float(g) * gm + float(k) * (1 + %g * nx) * cr + 255.0" % tint + " * (sm * m + sg * (e + gm) + sg * 1.4 * cr)",
                a=cm[c], b=ce[c], g=cg[c], k=cc[c], nx=nx, m=metal, e=enamel, gm=gemf, cr=cryf, sm=sp_metal, sg=sp_glass)
        out.append(ME("convert(min(max(c, 0.0), 255.0), 'L')", c=ch))
    frame = Image.merge("RGB", out).convert("RGBA")
    frame.putalpha(alpha)

    # Soft drop shadow under the frame (none inside the window).
    sh = alpha.filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v * 0.42))
    sh2 = Image.new("L", (N, N), 0)
    sh2.paste(sh.crop((0, 0, N, N - 12)), (0, 12))
    sh = ImageChops.subtract(sh2, win)
    canvas = Image.new("RGBA", (N, N), (24, 14, 4, 0))
    canvas.putalpha(sh)
    canvas.alpha_composite(frame)
    for x, y, r in glints:
        g = Image.new("L", (N, N), 0)
        ImageDraw.Draw(g).polygon([(x, y - r), (x + r * 0.12, y - r * 0.12), (x + r, y), (x + r * 0.12, y + r * 0.12),
                                   (x, y + r), (x - r * 0.12, y + r * 0.12), (x - r, y), (x - r * 0.12, y - r * 0.12)], fill=255)
        g = g.filter(ImageFilter.GaussianBlur(1.2))
        white = Image.new("RGBA", (N, N), (255, 255, 255, 0))
        white.putalpha(g)
        canvas.alpha_composite(white)
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, fid + ".png")
    if legend:
        canvas = with_legend_crown(canvas)
    canvas.save(path)
    return path


if __name__ == "__main__":
    for fid in sys.argv[1:] or list(THEMES):
        print("wrote", make(fid, THEMES[fid]))
