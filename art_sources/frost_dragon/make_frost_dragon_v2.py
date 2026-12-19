#!/usr/bin/env python3
"""Frost Dragon frame v2: original art, drawn in code (no picture traced).

The same idea as the old frame (an ice serpent dragon coiled around an
ornate silver ring), drawn new: a silver ring with scrollwork and two ice
gems; a scaled serpent body riding the ring from the head (top left) over
the top, down the right and under the bottom to a tail curl at the lower
left; feathery fins along its back, two feather wings at the shoulder, a
horned head with a swept crest; frost mist and sparkles.

Writes frost_dragon_v2.svg (512 x 512; avatar hole centre 256, 268, r 128).
"""
import math
import os

W = 512
CX, CY = 256, 268
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "frost_dragon_v2.svg")

INK = "#0F3B57"      # Outline (deep sea blue, not black).
DEEP = "#1F6E9A"
MID = "#3FA6CF"
ICE = "#8EE0F2"
PALE = "#D3F6FC"
WHITE = "#FFFFFF"
SILVER_L = "#F4F8FB"
SILVER = "#C3D2DC"
SILVER_D = "#7E95A6"

defs, out = [], []
_gid = [0]


def gid(prefix):
    _gid[0] += 1
    return "%s%d" % (prefix, _gid[0])


def lin(x1, y1, x2, y2, stops):
    name = gid("l")
    s = '<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f">' % (name, x1, y1, x2, y2)
    for off, col in stops:
        s += '<stop offset="%.2f" stop-color="%s"/>' % (off, col)
    defs.append(s + "</linearGradient>")
    return "url(#%s)" % name


def rad(cx, cy, r, stops):
    name = gid("r")
    s = '<radialGradient id="%s" gradientUnits="userSpaceOnUse" cx="%.1f" cy="%.1f" r="%.1f">' % (name, cx, cy, r)
    for off, col, op in stops:
        s += '<stop offset="%.2f" stop-color="%s" stop-opacity="%.2f"/>' % (off, col, op)
    defs.append(s + "</radialGradient>")
    return "url(#%s)" % name


def P(points):
    return " ".join("%.1f,%.1f" % p for p in points)


def poly(points, fill, stroke=None, width=0, extra=""):
    s = '<polygon points="%s" fill="%s"' % (P(points), fill)
    if stroke:
        s += ' stroke="%s" stroke-width="%.1f" stroke-linejoin="round"' % (stroke, width)
    out.append(s + extra + "/>")


def path(d, fill="none", stroke=None, width=0, extra=""):
    s = '<path d="%s" fill="%s"' % (d, fill)
    if stroke:
        s += ' stroke="%s" stroke-width="%.1f" stroke-linejoin="round" stroke-linecap="round"' % (stroke, width)
    out.append(s + extra + "/>")


def polar(a_deg, r, cx=CX, cy=CY):
    a = math.radians(a_deg)
    return (cx + r * math.cos(a), cy + r * math.sin(a))


def smooth(points, closed=True):
    """Catmull-Rom through the points, as a cubic path."""
    n = len(points)
    d = "M%.1f %.1f" % points[0]
    rng = range(n) if closed else range(n - 1)
    for i in rng:
        p0 = points[(i - 1) % n] if closed or i > 0 else points[0]
        p1 = points[i]
        p2 = points[(i + 1) % n]
        p3 = points[(i + 2) % n] if closed or i + 2 < n else points[-1]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        d += " C%.1f %.1f %.1f %.1f %.1f %.1f" % (c1 + c2 + p2)
    return d + (" Z" if closed else "")


# ---------------------------------------------------------------------------
# The dragon's spine: from the neck (top left) clockwise around the ring
# and then curling off at the lower left into the tail.
ARC_END = 0.8
A_END = 126.0


def _arc(u):
    a = -136 + u * (A_END + 136)
    r = 176 + 12 * math.sin(u * math.pi)
    return a, r


