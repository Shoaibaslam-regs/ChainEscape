#!/usr/bin/env python3
"""Snowflake theme: the Glacier arrow, new shape (the Icicle Spear).

An original faceted ice weapon in the theme's icy palette: a long crystal
head, two ice shards swept back as barbs, a hexagonal ice shaft, a glowing
snowflake core where head meets shaft, and three crystal shards as
fletching. Each part is cut as facets (lit on the left, deep on the right).
Points up, 340 x 512 like the other arrow skins.

Writes art_sources/snowflake/glacier_spear.svg. Run:
  python3 art_sources/snowflake/make_glacier_spear.py
"""
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "glacier_spear.svg")
W, H, CX = 340, 512, 170

# Icy palette: frost white to deep glacier blue.
ICE = ["#F4FDFF", "#CFF0FF", "#A6DDF5", "#74C0E8", "#4C9CC6", "#2F72A3"]
EDGE = "#1C4A73"
GLOW = "#BFF3FF"

defs, body = [], []
_n = [0]


def lin(stops, x1, y1, x2, y2):
    _n[0] += 1
    gid = "g%d" % _n[0]
    s = '<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="%g" y1="%g" x2="%g" y2="%g">' % (gid, x1, y1, x2, y2)
    for i, c in enumerate(stops):
        s += '<stop offset="%.3f" stop-color="%s"/>' % (i / max(1, len(stops) - 1), c)
    defs.append(s + "</linearGradient>")
    return "url(#%s)" % gid


def poly(*pts):
    return "M" + " L".join("%g %g" % p for p in pts) + " Z"


def mirror(pts):
    return [(2 * CX - x, y) for x, y in pts]


def facet(pts, fill, opacity=1.0):
    body.append('<path d="%s" fill="%s"%s/>' % (poly(*pts), fill, '' if opacity >= 1 else ' opacity="%g"' % opacity))


def outline(pts, width=14):
    body.append('<path d="%s" fill="%s" stroke="%s" stroke-width="%g" stroke-linejoin="round"/>' % (poly(*pts), EDGE, EDGE, width))


# --- Silhouettes ---------------------------------------------------------
HEAD = [(170, 14), (226, 120), (214, 196), (170, 222), (126, 196), (114, 120)]
BARB_R = [(214, 132), (300, 232), (276, 238), (246, 222), (206, 192)]
BARB_L = mirror(BARB_R)
SHAFT = [(150, 206), (190, 206), (196, 224), (196, 410), (170, 426), (144, 410), (144, 224)]
FLETCH_C = [(170, 404), (190, 450), (170, 500), (150, 450)]
FLETCH_R = [(186, 396), (248, 470), (232, 494), (178, 440)]
FLETCH_L = mirror(FLETCH_R)

# Dark outline under everything (one shape per part, drawn first).
for part in (FLETCH_L, FLETCH_R, FLETCH_C, SHAFT, BARB_L, BARB_R, HEAD):
    outline(part)

# --- Fletching: three crystal shards ------------------------------------
for shard, lit in ((FLETCH_L, True), (FLETCH_R, False)):
    a, b, c, d = shard
    outer, inner = ([ICE[0], ICE[2]], [ICE[3], ICE[4]]) if lit else ([ICE[3], ICE[5]], [ICE[2], ICE[3]])
    facet([a, b, c], lin(outer, a[0], a[1], c[0], c[1]))
    facet([a, c, d], lin(inner, a[0], a[1], c[0], c[1]))
facet([(170, 404), (150, 450), (170, 500)], lin([ICE[0], ICE[2]], 150, 404, 170, 500))
facet([(170, 404), (190, 450), (170, 500)], lin([ICE[3], ICE[5]], 170, 404, 190, 500))

# --- Shaft: a hexagonal ice prism ------------------------------------------
facet([(144, 224), (150, 206), (164, 206), (164, 418), (144, 410)], lin([ICE[1], ICE[2]], 144, 0, 164, 0))
facet([(164, 206), (176, 206), (176, 422), (164, 418)], lin([ICE[0], ICE[1]], 0, 206, 0, 426))
facet([(176, 206), (190, 206), (196, 224), (196, 410), (176, 422)], lin([ICE[3], ICE[5]], 176, 0, 196, 0))
# Frozen bands (frost rings) on the shaft.
for y in (262, 316, 370):
    body.append('<path d="M144 %g L170 %g L196 %g" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round" opacity="0.75"/>' % (y + 6, y, y + 6, ICE[0]))
    body.append('<path d="M144 %g L170 %g L196 %g" fill="none" stroke="%s" stroke-width="1.6" stroke-linecap="round" opacity="0.6"/>' % (y + 10, y + 4, y + 10, ICE[5]))

