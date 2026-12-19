#!/usr/bin/env python3
"""The three achievement frames, redrawn as original heraldic art.

They replace the old painted Crystal Deer, Onyx Owl and Frost Dragon frames
(which may not have been original). Same family as the crest frames
(make_crest_frames.py: polished metal, enamel, jewelled settings) but round
and grander, rising with the achievement:

  deer    Ruby Keeper (5,000)   Crystal Stag: platinum and ruby, curved
                                crystal antlers, a ruby heart crest, pearls,
                                a heart pendant with crystal wings
  owl     Night Watch (7,500)   Onyx Owl: gold and onyx, an owl head with
                                amber eyes under a crescent moon, great
                                layered wings round the lower ring
  dragon  Frost Lord (10,000)   Frost Dragon: ice silver and glacier blue, a
                                crown of ice shards, a horned dragon head with
                                glowing eyes, membrane wings, an ice diamond

Original vector art. 1200 x 1200; the avatar opening is centred at
(600, 640) with radius 324 (hole 0.5, 0.533, 0.27). Writes
art_sources/frames/trophy/<id>.svg. Run:
  python3 art_sources/frames/make_trophy_frames.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_crest_frames_v1_svg import Svg, bezel, gem, leaf, metal_fill, poly  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(HERE, "trophy")
CX, CY = 600, 640
R_AV = 324
R_IN, R_CH_IN, R_CH_OUT, R_OUT = 334, 356, 384, 410
TOP, BOT = CY - R_OUT, CY + R_OUT

THEMES = {
    "deer": {
        "metal": ["#FFFFFF", "#EEF0F6", "#C4C9D8", "#8A90A6", "#3E4258"],
        "enamel": ["#F0506A", "#B01A36", "#5E0818"],
        "gem": ["#FFD6DC", "#F0304C", "#7A0A1C"],
        "crystal": ["#FFFFFF", "#FFD9E2", "#EE8AA4", "#B23A5C"],
    },
    "owl": {
        "metal": ["#FFF6D2", "#F5D27A", "#DDA53C", "#A06A1A", "#4E3208"],
        "enamel": ["#3A3F52", "#1C1F2C", "#08090F"],
        "gem": ["#FFF0B8", "#FFB321", "#8A4A00"],
        "feather": ["#5A6180", "#2C3044", "#10121C"],
    },
    "dragon": {
        "metal": ["#FFFFFF", "#E6F4FB", "#A9CBDC", "#6A93AB", "#203E56"],
        "enamel": ["#5CC8F0", "#1E7DB8", "#0A3A64"],
        "gem": ["#E6FBFF", "#56D2FF", "#0A5A8A"],
        "wing": ["#D6F6FF", "#7CCBEE", "#3480B0", "#123A5C"],
    },
}


def polar(r, deg):
    a = math.radians(deg)
    return CX + r * math.cos(a), CY + r * math.sin(a)


def annulus(r_out, r_in):
    return ("M%g %g A%g %g 0 1 0 %g %g A%g %g 0 1 0 %g %g Z M%g %g A%g %g 0 1 1 %g %g A%g %g 0 1 1 %g %g Z" % (
        CX - r_out, CY, r_out, r_out, CX + r_out, CY, r_out, r_out, CX - r_out, CY,
        CX - r_in, CY, r_in, r_in, CX + r_in, CY, r_in, r_in, CX - r_in, CY))


def bez(p0, p1, p2, p3, n=24):
    pts = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        pts.append((u ** 3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t ** 3 * p3[0],
                    u ** 3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t ** 3 * p3[1]))
    return pts


def taper(pts, w0, w1):
    """A smooth tapered stroke along pts, as a closed outline."""
    left, right = [], []
    for i, (x, y) in enumerate(pts):
        a = pts[min(i + 1, len(pts) - 1)]
        b = pts[max(i - 1, 0)]
        dx, dy = a[0] - b[0], a[1] - b[1]
        ln = math.hypot(dx, dy) or 1
        nx, ny = -dy / ln, dx / ln
        w = w0 + (w1 - w0) * i / (len(pts) - 1)
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
    return poly(left + right[::-1])


def sparkle(s, x, y, r, op=1.0):
    pts = []
    for k in range(8):
        rr = r if k % 2 == 0 else r * 0.18
        a = math.radians(-90 + 45 * k)
        pts.append((x + rr * math.cos(a), y + rr * math.sin(a)))
    s.path(poly(pts), "#FFFFFF", extra='opacity="%g"' % op)


def heart(cx, cy, w):
    return ("M%g %g C%g %g %g %g %g %g C%g %g %g %g %g %g Z" % (
        cx, cy + w * 0.9, cx - w * 1.2, cy + w * 0.1, cx - w * 0.6, cy - w * 0.9, cx, cy - w * 0.35,
        cx + w * 0.6, cy - w * 0.9, cx + w * 1.2, cy + w * 0.1, cx, cy + w * 0.9))


def ring(s, t, gems_at=(0, 90, 180, 270), stud_every=7.5):
    m, e = t["metal"], t["enamel"]
    for k, op in ((30, 0.07), (20, 0.09), (10, 0.12)):
        s.path(annulus(R_OUT + k / 2, R_IN), m[4], extra='fill-rule="evenodd" opacity="%g" transform="translate(0 %g)"' % (op, k))
    s.path(annulus(R_OUT, R_IN), metal_fill(s, m, CX - R_OUT, CY - R_OUT, CX + R_OUT, CY + R_OUT), m[4], 7, 'fill-rule="evenodd"')
    for r, col, sw, op in ((R_OUT - 9, m[0], 3, 0.85), (R_OUT - 13, m[4], 2, 0.5), (R_IN + 6, m[0], 3, 0.75)):
        s.add('<circle cx="%g" cy="%g" r="%g" fill="none" stroke="%s" stroke-width="%g" opacity="%g"/>' % (CX, CY, r, col, sw, op))
    s.path(annulus(R_CH_OUT, R_CH_IN), s.lin([e[0], e[1], e[2], e[1], e[0]], CX - R_CH_OUT, CY - R_CH_OUT, CX + R_CH_OUT, CY + R_CH_OUT), m[4], 4, 'fill-rule="evenodd"')
    rc = (R_CH_IN + R_CH_OUT) / 2
    deg = 0.0
    while deg < 360:
        if all(min(abs(deg - g) % 360, 360 - abs(deg - g) % 360) > 9 for g in gems_at):
            x, y = polar(rc, deg)
            a = math.radians(deg)
            ux, uy, px, py = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
            s.path(poly([(x + ux * 8, y + uy * 8), (x + px * 5, y + py * 5), (x - ux * 8, y - uy * 8), (x - px * 5, y - py * 5)]), m[1], m[4], 1.4)
        deg += stud_every
    x1, y1 = polar(R_OUT - 4, 196)
    x2, y2 = polar(R_OUT - 4, 252)
    s.path("M%.1f %.1f A%g %g 0 0 1 %.1f %.1f" % (x1, y1, R_OUT - 4, R_OUT - 4, x2, y2), stroke="#FFFFFF", sw=6, extra='opacity="0.8"')
    for g in gems_at:
        x, y = polar(rc, g)
        bezel(s, m, x, y, 30, 12)
        gem(s, x, y, 19, t["gem"])


# --- Crystal Stag ----------------------------------------------------------
def antler(s, t, sg):
    c, m, g = t["crystal"], t["metal"], t["gem"]
    fill = s.lin([c[0], c[1], c[2], c[3]], CX + sg * 150, 60, CX + sg * 560, 360)
    base = polar(R_OUT - 24, -90 + sg * 40)
    beam = bez(base, (base[0] + sg * 10, base[1] - 120), (base[0] + sg * 120, 150), (base[0] + sg * 235, 170))
    tines = []
    for at, dx, dy, ln in ((0.3, -30, -1, 120), (0.56, 10, -1, 150), (0.8, 50, -1, 120)):
        bx, by = beam[int(at * (len(beam) - 1))]
        end = (bx + sg * dx * ln / 100, by - ln)
        tines.append(bez((bx, by), (bx, by - ln * 0.5), (end[0] - sg * 10, end[1] + ln * 0.25), end, 16))
    brow = beam[3]
    tines.append(bez(brow, (brow[0] - sg * 40, brow[1] - 20), (brow[0] - sg * 90, brow[1] - 40), (brow[0] - sg * 110, brow[1] - 90), 16))
    for tn in tines:
        s.path(taper(tn, 19, 3), fill, m[4], 4)
    s.path(taper(beam, 32, 9), fill, m[4], 5)
    # Facet light down each piece.
    s.path("M" + " L".join("%.1f %.1f" % p for p in beam[1:-2]), stroke="#FFFFFF", sw=5, extra='opacity="0.8"')
    for tn in tines:
        s.path("M" + " L".join("%.1f %.1f" % p for p in tn[1:-3]), stroke="#FFFFFF", sw=3, extra='opacity="0.7"')
        x, y = tn[-1]
        s.add('<circle cx="%.1f" cy="%.1f" r="8" fill="%s" stroke="%s" stroke-width="2"/>' % (x, y, s.rad([g[0], g[1], g[2]], x - 2, y - 3, 10), m[4]))
    x, y = beam[-1]
    s.add('<circle cx="%.1f" cy="%.1f" r="10" fill="%s" stroke="%s" stroke-width="2"/>' % (x, y, s.rad([g[0], g[1], g[2]], x - 3, y - 3, 12), m[4]))
    # A platinum cuff where the antler meets the ring.
    bx, by = base
    s.add('<ellipse cx="%.1f" cy="%.1f" rx="34" ry="20" fill="%s" stroke="%s" stroke-width="4" transform="rotate(%g %.1f %.1f)"/>' % (bx, by, metal_fill(s, m, bx - 34, by - 20, bx + 34, by + 20), m[4], sg * 40, bx, by))


def make_deer(s, t):
    m, g, c = t["metal"], t["gem"], t["crystal"]
    for sg in (-1, 1):
        antler(s, t, sg)
    ring(s, t, gems_at=(0, 45, 135, 180))
    for deg in range(0, 360, 6):
        d = (deg + 180) % 360 - 180
        if min(abs(d - a) for a in (-90, -130, -50, 90, 0, 180, -180, 45, 135)) > 9:
            x, y = polar(R_OUT + 10, deg)
            s.add('<circle cx="%.1f" cy="%.1f" r="10" fill="%s" stroke="%s" stroke-width="2"/>' % (x, y, s.rad(["#FFFFFF", "#F2EEF4", "#C9C2D2"], x - 4, y - 5, 13), m[3]))
    # Top crest: crystal plumes and a ruby heart.
    for sg in (-1, 1):
        for k in range(3):
            s.path(leaf(CX + sg * 26, TOP, 120 - k * 24, 20, -90 + sg * (28 + k * 26)), s.lin([c[0], c[2]], CX, TOP - 120, CX + sg * 120, TOP), m[4], 3)
    bezel(s, m, CX, TOP, 56, 16)
    s.path(heart(CX, TOP + 4, 34), s.rad([g[0], g[1], g[2]], CX - 10, TOP - 12, 46), "#3A0410", 3)
    s.path("M%g %g q8 -10 20 -10" % (CX - 18, TOP - 12), stroke="#FFFFFF", sw=5, extra='opacity="0.8"')
    # Bottom: a ruby heart pendant with crystal wings.
    by = BOT + 40
    for sg in (-1, 1):
        for k in range(4):
            s.path(leaf(CX + sg * 40, by - 16, 170 - k * 28, 22, 90 - sg * (64 + k * 13)), s.lin([c[0], c[3]], CX, by - 60, CX + sg * 180, by + 40), m[4], 3)
    bezel(s, m, CX, by, 60, 18)
    s.path(heart(CX, by + 4, 40), s.rad([g[0], g[1], g[2]], CX - 12, by - 14, 56), "#3A0410", 3)
    s.path("M%g %g q10 -12 24 -12" % (CX - 22, by - 12), stroke="#FFFFFF", sw=6, extra='opacity="0.8"')
    for (x, y, r) in ((CX - 420, 150, 12), (CX + 440, 120, 10), (CX - 120, 90, 8), (CX + 330, 1140, 9), (CX - 470, 900, 8)):
        sparkle(s, x, y, r)


# --- Onyx Owl --------------------------------------------------------------
def feather(cx, cy, length, width, angle):
    """A feather: a long rounded blade (round tip, narrow root)."""
    a = math.radians(angle)
    ux, uy, px, py = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
    tip = (cx + ux * length, cy + uy * length)
    sh = (cx + ux * length * 0.75, cy + uy * length * 0.75)
    return ("M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z" % (
        cx, cy,
        cx + ux * length * 0.3 + px * width, cy + uy * length * 0.3 + py * width, sh[0] + px * width, sh[1] + py * width,
        tip[0] + px * width * 0.9, tip[1] + py * width * 0.9, tip[0], tip[1],
        tip[0] - px * width * 0.9, tip[1] - py * width * 0.9, sh[0] - px * width, sh[1] - py * width,
        cx + ux * length * 0.3 - px * width, cy + uy * length * 0.3 - py * width, cx, cy))


def owl_wing(s, t, sg):
    m, f = t["metal"], t["feather"]
    root = (CX + sg * 300, CY + 200)
    gold = metal_fill(s, m, root[0] - 400, root[1] - 500, root[0] + 400, root[1] + 100)
    onyx = s.lin([f[0], f[1], f[2]], root[0], root[1] - 400, root[0] + sg * 300, root[1])
    # Primaries (long, gold), secondaries (onyx), coverts (short, gold).
    rows = [(9, 300, 30, 20, -13, gold), (8, 230, 28, 24, -14, onyx), (7, 150, 25, 28, -15, gold)]
    for count, length, width, start, step, fill in rows:
        for k in range(count):
            ang = start + step * k  # degrees from horizontal-out, negative = up
            deg = ang if sg > 0 else 180 - ang
            ln = length - k * 12
            s.path(feather(root[0], root[1], ln, width, deg), fill, m[4] if fill is not onyx else "#05060A", 4)
            a = math.radians(deg)
            s.path("M%.1f %.1f L%.1f %.1f" % (root[0], root[1], root[0] + math.cos(a) * ln * 0.85, root[1] + math.sin(a) * ln * 0.85),
                   stroke=m[1] if fill is onyx else m[3], sw=3, extra='opacity="0.8"')


def make_owl(s, t):
    m, g, e = t["metal"], t["gem"], t["enamel"]
    for sg in (-1, 1):
        owl_wing(s, t, sg)
    ring(s, t, gems_at=(0, 60, 120, 180), stud_every=6)
    # Crescent moon and stars above the head.
    s.path("M470 64 A150 150 0 0 0 730 64 A150 100 0 0 1 470 64 Z", metal_fill(s, m, 470, 54, 730, 200), m[4], 5)
    for (x, y, r) in ((420, 60, 16), (780, 60, 16), (480, 20, 10), (720, 20, 10), (330, 130, 9), (870, 130, 9)):
        pts = []
        for k in range(10):
            rr = r if k % 2 == 0 else r * 0.45
            a = math.radians(-90 + 36 * k)
            pts.append((x + rr * math.cos(a), y + rr * math.sin(a)))
        s.path(poly(pts), m[1], m[4], 2)
    # Owl head: ear tufts, facial disc, two amber eyes, a beak.
    y0 = 96
    head = ("M600 {a} C650 {a} 690 {b} 728 {c} C734 {d} 724 {e} 712 {f} C726 {g} 712 {h} 668 {i} C646 {j} 622 {k} 600 {l} "
            "C578 {k} 554 {j} 532 {i} C488 {h} 474 {g} 488 {f} C476 {e} 466 {d} 472 {c} C510 {b} 550 {a} 600 {a} Z").format(
        a=y0 + 52, b=y0 + 30, c=y0 - 6, d=y0 + 50, e=y0 + 94, f=y0 + 124, g=y0 + 166, h=y0 + 212, i=y0 + 230, j=y0 + 240, k=y0 + 246, l=y0 + 250)
    s.path(head, metal_fill(s, m, 466, y0 - 6, 734, y0 + 250), m[4], 7)
    s.path("M600 {0} C656 {0} 696 {1} 696 {2} C696 {3} 652 {4} 600 {5} C548 {4} 504 {3} 504 {2} C504 {1} 544 {0} 600 {0} Z".format(y0 + 74, y0 + 100, y0 + 148, y0 + 200, y0 + 226, y0 + 232),
           s.lin([e[0], e[2]], 0, y0 + 74, 0, y0 + 232), m[4], 4)
    for sg in (-1, 1):
        ex, ey = CX + sg * 48, y0 + 150
        s.add('<circle cx="%g" cy="%g" r="40" fill="%s" stroke="%s" stroke-width="4"/>' % (ex, ey, metal_fill(s, m, ex - 40, ey - 40, ex + 40, ey + 40), m[4]))
        s.add('<circle cx="%g" cy="%g" r="29" fill="%s" stroke="#3A1E00" stroke-width="2"/>' % (ex, ey, s.rad([g[0], g[1], g[2]], ex - 7, ey - 8, 38)))
        s.add('<circle cx="%g" cy="%g" r="12" fill="#0A0A10"/>' % (ex, ey + 2))
        s.add('<circle cx="%g" cy="%g" r="5.5" fill="#FFFFFF"/>' % (ex - 7, ey - 8))
    s.path("M600 {0} L616 {1} L600 {2} L584 {1} Z".format(y0 + 176, y0 + 198, y0 + 228), metal_fill(s, m, 584, y0 + 176, 616, y0 + 228), m[4], 3)
    # Pendant gem below.
    by = BOT + 20
    bezel(s, m, CX, by, 50, 16)
    gem(s, CX, by, 32, g)
    for (x, y, r) in ((CX - 380, 260, 10), (CX + 380, 260, 10), (CX - 160, 40, 8), (CX + 160, 40, 8)):
        sparkle(s, x, y, r)


# --- Frost Dragon ------------------------------------------------------------
def dragon_wing(s, t, sg):
    w, m = t["wing"], t["metal"]
    sx, sy = polar(R_OUT - 20, -90 + sg * 40)
    elbow = (sx + sg * 100, sy - 100)
    fingers = [(0, 230), (22, 262), (44, 262), (66, 222), (88, 172)]
    tips = [(elbow[0] + sg * math.sin(math.radians(a)) * ln, elbow[1] - math.cos(math.radians(a)) * ln * 0.75) for a, ln in fingers]
    mem = s.lin([w[0], w[1], w[2]], elbow[0], elbow[1] - 300, elbow[0] + sg * 380, elbow[1] + 200)
    for i in range(len(tips) - 1):
        a, b = tips[i], tips[i + 1]
        mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        q = (mx + (elbow[0] - mx) * 0.35, my + (elbow[1] - my) * 0.35)
        s.path("M%.1f %.1f L%.1f %.1f Q%.1f %.1f %.1f %.1f Z" % (elbow[0], elbow[1], a[0], a[1], q[0], q[1], b[0], b[1]), mem, w[3], 4)
    last = tips[-1]
    s.path("M%.1f %.1f L%.1f %.1f Q%.1f %.1f %.1f %.1f Z" % (elbow[0], elbow[1], last[0], last[1], sx + sg * 150, sy + 30, sx, sy), mem, w[3], 4)
    bone = metal_fill(s, m, sx - 300, sy - 500, sx + 300, sy + 100)
    for (x0, y0), (x1, y1), wd in [((sx, sy), elbow, 22)] + [(elbow, tp, 11) for tp in tips]:
        s.path("M%.1f %.1f L%.1f %.1f" % (x0, y0, x1, y1), stroke=w[3], sw=wd + 7)
        s.path("M%.1f %.1f L%.1f %.1f" % (x0, y0, x1, y1), stroke=bone, sw=wd)
    for x, y in tips:
        s.path(poly([(x, y - 24), (x + 9, y), (x, y + 8), (x - 9, y)]), m[0], w[3], 3)
    s.add('<circle cx="%.1f" cy="%.1f" r="18" fill="%s" stroke="%s" stroke-width="4"/>' % (elbow[0], elbow[1], m[1], w[3]))
    # The elbow claw.
    s.path(poly([(elbow[0] - sg * 4, elbow[1] - 14), (elbow[0] - sg * 40, elbow[1] - 56), (elbow[0] + sg * 12, elbow[1] - 10)]), m[0], w[3], 3)


def make_dragon(s, t):
    m, g, w = t["metal"], t["gem"], t["wing"]
    for sg in (-1, 1):
        dragon_wing(s, t, sg)
    shard = s.lin([w[0], "#FFFFFF", w[1]], CX - 500, CY - 500, CX + 500, CY + 500)
    for deg in range(0, 360, 15):
        if 70 < deg < 110 or 230 < deg < 310:
            continue
        ln = 64 if deg % 30 == 0 else 40
        a = math.radians(deg)
        ux, uy, px, py = math.cos(a), math.sin(a), -math.sin(a), math.cos(a)
        bx, by = polar(R_OUT - 6, deg)
        s.path(poly([(bx + px * 15, by + py * 15), (bx + ux * ln, by + uy * ln), (bx - px * 15, by - py * 15)]), shard, w[3], 3)
    ring(s, t, gems_at=(0, 45, 135, 180), stud_every=7.5)
    # Dragon head (front-facing), its horns sweeping back.
    hy = 60
    hf = metal_fill(s, m, 470, hy, 730, hy + 260)
    for sg in (-1, 1):
        horn = bez((CX + sg * 56, hy + 70), (CX + sg * 110, hy + 10), (CX + sg * 190, hy - 30), (CX + sg * 260, hy - 20), 20)
        s.path(taper(horn, 22, 3), s.lin([w[0], "#FFFFFF", w[1], w[2]], CX, hy - 40, CX + sg * 260, hy + 80), w[3], 5)
        s.path(poly([(CX + sg * 90, hy + 120), (CX + sg * 190, hy + 140), (CX + sg * 104, hy + 170)]), hf, w[3], 4)
        s.path(poly([(CX + sg * 80, hy + 160), (CX + sg * 160, hy + 196), (CX + sg * 90, hy + 206)]), hf, w[3], 4)
    skull = ("M600 {a} C652 {a} 694 {b} 704 {c} C712 {d} 694 {e} 670 {f} C652 {g} 630 {h} 600 {i} "
             "C570 {h} 548 {g} 530 {f} C506 {e} 488 {d} 496 {c} C506 {b} 548 {a} 600 {a} Z").format(
        a=hy + 30, b=hy + 50, c=hy + 92, d=hy + 130, e=hy + 166, f=hy + 196, g=hy + 220, h=hy + 240, i=hy + 258)
    s.path(skull, hf, w[3], 7)
    s.path("M600 {0} L628 {1} L600 {2} L572 {1} Z".format(hy + 52, hy + 90, hy + 130), s.lin([w[0], w[2]], 0, hy + 52, 0, hy + 130), w[3], 3)
    for sg in (-1, 1):
        ex, ey = CX + sg * 54, hy + 140
        s.path(poly([(ex - sg * 30, ey + 4), (ex + sg * 28, ey - 14), (ex + sg * 22, ey + 16)]), "#0A2A44", w[3], 2)
        s.path(poly([(ex - sg * 21, ey + 4), (ex + sg * 20, ey - 8), (ex + sg * 15, ey + 11)]), s.rad(["#FFFFFF", g[1], g[2]], ex, ey, 26))
    s.path("M556 {0} Q600 {1} 644 {0} L632 {2} Q600 {3} 568 {2} Z".format(hy + 204, hy + 226, hy + 240, hy + 258), s.lin([m[1], m[3]], 0, hy + 204, 0, hy + 258), w[3], 3)
    for sg in (-1, 1):
        s.add('<circle cx="%g" cy="%g" r="5" fill="#0A2A44"/>' % (CX + sg * 16, hy + 222))
        s.path(poly([(CX + sg * 26, hy + 244), (CX + sg * 20, hy + 272), (CX + sg * 14, hy + 246)]), "#FFFFFF", w[3], 2)
    # Bottom: an ice diamond with shards.
    by = BOT + 34
    for sg in (-1, 1):
        for ang, ln in ((24, 120), (52, 96), (80, 74)):
            a = math.radians(ang)
            bx, by2 = CX + sg * 30, by
            tip = (bx + sg * math.cos(a) * ln, by2 + math.sin(a) * ln * 0.6)
            s.path(poly([(bx, by2 - 14), tip, (bx, by2 + 14)]), shard, w[3], 3)
    bezel(s, m, CX, by, 60, 18)
    gem(s, CX, by, 38, g)
    for (x, y, r) in ((CX - 300, 40, 12), (CX + 320, 50, 10), (CX - 520, 520, 9), (CX + 520, 520, 9), (CX, 1170, 10)):
        sparkle(s, x, y, r)


MAKERS = {"deer": make_deer, "owl": make_owl, "dragon": make_dragon}

if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    for fid, t in THEMES.items():
        s = Svg()
        MAKERS[fid](s, t)
        path = os.path.join(OUT_DIR, fid + ".svg")
        with open(path, "w") as f:
            f.write(s.svg())
        print("wrote", path)
