#!/usr/bin/env python3
"""Frost Dragon frame: original art, drawn in code (no reference picture).

A faceted ice-crystal ring with a geometric dragon of overlapping ice
plates coiled around its right side: the head rests on top of the ring
facing left, two fans of ice shards for wings, the tail curling off the
ring's lower left. Writes frost_dragon.svg (512 x 512, the avatar hole in
the middle: centre 256, 262, radius about 140).
"""
import math
import os

W = 512
CX, CY = 256, 262
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "frost_dragon.svg")

# Ice palette: no purple, no pink.
DEEP = "#0E3A5C"
NAVY = "#14507A"
MID = "#2C8BC4"
ICE = "#7FD3F5"
PALE = "#CFF3FF"
WHITE = "#FFFFFF"
SILVER = "#DCEAF2"
STEEL = "#7F9CB0"


def pt(angle_deg, radius, cx=CX, cy=CY):
    a = math.radians(angle_deg)
    return (cx + radius * math.cos(a), cy + radius * math.sin(a))


def poly(points, fill, stroke=None, width=0, extra=""):
    d = " ".join("%.1f,%.1f" % p for p in points)
    s = '<polygon points="%s" fill="%s"' % (d, fill)
    if stroke:
        s += ' stroke="%s" stroke-width="%.1f" stroke-linejoin="round"' % (stroke, width)
    return s + extra + "/>"


def path(d, fill, stroke=None, width=0, extra=""):
    s = '<path d="%s" fill="%s"' % (d, fill)
    if stroke:
        s += ' stroke="%s" stroke-width="%.1f" stroke-linejoin="round" stroke-linecap="round"' % (stroke, width)
    return s + extra + "/>"


out = []
defs = []


def lin(name, x1, y1, x2, y2, stops):
    s = '<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f">' % (name, x1, y1, x2, y2)
    for off, col in stops:
        s += '<stop offset="%.2f" stop-color="%s"/>' % (off, col)
    defs.append(s + "</linearGradient>")
    return "url(#%s)" % name


def rad(name, cx, cy, r, stops):
    s = '<radialGradient id="%s" gradientUnits="userSpaceOnUse" cx="%.1f" cy="%.1f" r="%.1f">' % (name, cx, cy, r)
    for off, col, op in stops:
        s += '<stop offset="%.2f" stop-color="%s" stop-opacity="%.2f"/>' % (off, col, op)
    defs.append(s + "</radialGradient>")
    return "url(#%s)" % name


# --- Soft frost glow behind everything -------------------------------------
out.append('<circle cx="%d" cy="%d" r="215" fill="%s"/>' % (CX, CY, rad("halo", CX, CY, 215, [(0.62, ICE, 0.0), (0.72, ICE, 0.35), (1.0, ICE, 0.0)])))

# --- Ice shard clusters poking out of the ring -----------------------------
def shard(angle, base_r, length, half_width, light=True):
    tip = pt(angle, base_r + length)
    l = pt(angle - half_width, base_r)
    r = pt(angle + half_width, base_r)
    mid = pt(angle, base_r + length * 0.35)
    g = lin("sh%d" % len(defs), l[0], l[1], tip[0], tip[1], [(0, MID), (0.6, ICE), (1, WHITE)])
    out.append(poly([l, tip, r], g, DEEP, 3))
    # The lit facet.
    out.append(poly([l, tip, mid], PALE if light else ICE, None, 0, ' opacity="0.75"'))


for angle, length, hw in [(150, 46, 5), (162, 62, 6), (174, 40, 4), (188, 54, 5), (122, 38, 4), (135, 30, 4),
                          (24, 34, 4), (36, 50, 5), (48, 30, 4), (60, 42, 4), (72, 26, 3)]:
    shard(angle, 168, length, hw)

# --- The ring: faceted crystal band ----------------------------------------
R_IN, R_OUT = 142, 172
facets = 28
for i in range(facets):
    a0 = 360.0 / facets * i - 90
    a1 = a0 + 360.0 / facets
    am = (a0 + a1) / 2
    inner0, inner1 = pt(a0, R_IN), pt(a1, R_IN)
    outer0, outer1 = pt(a0, R_OUT), pt(a1, R_OUT)
    ridge = pt(am, (R_IN + R_OUT) / 2 + 2)
    # Light from the top left: facets facing it are pale.
    lit = 0.5 + 0.5 * math.cos(math.radians(am - 225))
    top = PALE if lit > 0.6 else (ICE if lit > 0.3 else MID)
    low = ICE if lit > 0.6 else (MID if lit > 0.3 else NAVY)
    out.append(poly([outer0, outer1, ridge], top))
    out.append(poly([inner0, inner1, ridge], low))
    out.append(poly([outer0, ridge, inner0], top if i % 2 else low, None, 0, ' opacity="0.55"'))
