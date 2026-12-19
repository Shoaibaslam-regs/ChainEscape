"""Writes the Sapphire theme's arrow, the "Sapphire Star Blade", pointing up.

A different style from the Ruby Lance (gold jewellery: a big gem in claws
and a cup): this one is all crystal and platinum, sleek and angular.
- The head: a long step-cut sapphire blade (straight facet bands, a ridge
  down the middle, light on the left, deep blue on the right) with a white
  star glint, edged in fine platinum.
- The barbs: two smaller crystal shards swept back from its widest point.
- A platinum collar with three tiny diamonds.
- A slim platinum shaft with a sapphire channel down its middle.
- The tail: a fan of three crystal-shard feathers.
A dark ink outline under every piece so it reads at 40 px on any board.

Run from the project folder: python3 art_sources/sapphire/make_star_blade.py (kept as an alternative; not used in the game)"""

# Drawn on a 240-wide plan, then widened by WIDEN (bolder on the board).
PLAN_W, H = 240, 512
WIDEN = 1.18
W = round(PLAN_W * WIDEN)
INK = "#040A1C"
# Sapphire, lightest to deepest.
S = dict(s0="#EAF3FF", s1="#9CC2FF", s2="#4D8CFF", s3="#2458D8", s4="#123496", s5="#081B5C")
# Platinum.
P = dict(p0="#FFFFFF", p1="#E4EAF3", p2="#AAB6C8", p3="#5D687C")


def poly(points):
    return "M" + " L".join(f"{x:g} {y:g}" for x, y in points) + " Z"


def mirror(points):
    return [(PLAN_W - x, y) for x, y in points]