def spine(t):
    """t 0..1 -> (point, outward normal, half width)."""
    hw = 22 * (1 - t) ** 0.8 + 3
    if t <= ARC_END:
        a, r = _arc(t / ARC_END)
        return polar(a, r), (math.cos(math.radians(a)), math.sin(math.radians(a))), hw
    # Tail curl: leaves the ring smoothly (same direction) and winds
    # outward-and-in to a tight spiral at the lower left.
    a, r = _arc(1.0)
    end = polar(a, r)
    out_n = (math.cos(math.radians(a)), math.sin(math.radians(a)))
    r0 = 46.0
    c = (end[0] + out_n[0] * r0, end[1] + out_n[1] * r0)
    phi0 = math.atan2(end[1] - c[1], end[0] - c[0])
    u = (t - ARC_END) / (1 - ARC_END)
    # Travel direction on the ring (clockwise in screen = increasing angle)
    # is the tangent; turning around c the same way means decreasing phi.
    phi = phi0 - u * math.radians(400)
    rr = r0 * (1 - 0.62 * u)
    p = (c[0] + rr * math.cos(phi), c[1] + rr * math.sin(phi))
    # Outward normal of the body = away from the curl centre is the inner
    # side here; keep the ring's sense: point toward the centre c.
    n = (-math.cos(phi), -math.sin(phi))
    return p, n, hw


N = 160
L, R = [], []
for i in range(N + 1):
    p, n, hw = spine(i / N)
    L.append((p[0] + n[0] * hw, p[1] + n[1] * hw))
    R.append((p[0] - n[0] * hw, p[1] - n[1] * hw))

# --- Frost mist and the outer glow -----------------------------------------
out.append('<circle cx="%d" cy="%d" r="236" fill="%s"/>' % (CX, CY, rad(CX, CY, 236, [(0.55, ICE, 0), (0.7, ICE, 0.32), (1, ICE, 0)])))
for x, y, r, op in [(150, 470, 34, 0.3), (430, 330, 34, 0.25), (380, 450, 36, 0.3), (60, 290, 26, 0.22), (300, 486, 28, 0.25)]:
    out.append('<circle cx="%d" cy="%d" r="%d" fill="%s"/>' % (x, y, r, rad(x, y, r, [(0, WHITE, op), (1, WHITE, 0)])))

# --- Wings: two feather wings at the shoulder (top right), behind all -----
def feather_wing(root, angles, lengths, width, back=False):
    for ang, length in zip(angles, lengths):
        a = math.radians(ang)
        tip = (root[0] + length * math.cos(a), root[1] + length * math.sin(a))
        # A gently curved blade: bows to one side.
        nx, ny = -math.sin(a), math.cos(a)
        m1 = (root[0] + 0.45 * length * math.cos(a) + nx * width, root[1] + 0.45 * length * math.sin(a) + ny * width)
        m2 = (root[0] + 0.55 * length * math.cos(a) - nx * width * 0.6, root[1] + 0.55 * length * math.sin(a) - ny * width * 0.6)
        d = "M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z" % (root + m1 + tip + m2 + root)
        g = lin(root[0], root[1], tip[0], tip[1], [(0, DEEP if back else MID), (0.55, ICE if back else PALE), (1, WHITE)])
        path(d, g, INK, 2.6)
        # The quill.
        path("M%.1f %.1f Q%.1f %.1f %.1f %.1f" % (root + ((root[0] + tip[0]) / 2 + nx * width * 0.25, (root[1] + tip[1]) / 2 + ny * width * 0.25) + tip), "none", WHITE, 1.6, ' opacity="0.7"')


feather_wing((330, 76), [-104, -88, -72, -56], [54, 64, 66, 60], 9, back=True)
feather_wing((366, 88), [-58, -40, -22, -4, 14], [88, 100, 98, 86, 68], 13)

