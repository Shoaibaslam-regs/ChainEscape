"""Whole-screen art for the game screen in six arrow themes (390 x 867, the
design frame): a scene per theme, plus its padlock badge and chain link.
The middle (the board) is kept quiet; the scenery lives at the top and the
bottom. Soft halos only, never rays. Writes art_sources/theme_screens/out."""

import math
import random
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent / "out"
W, H = 390, 867


class Svg:
    def __init__(self, w=W, h=H):
        self.w, self.h, self.defs, self.body, self.n = w, h, [], [], 0
        self.groups, self._open = {}, None

    def _id(self):
        self.n += 1
        return "g%d" % self.n

    def lin(self, stops, x1=0, y1=0, x2=0, y2=H):
        i = self._id()
        self.defs.append('<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="%g" y1="%g" x2="%g" y2="%g">%s</linearGradient>' % (i, x1, y1, x2, y2, self._stops(stops)))
        return "url(#%s)" % i

    def rad(self, stops, cx, cy, r):
        i = self._id()
        self.defs.append('<radialGradient id="%s" gradientUnits="userSpaceOnUse" cx="%g" cy="%g" r="%g">%s</radialGradient>' % (i, cx, cy, r, self._stops(stops)))
        return "url(#%s)" % i

    @staticmethod
    def _stops(stops):
        return "".join('<stop offset="%g" stop-color="%s" stop-opacity="%g"/>' % (s[0], s[1], s[2] if len(s) > 2 else 1) for s in stops)

    def add(self, text):
        self.body.append(text)
        if self._open:
            self.groups[self._open].append(text)

    def rect(self, fill, x=0, y=0, w=W, h=H):
        self.add('<rect x="%g" y="%g" width="%g" height="%g" fill="%s"/>' % (x, y, w, h, fill))

    def glow(self, cx, cy, r, color, a):
        self.add('<circle cx="%g" cy="%g" r="%g" fill="%s"/>' % (cx, cy, r, self.rad([(0, color, a), (0.45, color, a * 0.4), (1, color, 0)], cx, cy, r)))

    def poly(self, pts, fill, extra=""):
        self.add('<path d="M%s Z" fill="%s" %s/>' % (" L".join("%.1f %.1f" % p for p in pts), fill, extra))

    def line(self, pts, color, width, a=1):
        self.add('<path d="M%s" fill="none" stroke="%s" stroke-width="%g" stroke-linecap="round" stroke-linejoin="round" stroke-opacity="%g"/>' % (" L".join("%.1f %.1f" % p for p in pts), color, width, a))

    def dot(self, x, y, r, color, a=1):
        self.add('<circle cx="%.1f" cy="%.1f" r="%.2f" fill="%s" fill-opacity="%.2f"/>' % (x, y, r, color, a))

    def group(self, name):
        self.body.append('<g id="%s">' % name)
        self._open = name
        self.groups[name] = []

    def end(self):
        self.body.append("</g>")
        self._open = None

    def save(self, name):
        (OUT / name).write_text('<svg xmlns="http://www.w3.org/2000/svg" width="%g" height="%g" viewBox="0 0 %g %g" fill="none"><defs>%s</defs>\n%s\n</svg>' % (self.w, self.h, self.w, self.h, "".join(self.defs), "\n".join(self.body)))


# The game's layers (assets/theme_screens): "back" fills the screen, "top" and
# "crest" hang from its top edge, "bottom" stands on its bottom edge, so a
# scene fits any phone's height. Each is a strip (y, height) of the frame.
STRIPS = {"back": (0, H), "top": (0, 290), "crest": (90, 220), "bottom": (690, H - 690)}
LAYERS = {
    "Roof rocks": "top", "Far rocks": "bottom", "Lava river": "bottom", "Near rocks": "bottom",
    "Moon": "crest", "Clouds": "crest", "Mountains": "bottom", "Lake": "bottom", "Pines": "bottom",
    "Surface": "top", "Fish": "crest", "Far reef": "bottom", "Seaweed": "bottom", "Coral branches": "bottom", "Sand": "bottom",
    "Icicles": "top", "Snowflakes": "crest", "Far bergs": "bottom", "Sea": "bottom", "Ice crystals": "bottom", "Snow": "bottom",
    "Gold corners": "top", "Gold lines": "crest", "Black diamond": "crest", "Obsidian crystals": "bottom", "Gold rail": "bottom",
    "Velvet drapes": "top", "Crest": "crest", "Gold coins": "bottom", "Rubies": "bottom",
}
GAME = ROOT / "assets" / "theme_screens"
GAME_WIDTH = 1080


def save_layers(s, theme):
    for layer, (y, h) in STRIPS.items():
        body = "\n".join(t for name, texts in s.groups.items() if LAYERS.get(name, "back") == layer for t in texts)
        if not body:
            continue
        used = set(re.findall(r"url\(#(\w+)\)", body))
        defs = "".join(d for d in s.defs if re.search(r'id="(\w+)"', d).group(1) in used)
        wide = 780 if layer == "back" else GAME_WIDTH
        (GAME / ("%s_%s.svg" % (theme, layer))).write_text('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 %d %d %d" fill="none"><defs>%s</defs>\n%s\n</svg>\n' % (wide, round(wide * h / W), y, W, h, defs, body))