# --- Barbs: ice shards swept back -----------------------------------------
for barb, lit in ((BARB_L, True), (BARB_R, False)):
    root, tip, back, notch, inner = barb
    ridge = ((root[0] + tip[0]) / 2, (root[1] + tip[1]) / 2)
    top = [root, tip, notch, inner]
    facet([root, tip, inner], lin([ICE[0], ICE[2]] if lit else [ICE[2], ICE[4]], root[0], root[1], tip[0], tip[1]))
    facet([tip, back, notch, inner], lin([ICE[2], ICE[4]] if lit else [ICE[4], ICE[5]], tip[0], tip[1], inner[0], inner[1]))

# --- Head: a long crystal, four facets ----------------------------------
tip, rs, rb, base, lb, ls = HEAD
core = (170, 176)
facet([tip, ls, core], lin([ICE[0], ICE[1], ICE[2]], 120, 40, 170, 176))
facet([tip, core, rs], lin([ICE[2], ICE[3], ICE[4]], 170, 40, 226, 160))
facet([ls, lb, base, core], lin([ICE[1], ICE[3]], 114, 120, 170, 222))
facet([core, base, rb, rs], lin([ICE[4], ICE[5]], 170, 120, 226, 222))
# Facet edges.
body.append('<path d="M170 14 L170 176 M114 120 L170 176 L226 120 M170 176 L170 222" fill="none" stroke="%s" stroke-width="2" opacity="0.55"/>' % ICE[0])

# --- Light ---------------------------------------------------------------
# A long streak down the lit side of the head, one down the shaft.
body.append('<path d="M160 44 L132 118 L140 122 L166 58 Z" fill="#FFFFFF" opacity="0.8"/>')
body.append('<path d="M150 232 L150 392" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" opacity="0.55"/>')
# Snowflake core with a glow.
defs.append('<radialGradient id="glow" cx="170" cy="176" r="46" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.95"/><stop offset="0.35" stop-color="%s" stop-opacity="0.7"/><stop offset="1" stop-color="%s" stop-opacity="0"/></radialGradient>' % (GLOW, GLOW))
body.append('<circle cx="170" cy="176" r="46" fill="url(#glow)"/>')
flake = []
for k in range(6):
    a = math.radians(90 + 60 * k)
    ex, ey = 170 + 19 * math.cos(a), 176 - 19 * math.sin(a)
    flake.append("M170 176 L%.1f %.1f" % (ex, ey))
    # Two little side twigs on each arm.
    mx, my = 170 + 11 * math.cos(a), 176 - 11 * math.sin(a)
    for side in (-1, 1):
        b = a + side * math.radians(42)
        flake.append("M%.1f %.1f L%.1f %.1f" % (mx, my, mx + 7 * math.cos(b), my - 7 * math.sin(b)))
body.append('<path d="%s" fill="none" stroke="#FFFFFF" stroke-width="3.2" stroke-linecap="round"/>' % " ".join(flake))
body.append('<circle cx="170" cy="176" r="4.5" fill="#FFFFFF"/>')


def star4(x, y, r, o=1.0):
    body.append('<path d="M%g %g Q%g %g %g %g Q%g %g %g %g Q%g %g %g %g Q%g %g %g %g Z" fill="#FFFFFF" opacity="%g"/>' % (
        x, y - r, x + r * 0.16, y - r * 0.16, x + r, y, x + r * 0.16, y + r * 0.16, x, y + r,
        x - r * 0.16, y + r * 0.16, x - r, y, x - r * 0.16, y - r * 0.16, x, y - r, o))


star4(146, 70, 13)
star4(282, 226, 8, 0.85)
star4(156, 458, 7, 0.8)

svg = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs>%s</defs>%s</svg>' % (W, H, W, H, "".join(defs), "".join(body))
with open(OUT, "w") as f:
    f.write(svg)
print("wrote", OUT)
