"""Sapphire theme: the "Sapphire Crown" arrow (new premium design).

A faceted sapphire arrowhead in a white-gold bezel, a collar set with a
round cabochon sapphire, a silver shaft with a blue inlay and diamond
studs, crystal fins and a sapphire pommel. Points up, 340 x 512 like the
other arrow skins. Every part has a dark navy outline so it reads on a
small board cell.

Writes art_sources/sapphire/sapphire_crown.svg and _locked.svg (the chained
look: copper metal, dimmed stones). Run from the project folder:
  python3 art_sources/sapphire/make_sapphire_arrow.py"""

from pathlib import Path

HERE = Path(__file__).parent
INK = "#0B1838"

PALETTES = {
    "": {
        "gem": ["#E4F0FF", "#9CC4FF", "#5B9BFF", "#2F6FE0", "#1E4FC0", "#0E2A6B"],
        "metal": ["#FFFFFF", "#E6ECF5", "#A9B6CC", "#6B7891", "#D9E2EF"],
        "trim": ["#FFF6CF", "#F2CF74", "#C8922E", "#8A5A12"],
        "glow": "#6FA8FF", "glow_a": 0.45, "spark": 1.0,
    },
    "_locked": {
        "gem": ["#D9DEE8", "#A7B2C6", "#7F8CA6", "#5E6A84", "#47526A", "#2A3142"],
        "metal": ["#FFE3CF", "#F8D5C0", "#C27A52", "#66351C", "#E0A27E"],
        "trim": ["#F8D5C0", "#D39A74", "#9A5A36", "#5A2E16"],
        "glow": "#C27A52", "glow_a": 0.0, "spark": 0.0,
    },
}


class Svg:
    def __init__(self):
        self.defs, self.under, self.body, self.n = [], [], [], 0

    def lin(self, stops, x1, y1, x2, y2):
        self.n += 1
        gid = f"g{self.n}"
        s = "".join(f'<stop offset="{i / (len(stops) - 1):.3f}" stop-color="{c}"/>' for i, c in enumerate(stops))
        self.defs.append(f'<linearGradient id="{gid}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{s}</linearGradient>')
        return f"url(#{gid})"

    def rad(self, color, cx, cy, r, a):
        self.n += 1
        gid = f"g{self.n}"
        self.defs.append(f'<radialGradient id="{gid}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{r}">'
                         f'<stop offset="0" stop-color="{color}" stop-opacity="{a}"/><stop offset="1" stop-color="{color}" stop-opacity="0"/></radialGradient>')
        return f"url(#{gid})"

    def part(self, d, fill, outline=12):
        """A shape: its navy outline goes under every fill, so parts merge."""
        self.under.append(f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{outline}" stroke-linejoin="round"/>')
        self.body.append(f'<path d="{d}" fill="{fill}"/>')

    def add(self, s):
        self.body.append(s)

    def out(self, glow=""):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="340" height="512" viewBox="0 0 340 512">'
                f'<defs>{"".join(self.defs)}</defs>{glow}{"".join(self.under)}{"".join(self.body)}</svg>')


def poly(*pts):
    return "M" + " L".join(f"{x} {y}" for x, y in pts) + "Z"


def star4(cx, cy, r, a=1.0):
    k = r * 0.18
    return (f'<path d="M{cx} {cy - r} C{cx + k} {cy - k} {cx + k} {cy - k} {cx + r} {cy} C{cx + k} {cy + k} {cx + k} {cy + k} {cx} {cy + r} '
            f'C{cx - k} {cy + k} {cx - k} {cy + k} {cx - r} {cy} C{cx - k} {cy - k} {cx - k} {cy - k} {cx} {cy - r}Z" fill="#FFFFFF" opacity="{a}"/>')