def star(s, x, y, r, color, a=1):
    k = r * 0.16
    s.poly([(x, y - r), (x + k, y - k), (x + r, y), (x + k, y + k), (x, y + r), (x - k, y + k), (x - r, y), (x - k, y - k)], color, 'fill-opacity="%g"' % a)


def ridge(rnd, base, amp, step, rough=1.0):
    """A jagged skyline from the left edge to the right."""
    pts, x = [], -10
    while x < W + 10 + step:
        pts.append((x, base - amp * rnd.random() ** rough))
        x += step * (0.6 + 0.8 * rnd.random())
    return pts


def curve(pts):
    """A smooth path through pts."""
    d = "M%.1f %.1f" % pts[0]
    for i in range(1, len(pts) - 1):
        mx, my = (pts[i][0] + pts[i + 1][0]) / 2, (pts[i][1] + pts[i + 1][1]) / 2
        d += " Q%.1f %.1f %.1f %.1f" % (pts[i][0], pts[i][1], mx, my)
    return d + " L%.1f %.1f" % pts[-1]


def hill(s, pts, fill, name="", a=1):
    s.add('<path d="%s L%d %d L-10 %d Z" fill="%s" fill-opacity="%g"/>' % (curve(pts), W + 10, H + 5, H + 5, fill, a))


def crystal(s, x, y, w, h, tilt, pal, edge, ew=1.2):
    """A faceted crystal standing at (x, y): pal = [light, mid, dark, deep]."""
    ca, sa = math.cos(tilt), math.sin(tilt)

    def at(px, py):
        return (x + px * ca - py * sa, y + px * sa + py * ca)
    tip, l1, r1, l0, r0 = at(0.06 * w, -h), at(-w / 2, -h * 0.74), at(w / 2, -h * 0.7), at(-w * 0.42, 8), at(w * 0.42, 8)
    m1, m0 = at(-0.08 * w, -h * 0.64), at(-0.08 * w, 8)
    s.poly([tip, l1, m1], pal[0])
    s.poly([tip, m1, r1], pal[2])
    s.poly([l1, m1, m0, l0], s.lin([(0, pal[1]), (1, pal[3])], 0, y - h, 0, y))
    s.poly([m1, r1, r0, m0], s.lin([(0, pal[2]), (1, pal[3])], 0, y - h, 0, y))
    if edge:
        s.line([l0, l1, tip, r1, r0], edge, ew, 0.95)
        s.line([tip, m1, m0], edge, ew * 0.6, 0.6)
        s.line([l1, m1, r1], edge, ew * 0.6, 0.6)
    s.line([at(-w * 0.34, -h * 0.66), at(-w * 0.34, -h * 0.3)], "#FFFFFF", 1.2, 0.45)


# --- The six scenes -------------------------------------------------------

def ember():
    s, r = Svg(), random.Random(7)
    s.group("Cavern")
    s.rect(s.lin([(0, "#3A190E"), (0.4, "#210E08"), (1, "#130705")]))
    s.glow(195, 880, 430, "#FF6A1F", 0.62)
    s.glow(195, 208, 190, "#FF7A2A", 0.2)
    s.end()
    s.group("Roof rocks")
    top = [(-10, -5), (-10, 150)]
    for x, y in [(18, 96), (34, 128), (52, 62), (84, 44), (104, 78), (126, 30), (170, 18), (196, 40), (220, 16), (262, 30), (284, 74), (304, 42), (338, 60), (354, 124), (374, 92), (400, 156)]:
        top.append((x, y))
    s.poly(top + [(400, -5)], s.lin([(0, "#0F0503"), (1, "#24100A")], 0, 0, 0, 150))
    s.line(top[1:-1] + [(400, 156)], "#FF7A2A", 1, 0.35)
    s.end()
    s.group("Far rocks")
    s.poly([(-10, 790)] + ridge(r, 775, 50, 26) + [(400, 900), (-10, 900)], "#2B120A")
    s.end()
    s.group("Lava glow")
    s.glow(195, 818, 230, "#FFB02E", 0.45)
    s.end()
    s.group("Lava river")
    up = [(x, 800 + 5 * math.sin(x / 23.0) + 3 * math.sin(x / 9.0)) for x in range(-10, 410, 14)]
    s.add('<path d="%s L400 870 L-10 870 Z" fill="%s"/>' % (curve(up), s.lin([(0, "#FFE08A"), (0.25, "#FF9A2E"), (0.6, "#F0501A"), (1, "#8E1B08")], 0, 795, 0, 862)))
    for k in range(5):
        y = 812 + k * 8
        x0 = r.uniform(0, 300)
        s.line([(x0, y), (x0 + 24, y - 2), (x0 + r.uniform(40, 90), y)], "#FFF3B0", 1.6, 0.75 - 0.1 * k)
    s.end()
    s.group("Near rocks")
    left = [(-10, 752), (14, 742), (34, 768), (58, 776), (74, 806), (102, 818), (120, 842), (150, 850), (168, 872), (-10, 872)]
    right = [(400, 734), (378, 748), (366, 736), (344, 770), (322, 782), (310, 812), (280, 824), (262, 846), (232, 852), (214, 872), (400, 872)]
    for rock in (left, right):
        s.poly(rock, s.lin([(0, "#2E1710"), (0.5, "#190B07"), (1, "#0B0403")], 0, 735, 0, 870))
        s.line(rock[:-1], "#FF8A1F", 1.6, 0.7)
    for crack in ([(20, 752), (26, 776), (18, 796), (34, 818), (30, 846)], [(26, 776), (46, 790), (50, 812)], [(34, 818), (62, 832), (74, 856)],
                  [(376, 760), (364, 782), (374, 804), (356, 826), (362, 850)], [(364, 782), (344, 796), (338, 820)], [(356, 826), (326, 838), (312, 860)]):
        s.line(crack, "#FF5A14", 6, 0.28)
        s.line(crack, "#FF9A2E", 2.2, 0.95)
        s.line(crack, "#FFF3B0", 0.8, 0.95)
    s.end()
    s.group("Embers")
    for k in range(46):
        x, y = r.uniform(6, 384), r.choice([r.uniform(140, 268), r.uniform(690, 800), r.uniform(690, 800), r.uniform(20, 690)])
        z = r.uniform(0.7, 2.1)
        s.dot(x, y, z * 2.6, "#FF6A1F", 0.16)
        s.dot(x, y, z, r.choice(["#FFB547", "#FF8A1F", "#FFE08A"]), r.uniform(0.55, 1))
    s.end()
    s.save("bg_ember.svg")
    save_layers(s, "ember_forge")


