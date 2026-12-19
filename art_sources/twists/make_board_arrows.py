"""Board arrows for the twists: the premium Figma twist art (see
make_twist_states.py), the arrow alone (no state effects), cropped to the
arrow and without <text> (the game can't render it; it draws any numbers
itself). The arrow points right (+x), like ArrowView's local space.

Run: python3 art_sources/twists/make_board_arrows.py
Writes assets/arrow_skins/twists/<twist>.svg.
"""
import re
from pathlib import Path

import make_twist_states as t

OUT = Path(__file__).resolve().parents[2] / "assets" / "arrow_skins" / "twists"
# The arrow's bounds in the 256 x 256 state art, with room for the strokes.
VIEW = (40, 72, 180, 112)

BOARD = {
    "bomb": (t.BOMB, lambda a: t.display(a, "", "#FF5A4A", 0.5), 0.0),
    "heavy": (t.HEAVY, t.weight_emblem, 0.0),
    "ghost": (t.GHOST, lambda a: t.ghost_emblem(a), 0.3),
    "electric": (t.ELECTRIC, lambda a: t.bolt_emblem(), 0.35),
    "wind": (t.WIND, lambda a: t.swirl_emblem(), 0.0),
    "magnet": (t.MAGNET, t.magnet_emblem, 0.2),
    "freeze": (t.FREEZE, lambda a: t.clock_emblem(a), 0.0),
}


def board_svg(name):
    pal, emblem, glow = BOARD[name]
    a = t.Art(f"board_{name}")
    a.add(t.arrow(a, pal, emblem(a), core_glow=glow))
    if name == "bomb":
        # The fuse rope, bolder than the state art's so it reads on a board
        # cell (its spark is drawn by the game, so it can burn).
        rope = "M98 108 C95 98 105 92 100 82"
        a.add(f'<path d="{rope}" fill="none" stroke="#3A2410" stroke-width="9" stroke-linecap="round"/>'
              f'<path d="{rope}" fill="none" stroke="#C89A5A" stroke-width="5" stroke-linecap="round"/>'
              f'<path d="{rope}" fill="none" stroke="#5A3A1E" stroke-width="5" stroke-linecap="butt" stroke-dasharray="3 4"/>')
    x, y, w, h = VIEW
    body = re.sub(r"<text[^>]*>.*?</text>", "", "".join(a.body))
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w * 2}" height="{h * 2}" viewBox="{x} {y} {w} {h}">'
            f'<defs>{"".join(a.defs)}</defs>{body}</svg>')


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name in BOARD:
        (OUT / f"{name}.svg").write_text(board_svg(name))
    print(len(BOARD), "board arrows")
