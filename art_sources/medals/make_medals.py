#!/usr/bin/env python3
"""Draws the achievement medals: one SVG per achievement in assets/medals/.

The style is the user's Figma set (art_sources/medals/figma/): seven medals
come from it as they are (Locksmith, Master Locksmith, Ruby Keeper, Frost
Lord, Night Watch, Grand Locksmith, Spotless). The rest are built here from
the same pieces: the tier's frame (bronze hexagon, silver octagon, gold
rosette or ring) with ribbons in the achievement's colour, and an emblem,
either borrowed from the Figma art (keys, gem, laurels, crown) or drawn in
the same way (a dark drop shadow, metal gradient, light edge highlight).
The previous generator is kept as make_medals_v1.py. Run from the project
folder."""
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
FIGMA = os.path.join(HERE, "figma")
OUT = os.path.join(HERE, "..", "..", "assets", "medals")

AS_DESIGNED = ["locksmith", "master_locksmith", "ruby_keeper", "frost_lord", "night_watch", "grand_locksmith", "spotless"]

# Frame by tier: the Figma medal it comes from and its emblem groups.
FRAMES = {
    "bronze": ("locksmith", ["locksmith-padlock"]),
    "silver": ("master_locksmith", ["master-key-left", "master-key-right"]),
    "gold": ("ruby_keeper", ["ruby-gem"]),
    "ring": ("frost_lord", ["frost-snowflake"]),
}
GOLD = ["#FFF5B8", "#F6D576", "#D59A38", "#FFE59B", "#9A5B22"]
SILVER = ["#FFF8E4", "#E5EDF1", "#859BB3", "#EEF6FA", "#60768F"]
NAVY = ["#284B69", "#142D49", "#09172E"]
# Ribbon gradient stops, edge stroke, highlight.
RIBBONS = {
    "chains": (["#142C59", "#397DC6", "#285B9E", "#122A52"], "#20344F", "#8AB9E1"),
    "levels": (["#0C3532", "#2FA38C", "#1E7466", "#0B2E2B"], "#173F3A", "#8FE0CF"),
    "clean": (["#26124A", "#7D55D0", "#563399", "#1F103B"], "#2E2050", "#C3A8F5"),
    "vault": (["#411628", "#AB3A55", "#74213C", "#3E1427"], "#4B2534", "#E88594"),
    "master": (["#4A1E08", "#D07A2E", "#9A4E16", "#3D1806"], "#4A2512", "#F5B57E"),
    "emerald": (["#0B3A22", "#2FAE6A", "#1C7A48", "#0A2F1C"], "#18402A", "#8FE6B4"),
}

CENTER = (128, 114)


def read(name):
    with open(os.path.join(FIGMA, name + ".svg")) as f:
        return f.read()


def defs_of(text):
    return text[text.index("<defs>") + 6:text.index("</defs>")]


def group(text, gid):
    """The <g id=gid> element (no nested groups inside emblem groups)."""
    start = text.index('<g id="%s">' % gid)
    end = text.index("</g>", start) + 4
    return text[start:end]


def gradient(defs, gid):
    m = re.search(r'<(linearGradient|radialGradient) id="%s".*?</\1>' % re.escape(gid), defs, re.S)
    return m.group(0)


def set_stops(grad, colors):
    stops = re.findall(r"<stop[^>]*/>", grad)
    for stop, color in zip(stops, colors):
        grad = grad.replace(stop, re.sub(r'stop-color="#[0-9A-Fa-f]+"', 'stop-color="%s"' % color, stop), 1)
    return grad


def borrow(source, gids, prefix, recolor=None, transform=""):
    """Figma emblem groups from medal [source], their gradients renamed with
    [prefix]; [recolor] maps a gradient's first stop colour to new stops."""
    text = read(source)
    defs = defs_of(text)
    body = "".join(group(text, g) for g in gids)
    new_defs = []
    for gid in sorted(set(re.findall(r"url\(#([^)]+)\)", body))):
        grad = gradient(defs, gid).replace('id="%s"' % gid, 'id="%s%s"' % (prefix, gid))
        if recolor:
            first = re.search(r'stop-color="(#[0-9A-Fa-f]+)"', grad).group(1).upper()
            if first in recolor:
                grad = set_stops(grad, recolor[first])
        new_defs.append(grad)
        body = body.replace("url(#%s)" % gid, "url(#%s%s)" % (prefix, gid))
    if transform:
        body = '<g transform="%s">%s</g>' % (transform, body)
    return body, "".join(new_defs)


