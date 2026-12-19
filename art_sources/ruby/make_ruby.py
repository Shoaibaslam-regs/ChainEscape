"""Writes the Ruby theme's arrow, the "Royal Ruby Lance", pointing up:
a big cut ruby held in a gold claw setting (a gold cap on its point and two
swept gold claws at its widest, which make the arrow's barbs), sitting in a
gold crescent cup, on a slim gold shaft with two rings, ending in a round
ruby cabochon pommel and a small gold finial.

Drawn for the board first: a dark ink outline under every piece, a few
big facets with strong light and dark, and real gold (light top, deep
bottom), so it reads as jewellery at 40 px, not as a red arrow.

Run from the project folder: python3 art_sources/ruby/make_ruby.py"""

W, H = 240, 512
INK = "#1E0508"
GOLD = dict(g0="#FFF4CF", g1="#F2C25A", g2="#B47A1E", g3="#6A3E08")
# Ruby, lightest to deepest.
R = dict(r0="#FFD3DA", r1="#FF5470", r2="#E01A3C", r3="#A80C26", r4="#70051A", r5="#3A010C")


def both(shape):
    """A right-side shape and its mirror image."""
    return shape + f'<g transform="translate({W} 0) scale(-1 1)">{shape}</g>'


def poly(points):
    return "M" + " L".join(f"{x:g} {y:g}" for x, y in points) + " Z"


