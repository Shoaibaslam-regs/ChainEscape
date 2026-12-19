"""Writes the premium card art (assets/cards), all original:
- card_dark.svg / card_light.svg: inner cards (corner 28, fine gold edge);
- card_quiet_dark.svg / card_quiet_light.svg: the same with a steel edge;
- frame_dark.svg / frame_light.svg: pop-up cards (corner 44, bold gold edge);
- count_badge.svg: the crystal gold count badge (chests waiting).
Each card is a 9-patch: a soft top-to-bottom fill, a gold edge bright at
the top and deeper below, and a fine light line inside the top edge.
Run from the project folder: python3 art_sources/cards/make_cards.py"""

LOOKS = {
    "dark": {"fill": ("#222A44", "#151B2E"), "edge": ("#F7DC92", "#D4A24A", "#8F6522"), "edge_alpha": (0.95, 0.6, 0.75), "shine": ("#FFFFFF", 0.14)},
    "light": {"fill": ("#FFFFFF", "#FBF4E6"), "edge": ("#F2D489", "#D9AE55", "#B5852F"), "edge_alpha": (1.0, 0.75, 0.9), "shine": ("#FFFFFF", 0.9)},
    # Quiet: the same card with a soft steel edge (not earned yet).
    "quiet_dark": {"fill": ("#1E2540", "#151B2E"), "edge": ("#5A6684", "#3A4460", "#2C3550"), "edge_alpha": (0.9, 0.7, 0.8), "shine": ("#FFFFFF", 0.08)},
    "quiet_light": {"fill": ("#FFFFFF", "#F7F3EA"), "edge": ("#E4DED0", "#D8D1C1", "#CBC3B1"), "edge_alpha": (1.0, 1.0, 1.0), "shine": ("#FFFFFF", 0.9)},
}


def card(size, radius, border, look):
    l = LOOKS[look]
    h = border / 2
    inner = radius - border
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">
<defs>
<linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{l["fill"][0]}"/><stop offset="1" stop-color="{l["fill"][1]}"/></linearGradient>
<linearGradient id="e" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{l["edge"][0]}" stop-opacity="{l["edge_alpha"][0]}"/><stop offset="0.5" stop-color="{l["edge"][1]}" stop-opacity="{l["edge_alpha"][1]}"/><stop offset="1" stop-color="{l["edge"][2]}" stop-opacity="{l["edge_alpha"][2]}"/></linearGradient>
<linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{l["shine"][0]}" stop-opacity="{l["shine"][1]}"/><stop offset="1" stop-color="{l["shine"][0]}" stop-opacity="0"/></linearGradient>
</defs>
<rect x="{h}" y="{h}" width="{size - border}" height="{size - border}" rx="{radius - h}" fill="url(#f)" stroke="url(#e)" stroke-width="{border}"/>
<path d="M{border + inner * 0.6} {border + 1.2} H{size - border - inner * 0.6}" stroke="url(#s)" stroke-width="1.6" stroke-linecap="round"/>
</svg>
'''


BADGE = '''<svg xmlns="http://www.w3.org/2000/svg" width="68" height="68" viewBox="0 0 68 68">
<defs>
<radialGradient id="g" cx="0.4" cy="0.3" r="0.8"><stop offset="0" stop-color="#FFF6D2"/><stop offset="0.45" stop-color="#F5CB5C"/><stop offset="1" stop-color="#C08419"/></radialGradient>
<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE9A8"/><stop offset="1" stop-color="#8C5A0E"/></linearGradient>
</defs>
<circle cx="34" cy="34" r="31" fill="url(#rim)"/>
<circle cx="34" cy="34" r="27" fill="url(#g)"/>
<path d="M14 30 Q20 12 38 10 Q26 18 22 32 Z" fill="#FFFFFF" fill-opacity="0.55"/>
<path d="M48 50 L52 46 L56 50 L52 54 Z" fill="#FFFFFF" fill-opacity="0.7"/>
</svg>
'''

if __name__ == "__main__":
    for look in LOOKS:
        open(f"assets/cards/card_{look}.svg", "w").write(card(128, 28, 2.5, look))
        if not look.startswith("quiet"):
            open(f"assets/cards/frame_{look}.svg", "w").write(card(200, 44, 5, look))
    open("assets/cards/count_badge.svg", "w").write(BADGE)
    print("wrote assets/cards")