def inked(d, fill, width=12, stroke="url(#plat)", stroke_width=3):
    return (f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{width}" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{stroke_width}" stroke-linejoin="round"/>')


def defs():
    return f'''<defs>
<linearGradient id="plat" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{P['p3']}"/><stop offset="0.3" stop-color="{P['p0']}"/><stop offset="0.6" stop-color="{P['p1']}"/><stop offset="1" stop-color="{P['p3']}"/></linearGradient>
<linearGradient id="platv" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{P['p0']}"/><stop offset="0.5" stop-color="{P['p1']}"/><stop offset="1" stop-color="{P['p2']}"/></linearGradient>
<radialGradient id="glow" cx="0.42" cy="0.4" r="0.6"><stop offset="0" stop-color="{S['s0']}" stop-opacity="0.55"/><stop offset="1" stop-color="{S['s2']}" stop-opacity="0"/></radialGradient>
</defs>'''

# The blade: tip, widest at y 132, a long taper down to the collar.
TIP = (120, 10)
BLADE_R = [(150, 70), (172, 132), (148, 236), (134, 298)]
BLADE = [TIP] + BLADE_R + [(PLAN_W - x, y) for x, y in reversed(BLADE_R)]


def blade():
    out = inked(poly(BLADE), S["s3"], width=18, stroke_width=0)
    # Step cut: the ridge splits each band into a lit left and a deep right.
    rows = [TIP, (150, 70), (172, 132), (148, 236), (134, 298)]
    left_tones = [S["s1"], S["s2"], S["s2"], S["s3"]]
    right_tones = [S["s3"], S["s4"], S["s4"], S["s5"]]
    for i in range(4):
        (ax, ay), (bx, by) = rows[i], rows[i + 1]
        # Where the ridge crosses this band (the ridge narrows near the tip).
        top_mid, bottom_mid = (120, ay), (120, by)
        right = [top_mid, (ax, ay), (bx, by), bottom_mid] if i else [TIP, (bx, by), bottom_mid]
        left = [top_mid, (PLAN_W - ax, ay), (PLAN_W - bx, by), bottom_mid] if i else [TIP, (PLAN_W - bx, by), bottom_mid]
        out += f'<path d="{poly(right)}" fill="{right_tones[i]}"/>'
        out += f'<path d="{poly(left)}" fill="{left_tones[i]}"/>'
    # An inner step: a smaller blade inside, catching the light.
    inner = [(120, 52), (140, 100), (150, 140), (134, 226), (120, 262), (106, 226), (90, 140), (100, 100)]
    out += f'<path d="{poly(inner)}" fill="none" stroke="{S["s0"]}" stroke-width="2" stroke-opacity="0.55" stroke-linejoin="round"/>'
    out += f'<path d="{poly(BLADE)}" fill="url(#glow)"/>'
    # Band lines and the ridge.
    lines = " ".join(f"M{PLAN_W - x} {y} L{x} {y}" for x, y in [(150, 70), (172, 132), (148, 236)])
    out += f'<path d="{lines} M120 12 L120 296" stroke="{S["s0"]}" stroke-width="1.6" stroke-opacity="0.6" fill="none"/>'
    # Platinum edging.
    out += f'<path d="{poly(BLADE)}" fill="none" stroke="url(#plat)" stroke-width="5" stroke-linejoin="round"/>'
    # A long highlight streak down the lit side.
    out += '<path d="M108 40 L96 96 L92 150" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" fill="none" opacity="0.75"/>'
    # The star glint inside the stone.
    out += star(96, 118, 22, 0.95) + star(142, 200, 9, 0.6)
    return out


def star(x, y, r, opacity):
    """A four-pointed white star."""
    t = r * 0.18
    points = [(x, y - r), (x + t, y - t), (x + r, y), (x + t, y + t), (x, y + r), (x - t, y + t), (x - r, y), (x - t, y - t)]
    return f'<path d="{poly(points)}" fill="#FFFFFF" opacity="{opacity}"/><circle cx="{x}" cy="{y}" r="{r * 0.16:g}" fill="#FFFFFF" opacity="{opacity}"/>'


def shards():
    """Two crystal shards swept back from the blade's widest point: the barbs."""
    right = [(162, 104), (230, 206), (200, 214), (152, 168)]
    out = ""
    for pts in (right, mirror(right)):
        out += inked(poly(pts), S["s2"], width=12, stroke_width=0)
    # Two-tone facets: a lit outer face, a deep inner one.
    for pts, lit, deep in ((right, S["s2"], S["s4"]), (mirror(right), S["s1"], S["s3"])):
        a, b, c, d = pts
        out += f'<path d="{poly([a, b, d])}" fill="{lit}"/><path d="{poly([b, c, d])}" fill="{deep}"/>'
        out += f'<path d="{poly(pts)}" fill="none" stroke="url(#plat)" stroke-width="3" stroke-linejoin="round"/>'
    return out


def collar():
    d = poly([(96, 296), (144, 296), (152, 308), (144, 322), (96, 322), (88, 308)])
    out = inked(d, "url(#platv)", width=10, stroke=P["p3"], stroke_width=1.5)
    # Three tiny diamonds: a white rhombus with a pale blue fire.
    for x in (104, 120, 136):
        gem = [(x, 302), (x + 6, 309), (x, 316), (x - 6, 309)]
        out += f'<path d="{poly(gem)}" fill="#FFFFFF" stroke="{P["p3"]}" stroke-width="1" stroke-linejoin="round"/>'
        out += f'<path d="{poly([(x, 302), (x + 6, 309), (x, 309)])}" fill="{S["s0"]}"/>'
        out += f'<path d="{poly([(x, 309), (x + 6, 309), (x, 316)])}" fill="{S["s1"]}"/>'
    return out


def shaft():
    out = inked("M112 322 H128 V432 H112 Z", "url(#plat)", width=10, stroke=P["p3"], stroke_width=1)
    # The sapphire channel and two thin rings.
    out += f'<path d="M120 326 V428" stroke="{S["s3"]}" stroke-width="4" stroke-linecap="round"/>'
    out += f'<path d="M120 330 V380" stroke="{S["s1"]}" stroke-width="1.5" stroke-linecap="round" opacity="0.8"/>'
    for y in (356, 404):
        out += inked(f"M108 {y} H132 V{y + 6} H108 Z", "url(#plat)", width=6, stroke=P["p3"], stroke_width=1)
    return out


def fletching():
    """A fan of three crystal shards at the tail."""
    centre = [(120, 418), (134, 462), (120, 506), (106, 462)]
    side = [(126, 424), (174, 470), (166, 492), (124, 452)]
    out = ""
    for pts in (side, mirror(side), centre):
        out += inked(poly(pts), S["s2"], width=10, stroke_width=0)
    for pts, lit, deep in ((side, S["s2"], S["s4"]), (mirror(side), S["s1"], S["s3"])):
        a, b, c, d = pts
        out += f'<path d="{poly([a, b, d])}" fill="{lit}"/><path d="{poly([b, c, d])}" fill="{deep}"/>'
        out += f'<path d="{poly(pts)}" fill="none" stroke="url(#plat)" stroke-width="2.5" stroke-linejoin="round"/>'
    a, b, c, d = centre
    out += f'<path d="{poly([a, d, c])}" fill="{S["s1"]}"/><path d="{poly([a, b, c])}" fill="{S["s3"]}"/>'
    out += f'<path d="{poly(centre)}" fill="none" stroke="url(#plat)" stroke-width="2.5" stroke-linejoin="round"/>'
    out += star(113, 444, 6, 0.8)
    return out


def svg():
    body = fletching() + shaft() + shards() + blade() + collar()
    widen = f'<g transform="translate({W / 2:g} 0) scale({WIDEN} 1) translate({-PLAN_W / 2:g} 0)">{body}</g>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{defs()}{widen}</svg>\n'


# Locked: the Sapphire theme's lock metal (copper) in place of the stone,
# darker steel in place of platinum (ArrowTheme "lock").
LOCKED_S = dict(s0="#FFF0E6", s1="#F8D5C0", s2="#DDA07E", s3="#C27A52", s4="#8E5230", s5="#66351C")
LOCKED_P = dict(p0="#F2F4F7", p1="#C9CED6", p2="#8E96A3", p3="#4A515C")


if __name__ == "__main__":
    with open("assets/arrow_skins/sapphire_star_blade.svg", "w") as f:
        f.write(svg())
    S.update(LOCKED_S)
    P.update(LOCKED_P)
    INK = "#1C0E06"
    with open("assets/arrow_skins/sapphire_star_blade_locked.svg", "w") as f:
        f.write(svg())
    print("wrote assets/arrow_skins/sapphire_star_blade.svg and sapphire_blade_locked.svg")
