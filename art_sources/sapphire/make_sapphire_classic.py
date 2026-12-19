"""Sapphire theme: the classic sapphire arrow.

The game's plain arrow shape (a wide triangular head on a straight stem),
cut like a sapphire: each half of the head and stem is a facet, lit on the
left and deep on the right, with a ridge down the middle and a bevelled
gem-cut end. Points up, 340 x 512 like the other arrow skins.

Writes art_sources/sapphire/sapphire_classic.svg and _locked.svg. Run:
  python3 art_sources/sapphire/make_sapphire_classic.py"""

from make_sapphire_arrow import HERE, PALETTES, Svg, poly, star4


def make(p):
    s = Svg()
    g = p["gem"]
    # Silhouette: head (tip, wings) and stem with a gem-cut end.
    shape = [(170, 18), (310, 222), (226, 222), (226, 470), (204, 494), (136, 494), (114, 470), (114, 222), (30, 222)]
    s.part(poly(*shape), g[3], 18)
    ridge_top, ridge_base, ridge_end = (170, 18), (170, 196), (170, 494)
    # Head facets: left lit, right deep, and a bevel along the base.
    s.add(f'<path d="{poly((170, 18), (30, 222), (114, 222), ridge_base)}" fill="{s.lin([g[0], g[1], g[2]], 60, 60, 170, 222)}"/>')
    s.add(f'<path d="{poly((170, 18), ridge_base, (226, 222), (310, 222))}" fill="{s.lin([g[3], g[4], g[5]], 170, 60, 300, 222)}"/>')
    s.add(f'<path d="{poly((114, 222), ridge_base, (226, 222))}" fill="{g[2]}"/>')
    # Stem facets: a lit left half, a deep right half.
    s.add(f'<path d="{poly((114, 222), (170, 196), (170, 494), (136, 494), (114, 470))}" fill="{s.lin([g[1], g[2]], 114, 0, 170, 0)}"/>')
    s.add(f'<path d="{poly((170, 196), (226, 222), (226, 470), (204, 494), (170, 494))}" fill="{s.lin([g[3], g[4]], 170, 0, 226, 0)}"/>')
    # Facet edges: thin light lines.
    s.add(f'<path d="M170 18 L170 494 M114 222 L170 196 L226 222" fill="none" stroke="{g[0]}" stroke-width="2" opacity="0.45"/>')
    # Light: a streak on the head, one down the stem, a sparkle.
    s.add('<path d="M62 204 L160 50" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.6"/>')
    s.add('<path d="M132 238 V462" stroke="#FFFFFF" stroke-width="6" stroke-linecap="round" opacity="0.4"/>')
    if p["spark"]:
        s.add(star4(112, 118, 15))
    return s.out()


if __name__ == "__main__":
    for suffix, pal in PALETTES.items():
        (HERE / f"sapphire_classic{suffix}.svg").write_text(make(pal))
    print("wrote sapphire_classic.svg and sapphire_classic_locked.svg")