def moonlit():
    s, r = Svg(), random.Random(11)
    s.group("Night sky")
    s.rect(s.lin([(0, "#141A42"), (0.35, "#1B2454"), (0.75, "#141A3C"), (1, "#0A0E24")]))
    s.glow(195, 205, 240, "#6FA8FF", 0.34)
    s.end()
    s.group("Stars")
    for k in range(90):
        x, y = r.uniform(4, 386), r.uniform(4, 740)
        s.dot(x, y, r.uniform(0.4, 1.2), r.choice(["#FFFFFF", "#B8D4FF", "#E6EEFF"]), r.uniform(0.25, 0.9))
    for x, y, z in [(46, 176, 6), (332, 166, 7), (92, 236, 4), (298, 244, 5), (20, 258, 4), (366, 214, 4), (128, 22, 4), (262, 30, 5)]:
        star(s, x, y, z, "#E6EEFF", 0.9)
    s.end()
    s.group("Moon")
    s.glow(195, 205, 92, "#E6EEFF", 0.5)
    s.add('<circle cx="195" cy="205" r="38" fill="%s"/>' % s.rad([(0, "#FFFFFF"), (0.55, "#E3EAFB"), (1, "#A9B9E2")], 183, 191, 58))
    for x, y, z in [(182, 196, 7), (206, 212, 9.5), (201, 186, 4.5), (185, 220, 5), (216, 194, 3.2)]:
        s.dot(x, y, z, "#9FB0DC", 0.42)
        s.dot(x + z * 0.18, y + z * 0.2, z * 0.8, "#D5DFF6", 0.6)
    s.end()
    s.group("Clouds")
    for x, y, w, a in [(118, 226, 96, 0.5), (236, 238, 110, 0.42), (206, 178, 56, 0.2)]:
        g = s.lin([(0, "#C9D3EE", 0), (0.5, "#C9D3EE", a), (1, "#C9D3EE", 0)], x, 0, x + w, 0)
        s.add('<rect x="%g" y="%g" width="%g" height="7" rx="3.5" fill="%s"/>' % (x, y, w, g))
        s.add('<rect x="%g" y="%g" width="%g" height="5" rx="2.5" fill="%s"/>' % (x + w * 0.2, y + 8, w * 0.6, g))
    s.end()
    s.group("Mountains")
    far = [(-10, 776), (30, 742), (62, 764), (112, 716), (150, 752), (196, 728), (240, 758), (290, 706), (334, 750), (366, 730), (400, 758), (400, 872), (-10, 872)]
    s.poly(far, s.lin([(0, "#3B4A86"), (1, "#202A5A")], 0, 706, 0, 820))
    for tip, a, b in [((112, 716), (96, 731), (126, 731)), ((290, 706), (273, 723), (305, 724)), ((30, 742), (19, 751), (40, 750))]:
        s.poly([tip, a, ((a[0] + tip[0]) / 2 + 3, a[1] - 3), (tip[0], a[1] + 3), b], "#C9D3EE", 'fill-opacity="0.75"')
    s.add('<rect x="-10" y="760" width="410" height="46" fill="%s"/>' % s.lin([(0, "#8FA3CF", 0), (0.6, "#8FA3CF", 0.28), (1, "#8FA3CF", 0)], 0, 760, 0, 806))
    s.end()
    s.group("Lake")
    s.rect(s.lin([(0, "#34448A"), (1, "#101633")], 0, 806, 0, 867), -10, 806, 410, 66)
    for k in range(7):
        w = 64 - k * 5 + r.uniform(-8, 8)
        s.add('<rect x="%.1f" y="%.1f" width="%.1f" height="1.8" rx="0.9" fill="#E6EEFF" fill-opacity="%.2f"/>' % (195 - w / 2 + r.uniform(-5, 5), 811 + k * 7, w, 0.65 - k * 0.07))
    s.end()
    s.group("Pines")
    for x, y, z in [(4, 846, 74), (26, 858, 92), (52, 866, 66), (76, 870, 48), (98, 872, 34), (386, 844, 80), (362, 858, 96), (336, 866, 62), (312, 870, 46), (290, 872, 32)]:
        for k in range(4):
            w, top = z * (0.16 + 0.075 * k), y - z + z * 0.2 * k
            s.poly([(x, top), (x + w, top + z * 0.34), (x - w, top + z * 0.34)], "#0A0E26")
            s.line([(x, top + 2), (x - w * 0.9, top + z * 0.32)], "#6F86C6", 0.8, 0.45)
        s.poly([(x - 2, y - 8), (x + 2, y - 8), (x + 2, 872), (x - 2, 872)], "#0A0E26")
    s.end()
    s.save("bg_moonlit.svg")
    save_layers(s, "moonlit")


