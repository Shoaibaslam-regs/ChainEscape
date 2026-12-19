#!/usr/bin/env python3
"""The five square Vault crest frames (Mythic prizes), redesigned.

Each frame: a thick polished-metal border with an enamel channel and studs,
an inner lip around the avatar window, a jewelled medallion on every corner
(where AnimatedFrame's corner crystals shine), gem studs on the sides, a big
crest on top (its gem where the crest glints rise) and a banner below.
One identity each:

  golden_royal     Royal Crown      gold, ruby enamel, a jewelled crown
  nature_emerald   Emerald Crest    gold, emerald enamel, leaves and vines
  mystic_magic     Mystic Crest     silver, amethyst enamel, a crescent moon
  bronze_warrior   Bronze Warrior   bronze, garnet, shield and crossed swords
  golden_champion  Golden Champion  gold, sapphire, laurels and a star

Original vector art. 1200 x 1200; the avatar opening is the game's crest
hole (centre 0.5, 0.566; radius 0.334). Writes art_sources/frames/crest/<id>.svg.
Run: python3 art_sources/frames/make_crest_frames.py
"""
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(HERE, "crest")
N = 1200
CX = 600
# Border geometry (the window holds the 800 px avatar circle at 600, 679).
OUT_R = (104, 176, 1096, 1176)
WIN_R = (194, 268, 1006, 1090)
CORNERS = [(175, 251), (1019, 251), (175, 1097), (1019, 1097)]
CREST_GEM = (600, 150)

THEMES = {
    "golden_royal": {
        "metal": ["#FFF6D2", "#F7D57A", "#E0A93C", "#A8701E", "#5E3A0A"],
        "enamel": ["#E0465A", "#A3192E", "#5C0B18"],
        "gem": ["#FFD0D6", "#F0364E", "#7A0A1C"],
        "crest": "crown",
    },
    "nature_emerald": {
        "metal": ["#FFF6D2", "#F2D27A", "#D6A33C", "#9C6B1C", "#553809"],
        "enamel": ["#3FC07A", "#16804A", "#073D22"],
        "gem": ["#D4FFE4", "#2FD077", "#0A5A30"],
        "crest": "leaves",
    },
    "mystic_magic": {
        "metal": ["#FFFFFF", "#E2E6F4", "#AEB6D2", "#6E7698", "#343A58"],
        "enamel": ["#A574F0", "#6A36C2", "#2E1266"],
        "gem": ["#F0E2FF", "#B07CFF", "#4A1A9A"],
        "crest": "moon",
    },
    "bronze_warrior": {
        "metal": ["#FFE3C2", "#E8A66A", "#C27A3C", "#84471C", "#43210A"],
        "enamel": ["#7A4426", "#4E2814", "#26120A"],
        "gem": ["#FFD9A0", "#F08A1E", "#7A3A06"],
        "crest": "shield",
    },
    "golden_champion": {
        "metal": ["#FFF8D8", "#FADF8A", "#E6B445", "#AC7620", "#5A3C08"],
        "enamel": ["#3F7BE0", "#1C4BA6", "#0B2458"],
        "gem": ["#DCEBFF", "#4F92FF", "#0E3A8C"],
        "crest": "laurel",
    },
}


