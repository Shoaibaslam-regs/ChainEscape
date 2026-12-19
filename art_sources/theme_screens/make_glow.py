"""The soft glow behind Ember Forge's dark arrows: a blurred white silhouette
of the arrow (tinted in the game), with a quarter of its height spare on every
side. Run: python3 make_glow.py <ember_arrow.svg as a PNG, 256 px high>."""
import sys
from pathlib import Path
from PIL import Image, ImageChops, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "assets" / "arrow_skins" / "ember_arrow_glow.png"
art = Image.open(sys.argv[1]).convert("RGBA").getchannel("A")
pad = art.height // 4
shape = Image.new("L", (art.width + pad * 2, art.height + pad * 2), 0)
shape.paste(art, (pad, pad))
edge = shape.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(2))
near = shape.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(9)).point(lambda v: min(255, int(v * 0.95)))
far = shape.filter(ImageFilter.GaussianBlur(22)).point(lambda v: min(255, int(v * 0.8)))
alpha = ImageChops.lighter(edge, ImageChops.lighter(near, far))
white = Image.new("L", alpha.size, 255)
Image.merge("RGBA", (white, white, white, alpha)).save(OUT)
