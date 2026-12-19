"""The Snowflake theme's gem: a crisp, faceted ice crystal (vector, so it
stays sharp at any size). Run from the project folder:
python3 art_sources/snowflake/make_snowflake.py"""

LIGHT, MID, DARK, DEEP = "#FFFFFF", "#BDE9FB", "#6FC0E8", "#2F86BC"
EDGE = "#1D5F8C"


def pts(points):
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in points)


def poly(points, fill, stroke=None, width=0, opacity=1.0):
    s = f' stroke="{stroke}" stroke-width="{width}" stroke-linejoin="round"' if stroke else ""
    o = f' fill-opacity="{opacity}"' if opacity < 1 else ""
    return f'<polygon points="{pts(points)}" fill="{fill}"{o}{s}/>'


def bar(r0, r1, w):
    """A cut-ice rod pointing up (-y): a lit left face, a shaded right face."""
    top, low = -r1, -r0
    outline = [(0, top), (w, top + w * 1.3), (w, low), (0, low + w * 0.5), (-w, low), (-w, top + w * 1.3)]
    left = [(0, top), (-w, top + w * 1.3), (-w, low), (0, low + w * 0.5)]
    right = [(0, top), (w, top + w * 1.3), (w, low), (0, low + w * 0.5)]
    shine = [(-w * 0.55, top + w * 1.6), (-w * 0.2, top + w * 1.2), (-w * 0.2, low - w * 0.2), (-w * 0.55, low - w * 0.1)]
    return (poly(outline, DEEP, EDGE, 5) + poly(left, "url(#lit)") + poly(right, "url(#shade)")
            + poly(shine, LIGHT, opacity=0.85))


def diamond(cy, h, d):
    """A faceted diamond tip centred at (0, cy)."""
    t, b, l, r, c = (0, cy - h), (0, cy + h), (-d, cy), (d, cy), (0, cy)
    out = poly([t, r, b, l], DEEP, EDGE, 5)
    out += poly([t, c, l], LIGHT) + poly([t, r, c], MID) + poly([l, c, b], DARK) + poly([c, r, b], DEEP)
    k = 0.42
    out += poly([(0, cy - h * k), (d * k, cy), (0, cy + h * k), (-d * k, cy)], LIGHT, opacity=0.55)
    return out


def branch(at, angle, length, w):
    """A side branch leaving the arm at radius [at], with a small tip."""
    return (f'<g transform="translate(0 {-at}) rotate({angle})">'
            + bar(0, length, w) + diamond(-length - w * 0.6, w * 1.9, w * 1.25) + "</g>")


arm = (branch(112, -52, 78, 11) + branch(112, 52, 78, 11)
       + branch(172, -50, 44, 8) + branch(172, 50, 44, 8)
       + bar(30, 206, 17) + diamond(-222, 34, 25))

hexagon = []
import math
for k in range(6):
    a = math.radians(-90 + 60 * k)
    hexagon.append((50 * math.cos(a), 50 * math.sin(a)))
core = poly(hexagon, DEEP, EDGE, 5)
shades = [LIGHT, MID, DARK, DEEP, DARK, MID]
for k in range(6):
    core += poly([(0, 0), hexagon[k], hexagon[(k + 1) % 6]], shades[k])
core += poly([(x * 0.45, y * 0.45) for x, y in hexagon], LIGHT, opacity=0.6)

svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="-256 -256 512 512"><defs>
<linearGradient id="lit" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{MID}"/><stop offset="1" stop-color="{LIGHT}"/></linearGradient>
<linearGradient id="shade" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{DARK}"/><stop offset="1" stop-color="{DEEP}"/></linearGradient>
<radialGradient id="glow"><stop offset="0" stop-color="#E8FAFF" stop-opacity=".9"/><stop offset=".55" stop-color="#9ED8F5" stop-opacity=".35"/><stop offset="1" stop-color="#9ED8F5" stop-opacity="0"/></radialGradient>
</defs><circle r="120" fill="url(#glow)"/>
{"".join(f'<g transform="rotate({60 * k})">{arm}</g>' for k in range(6))}
{core}</svg>
'''
open("assets/icons/themes/snowflake.svg", "w").write(svg)
