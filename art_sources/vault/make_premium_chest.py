"""Builds the premium chain chest parts (Figma: Gold Collection >
"Premium chain chest") from the original chest SVGs in original_chest/:
the infinity signs become gold chain links (front band and lid crest),
rubies sit in the corners, diamond studs line the gold rims, the front
panel is a richer purple, and soft top light / a gold shine are baked in.
The moving light (glints, gem flare, prize rays) is drawn in code.

Run: python3 art_sources/vault/make_premium_chest.py
"""
import re
from pathlib import Path

HERE = Path(__file__).parent
OUT = HERE.parent.parent / "assets" / "vault" / "chest"

GOLD_STOPS = ('<stop offset="0" stop-color="#FFF4C2"/><stop offset="0.3" stop-color="#FFDC77"/>'
              '<stop offset="0.55" stop-color="#DA9A35"/><stop offset="0.8" stop-color="#85501D"/>'
              '<stop offset="1" stop-color="#F4C96C"/>')


def strokes(d, layers):
    return "".join(f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>' for c, w in layers)


def rr(x, y, w, h, r):
    return (f"M{x+r} {y} H{x+w-r} A{r} {r} 0 0 1 {x+w} {y+r} V{y+h-r} A{r} {r} 0 0 1 {x+w-r} {y+h} "
            f"H{x+r} A{r} {r} 0 0 1 {x} {y+h-r} V{y+r} A{r} {r} 0 0 1 {x+r} {y} Z")


def chain_band():
    """Two short chains (3 links + 2 side links each), 310 x 42."""
    layers = [("#301B30", 9), ("url(#pc_band)", 5.5), ("#FFF0B5", 1.2)]
    out = ""
    for x0 in (0, 212):
        for cx in (15, 49, 83):
            out += strokes(rr(x0 + cx - 13, 9, 26, 24, 10), layers)
        for bx in (32, 66):
            x = x0 + bx - 11
            out += (f'<rect x="{x}" y="17.5" width="22" height="7" rx="3.5" fill="url(#pc_band)" stroke="#301B30" stroke-width="2"/>'
                    f'<rect x="{x+3}" y="18.6" width="16" height="1.4" rx="0.7" fill="#FFF0B5"/>')
    return out


def chain_crest():
    """Two interlocked links, 142 x 73."""
    layers = [("#261039", 17), ("#704017", 14), ("url(#pc_crest)", 10), ("#FFF3BD", 1.8)]
    over = "M50 6 H62 A17 17 0 0 1 79 23 V42"
    return strokes(rr(9, 6, 70, 50, 17), layers) + strokes(rr(63, 17, 70, 50, 17), layers) + strokes(over, layers[1:])


def ruby(cx, cy):
    return (f'<g transform="translate({cx - 8} {cy - 8})"><path d="M8 0.8 L15.2 8 L8 15.2 L0.8 8 Z" fill="url(#pc_ruby)" stroke="#5A3410" stroke-width="1.2"/>'
            '<path d="M8 3.5 L12.5 8 L8 12.5 L3.5 8 Z" fill="none" stroke="#FFC2C2" stroke-width="0.7" opacity="0.8"/>'
            '<path d="M5.2 5.6 L7.4 3.6" stroke="#FFFFFF" stroke-width="1" stroke-linecap="round"/></g>')


def stud(cx, cy):
    return (f'<g transform="translate({cx - 7} {cy - 7})"><circle cx="7" cy="7" r="6" fill="#8A5A1C"/><circle cx="7" cy="7" r="4.6" fill="url(#pc_stud)"/>'
            '<path d="M7 2.4 L8.2 7 L7 11.6 L5.8 7 Z M2.4 7 L7 5.8 L11.6 7 L7 8.2 Z" fill="#FFFFFF" opacity="0.55"/>'
            '<circle cx="5.3" cy="5.2" r="1" fill="#FFFFFF"/></g>')


BODY_DEFS = (
    f'<linearGradient id="pc_band" x1="0" y1="6" x2="0" y2="36" gradientUnits="userSpaceOnUse">{GOLD_STOPS}</linearGradient>'
    '<linearGradient id="pc_ruby" x1="0" y1="0" x2="16" y2="16" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FF8A8A"/>'
    '<stop offset="0.5" stop-color="#D3162F"/><stop offset="1" stop-color="#6E0716"/></linearGradient>'
    '<radialGradient id="pc_stud" cx="5" cy="5" r="8" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFFFFF"/>'
    '<stop offset="0.55" stop-color="#DDF3FF"/><stop offset="1" stop-color="#7FB6D9"/></radialGradient>'
    '<linearGradient id="pc_toplight" x1="216" y1="89" x2="216" y2="215.5" gradientUnits="userSpaceOnUse">'
    '<stop offset="0" stop-color="#FFFFFF" stop-opacity="0.34"/><stop offset="0.45" stop-color="#FFFFFF" stop-opacity="0.06"/>'
    '<stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></linearGradient>'
    '<linearGradient id="pc_sweep" x1="1" y1="67" x2="130.442" y2="374.514" gradientUnits="userSpaceOnUse">'
    '<stop offset="0.3" stop-color="#FFFFFF" stop-opacity="0"/><stop offset="0.4" stop-color="#FFFFFF" stop-opacity="0.3"/>'
    '<stop offset="0.43" stop-color="#FFFFFF" stop-opacity="0.6"/><stop offset="0.46" stop-color="#FFFFFF" stop-opacity="0.3"/>'
    '<stop offset="0.52" stop-color="#FFFFFF" stop-opacity="0"/><stop offset="0.6" stop-color="#FFFFFF" stop-opacity="0.15"/>'
    '<stop offset="0.63" stop-color="#FFFFFF" stop-opacity="0"/></linearGradient>')
PANEL = "M40 89H392L386 208C272.667 218 159.333 218 46 208L40 89Z"
FRONT = "M1 67H431L420 221C418.667 229.667 413 236 403 240C278.333 250.667 153.667 250.667 29 240C19 238 13.3333 231.667 12 221L1 67Z"
PANEL_COLORS = ["#C799FF", "#7D40D1", "#4F1F8C", "#290D4A", "#6B33A8"]


def build_body():
    svg = (HERE / "original_chest" / "body.svg").read_text()
    # The two infinity signs (shadow, gold and highlight strokes) become chains.
    infinity = re.findall(r'<path id="Vector_2[012]"[^>]*/>\n', svg)
    assert len(infinity) == 3, "infinity strokes not found"
    svg = svg.replace(infinity[0], f'<g transform="translate(61 119.609)">{chain_band()}</g>\n')
    for line in infinity[1:]:
        svg = svg.replace(line, "")
    # Top light over the purple panel.
    panel_line = re.search(r'<path id="Vector_8"[^>]*/>\n', svg).group(0)
    svg = svg.replace(panel_line, panel_line + f'<path d="{PANEL}" fill="url(#pc_toplight)"/>\n')
    # Richer jewel purple.
    panel_def = re.search(r'<linearGradient id="paint4_linear_0_4".*?</linearGradient>', svg, re.S).group(0)
    stops = re.findall(r'stop-color="#[0-9A-Fa-f]{6}"', panel_def)
    assert len(stops) == len(PANEL_COLORS)
    new_def = panel_def
    for old, color in zip(stops, PANEL_COLORS):
        new_def = new_def.replace(old, f'stop-color="{color}"', 1)
    svg = svg.replace(panel_def, new_def)
    # Gold shine, rubies in the corners, diamond studs on the rims.
    extras = f'<path d="{FRONT}" fill="url(#pc_sweep)"/>\n'
    extras += "".join(ruby(x, y) for x, y in [(41.5, 103), (390.5, 103), (56.5, 208), (375.5, 208)])
    extras += "".join(stud(x, y) for y in (78, 232) for x in (104, 146, 286, 328))
    body_end = svg.index("</g>\n<defs>")
    svg = svg[:body_end] + extras + "\n" + svg[body_end:]
    svg = svg.replace("<defs>", "<defs>" + BODY_DEFS, 1)
    (OUT / "body.svg").write_text(svg)


LID_PANEL_LIGHT = ('<radialGradient id="pc_lidlight" cx="161" cy="40" r="190" gradientUnits="userSpaceOnUse">'
                   '<stop offset="0" stop-color="#FFFFFF" stop-opacity="0.3"/><stop offset="0.55" stop-color="#FFFFFF" stop-opacity="0.05"/>'
                   '<stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient>')


def build_lid():
    svg = (HERE / "original_chest" / "lid.svg").read_text()
    # The crest's infinity (and its centre twist) becomes two interlocked links.
    infinity = re.findall(r'<path id="lid_c_Vector(?:_[2-7])?"[^>]*/>\n', svg)
    assert len(infinity) == 7, f"crest strokes: {len(infinity)}"
    for line in infinity:
        svg = svg.replace(line, "")
    crest = (f'<g transform="translate(125 80.5)"><defs><linearGradient id="pc_crest" x1="0" y1="0" x2="0" y2="73" '
             f'gradientUnits="userSpaceOnUse">{GOLD_STOPS}</linearGradient></defs>{chain_crest()}</g>')
    svg = svg.replace("</g></svg>", "</g>" + crest + "</svg>")
    # Soft light from above on the purple panel.
    panel = re.search(r'<path id="lid_b_Vector" d="([^"]+)"[^>]*/>\n', svg)
    svg = svg.replace(panel.group(0), panel.group(0) + f'<defs>{LID_PANEL_LIGHT}</defs><path d="{panel.group(1)}" fill="url(#pc_lidlight)"/>\n')
    (OUT / "lid.svg").write_text(svg)


if __name__ == "__main__":
    build_body()
    build_lid()
    print("wrote", OUT / "body.svg", OUT / "lid.svg")
