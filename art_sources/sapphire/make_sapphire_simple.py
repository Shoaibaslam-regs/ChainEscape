"""Sapphire theme: the simple sapphire arrow.

Balanced proportions: a modest faceted head and a thick sapphire shaft (the
body is the gem), silver bands at the neck and tail, and two plain fins.
No studs or small ornaments, so it stays clean on a board cell. Points up,
340 x 512 like the other arrow skins.

Writes art_sources/sapphire/sapphire_simple.svg and _locked.svg. Run:
  python3 art_sources/sapphire/make_sapphire_simple.py"""

from make_sapphire_arrow import HERE, INK, PALETTES, Svg, poly, star4


def make(p):
    s = Svg()
    g, m = p["gem"], p["metal"]
    # Fins: one flat face each, lit on the left.
    for side, col, edge in ((-1, g[2], g[1]), (1, g[4], g[3])):
        x = lambda dx: 170 + side * dx
        s.part(poly((x(30), 360), (x(96), 440), (x(96), 492), (x(30), 452)), col, 14)
        s.add(f'<path d="M{x(36)} 372 L{x(88)} 436" stroke="{edge}" stroke-width="5" stroke-linecap="round" opacity="0.8"/>')
    # Shaft: the sapphire body, thick and rounded.
    s.part("M140 176 H200 V470 A10 10 0 0 1 190 480 H150 A10 10 0 0 1 140 470Z", s.lin([g[1], g[3], g[5]], 140, 0, 200, 0), 14)
    s.add('<path d="M152 196 V456" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.45"/>')
    s.add(f'<path d="M188 196 V456" stroke="{g[5]}" stroke-width="5" stroke-linecap="round" opacity="0.5"/>')
    # Silver bands at the neck and the tail.
    def band(y):
        s.part(f"M132 {y} H208 V{y + 24} H132Z", s.lin(m[:4], 0, y, 0, y + 24), 12)
        s.add(f'<path d="M136 {y + 6} H204" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.7"/>')
    band(446)
    # Head: a faceted sapphire, no wider than the fins.
    outer = [(170, 14), (270, 158), (222, 192), (118, 192), (70, 158)]
    s.part(poly(*outer), g[3], 16)
    mid = (170, 150)
    facets = [((outer[0], outer[4], mid), g[1]), ((outer[0], mid, outer[1]), g[3]),
              ((outer[4], outer[3], mid), g[2]), ((outer[3], outer[2], mid), g[4]), ((outer[2], outer[1], mid), g[5])]
    for pts, col in facets:
        s.add(f'<path d="{poly(*pts)}" fill="{col}" stroke="{g[0]}" stroke-width="1.5" stroke-opacity="0.4" stroke-linejoin="round"/>')
    s.add('<path d="M92 150 L164 40" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.55"/>')
    # The neck band sits just under the head.
    band(194)
    if p["spark"]:
        s.add(star4(124, 92, 14))
    return s.out()


if __name__ == "__main__":
    for suffix, pal in PALETTES.items():
        (HERE / f"sapphire_simple{suffix}.svg").write_text(make(pal))
    print("wrote sapphire_simple.svg and sapphire_simple_locked.svg")