# --- Ring: ornate silver with scrollwork -----------------------------------
R_IN, R_OUT = 130, 152
ring_g = lin(120, 120, 400, 420, [(0, SILVER_L), (0.45, SILVER), (0.75, SILVER_L), (1, SILVER_D)])
out.append('<circle cx="%d" cy="%d" r="%.1f" fill="none" stroke="%s" stroke-width="%.1f"/>' % (CX, CY, (R_IN + R_OUT) / 2, ring_g, R_OUT - R_IN))
for r, w, col, op in [(R_OUT, 4, INK, 1), (R_IN, 4, INK, 1), (R_OUT - 5, 1.6, WHITE, 0.9), (R_IN + 5, 1.6, WHITE, 0.9)]:
    out.append('<circle cx="%d" cy="%d" r="%.1f" fill="none" stroke="%s" stroke-width="%.1f" opacity="%.2f"/>' % (CX, CY, r, col, w, op))
# Scrollwork: S-curls between the edges, all the way round.
SC = 36
for i in range(SC):
    a0 = 360.0 / SC * i
    a1 = a0 + 360.0 / SC
    p0 = polar(a0, R_IN + 7)
    p1 = polar(a0 + (a1 - a0) * 0.5, R_OUT - 7)
    p2 = polar(a1, R_IN + 7)
    c1 = polar(a0 + 2, R_OUT - 4)
    c2 = polar(a1 - 2, R_OUT - 4)
    path("M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f" % (p0 + c1 + p1 + c2 + p2), "none", SILVER_D, 2.2)
    dot = polar(a0 + (a1 - a0) * 0.5, R_IN + 9)
    out.append('<circle cx="%.1f" cy="%.1f" r="1.8" fill="%s"/>' % (dot + (ICE,)))


def ice_gem(cx, cy, r, point_out_deg):
    # Pointed silver setting: a diamond behind the gem.
    a = math.radians(point_out_deg)
    nx, ny = math.cos(a), math.sin(a)
    tx, ty = -ny, nx
    setting = [(cx + nx * r * 2.1, cy + ny * r * 2.1), (cx + tx * r * 1.45, cy + ty * r * 1.45),
               (cx - nx * r * 1.6, cy - ny * r * 1.6), (cx - tx * r * 1.45, cy - ty * r * 1.45)]
    poly(setting, lin(cx - r, cy - r, cx + r, cy + r, [(0, SILVER_L), (1, SILVER_D)]), INK, 3)
    out.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s" stroke="%s" stroke-width="3"/>' % (cx, cy, r * 1.12, SILVER_L, INK))
    pts = [(cx + r * math.cos(math.radians(k * 45 + 22.5)), cy + r * math.sin(math.radians(k * 45 + 22.5))) for k in range(8)]
    poly(pts, rad(cx - r * 0.3, cy - r * 0.3, r * 1.4, [(0, WHITE, 1), (0.35, ICE, 1), (1, DEEP, 1)]), INK, 2)
    poly([(cx, cy), pts[5], pts[6]], WHITE, None, 0, ' opacity="0.75"')
    poly([(cx, cy), pts[1], pts[2]], DEEP, None, 0, ' opacity="0.35"')
    out.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % (cx - r * 0.35, cy - r * 0.4, r * 0.2, WHITE))


ice_gem(*polar(180, (R_IN + R_OUT) / 2), 12, 180)
ice_gem(*polar(90, (R_IN + R_OUT) / 2), 14, 90)

# --- Dorsal fins: feathery blades on the body's outer edge -----------------
for i in range(6, int(N * 0.86), 5):
    t = i / N
    p, n, hw = spine(t)
    base = (p[0] + n[0] * (hw - 3), p[1] + n[1] * (hw - 3))
    tx, ty = n[1], -n[0]          # Along the body, toward the tail is +.
    length = 16 + 20 * math.sin(math.pi * min(t / 0.75, 1.0)) * (1 - 0.4 * t)
    sweep = 0.75
    tip = (base[0] + n[0] * length * 0.75 - tx * length * sweep, base[1] + n[1] * length * 0.75 - ty * length * sweep)
    side = (base[0] - tx * 10, base[1] - ty * 10)
    ctrl = (base[0] + n[0] * length * 0.7, base[1] + n[1] * length * 0.7)
    d = "M%.1f %.1f Q%.1f %.1f %.1f %.1f L%.1f %.1f Z" % (base + ctrl + tip + side)
    path(d, lin(base[0], base[1], tip[0], tip[1], [(0, MID), (0.6, ICE), (1, WHITE)]), INK, 2.2)

