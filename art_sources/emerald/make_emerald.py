"""Writes the Emerald theme's arrow (the green spear) as pictures, pointing
up: the same design ArrowView used to draw shape by shape every frame,
painted once so a full board stays smooth on a phone.

- assets/arrow_skins/emerald_spear.svg: free (green metal, gold guard with
  an emerald stone, gold ring at the butt, bright ridge down the head).
- assets/arrow_skins/emerald_spear_locked.svg: locked (the theme's lock
  metal; the gold trims and the stone turn to the same metal).

Sizes follow ArrowView: the spear outline in half cells, drawn at
STYLE_SCALE emerald_art = 1 / ART_OUTLINE so it matches the old size.

Run from the project folder: python3 art_sources/emerald/make_emerald.py"""

W, H = 340, 512
# Shape units (half cells along the arrow) to picture pixels.
UNIT = H / 1.4
SPEAR = [(0.68, 0.0), (0.22, -0.27), (0.06, -0.44), (-0.04, -0.15), (-0.5, -0.1), (-0.64, -0.17), (-0.58, 0.0),
         (-0.64, 0.17), (-0.5, 0.1), (-0.04, 0.15), (0.06, 0.44), (0.22, 0.27)]
RIM_WIDTH = 0.0875  # cell * 0.035, in half cells (ARROW_SCALE 0.8)
DETAIL = 0.045      # ArrowView's detail line width, in half cells


def px(point):
    x, y = point
    return (W / 2 + y * UNIT, H * (0.5 - x / 1.4))


def poly(points):
    return "M" + " L".join("%g %g" % tuple(round(v, 2) for v in px(p)) for p in points) + " Z"


def mix(a, b, t):
    a, b = int(a[1:], 16), int(b[1:], 16)
    out = 0
    for shift in (16, 8, 0):
        ca, cb = (a >> shift) & 255, (b >> shift) & 255
        out |= round(ca + (cb - ca) * t) << shift
    return "#%06X" % out


def three_stop(stops, h):
    return mix(stops[0], stops[1], h * 2) if h < 0.5 else mix(stops[1], stops[2], (h - 0.5) * 2)


def diamond(cx, w, h, fill, edge, edge_width):
    points = [(cx + w, 0.0), (cx, h), (cx - w, 0.0), (cx, -h)]
    out = f'<path d="{poly(points)}" fill="{fill}"'
    if edge:
        out += f' stroke="{edge}" stroke-width="{edge_width:g}" stroke-linejoin="round"'
    out += "/>"
    # The small white glint on the gem.
    a, b = px((cx - w * 0.3, -h * 0.4)), px((cx + w * 0.2, -h * 0.55))
    out += f'<path d="M{a[0]:g} {a[1]:g} L{b[0]:g} {b[1]:g}" stroke="#FFFFFF" stroke-opacity="0.6" stroke-width="{max(w * 0.18 * UNIT, 1):g}" stroke-linecap="round"/>'
    return out


def svg(metal, rim, trim, trim_dark, stone):
    # Light comes from the top of the screen: across the arrow (picture x),
    # over +-1.1 half cells, as ArrowView lit it.
    x0, x1 = W / 2 - 1.1 * UNIT, W / 2 + 1.1 * UNIT
    defs = (f'<defs><linearGradient id="m" gradientUnits="userSpaceOnUse" x1="{x0:g}" y1="0" x2="{x1:g}" y2="0">'
            f'<stop offset="0" stop-color="{metal[0]}"/><stop offset="0.5" stop-color="{metal[1]}"/><stop offset="1" stop-color="{metal[2]}"/>'
            '</linearGradient></defs>')
    body = f'<path d="{poly(SPEAR)}" fill="url(#m)" stroke="{rim}" stroke-width="{RIM_WIDTH * UNIT:g}" stroke-linejoin="round"/>'
    width = DETAIL * UNIT
    # A bright ridge down the head.
    a, b = px((0.6, 0.0)), px((0.1, 0.0))
    body += f'<path d="M{a[0]:g} {a[1]:g} L{b[0]:g} {b[1]:g}" stroke="#FFFFFF" stroke-opacity="0.45" stroke-width="{width:g}" stroke-linecap="round"/>'
    # The gold guard and its emerald stone.
    body += diamond(0.02, 0.13, 0.22, trim, trim_dark, 0.13 * 0.25 * UNIT)
    body += diamond(0.02, 0.06, 0.1, stone, None, 0)
    # The gold ring at the butt.
    a, b = px((-0.5, -0.12)), px((-0.5, 0.12))
    body += f'<path d="M{a[0]:g} {a[1]:g} L{b[0]:g} {b[1]:g}" stroke="{trim}" stroke-width="{width * 1.6:g}" stroke-linecap="round"/>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{defs}{body}</svg>\n'


# The Emerald theme (ArrowTheme): free metal, rim, lock metal.
FREE = ["#DFFFE6", "#4CB866", "#1F6B34"]
RIM = "#D4A23E"
LOCK = ["#F2DDB8", "#A9825A", "#54391F"]
GOLD, GOLD_DARK = "#F2C14E", "#A8701C"

if __name__ == "__main__":
    with open("assets/arrow_skins/emerald_spear.svg", "w") as f:
        f.write(svg(FREE, RIM, GOLD, GOLD_DARK, "#7DF0B0"))
    # Locked: the rim is the lock metal's dark stop darkened (ArrowView's
    # plain rim), trims and stone the lock metal.
    lock_rim = mix(LOCK[2], "#000000", 0.55)
    with open("assets/arrow_skins/emerald_spear_locked.svg", "w") as f:
        f.write(svg(LOCK, lock_rim, three_stop(LOCK, 0.3), three_stop(LOCK, 0.9), three_stop(LOCK, 0.3)))
    print("wrote assets/arrow_skins/emerald_spear.svg and emerald_spear_locked.svg")