def branch(s, r, x, y, a, length, width, color, depth):
    x2, y2 = x + math.cos(a) * length, y + math.sin(a) * length
    s.line([(x, y), (x2, y2)], color, width)
    if depth == 0:
        s.dot(x2, y2, width * 0.75, color)
        return
    for turn in (-0.45, 0.42):
        branch(s, r, x2, y2, a + turn + r.uniform(-0.15, 0.15), length * r.uniform(0.68, 0.85), width * 0.78, color, depth - 1)


def coral():
    s, r = Svg(), random.Random(5)
    s.group("Water")
    s.rect(s.lin([(0, "#1FA3AC"), (0.22, "#12727C"), (0.6, "#0A4A54"), (1, "#05262E")]))
    s.glow(195, 190, 230, "#8FE3D6", 0.24)
    s.end()
    s.group("Surface")
    for k, (y, a) in enumerate([(14, 0.3), (30, 0.2), (48, 0.13)]):
        pts = [(x, y + 6 * math.sin(x / 24.0 + k * 1.7)) for x in range(-10, 411, 14)]
        s.add('<path d="%s L400 -5 L-10 -5 Z" fill="#C8FFF4" fill-opacity="%g"/>' % (curve(pts), a * 0.55))
        s.add('<path d="%s" stroke="#E2FFFA" stroke-width="1.6" stroke-opacity="%g"/>' % (curve(pts), a * 1.8))
    s.end()
    s.group("Fish")
    for x, y, z, d, c, c2 in [(104, 196, 15, 1, "#FF8C69", "#FFD3C2"), (136, 222, 10, 1, "#FFB08F", "#FFE3D6"), (284, 208, 17, -1, "#FFD36B", "#FFF0BF"), (252, 184, 10, -1, "#FF8C69", "#FFD3C2"), (318, 236, 8, -1, "#FFB08F", "#FFE3D6")]:
        s.poly([(x - d * z * 0.75, y), (x - d * z * 1.45, y - z * 0.5), (x - d * z * 1.25, y), (x - d * z * 1.45, y + z * 0.5)], c)
        s.add('<path d="M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z" fill="%s"/>' % (x + d * z, y, x, y - z * 0.95, x - d * z, y, x, y + z * 0.95, x + d * z, y, c))
        s.add('<path d="M%.1f %.1f Q%.1f %.1f %.1f %.1f" stroke="%s" stroke-width="%.1f" stroke-linecap="round"/>' % (x + d * z * 0.1, y - z * 0.36, x - d * z * 0.1, y, x + d * z * 0.1, y + z * 0.36, c2, z * 0.16))
        s.dot(x + d * z * 0.55, y - z * 0.1, z * 0.12, "#083238")
    s.end()
    s.group("Far reef")
    hill(s, [(-10, 770), (40, 748), (90, 776), (150, 790), (210, 798), (270, 782), (320, 750), (370, 766), (400, 752)], "#0B5660", a=0.9)
    s.end()
    s.group("Seaweed")
    for x, h, c in [(16, 128, "#1E8A7A"), (32, 96, "#2BC4AA"), (48, 70, "#1E8A7A"), (376, 132, "#1E8A7A"), (360, 98, "#2BC4AA"), (342, 66, "#1E8A7A"), (172, 40, "#1E8A7A"), (184, 54, "#2BC4AA")]:
        pts = [(x + 7 * math.sin(k * 0.9 + x), 868 - h * k / 8.0) for k in range(9)]
        s.add('<path d="%s" stroke="%s" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>' % (curve(pts), c))
        s.add('<path d="%s" stroke="#A8F0E3" stroke-width="1.2" stroke-opacity="0.5" stroke-linecap="round"/>' % curve(pts))
    s.end()
    s.group("Coral branches")
    for x, y, l, w, c, d in [(74, 866, 30, 9, "#D9523A", 4), (318, 866, 32, 9, "#E8664A", 4), (118, 870, 20, 7, "#FF8C69", 3), (276, 870, 20, 7, "#FF9F80", 3), (232, 872, 15, 5, "#D9523A", 3)]:
        branch(s, r, x, y, -math.pi / 2 + r.uniform(-0.12, 0.12), l, w, c, d)
    s.end()
    s.group("Sand")
    hill(s, [(-10, 846), (50, 838), (110, 850), (180, 856), (250, 848), (320, 838), (400, 850)], s.lin([(0, "#E9C79A"), (0.4, "#B98F63"), (1, "#5C4A3C")], 0, 836, 0, 870))
    for x, y, z in [(150, 857, 5), (206, 860, 3.6), (292, 853, 4.4), (30, 850, 4)]:
        s.add('<path d="M%.1f %.1f A%.1f %.1f 0 0 1 %.1f %.1f Z" fill="#FFE3D6"/>' % (x - z, y, z, z, x + z, y))
    s.end()
    s.group("Bubbles")
    for k in range(34):
        x, y = r.uniform(8, 382), r.choice([r.uniform(60, 268), r.uniform(700, 830), r.uniform(60, 830)])
        z = r.uniform(1.5, 5.5)
        s.add('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#A8F0E3" fill-opacity="0.14" stroke="#E2FFFA" stroke-width="0.9" stroke-opacity="0.7"/>' % (x, y, z))
        s.dot(x - z * 0.35, y - z * 0.35, z * 0.22, "#FFFFFF", 0.9)
    s.end()
    s.save("bg_coral.svg")
    save_layers(s, "coral_reef")