def frame(kind, ribbon, inner=None):
    """The tier's frame (no emblem), its ribbons recoloured; returns
    (body, defs)."""
    source, emblems = FRAMES[kind]
    text = read(source)
    start = text.rindex('<g id="', 0, text.index('-ribbons">'))
    end = text.index('<g id="%s">' % emblems[0])
    body = text[start:end]
    defs = defs_of(text)
    stops, edge, light = RIBBONS[ribbon]
    for gid in ("paint0_linear_4_22958", "paint1_linear_4_22958"):
        old = gradient(defs, gid)
        defs = defs.replace(old, set_stops(old, stops))
    ribbons_end = body.index("</g>") + 4
    ribbons = re.sub(r'stroke="#[0-9A-Fa-f]{6}"', 'stroke="%s"' % edge, body[:ribbons_end], count=2)
    ribbons = re.sub(r'(opacity="0\.\d+" d="[^"]*"[^>]*stroke=")#[0-9A-Fa-f]{6}', r"\g<1>%s" % light, ribbons)
    body = ribbons + body[ribbons_end:]
    if inner:  # the dial behind the emblem
        for gid in re.findall(r'id="(paint\d+_radial_4_22958)"', defs)[:1]:
            old = gradient(defs, gid)
            defs = defs.replace(old, set_stops(old, inner))
    return body, defs


def metal(gid, colors):
    stops = "".join('<stop offset="%.2f" stop-color="%s"/>' % (i / (len(colors) - 1), c) for i, c in enumerate(colors))
    return '<linearGradient id="%s" x1="0" y1="0" x2="1" y2="1">%s</linearGradient>' % (gid, stops)


class Emblem:
    """Shapes drawn in the Figma emblems' manner: a dark shadow below, the
    metal body with a fine edge, a light highlight stroke."""

    def __init__(self, colors, edge, light):
        self.parts = []
        self.defs = [metal("e_metal", colors)]
        self.edge = edge
        self.light = light

    def shape(self, d, rule="nonzero"):
        self.parts.append('<path d="%s" fill="#08162B" fill-rule="%s" transform="translate(0 4)"/>' % (d, rule))
        self.parts.append('<path d="%s" fill="url(#e_metal)" fill-rule="%s" stroke="%s" stroke-width="1.2" stroke-linejoin="round"/>' % (d, rule, self.edge))

    def line(self, d, width):
        self.parts.append('<path d="%s" fill="none" stroke="#08162B" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round" transform="translate(0 4)"/>' % (d, width + 2))
        self.parts.append('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>' % (d, self.edge, width + 1.5))
        self.parts.append('<path d="%s" fill="none" stroke="url(#e_metal)" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>' % (d, width))

    def shine(self, d, width=2):
        self.parts.append('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round" opacity="0.9"/>' % (d, self.light, width))

    def raw(self, svg):
        self.parts.append(svg)

    def render(self):
        return "".join(self.parts), "".join(self.defs)


def gold():
    return Emblem(GOLD, "#B37A2E", "#FFF3BE")


def silver():
    return Emblem(SILVER, "#7A91A9", "#FFFFFF")


# --- Emblem shapes (centred near 128,114) -----------------------------------

def up_arrow(e, x=128, y=114, s=1.0):
    p = [(0, -46), (36, -6), (16, -6), (16, 40), (-16, 40), (-16, -6), (-36, -6)]
    d = "M" + " L".join("%.1f %.1f" % (x + px * s, y + py * s) for px, py in p) + " Z"
    e.shape(d)
    e.shine("M%.1f %.1f L%.1f %.1f" % (x - 30 * s, y - 9 * s, x - 2 * s, y - 40 * s))


def star_points(cx, cy, outer, inner, n=5, turn=-90):
    import math
    pts = []
    for i in range(n * 2):
        a = math.radians(turn + i * 180.0 / n)
        r = outer if i % 2 == 0 else inner
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return "M" + " L".join("%.1f %.1f" % p for p in pts) + " Z"


def emblem_first_key():
    # The Figma Master Locksmith key, alone and in gold.
    return borrow("master_locksmith", ["master-key-left"], "k_", {SILVER[0]: GOLD}, "translate(4 6)")


def emblem_emerald():
    green = ["#B6FFD8", "#3FDB8A", "#14A35A", "#0C5E36"]
    body, defs = borrow("ruby_keeper", ["ruby-gem"], "g_", {"#FFB0A3": green}, "translate(128 118) scale(0.86) translate(-128 -122)")
    for old, new in {"#FF8791": "#6FF0A8", "#FFBAC0": "#C8FFE0", "#E83755": "#27C473", "#8C1235": "#0B6B3C",
                     "#B3153D": "#0E7F47", "#F34A67": "#38D782", "#A71038": "#0D7041", "#E22A4E": "#1FB463",
                     "#FF6E81": "#5BE89A", "#A92B42": "#178049", "#2B1529": "#0B2A1C", "#FFE0D6": "#E2FFEF"}.items():
        body = body.replace(old, new)
    return body, defs


