"""Makes the game's pictures (assets/tiers) from the rendered finals.
Run from the project root: python3 art_sources/tier_badges/export.py"""
from PIL import Image, ImageDraw
OUT = "assets/tiers/"
for n in ["bronze", "silver", "gold", "amethyst", "diamond", "legend"]:
    im = Image.open(f"art_sources/tier_badges/png/{n}.png").convert("RGBA")
    im.resize((448, 448), Image.LANCZOS).save(OUT + n + ".webp", lossless=True, quality=100, method=6)
    im.resize((112, 112), Image.LANCZOS).save(OUT + n + "_small.webp", lossless=True, quality=100, method=6)
for i in (1, 2, 3):
    im = Image.open(f"art_sources/rank_locks/png/ranking_{i}.png").convert("RGBA")
    im.resize((156, 212), Image.LANCZOS).save(OUT + f"lock_{i}.webp", lossless=True, quality=100, method=6)

# Legend's dragon scales: 100 wide, 212 tall (cloth units), laid from the bottom up.
W, H, S, O = 100.0, 212.0, 12, 3
w, h = W / 5, W / 10
def bez(a, b, c, d, n=14):
    return [tuple((1-t)**3*a[i]+3*(1-t)**2*t*b[i]+3*(1-t)*t*t*c[i]+t**3*d[i] for i in (0, 1)) for t in [k/n for k in range(n+1)]]
mix = lambda a, b, t: tuple(a[i]+(b[i]-a[i])*t for i in range(3))
img = Image.new("RGBA", (int(W*S), int(H*S)))
for r in range(int(H/h)+2, -3, -1):
    t = min(max(r*h/H, 0), 1)
    top, low = mix((142,10,24),(84,5,16),t), mix((244,62,64),(146,16,30),t)
    for c in range(-1, 6):
        x, y = c*w+(w/2 if r % 2 else 0), r*h
        p = [(x,y)] + bez((x,y+h*.9),(x,y+h*1.45),(x+w*.3,y+h*1.72),(x+w/2,y+h*1.98)) + bez((x+w/2,y+h*1.98),(x+w*.7,y+h*1.72),(x+w,y+h*1.45),(x+w,y+h*.9)) + [(x+w,y)]
        q = [((a-x)*S+2, (b-y)*S+2) for a, b in p]
        box = (int(w*S)+5, int(h*1.98*S)+5)
        mask = Image.new("L", box); ImageDraw.Draw(mask).polygon(q, fill=255)
        tile = Image.new("RGBA", box)
        d = ImageDraw.Draw(tile)
        for j in range(box[1]):
            g = min(max((j/box[1]-.35)/.65, 0), 1)
            d.line([(0,j),(box[0],j)], fill=tuple(int(v) for v in mix(top, low, g))+(230,))
        rim = Image.new("RGBA", box); ImageDraw.Draw(rim).line(q+[q[0]], fill=(255,198,90,int(255*(.5-.28*t))), width=int(.7*S))
        tile = Image.alpha_composite(tile, rim)
        img.paste(tile, (int(x*S)-2, int(y*S)-2), mask)
img.resize((int(W*O), int(H*O)), Image.LANCZOS).save(OUT + "scales.webp", lossless=True, quality=100, method=6)