def make(p):
    s = Svg()
    g, m, t = p["gem"], p["metal"], p["trim"]
    glow = f'<ellipse cx="170" cy="140" rx="160" ry="150" fill="{s.rad(p["glow"], 170, 140, 160, p["glow_a"])}"/>' if p["glow_a"] else ""

    # --- Fins: two crystal blades either side of the tail --------------------
    for side in (-1, 1):
        x = lambda dx: 170 + side * dx
        s.part(poly((x(12), 378), (x(84), 452), (x(74), 498), (x(12), 456)), g[3])
        # Lit outer half, deep inner half.
        s.add(f'<path d="{poly((x(12), 378), (x(84), 452), (x(42), 448))}" fill="{g[2] if side < 0 else g[4]}"/>')
        s.add(f'<path d="{poly((x(42), 448), (x(84), 452), (x(74), 498))}" fill="{g[4] if side < 0 else g[5]}"/>')
        s.add(f'<path d="{poly((x(12), 456), (x(42), 448), (x(74), 498))}" fill="{g[3]}"/>')
        s.add(f'<path d="M{x(18)} 392 L{x(70)} 446" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.55"/>')

    # --- Shaft: silver with a blue inlay -----------------------------------------
    s.part("M156 246 H184 V468 H156Z", s.lin(m[:4], 156, 0, 184, 0), 12)
    s.add(f'<path d="M166 270 H174 V452 H166Z" fill="{s.lin([g[2], g[4]], 0, 270, 0, 452)}"/>')
    s.add('<path d="M160 250 V464" stroke="#FFFFFF" stroke-width="2.5" opacity="0.7"/>')
    for y in (304, 344, 384, 424):
        s.add(f'<path d="{poly((170, y - 9), (179, y), (170, y + 9), (161, y))}" fill="{m[0]}" stroke="{m[3]}" stroke-width="2"/>'
              f'<path d="{poly((170, y - 5), (175, y), (170, y + 5), (165, y))}" fill="{g[1]}"/>')

    # --- Pommel: a sapphire on the tail ------------------------------------------
    s.part(poly((170, 448), (192, 470), (170, 504), (148, 470)), s.lin(t, 148, 448, 192, 504), 12)
    s.add(f'<path d="{poly((170, 456), (184, 470), (170, 494), (156, 470))}" fill="{g[3]}"/>')
    s.add(f'<path d="{poly((170, 456), (184, 470), (170, 472))}" fill="{g[1]}"/>')
    s.add(f'<path d="{poly((156, 470), (170, 472), (170, 494))}" fill="{g[5]}"/>')

    # --- Head: a faceted kite-cut sapphire in a white-gold bezel ------------------
    outer = [(170, 8), (298, 166), (218, 226), (170, 240), (122, 226), (42, 166)]
    s.part(poly(*outer), s.lin(t, 42, 8, 298, 240), 14)
    stone = [(170, 26), (278, 164), (212, 214), (170, 226), (128, 214), (62, 164)]
    table = [(170, 70), (230, 158), (170, 196), (110, 158)]
    s.add(f'<path d="{poly(*stone)}" fill="{g[3]}"/>')
    # Crown facets: lit on the upper left, deep on the lower right.
    facets = [
        ((stone[0], stone[5], table[3], table[0]), g[1]),
        ((stone[0], table[0], table[1], stone[1]), g[3]),
        ((stone[5], stone[4], table[3]), g[2]),
        ((stone[4], stone[3], table[2], table[3]), g[4]),
        ((stone[3], stone[2], table[1], table[2]), g[5]),
        ((stone[2], stone[1], table[1]), g[4]),
    ]
    for pts, col in facets:
        s.add(f'<path d="{poly(*pts)}" fill="{col}" stroke="{g[0]}" stroke-width="1.2" stroke-opacity="0.35" stroke-linejoin="round"/>')
    s.add(f'<path d="{poly(*table)}" fill="{s.lin([g[1], g[2], g[4]], 110, 70, 230, 196)}" stroke="{g[0]}" stroke-width="1.6" stroke-opacity="0.6" stroke-linejoin="round"/>')
    # Star facets inside the table, and the light streaks.
    s.add(f'<path d="M170 70 L170 196 M110 158 L230 158" stroke="{g[0]}" stroke-width="1.2" opacity="0.35"/>')
    s.add(f'<path d="{poly((170, 76), (196, 118), (170, 112))}" fill="#FFFFFF" opacity="0.35"/>')
    s.add('<path d="M84 150 L160 40" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.5"/>')
    s.add('<path d="M100 166 L132 120" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.35"/>')
    # Bezel shine along the upper-left edge.
    s.add('<path d="M52 162 L168 18" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.75"/>')

    # --- Collar: a white-gold band set with a round cabochon -----------------------
    s.part("M128 230 H212 A10 10 0 0 1 222 240 V258 A10 10 0 0 1 212 268 H128 A10 10 0 0 1 118 258 V240 A10 10 0 0 1 128 230Z", s.lin(t, 0, 230, 0, 268), 12)
    s.add('<path d="M128 236 H212" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.6"/>')
    s.add(f'<circle cx="170" cy="249" r="17" fill="{t[3]}"/>'
          f'<circle cx="170" cy="249" r="13" fill="{s.lin([g[1], g[3], g[5]], 160, 238, 180, 262)}"/>'
          f'<ellipse cx="165" cy="243" rx="5" ry="3.5" fill="#FFFFFF" opacity="0.85"/>')
    for cx in (134, 206):
        s.add(f'<circle cx="{cx}" cy="249" r="5" fill="{m[0]}" stroke="{t[3]}" stroke-width="2"/>')

    if p["spark"]:
        s.add(star4(118, 92, 16) + star4(250, 196, 9, 0.9) + star4(208, 470, 8, 0.85))
    return s.out(glow)