def inked(d, fill, width=14, stroke="url(#gold)", stroke_width=6):
    """A piece with the dark outline under it (reads on any board)."""
    return (f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{width}" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{stroke_width}" stroke-linejoin="round"/>')


DEFS = f'''<defs>
<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{GOLD['g0']}"/><stop offset="0.4" stop-color="{GOLD['g1']}"/><stop offset="1" stop-color="{GOLD['g2']}"/></linearGradient>
<linearGradient id="goldx" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{GOLD['g3']}"/><stop offset="0.28" stop-color="{GOLD['g0']}"/><stop offset="0.55" stop-color="{GOLD['g1']}"/><stop offset="1" stop-color="{GOLD['g3']}"/></linearGradient>
<radialGradient id="cab" cx="0.38" cy="0.32" r="0.75"><stop offset="0" stop-color="{R['r0']}"/><stop offset="0.25" stop-color="{R['r2']}"/><stop offset="0.7" stop-color="{R['r4']}"/><stop offset="1" stop-color="{R['r5']}"/></radialGradient>
<radialGradient id="fire" cx="0.5" cy="0.62" r="0.5"><stop offset="0" stop-color="#FF5A72" stop-opacity="0.45"/><stop offset="1" stop-color="#FF8FA0" stop-opacity="0"/></radialGradient>
</defs>'''

# The ruby (a long pear cut) and its outline points, right side.
TIP = (120, 26)
RIGHT = [(184, 118), (200, 172), (180, 228)]
BOTTOM = (120, 262)
GEM = [TIP] + RIGHT + [BOTTOM] + [(W - x, y) for x, y in reversed(RIGHT)]
# The table (the flat top facet) in the middle.
TABLE = [(120, 104), (152, 166), (120, 222), (88, 166)]


def gem():
    t_top, t_right, t_bottom, t_left = TABLE
    (r1, r2, r3), (l1, l2, l3) = RIGHT, [(W - x, y) for x, y in RIGHT]
    facets = [
        # Light comes from the top left: left facets bright, right ones deep.
        ([TIP, l1, t_left, t_top], R["r1"]),
        ([TIP, t_top, t_right, r1], R["r3"]),
        ([l1, l2, t_left], R["r2"]),
        ([r1, t_right, r2], R["r4"]),
        ([l2, l3, t_left], R["r3"]),
        ([r2, t_right, r3], R["r5"]),
        ([l3, BOTTOM, t_bottom, t_left], R["r4"]),
        ([r3, t_right, t_bottom, BOTTOM], R["r5"]),
        (TABLE, R["r2"]),
    ]
    out = inked(poly(GEM), R["r3"], width=22, stroke_width=10)
    for points, color in facets:
        out += f'<path d="{poly(points)}" fill="{color}"/>'
    # The fire inside, and the table's light.
    out += f'<path d="{poly(GEM)}" fill="url(#fire)"/>'
    out += f'<path d="{poly([t_top, (134, 140), (120, 150), (104, 140)])}" fill="{R["r0"]}" opacity="0.55"/>'
    # Facet edges, thin and bright.
    edges = " ".join(f"M{a[0]} {a[1]} L{b[0]} {b[1]}" for a, b in [
        (TIP, t_top), (l1, t_left), (r1, t_right), (l2, t_left), (r2, t_right), (l3, t_left), (r3, t_right), (BOTTOM, t_bottom)])
    out += f'<path d="{edges}" stroke="#FFB3C0" stroke-width="1.6" stroke-opacity="0.55" fill="none"/>'
    out += f'<path d="{poly(TABLE)}" fill="none" stroke="#FFC9D2" stroke-width="2" stroke-opacity="0.7" stroke-linejoin="round"/>'
    # The bright glint on the upper left.
    out += '<path d="M100 92 Q110 70 118 52" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" fill="none" opacity="0.9"/>'
    out += '<path d="M96 120 Q99 112 103 106" stroke="#FFFFFF" stroke-width="3.5" stroke-linecap="round" fill="none" opacity="0.7"/>'
    # The gold bezel round the stone (drawn over the stone's edge).
    out += f'<path d="{poly(GEM)}" fill="none" stroke="url(#gold)" stroke-width="7" stroke-linejoin="round"/>'
    return out


def cap():
    """The gold cap on the point (the setting's top prong)."""
    d = "M120 6 L140 40 L130 50 L120 38 L110 50 L100 40 Z"
    return inked(d, "url(#gold)", width=12, stroke_width=3)


def claws():
    """Two swept gold claws gripping the widest point: the arrow's barbs."""
    d = "M190 150 Q214 160 226 200 Q230 222 222 238 Q214 214 196 204 Q206 190 190 150 Z"
    return both(inked(d, "url(#goldx)", width=12, stroke_width=3)
                + '<circle cx="220" cy="232" r="5" fill="#FFF4CF"/>')


def cup():
    """The gold crescent cup the ruby sits in, a small ruby at each end."""
    d = "M60 246 Q84 282 120 284 Q156 282 180 246 L192 258 Q178 304 120 310 Q62 304 48 258 Z"
    out = inked(d, "url(#gold)", width=14, stroke_width=3)
    out += f'<path d="M72 276 Q120 300 168 276" stroke="{GOLD["g3"]}" stroke-width="3" fill="none" opacity="0.7"/>'
    for x in (58, 182):
        out += f'<circle cx="{x}" cy="262" r="9" fill="url(#cab)" stroke="{INK}" stroke-width="3"/>'
    return out


def shaft():
    out = inked("M108 300 H132 V440 H108 Z", "url(#goldx)", width=12, stroke_width=2)
    for y in (336, 402):
        out += inked(f"M101 {y} H139 V{y + 12} H101 Z", "url(#goldx)", width=8, stroke_width=2)
        out += f'<circle cx="120" cy="{y + 6}" r="4" fill="{R["r2"]}" stroke="{INK}" stroke-width="1.5"/>'
    return out


def pommel():
    out = inked("M96 440 Q120 430 144 440 L138 454 H102 Z", "url(#gold)", width=12, stroke_width=2)
    out += f'<circle cx="120" cy="466" r="24" fill="{INK}"/>'
    out += '<circle cx="120" cy="466" r="20" fill="url(#cab)" stroke="url(#gold)" stroke-width="5"/>'
    out += '<path d="M108 456 Q113 449 121 448" stroke="#FFFFFF" stroke-width="3.5" stroke-linecap="round" fill="none" opacity="0.85"/>'
    out += inked("M120 488 L132 498 L120 508 L108 498 Z", "url(#gold)", width=8, stroke_width=2)
    return out


def svg():
    body = shaft() + pommel() + cup() + claws() + gem() + cap()
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{DEFS}{body}</svg>\n'


if __name__ == "__main__":
    with open("assets/arrow_skins/ruby_lance.svg", "w") as f:
        f.write(svg())
    print("wrote assets/arrow_skins/ruby_lance.svg")