class Svg:
    def __init__(self):
        self.defs, self.body, self.n = [], [], 0

    def gid(self):
        self.n += 1
        return "g%d" % self.n

    def lin(self, stops, x1, y1, x2, y2):
        g = self.gid()
        s = '<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="%g" y1="%g" x2="%g" y2="%g">' % (g, x1, y1, x2, y2)
        for i, c in enumerate(stops):
            if isinstance(c, tuple):
                off, col, op = c
            else:
                off, col, op = i / max(1, len(stops) - 1), c, 1
            s += '<stop offset="%.3f" stop-color="%s" stop-opacity="%g"/>' % (off, col, op)
        self.defs.append(s + "</linearGradient>")
        return "url(#%s)" % g

    def rad(self, stops, cx, cy, r, fx=None, fy=None):
        g = self.gid()
        f = (' fx="%g" fy="%g"' % (fx, fy)) if fx is not None else ""
        s = '<radialGradient id="%s" gradientUnits="userSpaceOnUse" cx="%g" cy="%g" r="%g"%s>' % (g, cx, cy, r, f)
        for i, c in enumerate(stops):
            if isinstance(c, tuple):
                off, col, op = c
            else:
                off, col, op = i / max(1, len(stops) - 1), c, 1
            s += '<stop offset="%.3f" stop-color="%s" stop-opacity="%g"/>' % (off, col, op)
        self.defs.append(s + "</radialGradient>")
        return "url(#%s)" % g

    def add(self, s):
        self.body.append(s)

    def path(self, d, fill="none", stroke=None, sw=0, extra=""):
        st = (' stroke="%s" stroke-width="%g" stroke-linejoin="round" stroke-linecap="round"' % (stroke, sw)) if stroke else ""
        self.add('<path d="%s" fill="%s"%s %s/>' % (d, fill, st, extra))

    def svg(self):
        return '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs>%s</defs>%s</svg>' % (N, N, N, N, "".join(self.defs), "".join(self.body))


def rrect(x0, y0, x1, y1, r):
    return "M%g %g H%g Q%g %g %g %g V%g Q%g %g %g %g H%g Q%g %g %g %g V%g Q%g %g %g %g Z" % (
        x0 + r, y0, x1 - r, x1, y0, x1, y0 + r, y1 - r, x1, y1, x1 - r, y1, x0 + r, x0, y1, x0, y1 - r, y0 + r, x0, y0, x0 + r, y0)


def inset(rect, d):
    return (rect[0] + d, rect[1] + d, rect[2] - d, rect[3] - d)


def poly(pts):
    return "M" + " L".join("%.1f %.1f" % p for p in pts) + " Z"


def ring_path(outer, outer_r, inner, inner_r):
    return rrect(*outer, outer_r) + " " + rrect(*inner, inner_r)


def metal_fill(s, m, x0, y0, x1, y1):
    return s.lin([m[0], m[1], m[2], m[1], m[3], m[2], m[4]], x0, y0, x1, y1)