def flake(s, x, y, z, color, a):
    for k in range(6):
        t = math.pi / 3 * k
        dx, dy = math.cos(t), math.sin(t)
        s.line([(x, y), (x + dx * z, y + dy * z)], color, max(z * 0.12, 0.8), a)
        for e in (-0.6, 0.6):
            bx, by = x + dx * z * 0.6, y + dy * z * 0.6
            s.line([(bx, by), (bx + math.cos(t + e) * z * 0.32, by + math.sin(t + e) * z * 0.32)], color, max(z * 0.1, 0.7), a)


def glacier():
    s, r = Svg(), random.Random(3)
    s.group("Frozen sky")
    s.rect(s.lin([(0, "#D6EEFB"), (0.3, "#EDF8FF"), (0.7, "#CFE8F7"), (1, "#8FC4E2")]))
    s.glow(195, 205, 200, "#FFFFFF", 0.85)
    s.end()
    s.group("Icicles")
    x = -6
    while x < 396:
        w = r.uniform(12, 24)
        edge = abs(x + w / 2 - 195) / 195.0
        h = r.uniform(14, 34) + 62 * edge ** 3
        s.poly([(x, -2), (x + w * 0.45, -2), (x + w * 0.5, h)], s.lin([(0, "#8CC8E8"), (1, "#E8FAFF")], 0, 0, 0, h))
        s.poly([(x + w * 0.45, -2), (x + w, -2), (x + w * 0.5, h)], s.lin([(0, "#4C9CC6"), (1, "#BCE4F6")], 0, 0, 0, h))
        s.line([(x + w * 0.3, 2), (x + w * 0.42, h * 0.6)], "#FFFFFF", 1, 0.8)
        x += w * 0.92
    s.end()
    s.group("Snowflakes")
    flake(s, 195, 205, 34, "#6DB9DE", 0.9)
    flake(s, 195, 205, 33, "#FFFFFF", 0.55)
    for x, y, z, a in [(104, 184, 11, 0.75), (284, 224, 13, 0.75), (60, 236, 8, 0.6), (332, 174, 8, 0.6), (140, 240, 6, 0.55), (246, 172, 6, 0.55)]:
        flake(s, x, y, z, "#6DB9DE", a)
    s.end()
    s.group("Far bergs")
    for pts in ([(-10, 800), (-10, 752), (24, 724), (52, 748), (78, 736), (112, 800)], [(250, 800), (286, 744), (312, 758), (350, 712), (400, 752), (400, 800)], [(128, 800), (160, 768), (188, 780), (214, 760), (246, 800)]):
        s.poly(pts, s.lin([(0, "#EAF7FF"), (1, "#A9D4EE")], 0, 712, 0, 800))
    s.poly([(24, 724), (52, 748), (40, 800), (16, 800)], "#8CC2E2", 'fill-opacity="0.55"')
    s.poly([(350, 712), (400, 752), (400, 800), (340, 800)], "#8CC2E2", 'fill-opacity="0.55"')
    s.poly([(214, 760), (246, 800), (206, 800)], "#8CC2E2", 'fill-opacity="0.55"')
    s.end()
    s.group("Sea")
    s.rect(s.lin([(0, "#6DB9DE"), (1, "#1F6E9C")], 0, 798, 0, 867), -10, 798, 410, 74)
    for k in range(9):
        x, y = r.uniform(0, 330), r.uniform(804, 856)
        s.line([(x, y), (x + r.uniform(20, 56), y)], "#E8FAFF", 1.3, 0.6)
    s.end()
    s.group("Ice crystals")
    ice = ["#FFFFFF", "#CDEDFB", "#6DB9DE", "#2F86B8"]
    for x, w, h, t in [(6, 34, 106, -0.16), (36, 28, 78, 0.12), (62, 22, 52, 0.3), (88, 18, 34, 0.1), (386, 36, 112, 0.14), (354, 28, 82, -0.1), (326, 22, 54, -0.3), (302, 16, 32, -0.1)]:
        crystal(s, x, 866, w, h, t, ice, "#FFFFFF", 1.2)
    s.end()
    s.group("Snow")
    hill(s, [(-10, 846), (50, 850), (110, 862), (190, 868), (270, 862), (340, 848), (400, 842)], s.lin([(0, "#FFFFFF"), (1, "#CFE8F7")], 0, 842, 0, 868))
    s.end()
    s.group("Snowfall")
    for k in range(60):
        s.dot(r.uniform(2, 388), r.uniform(40, 840), r.uniform(0.8, 2.4), "#FFFFFF", r.uniform(0.6, 1))
    s.end()
    s.save("bg_glacier.svg")
    save_layers(s, "snowflake")


