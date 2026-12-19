"""The "new prize" gift box: crystal gold, with a large version and a micro badge.

The micro badge marks the way to a new Vault prize (Home > Profile >
Customize > its tab > the prize), with a count of the new prizes down that
path. Writes art_sources/gift_badge/gift_box.svg (256) and gift_badge.svg (48).
Run from the project folder: python3 art_sources/gift_badge/make_gift_badge.py"""

from pathlib import Path

HERE = Path(__file__).parent
# No brown: a light-gold edge, bright gold faces and a clear glass ribbon.
INK = "#C8962E"
GOLD = ["#FFFDF0", "#FFF0B8", "#FFE08A", "#F2C55A", "#D9A640"]
AMBER = ["#FFFFFF", "#FDF3D0", "#F5DC8E", "#E2B85A"]


class Svg:
    def __init__(self, key):
        self.key, self.defs, self.body, self.n = key, [], [], 0

    def lin(self, stops, x1, y1, x2, y2):
        self.n += 1
        gid = f"{self.key}{self.n}"
        s = "".join(f'<stop offset="{i / (len(stops) - 1):.3f}" stop-color="{c}"/>' for i, c in enumerate(stops))
        self.defs.append(f'<linearGradient id="{gid}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{s}</linearGradient>')
        return f"url(#{gid})"

    def rad(self, color, cx, cy, r, a):
        self.n += 1
        gid = f"{self.key}{self.n}"
        self.defs.append(f'<radialGradient id="{gid}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{r}"><stop offset="0" stop-color="{color}" stop-opacity="{a}"/><stop offset="1" stop-color="{color}" stop-opacity="0"/></radialGradient>')
        return f"url(#{gid})"

    def add(self, s):
        self.body.append(s)

    def out(self, size):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">'
                f'<defs>{"".join(self.defs)}</defs>{"".join(self.body)}</svg>')


def poly(*pts):
    return "M" + " L".join(f"{x} {y}" for x, y in pts) + "Z"


def star4(cx, cy, r, a=1.0, fill="#FFFFFF"):
    k = r * 0.18
    return (f'<path d="M{cx} {cy - r} C{cx + k} {cy - k} {cx + k} {cy - k} {cx + r} {cy} C{cx + k} {cy + k} {cx + k} {cy + k} {cx} {cy + r} '
            f'C{cx - k} {cy + k} {cx - k} {cy + k} {cx - r} {cy} C{cx - k} {cy - k} {cx - k} {cy - k} {cx} {cy - r}Z" fill="{fill}" opacity="{a}"/>')


