#!/usr/bin/env python3
"""Draws the achievement medals: one SVG per achievement in assets/medals/.
Bronze is a hexagon, silver a soft star, gold a sunburst, so the tiers read by
shape as well as colour. Run from the project folder."""
import math, os

METAL = {
    "bronze": ("#FFDDBE", "#C97F4A", "#6E3A1A", "#3C1D0B"),
    "silver": ("#FFFFFF", "#AEB9CB", "#5B667C", "#2A3140"),
    "gold": ("#FFF3C4", "#EBB144", "#95621A", "#4A300A"),
}
ENAMEL = {  # light, dark, ribbon
    "chains": ("#3F6BC4", "#142A5C", "#2F57AE"),
    "levels": ("#2C9C86", "#0D4039", "#1F8070"),
    "clean": ("#8A63D6", "#33205F", "#6C48B5"),
    "vault": ("#B8475C", "#4B1220", "#9A3347"),
    "master": ("#D0742E", "#57260A", "#B05A1C"),
    "emerald": ("#3A4152", "#151922", "#2F9E62"),
    "ruby": ("#3A4152", "#151922", "#C23A4E"),
    "onyx": ("#8C7BEA", "#2C2260", "#5B4BB5"),
    "snow": ("#3F93C4", "#0E3A58", "#4FA5D2"),
}


def poly(points):
    return " ".join("%.1f,%.1f" % p for p in points)


def ring(count, outer, inner, turn=-90.0):
    out = []
    for i in range(count * 2):
        a = math.radians(turn + i * 180.0 / count)
        r = outer if i % 2 == 0 else inner
        out.append((r * math.cos(a), r * math.sin(a)))
    return out


def star(cx, cy, r, points=5, ratio=0.45):
    return '<polygon points="%s" %s/>' % (poly([(cx + x, cy + y) for x, y in ring(points, r, r * ratio)]), F)


# Emblem pieces, centred on 0,0 and about 50 wide.
F = 'fill="url(#m)" stroke="#0A0D14" stroke-width="2.2" stroke-linejoin="round"'
L = 'fill="none" stroke-linecap="round" stroke-linejoin="round"'


def line(d, width=6):
    return '<path d="%s" %s stroke="#0A0D14" stroke-width="%s"/><path d="%s" %s stroke="url(#m)" stroke-width="%s"/>' % (d, L, width + 4, d, L, width)



def arrow(cx=0, cy=0, s=1.0):
    return '<path transform="translate(%s %s) scale(%s)" d="M0 -24 L20 -2 H9 V22 H-9 V-2 H-20 Z" %s/>' % (cx, cy, s, F)


def key(turn=0, s=1.0):
    return ('<g transform="rotate(%s) scale(%s)"><path fill-rule="evenodd" d="M0 -26 A12 12 0 0 1 4 -2.7 V24 H-4 V21 H-13 V14 H-4 V10 H-10 V4 H-4 V-2.7 A12 12 0 0 1 0 -26 Z '
            'M0 -19 A5 5 0 1 0 0.01 -19 Z" %s/></g>' % (turn, s, F))


def lock(cy=0, s=1.0):
    return ('<g transform="translate(0 %s) scale(%s)">' % (cy, s) + line("M-10 -2 V-10 A10 10 0 0 1 10 -10 V-2", 5)
            + '<rect x="-18" y="-3" width="36" height="26" rx="6" %s/><path d="M0 5 A4 4 0 0 1 2.4 12 L4 18 H-4 L-2.4 12 A4 4 0 0 1 0 5 Z" fill="#0A0D14"/></g>' % F)


def crown(cy=0, s=1.0):
    return ('<g transform="translate(0 %s) scale(%s)"><path d="M-24 -12 L-12 0 L0 -20 L12 0 L24 -12 L19 14 H-19 Z" %s/>'
            '<rect x="-19" y="12" width="38" height="7" rx="3" %s/><circle cx="0" cy="5" r="3.2" fill="#E8506A"/></g>' % (cy, s, F, F))


def wheel(star_in=False):
    spokes = "".join(line("M%.1f %.1f L%.1f %.1f" % (10 * math.cos(a), 10 * math.sin(a), 25 * math.cos(a), 25 * math.sin(a)), 5)
                     for a in [math.radians(30 + 60 * i) for i in range(6)])
    rim = '<circle r="18" fill="none" stroke="#0A0D14" stroke-width="9"/><circle r="18" fill="none" stroke="url(#m)" stroke-width="5"/>'
    return spokes + rim + (star(0, 0, 14) if star_in else '<circle r="9" %s/>' % F)


def gem(light, mid, dark):
    return ('<path d="M-15 -18 H15 L26 -5 L0 25 L-26 -5 Z" fill="%s" stroke="#FFF3C4" stroke-width="2.4" stroke-linejoin="round"/>'
            '<path d="M-15 -18 L-9 -5 H-26 Z M15 -18 L9 -5 H26 Z" fill="%s"/><path d="M-9 -5 H9 L0 25 Z" fill="%s" opacity=".55"/>'
            '<path d="M-15 -18 H15 L9 -5 H-9 Z" fill="%s"/><path d="M9 -5 H26 L0 25 Z" fill="%s" opacity=".7"/>' % (mid, mid, light, light, dark))


def flake():
    arm = "M0 0 V-25 M0 -15 L-7 -21 M0 -15 L7 -21"
    return "".join('<g transform="rotate(%d)"><path d="%s" %s stroke="#FFFFFF" stroke-width="4.4"/></g>' % (60 * i, arm, L) for i in range(6))