# --- Body ---------------------------------------------------------------------
body = L + list(reversed(R))
path(smooth(body[::2]), lin(130, 90, 380, 470, [(0, PALE), (0.4, ICE), (0.8, MID), (1, DEEP)]), INK, 4.5)
# Belly: the inner third, pale plates with cross bands.
belly = []
for i in range(N + 1):
    p, n, hw = spine(i / N)
    belly.append((p[0] - n[0] * hw * 0.2, p[1] - n[1] * hw * 0.2))
path(smooth((belly + list(reversed(R)))[::2]), PALE, None, 0, ' opacity="0.9"')
for i in range(3, N - 2, 3):
    p, n, hw = spine(i / N)
    a = (p[0] - n[0] * hw * 0.2, p[1] - n[1] * hw * 0.2)
    b = (p[0] - n[0] * (hw - 1.5), p[1] - n[1] * (hw - 1.5))
    path("M%.1f %.1f L%.1f %.1f" % (a + b), "none", MID, 1.4, ' opacity="0.7"')
# Scales: rows of small arcs on the back.
for row, frac in enumerate([0.85, 0.55, 0.25]):
    for i in range(2 + row, N - 4, 3):
        t = i / N
        p, n, hw = spine(t)
        if hw < 7:
            continue
        c = (p[0] + n[0] * hw * frac, p[1] + n[1] * hw * frac)
        tx, ty = n[1], -n[0]
        s = max(hw * 0.2, 2.2)
        a = (c[0] - n[0] * s, c[1] - n[1] * s)
        b = (c[0] + n[0] * s, c[1] + n[1] * s)
        ctl = (c[0] + tx * s * 1.6, c[1] + ty * s * 1.6)
        path("M%.1f %.1f Q%.1f %.1f %.1f %.1f" % (a + ctl + b), "none", DEEP, 1.3, ' opacity="0.55"')
# A light streak along the back.
streak = []
for i in range(4, int(N * 0.8)):
    p, n, hw = spine(i / N)
    streak.append((p[0] + n[0] * hw * 0.62, p[1] + n[1] * hw * 0.62))
path(smooth(streak[::3], closed=False), "none", WHITE, 2.4, ' opacity="0.65"')
# Tail tip: a small ice blade.
p, n, hw = spine(1.0)
p2, _, _ = spine(0.985)
dx, dy = p[0] - p2[0], p[1] - p2[1]
k = math.hypot(dx, dy) or 1
dx, dy = dx / k, dy / k
poly([(p[0] - dy * 9, p[1] + dx * 9), (p[0] + dx * 24, p[1] + dy * 24), (p[0] + dy * 9, p[1] - dx * 9)], lin(p[0], p[1], p[0] + dx * 24, p[1] + dy * 24, [(0, ICE), (1, WHITE)]), INK, 2.5)

# --- Head (top left, looking down-left) --------------------------------------
HX, HY = 128, 112
out.append('<g transform="translate(%d %d) rotate(-14)">' % (HX, HY))
# Swept crest: long spikes streaming back (to the right).
for k, (ang, ln) in enumerate([(-40, 74), (-28, 86), (-16, 80), (-4, 66), (8, 50)]):
    a = math.radians(ang)
    root = (18 + 6 * k, -12 + 3 * k)
    tip = (root[0] + ln * math.cos(a), root[1] + ln * math.sin(a))
    nx, ny = -math.sin(a), math.cos(a)
    d = "M%.1f %.1f Q%.1f %.1f %.1f %.1f L%.1f %.1f Z" % (root + (root[0] + ln * 0.5 * math.cos(a) - nx * 9, root[1] + ln * 0.5 * math.sin(a) - ny * 9) + tip + (root[0] + nx * 8, root[1] + ny * 8))
    path(d, lin(root[0], root[1], tip[0], tip[1], [(0, MID), (0.6, ICE), (1, WHITE)]), INK, 2.4)