def emblem_bolt():
    e = gold()
    e.shape("M138 58 L98 120 H123 L112 170 L158 102 H132 Z")
    e.shine("M134 64 L104 114")
    return e.render()


def emblem_check():
    e = gold()
    e.line("M92 114 L118 140 L166 84", 17)
    e.shine("M95 110 L117 132", 2.5)
    return e.render()


def emblem_exit():
    e = gold()
    # A door frame, and an arrow leaving through it.
    e.line("M134 72 H100 V156 H134", 11)
    e.shape("M118 104 H146 V88 L172 114 L146 140 V124 H118 Z")
    e.shine("M104 80 V146", 2)
    return e.render()


def emblem_footsteps():
    e = gold()
    up_arrow(e, 128, 116, 0.92)
    return e.render()


def emblem_shield():
    e = silver()
    e.shape("M128 62 L168 77 V110 C168 138 151 154 128 166 C105 154 88 138 88 110 V77 Z")
    e.raw('<path d="M128 84 L150 110 H138 V140 H118 V110 H106 Z" fill="#0F2440"/>')
    e.shine("M94 81 L128 68 L150 76")
    return e.render()


def emblem_vault(colors):
    e = Emblem(*colors)
    import math
    e.line("M128 74 A40 40 0 1 1 127.9 74 Z", 10)
    spokes = []
    for i in range(6):
        a = math.radians(i * 60 + 30)
        spokes.append("M%.1f %.1f L%.1f %.1f" % (128 + 14 * math.cos(a), 114 + 14 * math.sin(a), 128 + 52 * math.cos(a), 114 + 52 * math.sin(a)))
    e.line(" ".join(spokes), 7)
    e.shape("M128 98 A16 16 0 1 1 127.9 98 Z")
    e.raw('<circle cx="128" cy="114" r="6" fill="#0F2440"/>')
    e.shine("M96 98 A36 36 0 0 1 120 76", 2.5)
    return e.render()


def emblem_crown_arrow(colors):
    e = Emblem(*colors)
    e.shape("M92 96 L104 124 H152 L164 96 L144 108 L128 82 L112 108 Z")
    e.shape("M104 128 H152 V138 H104 Z")
    up_arrow(e, 128, 160, 0.42)
    for cx, cy in ((92, 94), (128, 79), (164, 94)):
        e.raw('<circle cx="%d" cy="%d" r="5" fill="url(#e_metal)" stroke="%s"/>' % (cx, cy, e.edge))
    e.raw('<path d="M128 104 L133 111 L128 118 L123 111 Z" fill="#E0465E" stroke="#FFE2E6"/>')
    e.shine("M108 120 L98 100")
    return e.render()


def link(e, cx, cy, angle):
    """An oval chain link (a stroked capsule) turned to [angle]."""
    e.raw('<g transform="rotate(%s %s %s)">' % (angle, cx, cy))
    e.line("M%s %s H%s A13 13 0 0 1 %s %s H%s A13 13 0 0 1 %s %s Z" % (cx - 14, cy - 13, cx + 14, cx + 14, cy + 13, cx - 14, cx - 14, cy - 13), 9)
    e.raw("</g>")


def emblem_broken_chain():
    e = silver()
    # Two links pulled apart, sparks where the chain snapped.
    link(e, 94, 134, -35)
    link(e, 162, 94, -35)
    e.raw('<path d="M128 98 V108 M114 104 L121 111 M142 104 L135 111 M118 130 L124 122 M138 130 L132 122" stroke="#FFE59B" stroke-width="3.5" stroke-linecap="round"/>')
    return e.render()


def emblem_double_arrow():
    e = silver()
    up_arrow(e, 110, 122, 0.62)
    up_arrow(e, 146, 108, 0.62)
    return e.render()


def emblem_star(colors, r=46):
    e = Emblem(*colors)
    e.shape(star_points(128, 116, r, r * 0.45))
    # Lit facets, as on the Figma Spotless star: the upper-left arms brighter.
    e.raw('<path d="M128 %.1f L128 116 L%.1f %.1f Z" fill="#FFFBE0" opacity="0.35" transform="translate(0 0)"/>' % (116 - r + 2, 128 - r * 0.42, 116 - r * 0.13))
    return e.render()


def with_laurels(emblem, transform="translate(128 124) scale(0.74) translate(-128 -114)"):
    laurels, laurel_defs = borrow("grand_locksmith", ["grand-laurels"], "l_")
    body, defs = emblem
    return laurels + '<g transform="%s">%s</g>' % (transform, body), laurel_defs + defs


def legend_arrow():
    e = gold()
    up_arrow(e, 128, 112, 0.86)
    return e.render()