def gift(s, x, y, w, h, lid_h, over, line, detail=True, body_ribbon=True):
    """A crystal-gold gift box with its body at (x, y, w, h)."""
    lx, lw = x - over, w + over * 2
    ly = y - lid_h
    rib = w * 0.2
    cx = x + w / 2
    # Bow: two loops and two tails above the lid, a crystal knot.
    bow_y = ly
    loops = [
        f"M{cx} {bow_y} C{cx - w * 0.18} {bow_y - h * 0.55} {cx - w * 0.58} {bow_y - h * 0.38} {cx - w * 0.36} {bow_y - h * 0.04}Z",
        f"M{cx} {bow_y} C{cx + w * 0.18} {bow_y - h * 0.55} {cx + w * 0.58} {bow_y - h * 0.38} {cx + w * 0.36} {bow_y - h * 0.04}Z",
    ]
    for d in loops:
        s.add(f'<path d="{d}" fill="{s.lin(AMBER, cx - w * 0.5, bow_y - h * 0.5, cx + w * 0.5, bow_y)}" stroke="{INK}" stroke-width="{line}" stroke-linejoin="round"/>')
    if detail:
        for side in (-1, 1):
            s.add(f'<path d="M{cx + side * w * 0.07} {bow_y - h * 0.06} C{cx + side * w * 0.2} {bow_y - h * 0.38} {cx + side * w * 0.4} {bow_y - h * 0.3} {cx + side * w * 0.3} {bow_y - h * 0.08}" fill="none" stroke="{AMBER[0]}" stroke-width="{line * 0.8}" stroke-linecap="round" opacity="0.8"/>')
    # Body: faceted crystal gold.
    s.add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{w * 0.05}" fill="{s.lin(GOLD, x, y, x + w, y + h)}" stroke="{INK}" stroke-width="{line}"/>')
    if detail:
        s.add(f'<path d="{poly((x + line, y + line), (x + w * 0.42, y + line), (x + line, y + h * 0.62))}" fill="#FFFFFF" opacity="0.38"/>')
        s.add(f'<path d="{poly((x + w - line, y + h * 0.35), (x + w - line, y + h - line), (x + w * 0.62, y + h - line))}" fill="{GOLD[4]}" opacity="0.35"/>')
        s.add(f'<path d="M{x + w * 0.1} {y + h * 0.88} L{x + w * 0.36} {y + h * 0.5}" stroke="#FFFFFF" stroke-width="{line * 0.9}" stroke-linecap="round" opacity="0.55"/>')
    # Lid, wider than the body, lit along the top.
    s.add(f'<rect x="{lx}" y="{ly}" width="{lw}" height="{lid_h}" rx="{lid_h * 0.22}" fill="{s.lin(GOLD[:4], lx, ly, lx, ly + lid_h)}" stroke="{INK}" stroke-width="{line}"/>')
    if detail:
        s.add(f'<path d="M{lx + lid_h * 0.4} {ly + lid_h * 0.3} H{cx - rib}" stroke="#FFFFFF" stroke-width="{line}" stroke-linecap="round" opacity="0.75"/>')
    # Ribbon: down the body and over the lid.
    for rx_, ry_, rh in ((cx - rib / 2, y, h), (cx - rib / 2, ly, lid_h))[0 if body_ribbon else 1:]:
        s.add(f'<rect x="{rx_}" y="{ry_}" width="{rib}" height="{rh}" fill="{s.lin(AMBER, rx_, 0, rx_ + rib, 0)}" stroke="{INK}" stroke-width="{line * 0.8}"/>')
    if detail:
        s.add(f'<path d="M{cx - rib * 0.22} {y + line} V{y + h - line}" stroke="{AMBER[0]}" stroke-width="{line * 0.8}" opacity="0.8"/>')
    # Crystal knot.
    k = w * 0.1
    s.add(f'<path d="{poly((cx, bow_y - k), (cx + k, bow_y), (cx, bow_y + k), (cx - k, bow_y))}" fill="{s.lin(["#FFFFFF", GOLD[1], GOLD[3]], cx - k, bow_y - k, cx + k, bow_y + k)}" stroke="{INK}" stroke-width="{line * 0.8}" stroke-linejoin="round"/>')
    if detail:
        s.add(f'<path d="{poly((cx, bow_y - k), (cx + k * 0.45, bow_y), (cx, bow_y - k * 0.1))}" fill="#FFFFFF" opacity="0.8"/>')


def big():
    s = Svg("gb")
    s.add(f'<circle cx="128" cy="136" r="120" fill="{s.rad("#FFD25E", 128, 136, 120, 0.45)}"/>')
    s.add(f'<ellipse cx="128" cy="232" rx="78" ry="10" fill="{s.rad("#C8962E", 128, 232, 78, 0.35)}"/>')
    gift(s, 62, 128, 132, 96, 28, 10, 5)
    s.add(star4(54, 70, 12) + star4(206, 108, 9, 0.9) + star4(188, 202, 7, 0.8) + star4(96, 150, 6, 0.85))
    return s.out(256)


def micro():
    s = Svg("gm")
    gift(s, 10, 22, 28, 20, 7, 3, 2.2, detail=False)
    s.add(f'<path d="M12.5 24.5 L20 24.5 L12.5 34Z" fill="#FFFFFF" opacity="0.45"/>')
    s.add(star4(39, 12, 4))
    return s.out(48)


def counter():
    """The badge that carries the count: no ribbon down the front, so the
    number sits on a clear crystal-gold face (the game writes it there)."""
    s = Svg("gc")
    gift(s, 7, 21, 34, 23, 7, 3, 2.2, detail=False, body_ribbon=False)
    s.add('<path d="M9.5 23.5 L22 23.5 L9.5 33Z" fill="#FFFFFF" opacity="0.35"/>')
    return s.out(48)


if __name__ == "__main__":
    (HERE / "gift_counter.svg").write_text(counter())
    (HERE / "gift_box.svg").write_text(big())
    (HERE / "gift_badge.svg").write_text(micro())
    print("wrote gift_box.svg and gift_badge.svg")