out.append('<circle cx="%d" cy="%d" r="%d" fill="none" stroke="%s" stroke-width="5"/>' % (CX, CY, R_OUT, DEEP))
out.append('<circle cx="%d" cy="%d" r="%d" fill="none" stroke="%s" stroke-width="5"/>' % (CX, CY, R_IN, DEEP))
out.append('<circle cx="%d" cy="%d" r="%d" fill="none" stroke="%s" stroke-width="2" opacity="0.8"/>' % (CX, CY, R_IN + 5, WHITE))
out.append('<circle cx="%d" cy="%d" r="%d" fill="none" stroke="%s" stroke-width="2" opacity="0.5"/>' % (CX, CY, R_OUT - 4, WHITE))

# Silver studs: four crystal gems on the ring.
def gem(cx, cy, r):
    out.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s" stroke="%s" stroke-width="4"/>' % (cx, cy, r + 5, SILVER, DEEP))
    pts = [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in range(-90, 270, 45)]
    out.append(poly(pts, lin("gm%d" % len(defs), cx - r, cy - r, cx + r, cy + r, [(0, WHITE), (0.4, ICE), (1, MID)]), DEEP, 2.5))
    out.append(poly([(cx, cy - r), (cx - r * 0.7, cy - r * 0.7), (cx, cy)], WHITE, None, 0, ' opacity="0.8"'))
    out.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % (cx - r * 0.3, cy - r * 0.35, r * 0.22, WHITE))


gem(*pt(180, 157), 13)
gem(*pt(90, 157), 15)

# --- The dragon's body: ice plates along an arc ------------------------------
# Centreline: from the neck (top, -70 deg) clockwise down the right side
# and under the ring to the tail (about 150 deg), riding the ring's edge.
def centre(t):
    a = -70 + t * 205
    r = 176 + 10 * math.sin(t * math.pi * 1.1)
    return pt(a, r), a


def half_width(t):
    return 25 * (1 - t) ** 0.8 + 4


N = 80
left, right = [], []
for i in range(N + 1):
    t = i / N
    (x, y), a = centre(t)
    nx, ny = math.cos(math.radians(a)), math.sin(math.radians(a))
    hw = half_width(t)
    left.append((x + nx * hw, y + ny * hw))
    right.append((x - nx * hw, y - ny * hw))

# Dorsal spikes on the outer edge.
for i in range(3, N - 6, 5):
    t = i / N
    (x, y), a = centre(t)
    hw = half_width(t)
    base0 = pt(a - 3.2, math.hypot(x - CX, y - CY) + hw - 2)
    base1 = pt(a + 3.2, math.hypot(x - CX, y - CY) + hw - 2)
    tip = pt(a - 4, math.hypot(x - CX, y - CY) + hw + 6 + 14 * (1 - t))
    out.append(poly([base0, tip, base1], lin("sp%d" % i, base0[0], base0[1], tip[0], tip[1], [(0, MID), (1, WHITE)]), DEEP, 2.5))

body = left + list(reversed(right))
out.append(poly(body, lin("body", 300, 80, 330, 440, [(0, PALE), (0.45, ICE), (1, MID)]), DEEP, 5))
# Belly band (inner edge): pale plates.
belly = []
for i in range(N + 1):
    t = i / N
    (x, y), a = centre(t)
    nx, ny = math.cos(math.radians(a)), math.sin(math.radians(a))
    hw = half_width(t)
    belly.append((x - nx * hw * 0.35, y - ny * hw * 0.35))
out.append(poly(belly + list(reversed(right)), PALE, None, 0, ' opacity="0.85"'))
# Plate chevrons across the back.
for i in range(4, N - 2, 4):
    t = i / N
    (x, y), a = centre(t)
    nx, ny = math.cos(math.radians(a)), math.sin(math.radians(a))
    tx, ty = -ny, nx
    hw = half_width(t)
    p0 = (x + nx * hw * 0.9 - tx * 4, y + ny * hw * 0.9 - ty * 4)
    p1 = (x - nx * hw * 0.25 + tx * 6, y - ny * hw * 0.25 + ty * 6)
    out.append('<polyline points="%.1f,%.1f %.1f,%.1f" fill="none" stroke="%s" stroke-width="2.5" stroke-linecap="round" opacity="0.7"/>' % (p0[0], p0[1], p1[0], p1[1], NAVY))
# Tail fin: an ice blade at the tip.
(tx_, ty_), ta = centre(1.0)
fin = [pt(ta - 2, 170), pt(ta + 16, 206), pt(ta + 7, 176), pt(ta + 20, 168), pt(ta + 3, 160)]
out.append(poly(fin, lin("fin", fin[0][0], fin[0][1], fin[1][0], fin[1][1], [(0, ICE), (1, WHITE)]), DEEP, 3.5))

# --- Wings: two fans of ice shards behind the head ------------------------
HX, HY = 262, 92   # The head's centre (top of the ring).


