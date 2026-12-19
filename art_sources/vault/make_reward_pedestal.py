#!/usr/bin/env python3
"""The Rewards showcase pedestal: a round 3D dais in the Vault chest's style
(purple velvet, polished gold rims and rivets, gold chain links, red corner
gems and the chest's teal gem lock on the front).

Writes reward_pedestal.svg (300 x 132).
"""
import math
import os

W, H = 300, 132
CX = 150
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "reward_pedestal.svg")

defs, out = [], []


def lg(name, x1, y1, x2, y2, stops):
    s = '<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f">' % (name, x1, y1, x2, y2)
    for off, col, *op in stops:
        s += '<stop offset="%.3f" stop-color="%s" stop-opacity="%.2f"/>' % (off, col, op[0] if op else 1)
    defs.append(s + "</linearGradient>")
    return "url(#%s)" % name


def rg(name, cx, cy, r, stops, fy=None):
    s = '<radialGradient id="%s" gradientUnits="userSpaceOnUse" cx="%.1f" cy="%.1f" r="%.1f"%s>' % (name, cx, cy, r, (' fy="%.1f"' % fy) if fy else "")
    for off, col, *op in stops:
        s += '<stop offset="%.3f" stop-color="%s" stop-opacity="%.2f"/>' % (off, col, op[0] if op else 1)
    defs.append(s + "</radialGradient>")
    return "url(#%s)" % name


def cylinder(name, x0, x1, stops_dark, stops_mid, stops_light):
    """Side shading of a cylinder: dark edges, a lit band left of centre."""
    return lg(name, x0, 0, x1, 0, [(0, stops_dark), (0.22, stops_mid), (0.38, stops_light), (0.55, stops_mid), (1, stops_dark)])


def side(rx, top, bottom, ry):
    """A cylinder wall between two ellipses (front half)."""
    return "M%.1f %.1f L%.1f %.1f A%.1f %.1f 0 0 0 %.1f %.1f L%.1f %.1f A%.1f %.1f 0 0 1 %.1f %.1f Z" % (
        CX - rx, top, CX - rx, bottom, rx, ry, CX + rx, bottom, CX + rx, top, rx, ry, CX - rx, top)


def front_arc(rx, y, ry, a0=200, a1=340):
    """Points along the front of an ellipse (angles in degrees, 90 = front)."""
    return [(CX + rx * math.cos(math.radians(a)), y + ry * math.sin(math.radians(a))) for a in range(a0, a1 + 1, 4)]


GOLD = [(0, "#7A4E12"), (0.2, "#C8902C"), (0.36, "#FFE9A6"), (0.5, "#E8B04A"), (0.78, "#B07A1E"), (1, "#6B420E")]
gold_side = lg("goldSide", CX - 146, 0, CX + 146, 0, GOLD)
gold_band = lg("goldBand", CX - 126, 0, CX + 126, 0, GOLD)
velvet_side = cylinder("velvetSide", CX - 120, CX + 120, "#24103F", "#5A2F98", "#8C62D6")

# Ground shadow.
out.append('<ellipse cx="%d" cy="116" rx="146" ry="15" fill="%s"/>' % (CX, rg("shadow", CX, 116, 146, [(0, "#5A3A0A", 0.38), (0.7, "#5A3A0A", 0.12), (1, "#5A3A0A", 0)])))

# --- Base plinth: a wide gold step ------------------------------------------
out.append('<path d="%s" fill="%s" stroke="#5E3A0A" stroke-width="2"/>' % (side(142, 86, 102, 24), gold_side))
out.append('<ellipse cx="%d" cy="86" rx="142" ry="24" fill="%s" stroke="#5E3A0A" stroke-width="2"/>' % (CX, lg("baseTop", 0, 62, 0, 110, [(0, "#FFF1C4"), (0.5, "#E8B04A"), (1, "#A8741C")])))
out.append('<ellipse cx="%d" cy="86" rx="134" ry="20" fill="none" stroke="#FFF6D8" stroke-width="1.4" opacity="0.8"/>' % CX)
# Rivets round the base's front edge.
for x, y in front_arc(138, 86, 22, 25, 155)[::3]:
    out.append('<circle cx="%.1f" cy="%.1f" r="2.6" fill="#FFF4D2" stroke="#7A4E12" stroke-width="1"/>' % (x, y + 3))

