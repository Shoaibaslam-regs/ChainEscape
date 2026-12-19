"""Chain & lock skins on the board, drawn like their Vault prize icons.

The prize icons (art_sources/vault/prize_icons) show each skin as big oval
links and a padlock. These are the same pieces at board size, so a skin
looks on the board just like the icon that revealed it:

  assets/chain_skins/<id>_link.svg       a face-on link, lying along +x
  assets/chain_skins/<id>_link_side.svg  a side-on (flatter) link
  assets/chain_skins/<id>_lock.svg       the padlock badge (dark disc, lock)

Sizes match Stamp's own link and badge pictures (logical px; drawn 2x for
smooth edges), so Stamp swaps them in without other changes.
Run from the project folder: python3 art_sources/chain_skins/make_skin_stamps.py"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "vault" / "prize_icons"))
import make_prize_icons as p  # noqa: E402

OUT = Path("assets/chain_skins")
# Stamp: LINK_CELL 200 -> ring radius 20; face height 13.2, side 6.
LINK = {"link": ((84, 61), 26.4), "link_side": ((87, 32), 12.0)}
BADGE = 120  # Stamp.padlock_badge picture (BADGE_UNIT 3)


def link_layers(ic, style, s):
    """The icon's link strokes (outline, body, detail, highlight), scaled."""
    if style == "rope":
        return [("#4A2E12", 17 * s, ""), (ic.lin(["#F2D7A0", "#C89A5A", "#8A5E2C"], 0, -9, 0, 9), 12 * s, ""),
                ("#7A4F22", 12 * s, f'stroke-dasharray="{4 * s:.2f} {5 * s:.2f}" opacity="0.75"'), ("#FFF1D0", 2 * s, 'opacity="0.6"')]
    if style == "crystal":
        return [("#3C7FA8", 16 * s, ""), (ic.lin(["#FFFFFF", "#BDEBFF", "#69C3EC"], 0, -9, 0, 9), 11 * s, ""), ("#FFFFFF", 2.4 * s, 'opacity="0.85"')]
    return [("#6B3F12", 17 * s, ""), (ic.metal("gold", 0, -9, 0, 9), 11 * s, ""), ("#FFF6CF", 2 * s, 'opacity="0.85"')]


def svg(ic, size, body):
    w, h = size
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w * 2}" height="{h * 2}" viewBox="0 0 {w} {h}">'
            f'<defs>{"".join(ic.defs)}</defs>{body}</svg>')


def make_link(key, style, kind):
    (w, h), height = LINK[kind]
    ic = p.Icon(f"{key}_{kind}")
    s = 0.7
    body = p.link(ic, w / 2, h / 2, 40, height, 0, link_layers(ic, style, s))
    return svg(ic, (w, h), body)


def make_lock(key, style):
    ic = p.Icon(f"{key}_lock")
    c = BADGE / 2
    disc = 51
    rim = {"rope": "#CF9F66", "crystal": "#FFFFFF", "gold": "#FFF4C4"}[style]
    body = (f'<circle cx="{c}" cy="{c + 6}" r="{disc}" fill="#000000" opacity="0.3"/>'
            f'<circle cx="{c}" cy="{c}" r="{disc}" fill="#0B0C10"/>'
            f'<circle cx="{c}" cy="{c}" r="{disc - 1.8}" fill="none" stroke="{rim}" stroke-width="3.6" opacity="0.4"/>')
    # The icon's padlock (72 wide), shrunk into the disc.
    if style == "rope":
        lock = p.padlock(ic, 0, 0, 72, "bronze")
    elif style == "crystal":
        lock = p.crystal_lock(ic, 0, 0, 72)
    else:
        lock = p.padlock(ic, 0, 0, 72, "gold", gem="ruby")
    body += f'<g transform="translate({c} {c + 13}) scale(0.68)">{lock}</g>'
    return svg(ic, (BADGE, BADGE), body)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for key, style in (("rope", "rope"), ("crystal", "crystal"), ("royal_gold", "gold")):
        for kind in LINK:
            (OUT / f"{key}_{kind}.svg").write_text(make_link(key, style, kind))
        (OUT / f"{key}_lock.svg").write_text(make_lock(key, style))
    print("wrote 9 skin stamps to", OUT)
