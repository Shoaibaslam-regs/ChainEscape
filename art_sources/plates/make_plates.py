"""Name plates (Vault prizes): the bar behind the player's name.

Drawn exactly like the plates' prize icons (art_sources/vault/prize_icons,
plate_icon): a chamfered metal plaque with a dark outline, an inset
rounded panel with its own colour, a lit line along the panel, a gleam on
the top-left corner, and a gem or stud at each end. Every gradient runs
top to bottom, so the middle is the same in every column: the game
stretches only the middle (3-slice) and the end caps keep their shape.

Writes art_sources/plates/svg/<id>.svg and <id>_bare.svg (no end
ornaments; for Profile, where the flag and the pencil sit on the ends).
Then run tools/render_plates.gd to turn them into assets/plates/*.png:
  python3 art_sources/plates/make_plates.py
  $G --headless --path . -s tools/render_plates.gd"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "vault" / "prize_icons"))
import make_prize_icons as p  # noqa: E402

PLATE_W, PLATE_H = 720, 160
OUT = Path(__file__).parent / "svg"

# The prize icons' plates: rim metal, panel colours, end ornament.
PLATES = {
    "bronze_plate": ("bronze", ["#F2B98A", "#C98150", "#8A4E2A"], None),
    "silver_plate": ("silver", ["#FFFFFF", "#D3DAE3", "#9AA6B6"], None),
    "gold_plate": ("gold", ["#FFF0B0", "#F2C35A", "#C08428"], "ruby"),
    "emerald_plate": ("gold", ["#5FE0A0", "#1C9A5E", "#0B5233"], "emerald"),
    # Was black (Obsidian); now Amethyst, so it never looks like the Royal Plate.
    # The id stays, so players who found it keep it.
    "obsidian_plate": ("gold", ["#B98AF0", "#6A2FB8", "#2E0F5E"], "amethyst"),
    "diamond_plate": ("silver", ["#FFFFFF", "#E4F6FF", "#A9D8F2"], "diamond"),
}


def make(name, spec, bare=False):
    rim, panel, gem = spec
    ic = p.Icon(name + ("_bare" if bare else ""))
    k = 128 / 72  # the icon's plate is 72 high
    x, y, w, h = 8.0, 12.0, PLATE_W - 16.0, 128.0
    c = 20 * k
    def octagon(dy=0.0):
        return (f"M{x + c} {y + dy} H{x + w - c} L{x + w} {y + c + dy} V{y + h - c + dy} L{x + w - c} {y + h + dy} "
                f"H{x + c} L{x} {y + h - c + dy} V{y + c + dy}Z")
    out = OUT
    ic.add(f'<path d="{octagon(6)}" fill="#000000" opacity="0.3"/>')
    ic.add(f'<path d="{octagon()}" fill="{ic.metal(rim, 0, y, 0, y + h)}" stroke="{p.OUTLINE[rim]}" stroke-width="{4 * k:.1f}" stroke-linejoin="round"/>')
    px, py, pw, ph = x + 22 * k, y + 12 * k, w - 44 * k, h - 24 * k
    ic.add(f'<path d="{p.rrect(px, py, pw, ph, 10 * k)}" fill="{ic.lin(panel, 0, py, 0, py + ph)}" stroke="{p.OUTLINE[rim]}" stroke-width="{2.5 * k:.1f}"/>')
    ic.add(f'<path d="M{px + 10 * k} {py + 8 * k} H{px + pw - 10 * k}" stroke="#FFFFFF" stroke-width="{3 * k:.1f}" stroke-linecap="round" opacity="0.45"/>')
    ic.add(f'<path d="M{px + 26 * k} {py + ph / 2 + 2 * k} H{px + pw - 26 * k}" stroke="#FFFFFF" stroke-width="{5 * k:.1f}" stroke-linecap="round" opacity="0.22"/>')
    ic.add(f'<path d="M{x + 6 * k} {y + 20 * k} L{x + 22 * k} {y + 4 * k} H{x + 78 * k}" fill="none" stroke="#FFFFFF" stroke-width="{2.5 * k:.1f}" stroke-linecap="round" opacity="0.7"/>')
    if not bare:
        for ex in (x + 11 * k, x + w - 11 * k):
            if gem:
                ic.add(f'<g transform="translate({ex} {y + h / 2}) scale({k})">{p.gem_shape(ic, 0, 0, 9, gem)}</g>')
            else:
                ic.add(f'<circle cx="{ex}" cy="{y + h / 2}" r="{5 * k}" fill="{ic.metal(rim, ex - 5 * k, 0, ex + 5 * k, 0)}" stroke="{p.OUTLINE[rim]}" stroke-width="{2 * k:.1f}"/>')
        ic.add(p.star4(x + w - 30 * k, y + 0.5 * k, 10 * k, "#FFFFFF", 0.9))
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{PLATE_W}" height="{PLATE_H}" viewBox="0 0 {PLATE_W} {PLATE_H}">'
           f'<defs>{"".join(ic.defs)}</defs>{"".join(ic.body)}</svg>')
    (out / f"{name}{'_bare' if bare else ''}.svg").write_text(svg)


def make_royal(name="royal_plate", bare=False):
    """The Royal Name Plate (Shop, Royal Set), dressed like the Sovereign
    Crown it is sold with: the same bar as the other plates, a polished gold
    rim with a pearl-bead line, black enamel edged in gold, and at each end
    the frame's corner jewel: a sapphire in a gold diamond setting ringed
    with tiny rubies, with a little red and blue jewel garland beside it.
    Ornament sits only in the end caps, so the middle still stretches."""
    ic = p.Icon(name + ("_bare" if bare else ""))
    k = 128 / 72
    x, y, w, h = 8.0, 12.0, PLATE_W - 16.0, 128.0
    c = 20 * k
    def octagon(inset=0.0, dy=0.0):
        xi, yi, wi, hi, ci = x + inset, y + inset + dy, w - inset * 2, h - inset * 2, c - inset * 0.41
        return (f"M{xi + ci} {yi} H{xi + wi - ci} L{xi + wi} {yi + ci} V{yi + hi - ci} L{xi + wi - ci} {yi + hi} "
                f"H{xi + ci} L{xi} {yi + hi - ci} V{yi + ci}Z")
    ink = "#5A3A0E"
    gold = ["#FFF4C2", "#F2C766", "#E8B04A", "#C08E3A", "#7A4E12"]
    ic.add(f'<path d="{octagon(dy=6)}" fill="#000000" opacity="0.3"/>')
    ic.add(f'<path d="{octagon()}" fill="{ic.lin(gold, 0, y, 0, y + h)}" stroke="{ink}" stroke-width="{4 * k:.1f}" stroke-linejoin="round"/>')
    # Pearl beads along the rim, like the frame's inner beading.
    ic.add(f'<path d="{octagon(5.5 * k)}" fill="none" stroke="#FFF4C2" stroke-width="{2.2 * k:.1f}" stroke-linecap="round" stroke-dasharray="0 {4.2 * k:.1f}" opacity="0.95"/>')
    px, py, pw, ph = x + 22 * k, y + 12 * k, w - 44 * k, h - 24 * k
    ic.add(f'<path d="{p.rrect(px, py, pw, ph, 10 * k)}" fill="{ic.lin(["#2C2230", "#140E16", "#08060A"], 0, py, 0, py + ph)}" stroke="{ink}" stroke-width="{2.5 * k:.1f}"/>')
    ic.add(f'<path d="{p.rrect(px + 3.5 * k, py + 3.5 * k, pw - 7 * k, ph - 7 * k, 7 * k)}" fill="none" stroke="#E8B04A" stroke-width="{1.2 * k:.1f}" opacity="0.85"/>')
    ic.add(f'<path d="M{px + 12 * k} {py + 7.5 * k} H{px + pw - 12 * k}" stroke="#FFFFFF" stroke-width="{2.2 * k:.1f}" stroke-linecap="round" opacity="0.18"/>')
    ic.add(f'<path d="M{x + 6 * k} {y + 20 * k} L{x + 22 * k} {y + 4 * k} H{x + 78 * k}" fill="none" stroke="#FFFFFF" stroke-width="{2.5 * k:.1f}" stroke-linecap="round" opacity="0.75"/>')
    if not bare:
        cy = y + h / 2
        # A little jewel garland inside each end: a gold swag with red and
        # blue jewels, as on the frame.
        for side in (1, -1):
            ex = px + 8 * k if side == 1 else px + pw - 8 * k
            for dy in (-1, 1):
                a, b = ex, ex + side * 26 * k
                d = f"M{a} {cy + dy * 6 * k} Q{(a + b) / 2} {cy + dy * 12 * k} {b} {cy + dy * 6 * k}"
                ic.add(f'<path d="{d}" fill="none" stroke="#E8B04A" stroke-width="{1.2 * k:.1f}" stroke-linecap="round" opacity="0.9"/>')
                for t, colour in ((0.25, "#F0405A"), (0.5, "#3B6FD9"), (0.75, "#F0405A")):
                    jx = a + (b - a) * t
                    jy = (1 - t) ** 2 * (cy + dy * 6 * k) + 2 * t * (1 - t) * (cy + dy * 12 * k) + t * t * (cy + dy * 6 * k)
                    ic.add(f'<circle cx="{jx:.1f}" cy="{jy:.1f}" r="{1.6 * k:.1f}" fill="{colour}" stroke="#F2C766" stroke-width="{0.6 * k:.1f}"/>')
        # The frame's corner jewel at each end.
        for ex in (x + 11 * k, x + w - 11 * k):
            r = 13 * k
            ic.add(f'<path d="M{ex} {cy - r} L{ex + r} {cy} L{ex} {cy + r} L{ex - r} {cy}Z" fill="{ic.lin(gold, ex, cy - r, ex, cy + r)}" stroke="{ink}" stroke-width="{1.6 * k:.1f}" stroke-linejoin="round"/>')
            ic.add(f'<circle cx="{ex}" cy="{cy}" r="{8.5 * k}" fill="{ic.lin(["#FFF4C2", "#C08E3A"], ex, cy - 8 * k, ex, cy + 8 * k)}" stroke="{ink}" stroke-width="{1.1 * k:.1f}"/>')
            for n in range(8):
                import math
                ang = n * math.pi / 4 + math.pi / 8
                ic.add(f'<circle cx="{ex + math.cos(ang) * 6.6 * k:.1f}" cy="{cy + math.sin(ang) * 6.6 * k:.1f}" r="{0.95 * k:.1f}" fill="#F0405A"/>')
            ic.add(f'<circle cx="{ex}" cy="{cy}" r="{4.6 * k}" fill="{ic.rad(["#DCE8FF", "#3B6FD9", "#0E2366"], ex, cy, 4.6 * k, ex - 1.5 * k, cy - 1.8 * k)}" stroke="#0E2366" stroke-width="{0.7 * k:.1f}"/>')
            ic.add(f'<circle cx="{ex - 1.5 * k}" cy="{cy - 1.7 * k}" r="{1.2 * k}" fill="#FFFFFF" opacity="0.85"/>')
        ic.add(p.star4(x + w - 30 * k, y + 0.5 * k, 10 * k, "#FFFFFF", 0.9))
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{PLATE_W}" height="{PLATE_H}" viewBox="0 0 {PLATE_W} {PLATE_H}">'
           f'<defs>{"".join(ic.defs)}</defs>{"".join(ic.body)}</svg>')
    (OUT / f"{name}{'_bare' if bare else ''}.svg").write_text(svg)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for name, spec in PLATES.items():
        make(name, spec)
        make(name, spec, bare=True)
    make_royal()
    make_royal(bare=True)
    print("wrote", len(PLATES) * 2 + 2, "plate pictures to", OUT)