def gem(s, x, y, w, pal, edge):
    """A cut gem seen from the front: pal = [light, mid, dark, deep]."""
    h = w * 0.86
    a = [(x - w * 0.28, y - h * 0.5), (x + w * 0.28, y - h * 0.5), (x + w * 0.5, y - h * 0.16), (x, y + h * 0.5), (x - w * 0.5, y - h * 0.16)]
    g1, g2 = (x - w * 0.2, y - h * 0.16), (x + w * 0.2, y - h * 0.16)
    top = (x, y - h * 0.5)
    s.poly(a, pal[2])
    s.poly([a[0], top, g1], pal[0])
    s.poly([top, g1, g2], pal[1])
    s.poly([top, a[1], g2], pal[0], 'fill-opacity="0.7"')
    s.poly([a[0], g1, a[4]], pal[1])
    s.poly([a[1], a[2], g2], pal[2])
    s.poly([a[4], g1, a[3]], pal[2])
    s.poly([g1, g2, a[3]], pal[1])
    s.poly([g2, a[2], a[3]], pal[3])
    s.line(a + [a[0]], edge, max(w * 0.045, 1))
    s.line([(x - w * 0.22, y - h * 0.4), (x - w * 0.34, y - h * 0.22)], "#FFFFFF", max(w * 0.04, 0.9), 0.9)


def black():
    s, r = Svg(), random.Random(9)
    s.group("Obsidian hall")
    s.rect(s.lin([(0, "#1E1A30"), (0.4, "#14111F"), (1, "#08070D")]))
    s.glow(195, 205, 190, "#7A64E0", 0.3)
    s.glow(195, 880, 330, "#7A64E0", 0.42)
    s.end()
    gold = s.lin([(0, "#8A5A14"), (0.3, "#FFF3C4"), (0.6, "#EDB84C"), (1, "#8A5A14")], 0, 0, 390, 0)
    s.group("Gold lines")
    for k, a in [(0, 1), (7, 0.45)]:
        s.add('<path d="M%d %d H%d M%d %d H%d" stroke="%s" stroke-width="1.6" stroke-opacity="%g"/>' % (48 + k * 3, 205 + k, 152 - k, 238 + k, 205 + k, 342 - k * 3, gold, a))
        if k:
            s.add('<path d="M%d %d H%d M%d %d H%d" stroke="%s" stroke-width="1.6" stroke-opacity="%g"/>' % (48 + k * 3, 205 - k, 152 - k, 238 + k, 205 - k, 342 - k * 3, gold, a))
    for x in (40, 350):
        s.poly([(x, 198), (x + 7, 205), (x, 212), (x - 7, 205)], gold)
    s.end()
    s.group("Gold corners")
    for d in (1, -1):
        c = 0 if d == 1 else W
        for k in range(3):
            o = 5 + k * 6
            s.add('<path d="M%g %g V%g L%g %g H%g" stroke="%s" stroke-width="%g" stroke-opacity="%g"/>' % (c + d * o, 168 - k * 14, 26 + o, c + d * (20 + o), 6 + o, c + d * (150 - k * 22), gold, 1.6 - k * 0.35, 0.9 - k * 0.25))
    s.end()
    s.group("Black diamond")
    s.glow(195, 205, 66, "#B79CFF", 0.55)
    gem(s, 195, 207, 62, ["#A9B2D6", "#4B4770", "#1B1930", "#0A0912"], "#EDB84C")
    s.end()
    s.group("Obsidian crystals")
    dark = ["#8D88C2", "#3A3560", "#1D1A30", "#0A0912"]
    vio = ["#E2D6FF", "#8E78EE", "#4B3DA0", "#221A52"]
    for x, w, h, t, p in [(60, 30, 84, 0.2, vio), (10, 42, 124, -0.1, dark), (38, 34, 98, 0.06, dark), (90, 26, 54, 0.34, dark), (116, 18, 32, 0.2, vio),
                          (330, 30, 86, -0.2, vio), (382, 44, 132, 0.1, dark), (352, 34, 100, -0.06, dark), (300, 26, 56, -0.34, dark), (274, 18, 32, -0.2, vio)]:
        crystal(s, x, 868, w, h, t, p, "#EDB84C", 1.5)
    s.end()
    s.group("Gold rail")
    s.add('<path d="M120 852 H270" stroke="%s" stroke-width="1.6"/>' % gold)
    s.poly([(195, 844), (203, 852), (195, 860), (187, 852)], gold)
    s.end()
    s.group("Gold dust")
    for k in range(44):
        x, y = r.uniform(6, 384), r.choice([r.uniform(140, 266), r.uniform(700, 840), r.uniform(20, 840)])
        s.dot(x, y, r.uniform(0.5, 1.5), r.choice(["#F5D78A", "#EDB84C", "#C9BCFF"]), r.uniform(0.4, 0.95))
    for x, y, z in [(96, 178, 6), (300, 232, 6), (128, 236, 4), (262, 176, 4), (64, 752, 6), (330, 760, 6)]:
        star(s, x, y, z, "#FFF3C4", 0.95)
    s.end()
    s.save("bg_black.svg")
    save_layers(s, "onyx")