# Horns: two swept-back silver horns.
path("M10 -14 C30 -40 62 -52 92 -50 C66 -42 44 -30 24 -6 Z", lin(10, -14, 92, -50, [(0, SILVER), (1, SILVER_L)]), INK, 3)
path("M2 -6 C18 -26 40 -36 62 -36 C44 -26 30 -16 16 0 Z", lin(2, -6, 62, -36, [(0, SILVER_D), (1, SILVER)]), INK, 3)
# Head: long snout pointing left, brow, cheek.
head = "M-62 6 C-60 -6 -44 -14 -26 -18 C-8 -22 12 -26 30 -18 C44 -12 50 2 44 14 C36 26 14 28 -6 24 C-26 20 -46 18 -62 6 Z"
path(head, lin(-60, -20, 40, 28, [(0, WHITE), (0.45, PALE), (1, ICE)]), INK, 4)
# Jaw, slightly open, with ice teeth.
path("M-56 12 C-40 22 -16 28 8 28 C22 28 30 24 34 20 C24 34 2 40 -18 38 C-36 36 -50 26 -56 12 Z", lin(-50, 14, 30, 38, [(0, ICE), (1, MID)]), INK, 3.5)
for x in (-44, -34, -24, -14):
    poly([(x, 15 + (x + 44) * 0.18), (x + 4, 23 + (x + 44) * 0.18), (x + 8, 16 + (x + 44) * 0.18)], WHITE, INK, 1.3)
# Facets and brow ridge.
path("M-40 -10 C-20 -18 4 -22 22 -16 C6 -12 -18 -6 -40 -2 Z", WHITE, None, 0, ' opacity="0.8"')
path("M-10 -16 C6 -26 22 -26 34 -16", "none", INK, 3.5)
# Whisker barbels trailing from the snout.
path("M-58 10 C-74 22 -78 40 -66 54", "none", PALE, 3)
path("M-58 10 C-74 22 -78 40 -66 54", "none", INK, 1)
# Nostril and eye (the animation adds a breathing glow).
out.append('<ellipse cx="-52" cy="2" rx="4" ry="2.4" fill="%s"/>' % INK)
out.append('<ellipse cx="8" cy="-8" rx="10" ry="6" fill="%s" stroke="%s" stroke-width="3"/>' % (rad(8, -8, 11, [(0, WHITE, 1), (0.45, ICE, 1), (1, MID, 1)]), INK))
out.append('<ellipse cx="9" cy="-8" rx="2" ry="4.6" fill="%s"/>' % INK)
out.append('<circle cx="5.5" cy="-10.5" r="1.8" fill="%s"/>' % WHITE)
out.append("</g>")
# Frost breath drifting from the mouth.
path("M70 150 C54 160 52 178 66 184 C78 189 86 176 76 170", "none", WHITE, 3, ' opacity="0.8"')
path("M56 196 C46 204 48 216 58 216", "none", WHITE, 2.4, ' opacity="0.6"')

# --- Snowflakes and sparkles ---------------------------------------------------
def sparkle(x, y, r):
    s = r * 0.2
    poly([(x, y - r), (x + s, y - s), (x + r, y), (x + s, y + s), (x, y + r), (x - s, y + s), (x - r, y), (x - s, y - s)], WHITE)


def flake(x, y, r):
    for k in range(3):
        a = math.radians(k * 60)
        path("M%.1f %.1f L%.1f %.1f" % (x - r * math.cos(a), y - r * math.sin(a), x + r * math.cos(a), y + r * math.sin(a)), "none", WHITE, 1.8)
    out.append('<circle cx="%.1f" cy="%.1f" r="1.6" fill="%s"/>' % (x, y, WHITE))


for x, y, r in [(452, 150, 9), (472, 360, 7), (40, 250, 7), (300, 500, 6), (210, 40, 6), (440, 470, 8)]:
    sparkle(x, y, r)
for x, y, r in [(70, 60, 8), (480, 230, 7), (36, 440, 8), (250, 486, 6), (400, 40, 6)]:
    flake(x, y, r)

svg = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs>%s</defs>%s</svg>' % (W, W, W, W, "".join(defs), "".join(out))
with open(OUT, "w") as f:
    f.write(svg)
print("wrote", OUT)
