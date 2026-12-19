"""Polishes the two Vault frames the owner added (originals kept in
art_sources/frames/originals) and writes them to assets/frames:

- 1_bronze_warrior.png: a little more depth and shine on the bronze, a
  warrior emblem on the stepped crest (a bronze shield with an amber gem
  over two crossed swords) and amber gems in bronze settings at the corners.
- 3_golden_champion.png: a warm glow in the crest's dark centre, a gold
  champion star with a small gem where the crest's diamond was, and glossy
  sapphire gems in place of the dull black corner studs.

Everything is drawn here (no outside art). Shapes are drawn 4x larger and
scaled down so their edges are smooth.

Run from the project folder: python3 art_sources/frames/polish_frames.py"""

import math

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

SRC = "art_sources/frames/originals/"
OUT = "assets/frames/"
SS = 4  # supersampling


def hexc(value, alpha=255):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4)) + (alpha,)


def mix(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(4))


class Layer:
    """A transparent layer the size of the frame, drawn at SS x."""

    def __init__(self, size):
        self.size = size
        self.img = Image.new("RGBA", (size[0] * SS, size[1] * SS), (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.img)

    def s(self, points):
        return [(x * SS, y * SS) for x, y in points]

    def poly(self, points, fill, outline=None, width=0):
        self.draw.polygon(self.s(points), fill=fill)
        if outline is not None and width:
            pts = self.s(points)
            self.draw.line(pts + [pts[0]], fill=outline, width=round(width * SS), joint="curve")

    def disc(self, center, radius, fill):
        x, y = center
        self.draw.ellipse([(x - radius) * SS, (y - radius) * SS, (x + radius) * SS, (y + radius) * SS], fill=fill)

    def radial(self, center, radius, stops, focus=(0.0, 0.0)):
        """A disc shaded from its (offset) focus outward through stops."""
        x, y = center
        fx, fy = x + focus[0] * radius, y + focus[1] * radius
        steps = 48
        for i in range(steps, 0, -1):
            t = i / steps
            r = radius * t
            cx = fx + (x - fx) * t
            cy = fy + (y - fy) * t
            self.disc((cx, cy), r, gradient(stops, t))

    def done(self):
        return self.img.resize(self.size, Image.LANCZOS)


def gradient(stops, t):
    for i in range(len(stops) - 1):
        t0, c0 = stops[i]
        t1, c1 = stops[i + 1]
        if t <= t1:
            return mix(c0, c1, (t - t0) / max(t1 - t0, 1e-6))
    return stops[-1][1]


def gem(layer, center, radius, stones, metal):
    """A round gem in a bevelled metal ring, with a glint."""
    layer.radial(center, radius * 1.32, [(0.0, metal[0]), (0.55, metal[1]), (1.0, metal[2])], focus=(-0.45, -0.55))
    layer.disc(center, radius * 1.06, metal[3])
    layer.radial(center, radius, [(0.0, stones[0]), (0.35, stones[1]), (0.75, stones[2]), (1.0, stones[3])], focus=(-0.35, -0.45))
    x, y = center
    layer.disc((x - radius * 0.32, y - radius * 0.36), radius * 0.26, hexc("#FFFFFF", 215))
    layer.disc((x + radius * 0.34, y + radius * 0.4), radius * 0.1, hexc("#FFFFFF", 120))


def star(layer, center, outer, inner, light, dark, edge):
    """A five-point star with bevelled facets (each point lit on one side)."""
    x, y = center
    points = []
    for i in range(10):
        r = outer if i % 2 == 0 else inner
        a = -math.pi / 2 + i * math.pi / 5
        points.append((x + math.cos(a) * r, y + math.sin(a) * r))
    layer.poly(points, edge)
    shrink = 0.86
    for i in range(0, 10, 2):
        tip = points[i]
        left = points[i - 1]
        right = points[(i + 1) % 10]
        lit = (i in (0, 8))  # the upper-left points catch the light
        f1 = [(x + (p[0] - x) * shrink, y + (p[1] - y) * shrink) for p in (center, left, tip)]
        f2 = [(x + (p[0] - x) * shrink, y + (p[1] - y) * shrink) for p in (center, tip, right)]
        layer.poly(f1, light if lit or i == 6 else mix(light, dark, 0.35))
        layer.poly(f2, mix(light, dark, 0.45) if lit else dark)


def sword(layer, base, angle, length, blade, edge, hilt):
    """A short sword from [base] (its pommel) toward [angle] (radians)."""
    dx, dy = math.cos(angle), math.sin(angle)
    nx, ny = -dy, dx
    bx, by = base
    grip_end = (bx + dx * length * 0.22, by + dy * length * 0.22)
    tip = (bx + dx * length, by + dy * length)
    w = length * 0.055
    gx, gy = grip_end
    blade_pts = [(gx + nx * w, gy + ny * w), (tip[0] - dx * w * 2.2 + nx * w * 0.8, tip[1] - dy * w * 2.2 + ny * w * 0.8), tip,
                 (tip[0] - dx * w * 2.2 - nx * w * 0.8, tip[1] - dy * w * 2.2 - ny * w * 0.8), (gx - nx * w, gy - ny * w)]
    layer.poly(blade_pts, blade, edge, 2.2)
    # The fuller: a lit line down the blade.
    a = (gx + dx * w, gy + dy * w)
    b = (tip[0] - dx * w * 3, tip[1] - dy * w * 3)
    layer.draw.line(layer.s([a, b]), fill=hexc("#FFF1D6", 170), width=round(1.6 * SS))
    # Grip and guard.
    layer.draw.line(layer.s([base, grip_end]), fill=hilt[1], width=round(w * 1.5 * SS))
    guard = w * 2.5
    layer.draw.line(layer.s([(gx + nx * guard, gy + ny * guard), (gx - nx * guard, gy - ny * guard)]), fill=hilt[0], width=round(w * 1.3 * SS))
    layer.disc(base, w * 0.85, hilt[0])


def shield(layer, center, half_w, height, metal, rim, face):
    """A bronze kite shield: a bright rim, a darker face, a raised ridge."""
    x, y = center
    top = y - height * 0.45

    def outline(scale):
        w = half_w * scale
        t = y - height * 0.45 * scale
        b = y + height * 0.55 * scale
        pts = [(x - w, t + w * 0.1)]
        # Top edge: a gentle dip in the middle.
        pts += [(x - w * 0.5, t - w * 0.05), (x, t + w * 0.08), (x + w * 0.5, t - w * 0.05), (x + w, t + w * 0.1)]
        # Sides curving to the point.
        for i in range(1, 13):
            k = i / 12
            pts.append((x + w * (1 - k ** 1.6), t + w * 0.1 + (b - t - w * 0.1) * k))
        for i in range(11, 0, -1):
            k = i / 12
            pts.append((x - w * (1 - k ** 1.6), t + w * 0.1 + (b - t - w * 0.1) * k))
        return pts

    layer.poly(outline(1.0), rim[2])
    layer.poly(outline(0.93), rim[0])
    layer.poly(outline(0.78), face[1])
    # The lit left half of the face.
    left = [p for p in outline(0.78) if p[0] <= x + 0.5]
    layer.poly(left + [(x, y + height * 0.55 * 0.78)], face[0])
    del top


def polish_bronze():
    frame = Image.open(SRC + "1_bronze_warrior.png").convert("RGBA")
    alpha = frame.getchannel("A")
    rgb = frame.convert("RGB")
    rgb = ImageEnhance.Contrast(rgb).enhance(1.1)
    rgb = ImageEnhance.Color(rgb).enhance(1.06)
    frame = Image.merge("RGBA", (*rgb.split(), alpha))
    # A soft sheen across the top of the frame (light from above).
    sheen = Image.new("RGBA", frame.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sheen)
    for y in range(0, 420):
        sd.line([(0, y), (frame.width, y)], fill=(255, 214, 160, round(38 * (1 - y / 420) ** 2)))
    sheen.putalpha(Image.composite(sheen.getchannel("A"), Image.new("L", frame.size, 0), alpha.point(lambda a: 255 if a > 200 else 0)))
    frame.alpha_composite(sheen)

    layer = Layer(frame.size)
    bronze = (hexc("#FFD49A"), hexc("#D08A44"), hexc("#6B3612"), hexc("#3A1C08"))
    amber = (hexc("#FFF3C8"), hexc("#FFB23E"), hexc("#C2560E"), hexc("#5C1F04"))
    # The crossed swords, then the shield over them.
    blade = hexc("#F7E2C2")
    edge = hexc("#5A2C0C")
    hilt = (hexc("#E4A35C"), hexc("#4A2410"))
    # Crossed in an X behind the shield: hilts low, tips high and out.
    sword(layer, (510, 236), math.radians(-45), 190, blade, edge, hilt)
    sword(layer, (690, 236), math.radians(-135), 190, blade, edge, hilt)
    shield(layer, (600, 170), 38, 90, bronze, (hexc("#FFDDAA"), hexc("#D99A55"), hexc("#3E1D08")), (hexc("#B4672B"), hexc("#7A3C14")))
    gem(layer, (600, 166), 14, amber, bronze)
    # Amber gems in bronze settings at the corners.
    for c in [(171, 247), (1029, 247), (171, 1110), (1029, 1110)]:
        gem(layer, c, 13, amber, bronze)
    shapes = layer.done()
    shadow = Image.new("RGBA", frame.size, (0, 0, 0, 0))
    shadow.paste((20, 8, 0, 150), mask=shapes.getchannel("A").filter(ImageFilter.GaussianBlur(4)))
    frame.alpha_composite(shadow, (0, 3))
    frame.alpha_composite(shapes)
    frame.save(OUT + "1_bronze_warrior.png")


def polish_champion():
    frame = Image.open(SRC + "3_golden_champion.png").convert("RGBA")
    # A warm glow in the crest's dark centre (only its dark pixels).
    glow = Image.new("RGBA", frame.size, (0, 0, 0, 0))
    gl = Layer(frame.size)
    gl.radial((600, 150), 260, [(0.0, hexc("#C8902E", 150)), (0.45, hexc("#7A5418", 90)), (1.0, hexc("#3A2A10", 0))])
    glow = gl.done()
    src = frame.load()
    mask = Image.new("L", frame.size, 0)
    mp = mask.load()
    for y in range(0, 290):
        for x in range(330, 870):
            r, g, b, a = src[x, y]
            if a > 200 and r + g + b < 260:
                mp[x, y] = 255
    mask = mask.filter(ImageFilter.GaussianBlur(1.2))
    glow.putalpha(Image.composite(glow.getchannel("A"), Image.new("L", frame.size, 0), mask))
    frame.alpha_composite(glow)

    layer = Layer(frame.size)
    gold = (hexc("#FFF4C4"), hexc("#EDBE52"), hexc("#8A5C14"), hexc("#3A2606"))
    sapphire = (hexc("#E2EEFF"), hexc("#5C9BFF"), hexc("#1C46B8"), hexc("#0A1A52"))
    # The champion star over the crest's diamond, with a small gem.
    star(layer, (600, 150), 56, 24, hexc("#FFE79A"), hexc("#B77F1E"), hexc("#5A3A08"))
    gem(layer, (600, 154), 11, sapphire, gold)
    # Sapphires in place of the dull black corner studs.
    for c in [(170, 250), (1030, 250), (170, 1108), (1030, 1108)]:
        gem(layer, c, 15, sapphire, gold)
    shapes = layer.done()
    shadow = Image.new("RGBA", frame.size, (0, 0, 0, 0))
    shadow.paste((20, 12, 0, 140), mask=shapes.getchannel("A").filter(ImageFilter.GaussianBlur(4)))
    frame.alpha_composite(shadow, (0, 3))
    frame.alpha_composite(shapes)
    frame.save(OUT + "3_golden_champion.png")


if __name__ == "__main__":
    polish_bronze()
    polish_champion()
    print("wrote assets/frames/1_bronze_warrior.png and 3_golden_champion.png")
