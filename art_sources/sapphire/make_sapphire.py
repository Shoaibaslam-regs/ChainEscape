"""Writes the Sapphire theme's arrow: a simple spear in the Emerald family
(one bold shape, one outline, a bright ridge, one stone, one ring), but its
own look, pointing up:
- a smooth kite head with no barbs (Emerald: swept barbs);
- a silver rim (Emerald: gold);
- a round silver-set sapphire at the neck (Emerald: a gold diamond);
- a notched fishtail at the butt with a silver ring.

- assets/arrow_skins/sapphire_blade.svg: free.
- assets/arrow_skins/sapphire_blade_locked.svg: locked (the theme's copper
  lock metal; the silver and the stone turn to the same metal).

Sizes follow ArrowView like the Emerald spear: shape units are half cells,
drawn at STYLE_SCALE sapphire_art = 1 / ART_OUTLINE. The outline must match
ArrowView.OUTLINES["sapphire_art"].

Run from the project folder: python3 art_sources/sapphire/make_sapphire.py"""

W, H = 340, 512
UNIT = H / 1.4
HALF = [(0.68, 0.0), (0.26, -0.36), (0.1, -0.24), (0.02, -0.1), (-0.46, -0.1), (-0.66, -0.22)]
SHAPE = HALF + [(-0.56, 0.0)] + [(x, -y) for x, y in reversed(HALF[1:])]
RIM_WIDTH = 0.0875
DETAIL = 0.045


def px(point):
    x, y = point
    return (W / 2 + y * UNIT, H * (0.5 - x / 1.4))


def poly(points):
    return "M" + " L".join("%g %g" % tuple(round(v, 2) for v in px(p)) for p in points) + " Z"


def line(a, b, color, width, opacity=1.0):
    a, b = px(a), px(b)
    return f'<path d="M{a[0]:g} {a[1]:g} L{b[0]:g} {b[1]:g}" stroke="{color}" stroke-opacity="{opacity}" stroke-width="{width:g}" stroke-linecap="round"/>'


def mix(a, b, t):
    a, b = int(a[1:], 16), int(b[1:], 16)
    out = 0
    for shift in (16, 8, 0):
        ca, cb = (a >> shift) & 255, (b >> shift) & 255
        out |= round(ca + (cb - ca) * t) << shift
    return "#%06X" % out


def svg(metal, rim, trim, trim_dark, stone):
    x0, x1 = W / 2 - 1.1 * UNIT, W / 2 + 1.1 * UNIT
    defs = (f'<defs><linearGradient id="m" gradientUnits="userSpaceOnUse" x1="{x0:g}" y1="0" x2="{x1:g}" y2="0">'
            f'<stop offset="0" stop-color="{metal[0]}"/><stop offset="0.5" stop-color="{metal[1]}"/><stop offset="1" stop-color="{metal[2]}"/>'
            '</linearGradient></defs>')
    width = DETAIL * UNIT
    body = f'<path d="{poly(SHAPE)}" fill="url(#m)" stroke="{rim}" stroke-width="{RIM_WIDTH * UNIT:g}" stroke-linejoin="round"/>'
    # A bright ridge down the head.
    body += line((0.6, 0.0), (0.16, 0.0), "#FFFFFF", width, 0.45)
    # The round silver setting and its sapphire, with a glint.
    c = px((0.04, 0.0))
    r = 0.15 * UNIT
    body += f'<circle cx="{c[0]:g}" cy="{c[1]:g}" r="{r:g}" fill="{trim}" stroke="{trim_dark}" stroke-width="{0.03 * UNIT:g}"/>'
    body += f'<circle cx="{c[0]:g}" cy="{c[1]:g}" r="{r * 0.7:g}" fill="{stone}"/>'
    body += f'<circle cx="{c[0] - r * 0.25:g}" cy="{c[1] - r * 0.25:g}" r="{r * 0.2:g}" fill="#FFFFFF" fill-opacity="0.75"/>'
    # The silver ring above the tail.
    body += line((-0.44, -0.12), (-0.44, 0.12), trim, width * 1.6)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{defs}{body}</svg>\n'


# The Sapphire theme (ArrowTheme): free metal, lock metal.
FREE = ["#CFE0FF", "#3F74E6", "#1A3478"]
LOCK = ["#F8D5C0", "#C27A52", "#66351C"]
SILVER, SILVER_DARK = "#E9EEF6", "#8A96AB"
RIM = "#C5CFDF"


def three_stop(stops, h):
    return mix(stops[0], stops[1], h * 2) if h < 0.5 else mix(stops[1], stops[2], (h - 0.5) * 2)


if __name__ == "__main__":
    with open("assets/arrow_skins/sapphire_blade.svg", "w") as f:
        f.write(svg(FREE, RIM, SILVER, SILVER_DARK, "#2A62E0"))
    lock_rim = mix(LOCK[2], "#000000", 0.55)
    with open("assets/arrow_skins/sapphire_blade_locked.svg", "w") as f:
        f.write(svg(LOCK, lock_rim, three_stop(LOCK, 0.3), three_stop(LOCK, 0.9), three_stop(LOCK, 0.6)))
    print("wrote assets/arrow_skins/sapphire_blade.svg and sapphire_blade_locked.svg")