def gem(s, cx, cy, r, g, facets=8):
    """A faceted round gem with a bright table and a highlight."""
    pts = [(cx + r * math.cos(math.radians(22.5 + 360 / facets * k)), cy + r * math.sin(math.radians(22.5 + 360 / facets * k))) for k in range(facets)]
    s.path(poly(pts), s.rad([g[0], g[1], g[2]], cx - r * 0.3, cy - r * 0.35, r * 1.5), "#1A0E05", r * 0.08)
    t = [(cx + r * 0.55 * math.cos(math.radians(22.5 + 45 * k)), cy + r * 0.55 * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
    s.path(poly(t), s.lin([(0, "#FFFFFF", 0.55), (1, g[1], 0.1)], cx - r, cy - r, cx + r, cy + r))
    for k in range(8):
        a, b = pts[k], t[k]
        s.path("M%.1f %.1f L%.1f %.1f" % (a[0], a[1], b[0], b[1]), stroke="#FFFFFF", sw=r * 0.04, extra='opacity="0.35"')
    s.path("M%.1f %.1f q%.1f %.1f %.1f %.1f" % (cx - r * 0.5, cy - r * 0.25, r * 0.15, -r * 0.35, r * 0.5, -r * 0.4), stroke="#FFFFFF", sw=r * 0.16, extra='opacity="0.85"')


def bezel(s, m, cx, cy, r, beads=12):
    s.add('<circle cx="%g" cy="%g" r="%g" fill="%s" stroke="%s" stroke-width="%g"/>' % (cx, cy, r, metal_fill(s, m, cx - r, cy - r, cx + r, cy + r), m[4], r * 0.07))
    for k in range(beads):
        a = math.radians(360 / beads * k)
        s.add('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s" stroke="%s" stroke-width="%.1f"/>' % (cx + r * 0.84 * math.cos(a), cy + r * 0.84 * math.sin(a), r * 0.09, m[0], m[3], r * 0.025))


def leaf(cx, cy, length, width, angle):
    a = math.radians(angle)
    ux, uy = math.cos(a), math.sin(a)
    px, py = -uy, ux
    tx, ty = cx + ux * length, cy + uy * length
    m1 = (cx + ux * length * 0.5 + px * width, cy + uy * length * 0.5 + py * width)
    m2 = (cx + ux * length * 0.5 - px * width, cy + uy * length * 0.5 - py * width)
    return "M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z" % (cx, cy, m1[0], m1[1], tx, ty, m2[0], m2[1], cx, cy)


def corner_medallion(s, t, cx, cy):
    m, g = t["metal"], t["gem"]
    # Four flourish leaves behind, pointing along the border edges.
    for ang in (0, 90, 180, 270):
        s.path(leaf(cx, cy, 92, 22, ang), metal_fill(s, m, cx - 90, cy - 90, cx + 90, cy + 90), m[4], 4)
    for ang in (45, 135, 225, 315):
        s.path(leaf(cx, cy, 70, 16, ang), s.lin([t["enamel"][0], t["enamel"][2]], cx - 70, cy - 70, cx + 70, cy + 70), m[4], 3)
    bezel(s, m, cx, cy, 56, 14)
    gem(s, cx, cy, 34, g)


def side_stud(s, t, cx, cy, r=24):
    m = t["metal"]
    s.path(poly([(cx, cy - r * 1.9), (cx + r * 1.2, cy), (cx, cy + r * 1.9), (cx - r * 1.2, cy)]), metal_fill(s, m, cx - r, cy - 2 * r, cx + r, cy + 2 * r), m[4], 4)
    gem(s, cx, cy, r * 0.75, t["gem"])


def border(s, t):
    m, e = t["metal"], t["enamel"]
    # Soft shadow.
    for k, op in ((26, 0.08), (18, 0.1), (10, 0.14)):
        s.path(ring_path(inset(OUT_R, -k / 2), 70 + k / 2, WIN_R, 34), m[4], extra='fill-rule="evenodd" opacity="%g" transform="translate(0 %g)"' % (op, k * 0.8))
    # Outer metal band.
    s.path(ring_path(OUT_R, 64, WIN_R, 34), metal_fill(s, m, OUT_R[0], OUT_R[1], OUT_R[2], OUT_R[3]), m[4], 7, 'fill-rule="evenodd"')
    # Engraved outer line.
    s.path(rrect(*inset(OUT_R, 12), 54), stroke=m[0], sw=3, extra='opacity="0.8"')
    s.path(rrect(*inset(OUT_R, 16), 50), stroke=m[4], sw=2, extra='opacity="0.6"')
    # Enamel channel.
    ch_o, ch_i = inset(OUT_R, 26), inset(OUT_R, 66)
    s.path(ring_path(ch_o, 44, ch_i, 24), s.lin([e[0], e[1], e[2], e[1]], OUT_R[0], OUT_R[1], OUT_R[2], OUT_R[3]), m[4], 4, 'fill-rule="evenodd"')
    # Studs along the channel.
    x0, y0, x1, y1 = inset(OUT_R, 46)
    step = 46
    pts = []
    for x in range(int(x0 + 90), int(x1 - 89), step):
        pts += [(x, y0), (x, y1)]
    for y in range(int(y0 + 90), int(y1 - 89), step):
        pts += [(x0, y), (x1, y)]
    for px, py in pts:
        s.path(poly([(px, py - 9), (px + 7, py), (px, py + 9), (px - 7, py)]), m[1], m[4], 1.6)
        s.add('<circle cx="%g" cy="%g" r="2.2" fill="#FFFFFF" opacity="0.8"/>' % (px - 1.5, py - 3))
    # Inner lip around the window.
    s.path(ring_path(inset(WIN_R, -14), 44, WIN_R, 34), metal_fill(s, m, WIN_R[0], WIN_R[1], WIN_R[2], WIN_R[3]), m[4], 4, 'fill-rule="evenodd"')
    s.path(rrect(*inset(WIN_R, -7), 40), stroke=m[0], sw=2, extra='opacity="0.7"')
    # Gloss along the top band.
    s.path("M%g %g H%g" % (OUT_R[0] + 120, OUT_R[1] + 8, OUT_R[2] - 120), stroke="#FFFFFF", sw=5, extra='opacity="0.7"')
    s.path("M%g %g V%g" % (OUT_R[0] + 8, OUT_R[1] + 120, OUT_R[3] - 300), stroke="#FFFFFF", sw=4, extra='opacity="0.45"')


def spandrels(s, t):
    """Filigree corner pieces filling the window corners outside the avatar circle."""
    m, e = t["metal"], t["enamel"]
    acx, acy, r = 600, 679, 410
    x0, y0, x1, y1 = inset(WIN_R, 6)
    for qx, qy, a0 in ((-1, -1, 180), (1, -1, 270), (-1, 1, 90), (1, 1, 0)):
        cx_ = x0 if qx < 0 else x1
        cy_ = y0 if qy < 0 else y1
        arc = [(acx + r * math.cos(math.radians(a0 + k * 90 / 24)), acy + r * math.sin(math.radians(a0 + k * 90 / 24))) for k in range(25)]
        arc = [(min(max(x, x0), x1), min(max(y, y0), y1)) for x, y in arc]
        s.path(poly([(cx_, cy_)] + arc), metal_fill(s, m, cx_ - 150, cy_ - 150, cx_ + 150, cy_ + 150), m[4], 4)
        inner = [(x + (cx_ - x) * 0.0, y) for x, y in arc]
        mid = (cx_ - qx * -1 * 0, cy_)
        # Enamel inlay: the same shape pulled toward the corner.
        k = 0.62
        ins = [(cx_ + (x - cx_) * k, cy_ + (y - cy_) * k) for x, y in arc]
        s.path(poly([(cx_ - qx * 14, cy_ - qy * 14)] + ins), s.lin([e[0], e[1], e[2]], cx_, cy_, cx_ - qx * 120, cy_ - qy * 120), m[4], 3)
        # Scroll curl and a small gem.
        gx, gy = cx_ - qx * 44, cy_ - qy * 44
        s.path("M%g %g q%g %g %g %g" % (cx_ - qx * 90, cy_ - qy * 14, qx * 30, qy * 6, qx * 40, -qy * -26), stroke=m[1], sw=4)
        s.path("M%g %g q%g %g %g %g" % (cx_ - qx * 14, cy_ - qy * 90, qx * 6, qy * 30, -qx * -26, qy * 40), stroke=m[1], sw=4)
        gem(s, gx, gy, 13, t["gem"])


def sparkles(s):
    for (x, y, r) in ((300, 70, 14), (900, 60, 12), (60, 420, 10), (1140, 760, 11), (230, 1150, 9), (980, 1160, 10)):
        pts = []
        for k in range(8):
            rr = r if k % 2 == 0 else r * 0.18
            a = math.radians(-90 + 45 * k)
            pts.append((x + rr * math.cos(a), y + rr * math.sin(a)))
        s.path(poly(pts), "#FFFFFF", extra='opacity="0.95"')
        s.add('<circle cx="%g" cy="%g" r="%g" fill="#FFFFFF" opacity="0.25"/>' % (x, y, r * 0.7))


# --- Crests ---------------------------------------------------------------
def scrolls(s, t, y, spread=1.0):
    """Metal scrolls either side of a crest."""
    m = t["metal"]
    for sg in (-1, 1):
        d = "M%g %g C%g %g %g %g %g %g C%g %g %g %g %g %g" % (
            CX + sg * 70, y + 30, CX + sg * 170 * spread, y + 40, CX + sg * 240 * spread, y - 10, CX + sg * 290 * spread, y + 40,
            CX + sg * 312 * spread, y + 62, CX + sg * 286 * spread, y + 84, CX + sg * 262 * spread, y + 70)
        s.path(d, stroke=m[4], sw=26)
        s.path(d, stroke=metal_fill(s, m, CX - 320, y - 20, CX + 320, y + 90), sw=17)
        s.path(d, stroke=m[0], sw=4, extra='opacity="0.6"')


def crest_crown(s, t):
    m, g, e = t["metal"], t["gem"], t["enamel"]
    scrolls(s, t, 168)
    base_y, top_y = 236, 58
    pts = [(470, base_y), (446, 112), (512, 158), (548, 80), (600, top_y), (652, 80), (688, 158), (754, 112), (730, base_y)]
    s.path(poly(pts), metal_fill(s, m, 440, 50, 760, 240), m[4], 8)
    # Velvet cap inside the crown.
    s.path("M490 216 Q600 120 710 216 Z", s.lin([e[0], e[2]], 0, 120, 0, 216), extra='opacity="0.9"')
    # Band with jewels.
    s.path(rrect(456, 200, 744, 250, 14), metal_fill(s, m, 456, 200, 744, 250), m[4], 6)
    for x in (500, 548, 652, 700):
        gem(s, x, 225, 13, g)
    for (x, y) in ((446, 112), (548, 80), (652, 80), (754, 112)):
        s.add('<circle cx="%g" cy="%g" r="17" fill="%s" stroke="%s" stroke-width="4"/>' % (x, y - 8, s.rad([m[0], m[1], m[3]], x - 5, y - 14, 22), m[4]))
    # Cross on the top point.
    s.path(poly([(592, 20), (608, 20), (608, 36), (624, 36), (624, 50), (608, 50), (608, 66), (592, 66), (592, 50), (576, 50), (576, 36), (592, 36)]), metal_fill(s, m, 576, 20, 624, 66), m[4], 4)
    bezel(s, m, CREST_GEM[0], CREST_GEM[1], 40, 12)
    gem(s, CREST_GEM[0], CREST_GEM[1], 26, g)


def crest_leaves(s, t):
    m, g, e = t["metal"], t["gem"], t["enamel"]
    leaf_fill = s.lin([e[0], e[1], e[2]], 300, 60, 900, 240)
    # A clean symmetric leaf fan (drawn explicitly).
    for sg in (-1, 1):
        for ang, ln, wd in ((-12, 230, 42), (-40, 200, 38), (-70, 160, 30), (-100, 110, 22)):
            a = ang if sg > 0 else 180 - ang
            s.path(leaf(CX + sg * 34, 196, ln, wd, a), leaf_fill, m[4], 5)
            ax = CX + sg * 34 + math.cos(math.radians(a)) * ln * 0.85
            ay = 196 + math.sin(math.radians(a)) * ln * 0.85
            s.path("M%g %g L%.1f %.1f" % (CX + sg * 34, 196, ax, ay), stroke=m[1], sw=4, extra='opacity="0.9"')
    # Vines curling along the top band.
    for sg in (-1, 1):
        d = "M%g 210 C%g 150 %g 260 %g 200 S%g 170 %g 214" % (CX + sg * 80, CX + sg * 180, CX + sg * 260, CX + sg * 330, CX + sg * 400, CX + sg * 430)
        s.path(d, stroke=m[4], sw=14)
        s.path(d, stroke=m[1], sw=8)
        for k, (lx, ly) in enumerate(((CX + sg * 200, 200), (CX + sg * 330, 200), (CX + sg * 410, 186))):
            s.path(leaf(lx, ly, 46, 13, -60 if sg > 0 else -120), s.lin([e[0], e[1]], lx - 40, ly - 40, lx + 40, ly), m[4], 3)
    # Gold leaf mount and the big emerald.
    s.path("M560 236 Q600 80 640 236 Z", metal_fill(s, m, 560, 80, 640, 236), m[4], 5)
    bezel(s, m, CREST_GEM[0], CREST_GEM[1], 50, 14)
    s.add('<ellipse cx="%g" cy="%g" rx="32" ry="38" fill="%s" stroke="#06240F" stroke-width="3"/>' % (CREST_GEM[0], CREST_GEM[1], s.rad([g[0], g[1], g[2]], CREST_GEM[0] - 10, CREST_GEM[1] - 14, 46)))
    s.path("M%g %g q8 -16 22 -18" % (CREST_GEM[0] - 16, CREST_GEM[1] - 10), stroke="#FFFFFF", sw=6, extra='opacity="0.85"')


def crest_moon(s, t):
    m, g, e = t["metal"], t["gem"], t["enamel"]
    scrolls(s, t, 176, 0.95)
    # Rays behind.
    for k in range(13):
        a = math.radians(-180 + 15 * k)
        x1, y1 = CX + 70 * math.cos(a), 150 + 70 * math.sin(a)
        x2, y2 = CX + 150 * math.cos(a), 150 + 150 * math.sin(a)
        s.path("M%.1f %.1f L%.1f %.1f" % (x1, y1, x2, y2), stroke=s.lin([(0, g[1], 0.9), (1, g[1], 0)], x1, y1, x2, y2), sw=10 if k % 2 == 0 else 5)
    # The crescent cradling the orb.
    s.path("M462 120 A138 138 0 0 0 738 120 A138 84 0 0 1 462 120 Z", metal_fill(s, m, 470, 140, 730, 280), m[4], 6)
    s.path("M486 150 A118 104 0 0 0 714 150", stroke=m[0], sw=4, extra='opacity="0.7"')
    # Small stars.
    for (x, y, r) in ((470, 92, 14), (730, 92, 14), (520, 48, 9), (680, 48, 9)):
        pts = []
        for k in range(8):
            rr = r if k % 2 == 0 else r * 0.32
            a = math.radians(-90 + 45 * k)
            pts.append((x + rr * math.cos(a), y + rr * math.sin(a)))
        s.path(poly(pts), m[0], m[3], 2)
    bezel(s, m, CREST_GEM[0], CREST_GEM[1] - 46, 50, 16)
    s.add('<circle cx="%g" cy="%g" r="36" fill="%s" stroke="#1E0A40" stroke-width="3"/>' % (CREST_GEM[0], CREST_GEM[1] - 46, s.rad([g[0], g[1], g[2]], CREST_GEM[0] - 12, CREST_GEM[1] - 60, 50)))
    s.path("M%g %g q8 -16 24 -18" % (CREST_GEM[0] - 18, CREST_GEM[1] - 58), stroke="#FFFFFF", sw=6, extra='opacity="0.85"')


def crest_shield(s, t):
    m, g, e = t["metal"], t["gem"], t["enamel"]
    # Crossed swords behind.
    for sg in (-1, 1):
        ang = math.radians(-90 + sg * 64)
        ux, uy = math.cos(ang), math.sin(ang)
        px, py = -uy, ux
        bx, by = CX - ux * 100, 150 - uy * 100
        tx, ty = CX + ux * 210, 150 + uy * 210
        blade = [(bx + px * 15, by + py * 15), (tx + px * 9 - ux * 40, ty + py * 9 - uy * 40), (tx, ty), (tx - px * 9 - ux * 40, ty - py * 9 - uy * 40), (bx - px * 15, by - py * 15)]
        s.path(poly(blade), s.lin(["#FFFFFF", "#C9D2DE", "#7C8798"], bx - 20, by, bx + 20, by), "#2A2F3A", 4)
        gx, gy = CX - ux * 100, 150 - uy * 100
        s.path("M%.1f %.1f L%.1f %.1f" % (gx + px * 46, gy + py * 46, gx - px * 46, gy - py * 46), stroke=m[4], sw=22)
        s.path("M%.1f %.1f L%.1f %.1f" % (gx + px * 44, gy + py * 44, gx - px * 44, gy - py * 44), stroke=metal_fill(s, m, gx - 40, gy - 40, gx + 40, gy + 40), sw=14)
        hx, hy = CX - ux * 150, 150 - uy * 150
        s.path("M%.1f %.1f L%.1f %.1f" % (gx, gy, hx, hy), stroke=e[2], sw=18)
        s.add('<circle cx="%.1f" cy="%.1f" r="14" fill="%s" stroke="%s" stroke-width="3"/>' % (hx - ux * 6, hy - uy * 6, m[1], m[4]))
    scrolls(s, t, 190, 0.9)
    # Shield.
    sh = "M600 40 C660 60 700 56 722 52 C724 150 700 220 600 268 C500 220 476 150 478 52 C500 56 540 60 600 40 Z"
    s.path(sh, metal_fill(s, m, 478, 40, 722, 268), m[4], 8)
    s.path("M600 66 C650 82 682 80 700 78 C700 156 680 206 600 244 C520 206 500 156 500 78 C518 80 550 82 600 66 Z", s.lin([e[0], e[1], e[2]], 500, 66, 700, 244), m[4], 4)
    s.path("M600 66 V244 M500 130 H700", stroke=m[1], sw=10, extra='opacity="0.9"')
    bezel(s, m, CREST_GEM[0], CREST_GEM[1], 36, 12)
    gem(s, CREST_GEM[0], CREST_GEM[1], 22, g)


def crest_laurel(s, t):
    m, g, e = t["metal"], t["gem"], t["enamel"]
    lf = metal_fill(s, m, 380, 40, 820, 250)
    # Two laurel branches curving up either side of the star.
    for sg in (-1, 1):
        for k in range(7):
            a = math.radians(40 - k * 22)  # from beside the star round and up
            x = CX + sg * 150 * math.cos(a)
            y = 176 + 110 * math.sin(a)
            tangent = math.degrees(math.atan2(-110 * math.cos(a), sg * -150 * math.sin(a)))
            s.path(leaf(x, y, 66, 18, tangent - sg * 35), lf, m[4], 4)
            s.path(leaf(x, y, 56, 15, tangent + sg * 35), lf, m[4], 4)
    # Wings of light behind the star.
    for sg in (-1, 1):
        for k in range(4):
            s.path(leaf(CX + sg * 50, 120, 120 - k * 18, 16, (-20 - k * 16) if sg > 0 else (200 + k * 16)), s.lin([(0, m[0], 0.95), (1, m[2], 0.9)], CX, 60, CX + sg * 160, 160), m[4], 3)
    # The champion star.
    pts = []
    for k in range(10):
        r = 92 if k % 2 == 0 else 40
        a = math.radians(-90 + 36 * k)
        pts.append((CX + r * math.cos(a), 150 + r * math.sin(a)))
    s.path(poly(pts), metal_fill(s, m, CX - 92, 58, CX + 92, 240), m[4], 7)
    for k in range(5):
        a = math.radians(-90 + 72 * k)
        s.path("M%g 150 L%.1f %.1f" % (CX, CX + 88 * math.cos(a), 150 + 88 * math.sin(a)), stroke=m[0], sw=3, extra='opacity="0.7"')
    gem(s, CREST_GEM[0], CREST_GEM[1], 26, g)


def banner(s, t):
    m, e, g = t["metal"], t["enamel"], t["gem"]
    y = OUT_R[3] - 30
    for sg in (-1, 1):
        s.path(poly([(CX + sg * 170, y - 20), (CX + sg * 250, y - 22), (CX + sg * 226, y + 6), (CX + sg * 252, y + 34), (CX + sg * 170, y + 32)]), s.lin([e[1], e[2]], 0, y - 22, 0, y + 34), m[4], 5)
    s.path(rrect(CX - 190, y - 34, CX + 190, y + 36, 18), s.lin([e[0], e[1], e[2]], 0, y - 34, 0, y + 36), m[4], 6)
    s.path(rrect(CX - 178, y - 24, CX + 178, y + 26, 12), stroke=m[1], sw=4)
    for x in (CX - 110, CX, CX + 110):
        gem(s, x, y + 1, 15 if x == CX else 11, g)


CRESTS = {"crown": crest_crown, "leaves": crest_leaves, "moon": crest_moon, "shield": crest_shield, "laurel": crest_laurel}


def make(fid, t):
    s = Svg()
    border(s, t)
    spandrels(s, t)
    for (x, y) in ((OUT_R[0] + 45, 679), (OUT_R[2] - 45, 679)):
        side_stud(s, t, x, y)
    banner(s, t)
    for (x, y) in CORNERS:
        corner_medallion(s, t, x, y)
    CRESTS[t["crest"]](s, t)
    sparkles(s)
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, fid + ".svg")
    with open(path, "w") as f:
        f.write(s.svg())
    return path


if __name__ == "__main__":
    for fid, t in THEMES.items():
        print("wrote", make(fid, t))