# --- The velvet drum ----------------------------------------------------------
out.append('<path d="%s" fill="%s" stroke="#2A1250" stroke-width="2"/>' % (side(122, 34, 84, 22), velvet_side))
# Gloss streak on the velvet (light from the upper left).
out.append('<path d="M70 44 Q76 64 70 92 L84 94 Q90 66 84 46 Z" fill="#FFFFFF" opacity="0.13"/>')
# Gold bands: under the top lip and above the base.
for y, wdt in [(40, 9), (79, 8)]:
    pts = front_arc(122, y, 22, 0, 180)
    d = "M" + " L".join("%.1f %.1f" % p for p in pts)
    out.append('<path d="%s" fill="none" stroke="#5E3A0A" stroke-width="%.1f" stroke-linecap="round"/>' % (d, wdt + 3))
    out.append('<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round"/>' % (d, gold_band, wdt))
    out.append('<path d="%s" fill="none" stroke="#FFF2C8" stroke-width="1.3" stroke-linecap="round" opacity="0.85" transform="translate(0 -2.4)"/>' % d)


def chain(cx, cy, s):
    """Two linked gold ovals (the chest's chain emblem), squashed for 3D."""
    for dx, tilt in [(-s * 0.55, 0), (s * 0.55, 0)]:
        out.append('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="none" stroke="#5E3A0A" stroke-width="%.1f"/>' % (cx + dx, cy, s * 0.95, s * 0.55, s * 0.5))
        out.append('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="none" stroke="%s" stroke-width="%.1f"/>' % (cx + dx, cy, s * 0.95, s * 0.55, lg("ch%d%d" % (int(cx), int(dx)), 0, cy - s, 0, cy + s, [(0, "#FFF0B8"), (0.5, "#E8B04A"), (1, "#9C6B1C")]), s * 0.3))


def red_gem(cx, cy, r):
    out.append('<path d="M%.1f %.1f L%.1f %.1f L%.1f %.1f L%.1f %.1f Z" fill="#E8B04A" stroke="#5E3A0A" stroke-width="1.4"/>' % (cx, cy - r * 1.5, cx + r * 1.5, cy, cx, cy + r * 1.5, cx - r * 1.5, cy))
    out.append('<path d="M%.1f %.1f L%.1f %.1f L%.1f %.1f L%.1f %.1f Z" fill="%s"/>' % (cx, cy - r, cx + r, cy, cx, cy + r, cx - r, cy, rg("rg%d" % int(cx), cx - r * 0.3, cy - r * 0.3, r * 1.4, [(0, "#FFB3B8"), (0.4, "#E0303F"), (1, "#7A0E18")])))
    out.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#FFFFFF" opacity="0.85"/>' % (cx - r * 0.3, cy - r * 0.35, r * 0.25))


# --- The top: velvet disc inside a polished gold rim ----------------------
out.append('<ellipse cx="%d" cy="34" rx="126" ry="24" fill="%s" stroke="#5E3A0A" stroke-width="2"/>' % (CX, lg("rim", 0, 10, 0, 58, [(0, "#FFF4D0"), (0.45, "#F2C14E"), (1, "#9C6B1C")])))
out.append('<ellipse cx="%d" cy="33" rx="114" ry="19" fill="%s" stroke="#7A4E12" stroke-width="1.6"/>' % (CX, rg("velvetTop", CX - 20, 26, 130, [(0, "#9B72E0"), (0.45, "#6A3DB4"), (1, "#3A1C6E")])))
out.append('<ellipse cx="%d" cy="33" rx="98" ry="14.5" fill="none" stroke="#E8B04A" stroke-width="1.3" opacity="0.85"/>' % CX)
# Filigree corners on the velvet top (as the chest lid's).
for sgn in (-1, 1):
    out.append('<path d="M%.1f 33 q%.1f -7 %.1f -3 q%.1f 4 %.1f 0" fill="none" stroke="#E8B04A" stroke-width="1.5" stroke-linecap="round" opacity="0.9"/>' % (CX + sgn * 62, sgn * 12, sgn * 22, sgn * 6, sgn * 12))
