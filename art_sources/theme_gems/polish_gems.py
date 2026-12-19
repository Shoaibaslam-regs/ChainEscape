"""Polishes the theme gem shields the owner added (originals kept in
art_sources/theme_gems/originals) so their gold border reads clearly even
small (a 32 px points icon, a settings swatch):

- trims the empty margin so the shield fills its square;
- a touch more contrast and colour, and a sharper gold border;
- a fine dark ink outline round the whole shield (clear on light screens),
  with a thin bright gold line just inside it (clear on dark ones).

Writes assets/icons/themes/<name>_shield_gem.png at 512 x 512.
Run from the project folder: python3 art_sources/theme_gems/polish_gems.py"""

from PIL import Image, ImageChops, ImageEnhance, ImageFilter

NAMES = ["emerald", "sapphire", "ruby", "black_diamond"]
SRC = "art_sources/theme_gems/originals/"
OUT = "assets/icons/themes/"
SIDE = 512
WORK = 1024  # drawn at twice the size, then scaled down
INK = (42, 26, 5)
GOLD_LINE = (255, 226, 140)


def square(image):
    box = image.getbbox()
    w, h = box[2] - box[0], box[3] - box[1]
    side = int(max(w, h) * 1.08)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.alpha_composite(image.crop(box), ((side - w) // 2, (side - h) // 2))
    return canvas.resize((WORK, WORK), Image.LANCZOS)


def grow(mask, pixels):
    return mask.filter(ImageFilter.MaxFilter(pixels * 2 + 1))


def polish(name):
    image = square(Image.open(SRC + f"{name}_shield_gem.png").convert("RGBA"))
    alpha = image.getchannel("A")
    rgb = image.convert("RGB")
    rgb = ImageEnhance.Contrast(rgb).enhance(1.1)
    rgb = ImageEnhance.Color(rgb).enhance(1.08)
    rgb = rgb.filter(ImageFilter.UnsharpMask(radius=2.2, percent=90, threshold=2))
    image = Image.merge("RGBA", (*rgb.split(), alpha))
    solid = alpha.point(lambda a: 255 if a > 110 else 0)
    # Outline: dark ink 7 px out, a bright gold line 3 px out, then the art.
    ink = grow(solid, 7).filter(ImageFilter.GaussianBlur(1.2))
    line = grow(solid, 3).filter(ImageFilter.GaussianBlur(0.8))
    out = Image.new("RGBA", (WORK, WORK), (0, 0, 0, 0))
    out.paste(INK + (235,), mask=ink)
    gold = Image.new("RGBA", (WORK, WORK), GOLD_LINE + (255,))
    gold.putalpha(ImageChops.multiply(line, Image.new("L", (WORK, WORK), 230)))
    out.alpha_composite(gold)
    out.alpha_composite(image)
    out.resize((SIDE, SIDE), Image.LANCZOS).save(OUT + f"{name}_shield_gem.png")


if __name__ == "__main__":
    for name in NAMES:
        polish(name)
    print("wrote", ", ".join(OUT + n + "_shield_gem.png" for n in NAMES))
