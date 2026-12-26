"""Trims the renders into centred square badges: trim.py RENDER_DIR -> png/
Bronze is kept a little smaller, so the tiers grow step by step."""
import sys
from PIL import Image
for i, (name, share) in enumerate((("bronze", .80), ("silver", .97), ("gold", .97), ("amethyst", .97), ("diamond", .97), ("legend", .97))):
    im = Image.open("%s/%d.png" % (sys.argv[1], i))
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox())
    side = int(max(im.size) / share)
    out = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    out.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    out.resize((700, 700), Image.LANCZOS).save("png/%s.png" % name)