def ruby():
    s, r = Svg(), random.Random(4)
    s.group("Treasure hall")
    s.rect(s.lin([(0, "#5A0E20"), (0.35, "#3A0815"), (1, "#1A0309")]))
    s.glow(195, 205, 200, "#FF4D6A", 0.34)
    s.glow(195, 880, 330, "#E0485A", 0.42)
    s.end()
    gold = s.lin([(0, "#9A6A1C"), (0.3, "#FFF4CF"), (0.6, "#F2C25A"), (1, "#9A6A1C")], 0, 0, 390, 0)
    s.group("Velvet drapes")
    for d in (1, -1):
        def p(x):
            return x if d == 1 else W - x
        folds = [("#8E1630", 0, 46), ("#6A0E22", 15, 31), ("#A81E3C", 30, 17)]
        for color, x, w in folds:
            s.add('<path d="M%g -5 H%g Q%g 110 %g 262 H%g Q%g 120 %g -5 Z" fill="%s" fill-opacity="0.92"/>' % (p(x - 8), p(x + w), p(x + w * 0.5), p(max(x - 24, -8)), p(-10), p(-10), p(x - 8), color))
    for k in range(4):
        x = k * 97.5
        s.add('<path d="M%g -5 H%g V8 Q%g 40 %g 8 Z" fill="%s"/>' % (x, x + 97.5, x + 48.75, x, s.lin([(0, "#6A0E22"), (0.5, "#B8243F"), (1, "#6A0E22")], x, 0, x + 97.5, 0)))
        s.add('<path d="M%g 8 Q%g 40 %g 8" stroke="%s" stroke-width="3"/>' % (x, x + 48.75, x + 97.5, gold))
        s.line([(x + 30, 0), (x + 38, 17)], "#4A0918", 1.4, 0.6)
        s.line([(x + 68, 0), (x + 60, 17)], "#4A0918", 1.4, 0.6)
    for k in range(5):
        x = k * 97.5
        s.dot(x, 8, 6, "#4A0918")
        s.add('<circle cx="%g" cy="8" r="5" fill="%s"/>' % (x, gold))
        s.poly([(x - 3, 13), (x + 3, 13), (x + 4.5, 27), (x - 4.5, 27)], gold)
    s.end()
    s.group("Crest")
    for d in (1, -1):
        s.add('<path d="M%g 205 C%g 188 %g 188 %g 205 S%g 222 %g 205" stroke="%s" stroke-width="2.4" stroke-linecap="round"/>' % (195 + d * 42, 195 + d * 62, 195 + d * 78, 195 + d * 92, 195 + d * 116, 195 + d * 128, gold))
        s.add('<path d="M%g 205 C%g 218 %g 220 %g 212" stroke="%s" stroke-width="1.8" stroke-linecap="round"/>' % (195 + d * 46, 195 + d * 58, 195 + d * 72, 195 + d * 78, gold))
        s.dot(195 + d * 134, 205, 3, "#F2C25A")
    s.glow(195, 205, 64, "#FF8FA0", 0.6)
    gem(s, 195, 207, 64, ["#FFC2CC", "#FF4D6A", "#B8142F", "#6A0518"], "#F2C25A")
    s.end()
    s.group("Gold coins")
    for x, y in [(4, 850), (24, 858), (48, 852), (72, 861), (98, 857), (124, 864), (152, 861), (180, 865), (210, 863), (238, 865), (264, 860), (290, 864), (314, 856), (340, 861), (364, 852), (386, 857), (14, 836), (40, 840), (352, 838), (378, 834)]:
        s.add('<ellipse cx="%g" cy="%g" rx="17" ry="6.5" fill="#6A3E08"/>' % (x, y + 4))
        s.add('<ellipse cx="%g" cy="%g" rx="17" ry="6.5" fill="%s" stroke="#9A6A1C" stroke-width="1"/>' % (x, y, s.lin([(0, "#FFF4CF"), (0.5, "#F2C25A"), (1, "#B47A1E")], x - 17, y, x + 17, y)))
        s.add('<ellipse cx="%g" cy="%g" rx="11" ry="3.6" stroke="#B47A1E" stroke-width="1"/>' % (x, y))
    s.end()
    s.group("Rubies")
    red = ["#FFC2CC", "#FF4D6A", "#B8142F", "#6A0518"]
    for x, w, h, t in [(22, 34, 100, -0.12), (50, 26, 70, 0.22), (368, 36, 106, 0.1), (338, 26, 72, -0.22)]:
        crystal(s, x, 846, w, h, t, red, "#F2C25A", 1.5)
    for x, y, w in [(86, 838, 34), (304, 838, 36), (124, 850, 22), (266, 850, 22), (62, 850, 24), (330, 852, 24)]:
        gem(s, x, y, w, red, "#F2C25A")
    s.end()
    s.group("Sparkles")
    for k in range(36):
        s.dot(r.uniform(50, 340), r.choice([r.uniform(150, 262), r.uniform(710, 830), r.uniform(150, 830)]), r.uniform(0.5, 1.4), r.choice(["#FFD9C2", "#F2C25A", "#FF8FA0"]), r.uniform(0.4, 0.95))
    for x, y, z in [(120, 174, 6), (276, 236, 6), (236, 170, 4), (150, 240, 4), (84, 800, 6), (306, 796, 7)]:
        star(s, x, y, z, "#FFF4CF", 0.95)
    s.end()
    s.save("bg_ruby.svg")
    save_layers(s, "ruby")