def broken_links():
    return ('<g transform="rotate(-28)">' + line("M-5 -8 H-16 A8 8 0 0 0 -16 8 H-7", 5.5) + line("M5 8 H16 A8 8 0 0 0 16 -8 H7", 5.5) + "</g>"
            + line("M-6 -24 L-3 -17 M7 -25 L4 -18 M6 24 L3 17", 2.6))


MEDALS = {
    "first_key": ("bronze", "chains", key(35)),
    "locksmith": ("bronze", "chains", lock(-1)),
    "master_locksmith": ("silver", "chains", key(-45, 0.95) + key(45, 0.95)),
    "chain_breaker": ("silver", "chains", broken_links()),
    "grand_locksmith": ("gold", "chains", lock(8, 0.8) + crown(-18, 0.55)),
    "first_steps": ("bronze", "levels", arrow()),
    "escape_artist": ("bronze", "levels", line("M-8 -19 H-20 V19 H-8", 5) + '<g transform="rotate(90)">' + arrow(0, -5, 0.8) + "</g>"),
    "great_escape": ("silver", "levels", arrow(-11, 5, 0.72) + arrow(11, -5, 0.72)),
    "escape_veteran": ("silver", "levels", '<path d="M0 -27 L23 -19 V2 C23 15 12 23 0 28 C-12 23 -23 15 -23 2 V-19 Z" %s/>' % F
                       + '<path transform="scale(.62)" d="M0 -24 L20 -2 H9 V22 H-9 V-2 H-20 Z" fill="#0D4039"/>'),
    "escape_legend": ("gold", "levels", line("M-12 8 C-24 6 -27 -4 -27 -14 M12 8 C24 6 27 -4 27 -14 M-12 17 C-20 17 -25 11 -27 4 M12 17 C20 17 25 11 27 4", 4) + arrow(0, 0, 0.95)),
    "clean_hands": ("bronze", "clean", line("M-19 1 L-6 14 L19 -13", 9)),
    "spotless": ("gold", "clean", star(-3, 3, 24, 4, 0.34) + star(18, -17, 9, 4, 0.34)),
    "chain_reaction": ("bronze", "clean", '<path d="M6 -28 L-17 4 H-3 L-7 27 L18 -7 H3 Z" %s/>' % F),
    "vault_breaker": ("silver", "vault", wheel()),
    "vault_master": ("gold", "vault", wheel(True)),
    "master_escape": ("silver", "master", crown()),
    "grand_escape": ("gold", "master", arrow(0, 8, 0.8) + crown(-16, 0.62)),
    "emerald_finder": ("bronze", "emerald", gem("#B9FFD2", "#3CC47B", "#0F6B3C")),
    "ruby_keeper": ("gold", "ruby", gem("#FFC2CB", "#E8405A", "#7E1226")),
    "night_watch": ("gold", "onyx", gem("#8E97AC", "#2B303D", "#07090E")),
    "frost_lord": ("gold", "snow", flake()),
    # Not an achievement: the Weekly challenge seal.
    "weekly_seal": ("gold", "clean", star(0, 0, 27)),
}


def coin(tier):
    if tier == "bronze":
        return ring(6, 47, 41.5), ring(6, 42, 37)
    if tier == "silver":
        return ring(8, 49, 43), ring(8, 43, 38)
    return ring(16, 50, 44.5), ring(16, 43, 40)


def medal(tier, family, emblem):
    hi, mid, low, deep = METAL[tier]
    light, dark, ribbon = ENAMEL[family]
    outer, _ = coin(tier)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><defs>
<linearGradient id="r" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{hi}"/><stop offset=".45" stop-color="{mid}"/><stop offset="1" stop-color="{low}"/></linearGradient>
<linearGradient id="b" x1="1" y1="1" x2="0" y2="0"><stop offset="0" stop-color="{hi}"/><stop offset=".5" stop-color="{mid}"/><stop offset="1" stop-color="{low}"/></linearGradient>
<linearGradient id="m" gradientUnits="userSpaceOnUse" x1="0" y1="-28" x2="0" y2="28"><stop offset="0" stop-color="{hi}"/><stop offset=".5" stop-color="{mid}"/><stop offset="1" stop-color="{low}"/></linearGradient>
<radialGradient id="e" cx=".5" cy=".3" r=".75"><stop offset="0" stop-color="{light}"/><stop offset="1" stop-color="{dark}"/></radialGradient></defs>
<path d="M38 84 L26 122 L41 116 L50 126 L62 90 Z M90 84 L102 122 L87 116 L78 126 L66 90 Z" fill="{ribbon}" stroke="{dark}" stroke-width="2" stroke-linejoin="round"/>
<g transform="translate(64 54)"><polygon points="{poly(outer)}" fill="url(#r)" stroke="{deep}" stroke-width="2.5" stroke-linejoin="round"/>
<circle r="38.5" fill="url(#b)"/><circle r="34.5" fill="url(#e)" stroke="{deep}" stroke-width="1.5"/>
<path d="M-29 -12 A31.5 31.5 0 0 1 29 -12 A44 44 0 0 0 -29 -12 Z" fill="#FFFFFF" opacity=".22"/>
<g transform="scale(.92)">{emblem}</g></g></svg>
'''


os.makedirs("assets/medals", exist_ok=True)
for name, parts in MEDALS.items():
    with open("assets/medals/%s.svg" % name, "w") as f:
        f.write(medal(*parts))
print(len(MEDALS), "medals")