def grand_crown_arrow():
    return emblem_crown_arrow((GOLD, "#B37A2E", "#FFF3BE"))


def emblem_crest_frame(gem, gem_dark, metal_colors=None):
    """The crest frames' medal: a little square frame with a crystal at each
    corner and a crest gem on top, in the frame's colour (2026-12-07)."""
    e = Emblem(*(metal_colors or (GOLD, "#B37A2E", "#FFF3BE")))
    ring = ("M86 92 Q86 80 98 80 H158 Q170 80 170 92 V150 Q170 162 158 162 H98 Q86 162 86 150 Z "
            "M100 96 V146 Q100 148 102 148 H154 Q156 148 156 146 V96 Q156 94 154 94 H102 Q100 94 100 96 Z")
    e.shape(ring, "evenodd")
    e.shape("M114 80 L122 62 L128 70 L134 62 L142 80 Z")
    e.shine("M92 140 V94 Q92 86 100 86 H140", 2)
    e.raw('<radialGradient id="e_gem" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.3" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient>' % (gem, gem_dark))
    for x, y, r in ((93, 87, 8), (163, 87, 8), (93, 155, 8), (163, 155, 8), (128, 76, 9)):
        e.raw('<circle cx="%d" cy="%d" r="%d" fill="#08162B" transform="translate(0 3)"/>' % (x, y, r + 1))
        e.raw('<circle cx="%d" cy="%d" r="%d" fill="url(#e_gem)" stroke="#5A3A10" stroke-width="1.2"/>' % (x, y, r))
        e.raw('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#FFFFFF" opacity="0.85"/>' % (x - r * 0.35, y - r * 0.4, r * 0.28))
    return e.render()


MEDALS = {
    # id: (frame, ribbon, emblem, dial stops or None)
    "first_key": ("bronze", "chains", emblem_first_key, None),
    "chain_reaction": ("bronze", "clean", emblem_bolt, None),
    "clean_hands": ("bronze", "clean", emblem_check, None),
    "escape_artist": ("bronze", "levels", emblem_exit, None),
    "first_steps": ("bronze", "levels", emblem_footsteps, None),
    "emerald_finder": ("bronze", "emerald", emblem_emerald, None),
    "great_escape": ("silver", "levels", emblem_shield, None),
    "escape_veteran": ("silver", "levels", emblem_double_arrow, None),
    "chain_breaker": ("silver", "chains", emblem_broken_chain, None),
    "vault_breaker": ("silver", "vault", lambda: emblem_vault((SILVER, "#7A91A9", "#FFFFFF")), None),
    "master_escape": ("silver", "master", lambda: emblem_crown_arrow((SILVER, "#7A91A9", "#FFFFFF")), None),
    "escape_legend": ("gold", "levels", lambda: with_laurels(legend_arrow(), "translate(128 112) scale(0.92) translate(-128 -114)"), NAVY),
    "vault_master": ("gold", "vault", lambda: emblem_vault((GOLD, "#B37A2E", "#FFF3BE")), NAVY),
    "grand_escape": ("gold", "master", lambda: with_laurels(grand_crown_arrow(), "translate(128 116) scale(0.9) translate(-128 -114)"), NAVY),
    "weekly_seal": ("ring", "clean", lambda: emblem_star((GOLD, "#B37A2E", "#FFF3BE"), 48), None),
    # The crest frames (levels 100, 200, 350): green, gold, purple.
    "emerald_crest": ("silver", "emerald", lambda: emblem_crest_frame("#4BE38A", "#0E6A36"), None),
    "royal_crown": ("gold", "vault", lambda: emblem_crest_frame("#FF5560", "#8A0E1C"), NAVY),
    "mystic_crest": ("ring", "clean", lambda: emblem_crest_frame("#C9A2FF", "#4E1E9A", (SILVER, "#7A91A9", "#FFFFFF")), None),
}


def build(mid):
    kind, ribbon, make, dial = MEDALS[mid]
    frame_body, frame_defs = frame(kind, ribbon, dial)
    emblem_body, emblem_defs = make()
    return ('<svg width="256" height="256" viewBox="0 0 256 256" fill="none" xmlns="http://www.w3.org/2000/svg">'
            '<g>%s</g>%s<defs>%s%s</defs></svg>\n' % (frame_body, emblem_body, frame_defs, emblem_defs))


def main():
    os.makedirs(OUT, exist_ok=True)
    for mid in AS_DESIGNED:
        with open(os.path.join(OUT, mid + ".svg"), "w") as f:
            f.write(read(mid))
    for mid in MEDALS:
        with open(os.path.join(OUT, mid + ".svg"), "w") as f:
            f.write(build(mid))
    print("wrote %d medals" % (len(AS_DESIGNED) + len(MEDALS)))


if __name__ == "__main__":
    main()