# --- Padlock badge, chain link, locked Ruby arrow ---------------------------

PARTS = {
    "ember": (["#6B5A54", "#C9B8AE", "#2A1B16"], ["#FF7A2A", "#FFD27A", "#9A3208", "#2A0E05"], "#1A0A06", "#FF8A1F"),
    "moonlit": (["#8FA3CF", "#E6EEFF", "#4A5A86"], ["#6FA8FF", "#B8D4FF", "#3A66B8", "#142A60"], "#0A0F26", "#B8D4FF"),
    "coral": (["#8FE3D6", "#E2FFFA", "#2E8A80"], ["#2BC4AA", "#A8F0E3", "#14806E", "#06352E"], "#04242B", "#A8F0E3"),
    "glacier": (["#3A9AD0", "#E8FAFF", "#0F4A73"], ["#DDE8F0", "#FFFFFF", "#8FA6B8", "#2C4A60"], "#12415F", "#FFFFFF"),
    "black": (["#C9973A", "#F5D78A", "#6A4A14"], ["#7A64E0", "#C9BCFF", "#3A2C7A", "#F5D78A"], "#0B0A12", "#EDB84C"),
    "ruby": (["#B9BEC8", "#F2F4F8", "#5A606C"], ["#F2C25A", "#FFF4CF", "#9A6A1C", "#4A2418"], "#22050D", "#F2C25A"),
}


def parts():
    for name, (c, p, disc, ring) in PARTS.items():
        s = Svg(100, 100)
        s.add('<circle cx="50" cy="50" r="47" fill="%s" stroke="%s" stroke-width="4"/>' % (disc, ring))
        s.add('<path d="M34 48 V36 A16 16 0 0 1 66 36 V48" stroke="%s" stroke-width="13"/>' % c[2])
        s.add('<path d="M34 48 V36 A16 16 0 0 1 66 36 V48" stroke="%s" stroke-width="7"/>' % s.lin([(0, c[1]), (1, c[0])], 0, 20, 0, 48))
        s.add('<rect x="25" y="45" width="50" height="36" rx="8" fill="%s" stroke="%s" stroke-width="3"/>' % (s.lin([(0, p[1]), (0.35, p[0]), (1, p[2])], 0, 45, 0, 81), p[2]))
        s.add('<circle cx="50" cy="60" r="5.5" fill="%s"/><path d="M50 60 V71" stroke="%s" stroke-width="5" stroke-linecap="round"/>' % (p[3], p[3]))
        s.save("padlock_%s.svg" % name)
        s = Svg(60, 36)
        s.add('<rect x="6" y="6" width="48" height="24" rx="12" stroke="%s" stroke-width="11"/>' % c[2])
        s.add('<rect x="6" y="6" width="48" height="24" rx="12" stroke="%s" stroke-width="7"/>' % s.lin([(0, c[1]), (0.5, c[0]), (1, c[2])], 0, 2, 0, 34))
        s.save("link_%s.svg" % name)


def grey(art, table):
    return re.sub(r"#[0-9A-Fa-f]{6}", lambda m: table(m.group(0)), art)


def steel(color):
    v = [int(color[i:i + 2], 16) for i in (1, 3, 5)]
    light = (0.4 * v[0] + 0.45 * v[1] + 0.15 * v[2]) / 255.0
    light = 0.1 + 0.8 * light ** 0.75
    return "#%02X%02X%02X" % tuple(round(min(255, 255 * light * k)) for k in (0.94, 0.97, 1.08))


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    GAME.mkdir(exist_ok=True)
    for scene in (ember, moonlit, coral, glacier, black, ruby, parts):
        scene()
    (ROOT / "assets/arrow_skins/ruby_lance_locked.svg").write_text(grey((ROOT / "assets/arrow_skins/ruby_lance.svg").read_text(), steel))
