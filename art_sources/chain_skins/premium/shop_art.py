"""The Shop's pictures of the two chain skins (confirm card, thank-you card):
three links and the lock. Run: python3 shop_art.py"""
import os
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
def piece(n): return Image.open(os.path.join(H, "out", n + ".png")).convert("RGBA")
def put(base, im, cx, cy, unit, turn=0, sy=1.0):
    side = round(2.6 * unit)
    im = im.resize((side, max(round(side * abs(sy)), 1)), Image.LANCZOS)
    if sy < 0: im = im.transpose(Image.FLIP_TOP_BOTTOM)
    im = im.rotate(turn, Image.BICUBIC, expand=True)
    base.alpha_composite(im, (round(cx - im.width / 2), round(cy - im.height / 2)))
S = 720
for name in ("butterfly_court", "phoenix_flight"):
    k = "m" if name[0] == "b" else "p"
    im = Image.new("RGBA", (S, S))
    spots = [(590, 150), (455, 285), (320, 420)]
    if k == "m":
        for x, y in spots:
            put(im, piece("m_wing"), x, y, 88, 45, .86); put(im, piece("m_wing"), x, y, 88, 45, -.86); put(im, piece("m_body"), x, y, 88, 45)
    else:
        for x, y in [(230, 510), (320, 420), (410, 330), (500, 240), (590, 150)][::-1]:
            put(im, piece("p_plume"), x, y, 100, 45)
    put(im, piece(k + "_shackle"), 200, 470, 100); put(im, piece(k + "_case"), 200, 570, 100)
    im.resize((360, 360), Image.LANCZOS).save(os.path.join(H, "..", "..", "..", "assets", "shop", "chain_" + name + ".png"), optimize=True)
