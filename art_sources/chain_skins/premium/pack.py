"""Packs each premium skin's piece pictures (out/*.png) into one sheet the game
draws from: assets/chain_skins/premium/<skin>.png. Prints the REGIONS table
for scripts/vault/premium_chain.gd.  Run: python3 pack.py"""
import math, os
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "..", "assets", "chain_skins", "premium")
LINK, LOCK, BIRD, GLOW, DOT = 128, 192, 160, 128, 64
SKINS = {
    "butterfly_court": [("m_wing", LINK), ("m_body", LINK), ("m_case", LOCK), ("m_shackle", LOCK)],
    "phoenix_flight": [("p_plume", LINK), ("p_feather", LINK), ("p_case", LOCK), ("p_shackle", LOCK)] + [("f_%02d" % i, BIRD) for i in range(32)],
    "total_eclipse": [("e_moon", LINK), ("e_joint", LINK), ("e_case", LOCK), ("e_shackle", LOCK), ("e_hole", LOCK)],
    "inferno_energy": [("i_%s%d" % (p, i), LINK) for p in ("link", "top", "low") for i in range(4)] + [("i_core", LINK)] + [("i_" + p, LOCK) for p in ("case", "left", "right", "heart", "shackle")],
}

def glow():
    stops = [(0, 1), (.25, .55), (.6, .13), (1, 0)]
    im = Image.new("RGBA", (GLOW, GLOW), (255, 255, 255, 0))
    for y in range(GLOW):
        for x in range(GLOW):
            d = math.hypot(x + .5 - GLOW / 2, y + .5 - GLOW / 2) / (GLOW / 2)
            for (a, u), (b, v) in zip(stops, stops[1:]):
                if a <= d <= b:
                    im.putpixel((x, y), (255, 255, 255, round(255 * (u + (v - u) * (d - a) / (b - a)))))
    return im

def shape(kind):
    big = Image.new("L", (DOT * 8, DOT * 8), 0)
    c, r, d = DOT * 4, DOT * 3.75, ImageDraw.Draw(big)
    if kind == "dot":
        d.ellipse((c - r, c - r, c + r, c + r), fill=255)
    else:
        d.polygon([(c + math.cos(i * math.pi / 4) * r * (1 if i % 2 == 0 else .3), c + math.sin(i * math.pi / 4) * r * (1 if i % 2 == 0 else .3)) for i in range(8)], fill=255)
    im = Image.new("RGBA", (DOT, DOT), (255, 255, 255, 0))
    im.putalpha(big.resize((DOT, DOT), Image.LANCZOS))
    return im

os.makedirs(OUT, exist_ok=True)
for skin, pieces in SKINS.items():
    tiles = []
    for name, side in pieces:
        im = Image.open(os.path.join(HERE, "out", name + ".png")).convert("RGBa").resize((side, side), Image.LANCZOS).convert("RGBA")
        tiles.append((name, im))
    tiles += [("glow", glow()), ("dot", shape("dot")), ("star", shape("star"))]
    tiles.sort(key=lambda t: -t[1].size[0])
    width, x, y, row, spots = (1312 if skin == "phoenix_flight" else 816), 4, 4, 0, {}
    for name, im in tiles:
        s = im.size[0]
        if x + s + 4 > width:
            x, y, row = 4, y + row + 4, 0
        spots[name] = (x, y, s); x += s + 4; row = max(row, s)
    sheet = Image.new("RGBA", (width, y + row + 4), (0, 0, 0, 0))
    for name, im in tiles:
        sheet.paste(im, spots[name][:2])
    sheet.save(os.path.join(OUT, skin + ".png"), optimize=True)
    print('\t"%s": {%s},' % (skin, ", ".join('"%s": Rect2(%d, %d, %d, %d)' % (n, *spots[n], spots[n][2]) for n in sorted(spots))))