if __name__ == "__main__":
    for suffix, pal in PALETTES.items():
        (HERE / f"sapphire_crown{suffix}.svg").write_text(make(pal))
    print("wrote sapphire_crown.svg and sapphire_crown_locked.svg")


def padlock():
    """The theme's padlock: a sapphire-blue lock, silver shackle, gem keyhole."""
    s = Svg()
    shackle = "M42 70 V44 A28 28 0 0 1 98 44 V70"
    body = (f'<path d="{shackle}" fill="none" stroke="{INK}" stroke-width="22" stroke-linecap="round"/>'
            f'<path d="{shackle}" fill="none" stroke="{s.lin(["#FFFFFF", "#C9D3E3", "#6B7891"], 42, 0, 98, 0)}" stroke-width="12" stroke-linecap="round"/>'
            f'<path d="M48 66 V44 A22 22 0 0 1 64 23" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.7"/>'
            f'<rect x="16" y="64" width="108" height="70" rx="16" fill="{INK}"/>'
            f'<rect x="22" y="70" width="96" height="58" rx="11" fill="{s.lin(["#8FB0FF", "#2F5FD0", "#173273"], 22, 70, 80, 140)}"/>'
            f'<rect x="28" y="76" width="84" height="46" rx="8" fill="none" stroke="#FFFFFF" stroke-width="2" opacity="0.45"/>'
            f'<path d="M34 86 H88" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" opacity="0.55"/>'
            f'<path d="{poly((70, 86), (86, 100), (70, 120), (54, 100))}" fill="#F2CF74" stroke="#8A5A12" stroke-width="2"/>'
            f'<path d="{poly((70, 92), (80, 100), (70, 113), (60, 100))}" fill="{s.lin(["#E4F0FF", "#5B9BFF", "#0E2A6B"], 60, 92, 80, 113)}"/>'
            + star4(36, 82, 8))
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="140" height="150" viewBox="0 0 140 150"><defs>{"".join(s.defs)}</defs>{body}</svg>')


def chain():
    """Three silver links with a blue sheen (the theme's chain)."""
    s = Svg()
    out = ""
    for i, (x, a) in enumerate(((40, 0), (88, 90), (136, 0))):
        d = "M-24 -14 H24 A14 14 0 0 1 24 14 H-24 A14 14 0 0 1 -24 -14Z" if a == 0 else "M-22 -6 H22 A6 6 0 0 1 22 6 H-22 A6 6 0 0 1 -22 -6Z"
        out += (f'<g transform="translate({x} 30)"><path d="{d}" fill="none" stroke="{INK}" stroke-width="13"/>'
                f'<path d="{d}" fill="none" stroke="{s.lin(["#FFFFFF", "#C9D3E3", "#6B7891"], 0, -20, 0, 20)}" stroke-width="7"/>'
                f'<path d="{d}" fill="none" stroke="#8FB0FF" stroke-width="1.6" opacity="0.6"/></g>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="176" height="60" viewBox="0 0 176 60"><defs>{"".join(s.defs)}</defs>{out}</svg>'


(HERE / "sapphire_padlock.svg").write_text(padlock())
(HERE / "sapphire_chain.svg").write_text(chain())