out.append('<path d="M%d 24 l4 6 -4 6 -4 -6z" fill="#E8B04A" opacity="0.9"/>' % CX)
# Rim rivets and a bright rim highlight.
for a in range(200, 341, 20):
    x = CX + 120 * math.cos(math.radians(a)); y = 34 + 21.5 * math.sin(math.radians(a))
    out.append('<circle cx="%.1f" cy="%.1f" r="2.2" fill="#FFF4D2" stroke="#7A4E12" stroke-width="0.9"/>' % (x, y))
out.append('<path d="M70 15 Q150 6 230 15" fill="none" stroke="#FFF8E0" stroke-width="2" stroke-linecap="round" opacity="0.9"/>')
# Soft spotlight glow where the reward stands.
out.append('<ellipse cx="%d" cy="31" rx="70" ry="11" fill="%s"/>' % (CX, rg("spot", CX, 31, 70, [(0, "#FFFFFF", 0.45), (1, "#FFFFFF", 0)])))

# Ornaments on the drum's front: chain links, red gems, swirls.
chain(CX - 64, 66, 8.5)
chain(CX + 64, 66, 8.5)
red_gem(CX - 104, 63, 4.2)
red_gem(CX + 104, 63, 4.2)
for sgn in (-1, 1):
    x0 = CX + sgn * 30
    out.append('<path d="M%.1f 70 q%.1f -7 %.1f -1 q%.1f 5 %.1f -2" fill="none" stroke="#E8B04A" stroke-width="1.8" stroke-linecap="round"/>' % (x0, sgn * 10, sgn * 18, sgn * 6, sgn * 14))

# The teal gem lock medallion on the front.
mx, my, mr = CX, 64, 16
oct_pts = [(mx + mr * math.cos(math.radians(22.5 + 45 * k)), my + mr * math.sin(math.radians(22.5 + 45 * k))) for k in range(8)]
out.append('<polygon points="%s" fill="%s" stroke="#5E3A0A" stroke-width="2"/>' % (" ".join("%.1f,%.1f" % p for p in oct_pts), lg("med", mx - mr, my - mr, mx + mr, my + mr, [(0, "#FFF0B8"), (0.45, "#E8B04A"), (1, "#8A5A12")])))
gr = mr * 0.66
gem_pts = [(mx + gr * math.cos(math.radians(-90 + 60 * k)), my + gr * math.sin(math.radians(-90 + 60 * k))) for k in range(6)]
out.append('<polygon points="%s" fill="%s" stroke="#0E5E5A" stroke-width="1.4"/>' % (" ".join("%.1f,%.1f" % p for p in gem_pts), rg("teal", mx - 3, my - 4, gr * 1.6, [(0, "#E6FFFB"), (0.35, "#5FE3D6"), (1, "#127C7A")])))
out.append('<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="#FFFFFF" opacity="0.7"/>' % (gem_pts[0] + gem_pts[5] + (mx, my)))
out.append('<circle cx="%.1f" cy="%.1f" r="1.8" fill="#FFFFFF"/>' % (mx - 4, my - 5))


svg = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs>%s</defs>%s</svg>' % (W, H, W, H, "".join(defs), "".join(out))
with open(OUT, "w") as f:
    f.write(svg)
print("wrote", OUT)