def wing(cx, cy, angles, length0, step, mirror):
    # Each feather is a wide crystal blade (a kite): root, two shoulders
    # partway out, a sharp tip; the lit half is pale.
    for k, ang in enumerate(angles):
        L = length0 - k * step
        a = math.radians(ang)
        tip = (cx + L * math.cos(a), cy + L * math.sin(a))
        sL = (cx + 0.5 * L * math.cos(a - 0.2), cy + 0.5 * L * math.sin(a - 0.2))
        sR = (cx + 0.5 * L * math.cos(a + 0.2), cy + 0.5 * L * math.sin(a + 0.2))
        g = lin("w%d" % len(defs), cx, cy, tip[0], tip[1], [(0, MID), (0.5, ICE), (1, WHITE)])
        out.append(poly([(cx, cy), sL, tip, sR], g, DEEP, 3.5))
        lit = sL if not mirror else sR
        out.append(poly([(cx, cy), lit, tip], PALE, None, 0, ' opacity="0.7"'))
        out.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="2" opacity="0.6"/>' % (cx, cy, tip[0], tip[1], NAVY))


# Far wing up-left behind the head, near wing sweeping up-right.
wing(300, 100, [-158, -138, -118], 96, 12, False)
wing(334, 108, [-78, -54, -30, -6], 104, 10, True)

# --- Head: a faceted wedge facing left ---------------------------------------
out.append('<g transform="translate(262 100) scale(1.28) translate(-262 -100)">')
# Horns (behind the head).
out.append(poly([(268, 70), (318, 22), (296, 74)], lin("hornA", 268, 70, 318, 22, [(0, SILVER), (1, WHITE)]), DEEP, 3.5))
out.append(poly([(282, 80), (346, 46), (304, 88)], lin("hornB", 282, 80, 346, 46, [(0, STEEL), (1, SILVER)]), DEEP, 3.5))
# Neck joining the body.
out.append(poly([(270, 112), (312, 74), (326, 92), (318, 118), (292, 126)], lin("neck", 280, 80, 310, 125, [(0, PALE), (1, ICE)]), DEEP, 4))
head = [(178, 104), (196, 88), (236, 74), (282, 70), (306, 86), (304, 110), (276, 124), (232, 122), (198, 118)]
out.append(poly(head, lin("head", 190, 70, 290, 125, [(0, WHITE), (0.45, PALE), (1, ICE)]), DEEP, 5))
# Facets on the head.
out.append(poly([(196, 88), (236, 74), (240, 98), (206, 102)], WHITE, None, 0, ' opacity="0.75"'))
out.append(poly([(240, 98), (282, 70), (306, 86), (276, 104)], PALE, None, 0, ' opacity="0.8"'))
out.append(poly([(198, 118), (232, 122), (276, 124), (276, 104), (240, 98), (206, 102)], ICE, None, 0, ' opacity="0.6"'))
# Lower jaw with a row of small ice teeth.
out.append(poly([(184, 112), (232, 122), (270, 126), (240, 134), (200, 128)], lin("jaw", 190, 112, 260, 134, [(0, ICE), (1, MID)]), DEEP, 4))
for x in (200, 214, 228):
    out.append(poly([(x, 120), (x + 6, 129), (x + 10, 121)], WHITE, DEEP, 1.5))
# Nostril and brow ridge.
out.append('<ellipse cx="190" cy="99" rx="4" ry="2.5" fill="%s"/>' % DEEP)
out.append(path("M226 86 L262 78 L274 84", "none", DEEP, 4))
# The eye: glowing ice (the animation adds a breathing glow here).
out.append('<ellipse cx="252" cy="93" rx="11" ry="6.5" fill="%s" stroke="%s" stroke-width="3"/>' % (rad("eye", 252, 93, 12, [(0, WHITE, 1), (0.5, ICE, 1), (1, MID, 1)]), DEEP))
out.append('<ellipse cx="253" cy="93" rx="2.2" ry="5" fill="%s"/>' % DEEP)
out.append('<circle cx="249" cy="90.5" r="1.8" fill="%s"/>' % WHITE)
# Frost breath curl off the snout.
out.append(path("M176 108 C160 104 150 116 158 124 C164 130 174 122 168 116", "none", WHITE, 3.5, ' opacity="0.85"'))
out.append("</g>")

# --- Sparkles -----------------------------------------------------------------
def sparkle(x, y, r):
    s = r * 0.22
    pts = [(x, y - r), (x + s, y - s), (x + r, y), (x + s, y + s), (x, y + r), (x - s, y + s), (x - r, y), (x - s, y - s)]
    out.append(poly(pts, WHITE))


for x, y, r in [(92, 120, 10), (430, 150, 8), (70, 330, 7), (445, 380, 11), (150, 452, 8), (378, 470, 6), (120, 60, 6)]:
    sparkle(x, y, r)

svg = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs>%s</defs>%s</svg>' % (W, W, W, W, "".join(defs), "".join(out))
with open(OUT, "w") as f:
    f.write(svg)
print("wrote", OUT)
