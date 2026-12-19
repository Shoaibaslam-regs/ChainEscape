"""Premium Vault prize icons (Figma page "VAULT PRIZES"): one 256 x 256
vector per prize, in the premium chain chest's style (rich gold metal with
a dark outline, jewel tones, light from the top left, a soft shadow).

Run: python3 art_sources/vault/prize_icons/make_prize_icons.py
Writes <id>.svg next to this file, and icons.json (id -> svg) for Figma.
"""
import json
import math
from pathlib import Path

HERE = Path(__file__).parent

METALS = {
    "gold": ["#FFF6CF", "#FFE08A", "#E8A93A", "#A8661C", "#F6CF74"],
    "silver": ["#FFFFFF", "#E6ECF3", "#AEB9C7", "#6E7988", "#D9E0EA"],
    "bronze": ["#FFE3C4", "#EDA86E", "#B8693A", "#6E3A1E", "#DB9563"],
    "obsidian": ["#7A7F92", "#323645", "#181A22", "#07080C", "#444958"],
}
OUTLINE = {"gold": "#6B3F12", "silver": "#3E4652", "bronze": "#4A2412", "obsidian": "#05060A"}


LEGENDARY = {"vault_lord", "lightning", "royal_gold", "temple_stone", "coin_burst", "firework"}


class Icon:
    def __init__(self, key):
        self.key = key
        self.defs = []
        self.body = []
        self.n = 0

    def uid(self, name):
        self.n += 1
        return f"{self.key}_{name}{self.n}"

    def lin(self, stops, x1, y1, x2, y2):
        gid = self.uid("l")
        s = "".join(_stop(o, c, a) for o, c, a in _norm(stops))
        self.defs.append(f'<linearGradient id="{gid}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" gradientUnits="userSpaceOnUse">{s}</linearGradient>')
        return f"url(#{gid})"

    def rad(self, stops, cx, cy, r, fx=None, fy=None):
        gid = self.uid("r")
        s = "".join(_stop(o, c, a) for o, c, a in _norm(stops))
        f = f' fx="{fx}" fy="{fy}"' if fx is not None else ""
        self.defs.append(f'<radialGradient id="{gid}" cx="{cx}" cy="{cy}" r="{r}"{f} gradientUnits="userSpaceOnUse">{s}</radialGradient>')
        return f"url(#{gid})"

    def metal(self, kind, x1, y1, x2, y2):
        return self.lin(METALS[kind], x1, y1, x2, y2)

    def add(self, *parts):
        self.body.extend(parts)

    def shadow(self, cx=128, cy=226, rx=74, ry=12, a=0.28):
        self.add(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{self.rad([(0, "#2A1A0A", a), (1, "#2A1A0A", 0)], cx, cy, rx)}" transform="translate(0 0)"/>')

    def svg(self):
        back, front = "", ""
        if self.key in LEGENDARY:
            back = f'<circle cx="128" cy="128" r="122" fill="{self.rad([(0, "#FFE7A0", 0.55), (0.55, "#FFD25E", 0.18), (1, "#FFD25E", 0)], 128, 128, 122)}"/>'
            front = star4(30, 46, 9, "#FFF3C4") + star4(232, 214, 8, "#FFFFFF") + star4(222, 28, 6, "#FFFFFF")
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">'
                f'<defs>{"".join(self.defs)}</defs>{back}{"".join(self.body)}{front}</svg>')


def _norm(stops):
    out = []
    if isinstance(stops[0], str):
        for i, c in enumerate(stops):
            out.append((round(i / (len(stops) - 1), 3), c, 1))
        return out
    for s in stops:
        out.append(s if len(s) == 3 else (s[0], s[1], 1))
    return out


def _stop(o, c, a):
    return f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>'


def star4(cx, cy, r, fill="#FFFFFF", opacity=1.0, thin=0.18):
    k = r * thin
    return (f'<path d="M{cx} {cy - r} C{cx + k} {cy - k} {cx + k} {cy - k} {cx + r} {cy} C{cx + k} {cy + k} {cx + k} {cy + k} {cx} {cy + r} '
            f'C{cx - k} {cy + k} {cx - k} {cy + k} {cx - r} {cy} C{cx - k} {cy - k} {cx - k} {cy - k} {cx} {cy - r}Z" fill="{fill}" opacity="{opacity}"/>')


def star5(cx, cy, r, inner=0.45):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * inner
        pts.append(f"{cx + rr * math.cos(a):.1f} {cy + rr * math.sin(a):.1f}")
    return "M" + " L".join(pts) + "Z"


def rrect(x, y, w, h, r):
    return (f"M{x + r} {y} H{x + w - r} A{r} {r} 0 0 1 {x + w} {y + r} V{y + h - r} A{r} {r} 0 0 1 {x + w - r} {y + h} "
            f"H{x + r} A{r} {r} 0 0 1 {x} {y + h - r} V{y + r} A{r} {r} 0 0 1 {x + r} {y}Z")


# --- Shared pieces ---------------------------------------------------------------

def gold_arrow(ic, tip, angle, length=120, metal="gold"):
    """The game's arrow: tip at [tip], pointing along [angle] (degrees)."""
    hl, hw, sw = 40, 25, 8.5
    d = (f"M0 0 L{-hl} {-hw} L{-hl} {-sw} L{-length} {-sw} Q{-length - 6} 0 {-length} {sw} L{-hl} {sw} L{-hl} {hw}Z")
    fill = ic.metal(metal, 0, -hw, 0, hw)
    g = f'<g transform="translate({tip[0]} {tip[1]}) rotate({angle})">'
    g += f'<path d="{d}" fill="{fill}" stroke="{OUTLINE[metal]}" stroke-width="3.5" stroke-linejoin="round"/>'
    g += f'<path d="M-6 -3 L{-hl + 4} {-hw + 8} M{-hl - 2} -3 H{-length + 6}" stroke="#FFFBE6" stroke-width="2.6" stroke-linecap="round" opacity="0.9"/>'
    return g + "</g>"


def padlock(ic, cx, cy, w, metal="gold", open_shackle=False, gem=None, scale=1.0):
    """Padlock with its body centred at (cx, cy)."""
    h = w * 0.82
    x, y = cx - w / 2, cy - h / 2
    sh_w = w * 0.62
    lift = h * 0.34 if open_shackle else 0
    sx = cx - sh_w / 2
    top = y - h * 0.62 - lift
    top = y - h * 0.62
    shackle = f"M{sx} {y + 4} V{top + sh_w / 2} A{sh_w / 2} {sh_w / 2} 0 0 1 {sx + sh_w} {top + sh_w / 2} V{y + 4}"
    swing = ""
    if open_shackle:
        # Popped up: the left leg still in the body, the right one free.
        shackle = f"M{sx} {y + 4 + lift:.1f} V{top + sh_w / 2} A{sh_w / 2} {sh_w / 2} 0 0 1 {sx + sh_w} {top + sh_w / 2} V{y - 2 + h * 0.08:.1f}"
        swing = f' transform="translate(0 {-lift:.1f})"'
    st = ic.metal("silver", sx, 0, sx + sh_w, 0)
    out = f'<g{swing}>'
    out += f'<path d="{shackle}" fill="none" stroke="{OUTLINE[metal]}" stroke-width="{w * 0.2}" stroke-linecap="round"/>'
    out += f'<path d="{shackle}" fill="none" stroke="{st}" stroke-width="{w * 0.13}" stroke-linecap="round"/>'
    out += f'<path d="{shackle}" fill="none" stroke="#FFFFFF" stroke-width="{w * 0.03}" stroke-linecap="round" opacity="0.7" transform="translate({-w * 0.03} 0)"/>'
    out += '</g>'
    if open_shackle:
        # The empty hole the shackle came out of.
        out += f'<ellipse cx="{sx + sh_w:.1f}" cy="{y + 1:.1f}" rx="{w * 0.08:.1f}" ry="{w * 0.035:.1f}" fill="{OUTLINE[metal]}"/>'
    out += f'<path d="{rrect(x, y, w, h, w * 0.16)}" fill="{ic.metal(metal, x, y, x + w * 0.4, y + h)}" stroke="{OUTLINE[metal]}" stroke-width="3.5"/>'
    out += f'<path d="{rrect(x + w * 0.09, y + h * 0.1, w * 0.82, h * 0.8, w * 0.11)}" fill="none" stroke="#FFFFFF" stroke-width="1.6" opacity="0.55"/>'
    out += f'<path d="M{x + w * 0.14} {y + h * 0.22} H{x + w * 0.6}" stroke="#FFFFFF" stroke-width="{w * 0.05}" stroke-linecap="round" opacity="0.6"/>'
    out += star4(x + w * 0.2, y + h * 0.2, w * 0.13, "#FFFFFF", 0.95)
    if gem:
        out += gem_shape(ic, cx, cy + h * 0.05, w * 0.2, gem)
    else:
        out += (f'<circle cx="{cx}" cy="{cy}" r="{w * 0.085}" fill="{OUTLINE[metal]}"/>'
                f'<path d="M{cx - w * 0.04} {cy + w * 0.04} L{cx - w * 0.06} {cy + h * 0.3} H{cx + w * 0.06} L{cx + w * 0.04} {cy + w * 0.04}Z" fill="{OUTLINE[metal]}"/>')
    return out


GEMS = {
    "ruby": ["#FFB3B3", "#E5213B", "#7A0618"],
    "emerald": ["#B8FFD9", "#1FB86A", "#0A5230"],
    "sapphire": ["#BFE0FF", "#2F6FE0", "#0E2A6B"],
    "diamond": ["#FFFFFF", "#D7F1FF", "#7FB0D0"],
    "amber": ["#FFE7A8", "#F2A12E", "#8A4A0A"],
    "amethyst": ["#F1D9FF", "#9B4FE0", "#3E1470"],
}


def gem_shape(ic, cx, cy, r, kind):
    c = GEMS[kind]
    fill = ic.lin([c[0], c[1], c[2]], cx - r, cy - r, cx + r, cy + r)
    d = f"M{cx} {cy - r} L{cx + r} {cy} L{cx} {cy + r} L{cx - r} {cy}Z"
    inner = f"M{cx} {cy - r * 0.5} L{cx + r * 0.5} {cy} L{cx} {cy + r * 0.5} L{cx - r * 0.5} {cy}Z"
    return (f'<path d="{d}" fill="{fill}" stroke="#4A2A0E" stroke-width="1.6"/>'
            f'<path d="{inner}" fill="none" stroke="#FFFFFF" stroke-width="1" opacity="0.6"/>'
            f'<path d="M{cx - r * 0.45} {cy - r * 0.15} L{cx - r * 0.1} {cy - r * 0.55}" stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round"/>')


def link(ic, cx, cy, w, h, angle, layers):
    r = h / 2
    d = rrect(-w / 2, -h / 2, w, h, r)
    g = f'<g transform="translate({cx} {cy}) rotate({angle})">'
    for col, sw, extra in layers:
        g += f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{sw}" stroke-linecap="round" {extra}/>'
    return g + "</g>"


# --- Titles: heraldic shields --------------------------------------------------------

SHIELD = "M128 22 L210 50 V122 C210 172 174 208 128 232 C82 208 46 172 46 122 V50Z"
SHIELD_IN = "M128 42 L192 64 V122 C192 162 164 192 128 212 C92 192 64 162 64 122 V64Z"


def title_icon(key, metal, enamel, tier, emblem):
    ic = Icon(key)
    ic.shadow(cy=236, rx=70)
    ic.add(f'<path d="{SHIELD}" fill="{ic.metal(metal, 46, 22, 160, 232)}" stroke="{OUTLINE[metal]}" stroke-width="5" stroke-linejoin="round"/>')
    ic.add(f'<path d="{SHIELD_IN}" fill="{ic.rad([(0, enamel[0]), (0.6, enamel[1]), (1, enamel[2])], 112, 92, 150)}" stroke="{OUTLINE[metal]}" stroke-width="3"/>')
    ic.add(f'<path d="M70 70 L128 50 L186 70" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.35"/>')
    # Rim highlight on the left edge.
    ic.add(f'<path d="M54 56 V122 C54 160 78 192 112 214" fill="none" stroke="#FFFFFF" stroke-width="3.5" stroke-linecap="round" opacity="0.55"/>')
    ic.add(f'<path d="{SHIELD}" fill="none" stroke="#FFFFFF" stroke-width="1.6" opacity="0.4" transform="translate(128 127) scale(0.94) translate(-128 -127)"/>')
    for rx, ry in ((60, 60), (196, 60), (60, 112), (196, 112), (88, 196), (168, 196)):
        ic.add(f'<circle cx="{rx}" cy="{ry}" r="4.2" fill="{ic.metal(metal, rx - 4, ry - 4, rx + 4, ry + 4)}" stroke="{OUTLINE[metal]}" stroke-width="1.8"/>'
               f'<circle cx="{rx - 1.2}" cy="{ry - 1.2}" r="1.3" fill="#FFFFFF" opacity="0.9"/>')
    ic.add(emblem(ic, metal))
    ic.add(gem_shape(ic, 128, 222, 8, {"bronze": "amber", "silver": "sapphire", "gold": "ruby"}[metal]))
    # Tier stars across the top.
    for i in range(tier):
        x = 128 + (i - (tier - 1) / 2) * 30
        ic.add(f'<path d="{star5(x, 34, 13)}" fill="{ic.metal("gold", x - 13, 21, x + 13, 47)}" stroke="#6B3F12" stroke-width="2.5" stroke-linejoin="round"/>')
    # Ribbon banner.
    ic.add(f'<path d="M50 176 L78 170 L78 200 L50 206 L60 190Z" fill="{enamel[2]}" stroke="{OUTLINE[metal]}" stroke-width="3" stroke-linejoin="round"/>'
           f'<path d="M206 176 L178 170 L178 200 L206 206 L196 190Z" fill="{enamel[2]}" stroke="{OUTLINE[metal]}" stroke-width="3" stroke-linejoin="round"/>'
           f'<path d="M72 166 Q128 152 184 166 V194 Q128 180 72 194Z" fill="{ic.lin([enamel[0], enamel[1]], 0, 156, 0, 194)}" stroke="{OUTLINE[metal]}" stroke-width="3.5" stroke-linejoin="round"/>'
           f'<path d="M80 171 Q128 158 176 171" fill="none" stroke="#FFFFFF" stroke-width="2" opacity="0.5"/>')
    for x in (100, 128, 156):
        ic.add(star4(x, 177 - (6 if x == 128 else 3), 5, "#FFF6CF", 0.9))
    return ic.svg()


def key_emblem(ic, metal):
    m = "gold" if metal != "gold" else "silver"
    fill = ic.metal(m, 100, 70, 156, 160)
    o = OUTLINE[m]
    return (f'<circle cx="128" cy="92" r="22" fill="none" stroke="{o}" stroke-width="15"/>'
            f'<circle cx="128" cy="92" r="22" fill="none" stroke="{fill}" stroke-width="9"/>'
            f'<path d="M122 112 H134 V150 H146 V158 H134 V164 H144 V172 H122Z" fill="{fill}" stroke="{o}" stroke-width="3" stroke-linejoin="round"/>'
            f'<path d="M112 84 A18 18 0 0 1 124 72" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.8"/>')


def dial_emblem(ic, metal):
    m = "gold"
    out = (f'<circle cx="128" cy="116" r="40" fill="{ic.metal(m, 88, 76, 168, 156)}" stroke="{OUTLINE[m]}" stroke-width="4"/>'
           f'<circle cx="128" cy="116" r="29" fill="{ic.rad(["#3A4766", "#1C2238"], 120, 106, 34)}" stroke="{OUTLINE[m]}" stroke-width="2.5"/>')
    for i in range(12):
        a = math.radians(i * 30)
        r1, r2 = (31, 37) if i % 3 else (29, 38)
        out += f'<path d="M{128 + r1 * math.sin(a):.1f} {116 - r1 * math.cos(a):.1f} L{128 + r2 * math.sin(a):.1f} {116 - r2 * math.cos(a):.1f}" stroke="{OUTLINE[m]}" stroke-width="2.4" stroke-linecap="round"/>'
    out += (f'<circle cx="128" cy="116" r="12" fill="{ic.metal("silver", 116, 104, 140, 128)}" stroke="#2A3040" stroke-width="2.5"/>'
            f'<path d="M128 116 L128 92" stroke="#FFE08A" stroke-width="4" stroke-linecap="round"/>'
            f'<path d="M104 96 A30 30 0 0 1 122 87" fill="none" stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="round" opacity="0.7"/>')
    return out


def crown_emblem(ic, metal):
    fill = ic.metal("gold", 86, 70, 170, 150)
    out = (f'<path d="M86 132 L80 84 L106 106 L128 72 L150 106 L176 84 L170 132Z" fill="{fill}" stroke="#6B3F12" stroke-width="4" stroke-linejoin="round"/>'
           f'<path d="M86 132 H170 V146 H86Z" fill="{fill}" stroke="#6B3F12" stroke-width="4" stroke-linejoin="round"/>')
    for x, y in ((80, 84), (128, 72), (176, 84)):
        out += f'<circle cx="{x}" cy="{y}" r="7" fill="{ic.metal("gold", x - 7, y - 7, x + 7, y + 7)}" stroke="#6B3F12" stroke-width="2.5"/>'
    out += gem_shape(ic, 128, 112, 13, "ruby") + gem_shape(ic, 104, 139, 6, "sapphire") + gem_shape(ic, 152, 139, 6, "sapphire") + gem_shape(ic, 128, 139, 6, "emerald")
    out += '<path d="M92 128 L88 92" stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="round" opacity="0.7"/>'
    return out


# --- Exit trails -------------------------------------------------------------------------

def trail_icon(key, style):
    ic = Icon(key)
    tip, ang = (214, 46), -42
    length = 96
    tail = (tip[0] - length * math.cos(math.radians(ang)), tip[1] - length * math.sin(math.radians(ang)))
    start = (30, 222)
    path = f"M{start[0]} {start[1]} C60 196 80 150 {tail[0]:.1f} {tail[1]:.1f}"
    if style == "sparks":
        ic.add(f'<path d="{path}" fill="none" stroke="{ic.lin([(0, "#FFC23E", 0), (1, "#FFC23E", 0.75)], 30, 222, 140, 110)}" stroke-width="34" stroke-linecap="round"/>')
        ic.add(f'<path d="{path}" fill="none" stroke="{ic.lin([(0, "#FFE08A", 0.1), (1, "#FFE08A", 1)], 30, 222, 140, 110)}" stroke-width="16" stroke-linecap="round"/>')
        ic.add(f'<path d="{path}" fill="none" stroke="{ic.lin([(0, "#FFFFFF", 0), (1, "#FFFFFF", 1)], 30, 222, 140, 110)}" stroke-width="5" stroke-linecap="round"/>')
        for x, y, r in [(50, 196, 9), (66, 164, 13), (96, 184, 9), (100, 140, 15), (128, 158, 9), (40, 214, 6), (82, 120, 8), (120, 116, 6)]:
            ic.add(star4(x, y, r * 1.5, "#FFE9A0", 0.5) + star4(x, y, r, "#FFFFFF"))
    elif style == "petals":
        ic.add(f'<path d="{path}" fill="none" stroke="{ic.lin([(0, "#FFB8D2", 0), (1, "#FFB8D2", 0.5)], 30, 222, 140, 110)}" stroke-width="30" stroke-linecap="round"/>')
        petal_fill = ic.lin(["#FFFFFF", "#FFC7DA", "#F27BA6"], 0, -14, 0, 14)
        for x, y, a, s in [(44, 206, 20, 1.0), (70, 176, -30, 1.3), (104, 148, 60, 1.05), (54, 140, 110, 0.85), (126, 132, -10, 1.15), (94, 196, 150, 0.85), (82, 110, 40, 0.75), (128, 178, 80, 0.7), (30, 170, -60, 0.7)]:
            ic.add(f'<g transform="translate({x} {y}) rotate({a}) scale({s})"><path d="M0 -15 C10 -10 12 6 0 15 C-12 6 -10 -10 0 -15Z" fill="{petal_fill}" stroke="#C2557F" stroke-width="1.5"/>'
                   f'<path d="M0 -12 L0 9" stroke="#FFFFFF" stroke-width="1.4" opacity="0.8"/><path d="M-3 -15 L0 -11 L3 -15" fill="#FFF0F5"/></g>')
    elif style == "lightning":
        bolt = f"M30 222 L66 186 L56 174 L96 150 L88 138 L{tail[0]:.0f} {tail[1]:.0f}"
        ic.add(f'<path d="{bolt}" fill="none" stroke="#6FD3FF" stroke-width="26" stroke-linejoin="round" stroke-linecap="round" opacity="0.18"/>')
        ic.add(f'<path d="{bolt}" fill="none" stroke="#7FE0FF" stroke-width="14" stroke-linejoin="round" stroke-linecap="round" opacity="0.4"/>')
        ic.add(f'<path d="{bolt}" fill="none" stroke="{ic.lin(["#3FA9F5", "#BFF3FF"], 40, 214, 152, 96)}" stroke-width="7" stroke-linejoin="round" stroke-linecap="round"/>')
        ic.add(f'<path d="{bolt}" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round"/>')
        ic.add('<path d="M66 186 L80 200 L74 208 M96 150 L112 162" fill="none" stroke="#BFF3FF" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>')
        for x, y, r in [(48, 206, 7), (112, 120, 9), (80, 166, 6)]:
            ic.add(star4(x, y, r, "#E6FBFF"))
    ic.add(f'<circle cx="{tip[0] - 18}" cy="{tip[1] + 16}" r="40" fill="{ic.rad([(0, "#FFF1B8", 0.75), (1, "#FFF1B8", 0)], tip[0] - 18, tip[1] + 16, 40)}"/>')
    for off in (-16, 16):
        a = math.radians(ang)
        nx, ny = -math.sin(a) * off, math.cos(a) * off
        x1, y1 = tail[0] + nx, tail[1] + ny
        x2, y2 = x1 - 34 * math.cos(a), y1 - 34 * math.sin(a)
        ic.add(f'<path d="M{x1:.1f} {y1:.1f} L{x2:.1f} {y2:.1f}" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.75"/>')
    ic.add(gold_arrow(ic, tip, ang, length))
    ic.add(star4(222, 36, 12, "#FFFFFF", 0.95))
    return ic.svg()


# --- Chain & lock skins -------------------------------------------------------------------

def skin_icon(key, style):
    ic = Icon(key)
    ic.shadow(cx=150, cy=228, rx=72, ry=11)
    links = [(66, 80, 40), (98, 112, -50), (130, 144, 40)]
    if style == "rope":
        base = ic.lin(["#F2D7A0", "#C89A5A", "#8A5E2C"], 0, -20, 0, 20)
        layers = [("#4A2E12", 17, ""), (base, 12, ""), ("#7A4F22", 12, 'stroke-dasharray="4 5" opacity="0.75"'), ("#FFF1D0", 2, 'opacity="0.6"')]
        lock = padlock(ic, 166, 178, 72, "bronze")
    elif style == "crystal":
        layers = [("#3C7FA8", 16, ""), (ic.lin(["#FFFFFF", "#BDEBFF", "#69C3EC"], 0, -20, 0, 20), 11, ""), ("#FFFFFF", 2.4, 'opacity="0.85"')]
        lock = crystal_lock(ic, 166, 178, 72)
    else:
        layers = [("#6B3F12", 17, ""), (ic.metal("gold", 0, -20, 0, 20), 11, ""), ("#FFF6CF", 2, 'opacity="0.85"')]
        lock = padlock(ic, 166, 178, 72, "gold", gem="ruby")
    for i, (x, y, a) in enumerate(links):
        ic.add(link(ic, x, y, 58, 34, a, layers))
    ic.add(f'<circle cx="166" cy="168" r="58" fill="{ic.rad([(0, "#FFFFFF", 0.55), (1, "#FFFFFF", 0)], 166, 168, 58)}"/>')
    ic.add(lock)
    if style == "crystal":
        ic.add(star4(76, 66, 9, "#FFFFFF") + star4(196, 150, 11, "#FFFFFF") + star4(112, 118, 6, "#FFFFFF"))
    elif style == "gold":
        ic.add(star4(70, 60, 10, "#FFF6CF") + star4(204, 146, 12, "#FFFFFF"))
    return ic.svg()


def crystal_lock(ic, cx, cy, w):
    h = w * 0.82
    x, y = cx - w / 2, cy - h / 2
    sh_w = w * 0.62
    sx = cx - sh_w / 2
    top = y - h * 0.62
    shackle = f"M{sx} {y + 4} V{top + sh_w / 2} A{sh_w / 2} {sh_w / 2} 0 0 1 {sx + sh_w} {top + sh_w / 2} V{y + 4}"
    out = f'<path d="{shackle}" fill="none" stroke="#3C7FA8" stroke-width="15" stroke-linecap="round"/>'
    out += f'<path d="{shackle}" fill="none" stroke="{ic.lin(["#FFFFFF", "#9EDCF7"], sx, 0, sx + sh_w, 0)}" stroke-width="9" stroke-linecap="round"/>'
    body = f"M{x + 10} {y} H{x + w - 10} L{x + w} {y + 14} V{y + h - 14} L{x + w - 10} {y + h} H{x + 10} L{x} {y + h - 14} V{y + 14}Z"
    out += f'<path d="{body}" fill="{ic.lin(["#F4FCFF", "#A8E2FA", "#4FA8D8"], x, y, x + w * 0.5, y + h)}" stroke="#2E6E94" stroke-width="3.5" stroke-linejoin="round"/>'
    out += (f'<path d="M{x + 10} {y} L{cx} {cy} L{x + w - 10} {y} M{x} {y + h - 14} L{cx} {cy} L{x + w} {y + h - 14} M{cx} {cy} V{y + h}" '
            f'fill="none" stroke="#FFFFFF" stroke-width="1.6" opacity="0.7"/>')
    out += f'<path d="M{cx} {cy - 9} L{cx + 7} {cy} L{cx} {cy + 9} L{cx - 7} {cy}Z" fill="#2E6E94"/>'
    return out


# --- Board backgrounds -------------------------------------------------------------------------

def background_icon(key, scene):
    ic = Icon(key)
    ic.shadow(cy=230, rx=80, ry=10)
    x, y, s = 40, 36, 176
    clip = ic.uid("clip")
    ic.defs.append(f'<clipPath id="{clip}"><path d="{rrect(x, y, s, s, 22)}"/></clipPath>')
    inner = scene(ic, x, y, s)
    ic.add(f'<path d="{rrect(x - 8, y - 8, s + 16, s + 16, 30)}" fill="{ic.metal("gold", x - 8, y - 8, x + 60, y + s + 8)}" stroke="#6B3F12" stroke-width="4"/>')
    ic.add(f'<g clip-path="url(#{clip})">{inner}</g>')
    ic.add(f'<path d="{rrect(x, y, s, s, 22)}" fill="none" stroke="#6B3F12" stroke-width="3"/>')
    ic.add(f'<path d="M{x - 2} {y + 40} V{y + 12} Q{x - 2} {y - 2} {x + 14} {y - 2} H{x + 60}" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.7"/>')
    for cx, cy in ((x - 2, y - 2), (x + s + 2, y - 2), (x - 2, y + s + 2), (x + s + 2, y + s + 2)):
        ic.add(gem_shape(ic, cx, cy, 8, "ruby" if key == "temple_stone" else "sapphire" if key == "starry_night" else "emerald"))
    return ic.svg()


def starry(ic, x, y, s):
    out = f'<rect x="{x}" y="{y}" width="{s}" height="{s}" fill="{ic.lin(["#0A1238", "#17246A", "#2B4CA0"], 0, y, 0, y + s)}"/>'
    out += f'<circle cx="{x + 120}" cy="{y + 54}" r="46" fill="{ic.rad([(0, "#FFF3C4", 0.45), (1, "#FFF3C4", 0)], x + 120, y + 54, 46)}"/>'
    out += f'<path d="M{x + 130} {y + 32} A24 24 0 1 0 {x + 140} {y + 76} A19 19 0 1 1 {x + 130} {y + 32}Z" fill="{ic.lin(["#FFFBE6", "#FFE08A"], 0, y + 30, 0, y + 80)}"/>'
    for px, py, r in [(30, 30, 3), (60, 60, 2), (40, 96, 2.5), (84, 28, 2), (156, 110, 2.5), (100, 84, 1.8), (20, 130, 2), (150, 20, 1.8)]:
        out += f'<circle cx="{x + px}" cy="{y + py}" r="{r}" fill="#FFFFFF" opacity="0.85"/>'
    out += star4(x + 70, y + 44, 9, "#FFFFFF") + star4(x + 30, y + 70, 6, "#FFF3C4")
    out += f'<path d="M{x} {y + 150} Q{x + 40} {y + 118} {x + 84} {y + 140} Q{x + 130} {y + 112} {x + s} {y + 136} V{y + s} H{x}Z" fill="#0B1030"/>'
    out += f'<path d="M{x} {y + 164} Q{x + 60} {y + 140} {x + 120} {y + 160} Q{x + 150} {y + 150} {x + s} {y + 158} V{y + s} H{x}Z" fill="#050820"/>'
    return out


def ocean(ic, x, y, s):
    out = f'<rect x="{x}" y="{y}" width="{s}" height="{s}" fill="{ic.lin(["#36C6D8", "#0E7FA6", "#06395E", "#041F3A"], 0, y, 0, y + s)}"/>'
    for i, (bx, w) in enumerate([(20, 26), (70, 18), (120, 30)]):
        out += f'<path d="M{x + bx} {y} L{x + bx + w} {y} L{x + bx + w + 40} {y + s} L{x + bx + 20} {y + s}Z" fill="#FFFFFF" opacity="0.1"/>'
    out += f'<path d="M{x} {y + 30} Q{x + 22} {y + 22} {x + 44} {y + 30} T{x + 88} {y + 30} T{x + 132} {y + 30} T{x + 176} {y + 30}" fill="none" stroke="#C9F6FF" stroke-width="3" opacity="0.6"/>'
    for bx, by, r in [(130, 70, 7), (142, 96, 4.5), (124, 118, 3), (40, 90, 5), (50, 110, 3)]:
        out += f'<circle cx="{x + bx}" cy="{y + by}" r="{r}" fill="none" stroke="#E6FDFF" stroke-width="1.8" opacity="0.8"/><circle cx="{x + bx - r * 0.35}" cy="{y + by - r * 0.35}" r="{r * 0.25}" fill="#FFFFFF"/>'
    weed = ic.lin(["#3FD08A", "#0D6B47"], 0, y + 100, 0, y + s)
    out += f'<path d="M{x + 18} {y + s} C{x + 8} {y + 150} {x + 30} {y + 130} {x + 20} {y + 104} C{x + 36} {y + 126} {x + 28} {y + 150} {x + 34} {y + s}Z" fill="{weed}"/>'
    out += f'<path d="M{x + 150} {y + s} C{x + 140} {y + 152} {x + 166} {y + 138} {x + 156} {y + 112} C{x + 172} {y + 136} {x + 162} {y + 156} {x + 166} {y + s}Z" fill="{weed}"/>'
    out += f'<path d="M{x} {y + 160} Q{x + 50} {y + 148} {x + 100} {y + 162} T{x + s} {y + 158} V{y + s} H{x}Z" fill="#E8C98A" opacity="0.85"/>'
    out += f'<path d="M{x + 80} {y + 152} q10 -8 20 0 q-10 8 -20 0Z M{x + 100} {y + 152} l8 -6 v12Z" fill="#FFB14A"/>'
    return out


def temple(ic, x, y, s):
    out = f'<rect x="{x}" y="{y}" width="{s}" height="{s}" fill="{ic.lin(["#C9B48E", "#9C8462", "#5E4B36"], 0, y, 0, y + s)}"/>'
    rows = 7
    hgt = s / rows
    for r in range(rows):
        off = 0 if r % 2 == 0 else 22
        for c in range(-1, 5):
            bx = x + off + c * 44
            by = y + r * hgt
            out += f'<path d="{rrect(bx + 2, by + 2, 40, hgt - 4, 4)}" fill="{ic.lin(["#D8C59E", "#A48A63"], 0, by, 0, by + hgt)}" stroke="#4E3D2A" stroke-width="1.5" opacity="0.95"/>'
    out += f'<path d="M{x + 58} {y + s} V{y + 86} A30 30 0 0 1 {x + 118} {y + 86} V{y + s}Z" fill="{ic.lin(["#1E140C", "#3A2A1A"], 0, y + 56, 0, y + s)}" stroke="#3A2A1A" stroke-width="3"/>'
    out += f'<path d="M{x + 52} {y + s} V{y + 86} A36 36 0 0 1 {x + 124} {y + 86} V{y + s}" fill="none" stroke="#E8D3A8" stroke-width="4"/>'
    for tx in (30, 146):
        out += f'<circle cx="{x + tx}" cy="{y + 70}" r="26" fill="{ic.rad([(0, "#FFD27A", 0.7), (1, "#FF9A2E", 0)], x + tx, y + 70, 26)}"/>'
        out += f'<path d="M{x + tx - 6} {y + 84} H{x + tx + 6} L{x + tx + 3} {y + 100} H{x + tx - 3}Z" fill="#5A3A1E"/>'
        out += f'<path d="M{x + tx} {y + 58} C{x + tx + 9} {y + 70} {x + tx + 6} {y + 82} {x + tx} {y + 84} C{x + tx - 6} {y + 82} {x + tx - 9} {y + 70} {x + tx} {y + 58}Z" fill="{ic.lin(["#FFF3A0", "#FF9A2E", "#E24A12"], 0, y + 58, 0, y + 84)}"/>'
    out += f'<path d="M{x + 140} {y} C{x + 150} {y + 30} {x + 130} {y + 40} {x + 146} {y + 70}" fill="none" stroke="#4F8A3A" stroke-width="4" stroke-linecap="round"/>'
    for lx, ly in ((144, 20), (138, 40), (146, 58)):
        out += f'<ellipse cx="{x + lx + 6}" cy="{y + ly}" rx="6" ry="3.5" fill="#6DB34E" transform="rotate(-30 {x + lx + 6} {y + ly})"/>'
    out += gem_shape(ic, x + 88, y + 66, 9, "amber")
    return out


# --- Name plates ---------------------------------------------------------------------------------

def plate_icon(key, rim, panel, gem=None, studs=False, sparkle=False):
    ic = Icon(key)
    ic.shadow(cy=178, rx=96, ry=10)
    x, y, w, h = 26, 92, 204, 72
    plate = (f"M{x + 20} {y} H{x + w - 20} L{x + w} {y + 18} V{y + h - 18} L{x + w - 20} {y + h} H{x + 20} L{x} {y + h - 18} V{y + 18}Z")
    ic.add(f'<path d="{plate}" fill="{ic.metal(rim, x, y, x + 60, y + h + 40)}" stroke="{OUTLINE[rim]}" stroke-width="4" stroke-linejoin="round"/>')
    px, py, pw, ph = x + 22, y + 12, w - 44, h - 24
    ic.add(f'<path d="{rrect(px, py, pw, ph, 10)}" fill="{ic.lin(panel, 0, py, 0, py + ph)}" stroke="{OUTLINE[rim]}" stroke-width="2.5"/>')
    ic.add(f'<path d="M{px + 10} {py + 8} H{px + pw - 10}" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.45"/>')
    ic.add(f'<path d="M{px + 26} {py + ph / 2 + 2} H{px + pw - 26}" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" opacity="0.22"/>')
    ic.add(f'<path d="M{x + 6} {y + 20} L{x + 22} {y + 4} H{x + 80}" fill="none" stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="round" opacity="0.7"/>')
    for ex in (x + 11, x + w - 11):
        if gem:
            ic.add(gem_shape(ic, ex, y + h / 2, 9, gem))
        elif studs:
            ic.add(f'<circle cx="{ex}" cy="{y + h / 2}" r="5" fill="{ic.metal(rim, ex - 5, 0, ex + 5, 0)}" stroke="{OUTLINE[rim]}" stroke-width="2"/>')
    if sparkle:
        ic.add(star4(206, 84, 14, "#FFFFFF") + star4(52, 170, 9, "#FFFFFF") + star4(150, 104, 6, "#FFFFFF"))
    else:
        ic.add(star4(204, 90, 10, "#FFFFFF", 0.9))
    return ic.svg()


# --- Lock break effects ---------------------------------------------------------------------------

def break_icon(key, effect):
    ic = Icon(key)
    back, front = effect(ic)
    ic.add(back)
    ic.add(f'<g transform="rotate(-10 128 140)">{padlock(ic, 128, 150, 78, "gold", open_shackle=True)}</g>')
    ic.add('<path d="M168 76 L180 64 M176 90 L192 84 M160 64 L164 50" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" opacity="0.9"/>'
           '<path d="M168 76 L180 64 M176 90 L192 84 M160 64 L164 50" stroke="#B87A1E" stroke-width="1.5" stroke-linecap="round" opacity="0.6"/>')
    ic.add(front)
    return ic.svg()


def smoke(ic):
    def cloud(cx, cy, r, alpha):
        bumps = [(0, 0, 1.0), (-0.75, 0.25, 0.7), (0.75, 0.2, 0.75), (-0.35, -0.45, 0.65), (0.4, -0.4, 0.6)]
        shade = ic.rad([(0, "#FFFFFF", 1), (0.55, "#E9EDF2", 1), (1, "#B4BCC8", 1)], cx - r * 0.35, cy - r * 0.55, r * 1.8)
        out = f'<g opacity="{alpha}">'
        out += "".join(f'<circle cx="{cx + dx * r:.1f}" cy="{cy + dy * r + 3:.1f}" r="{s * r:.1f}" fill="#8E97A6" opacity="0.35"/>' for dx, dy, s in bumps)
        out += "".join(f'<circle cx="{cx + dx * r:.1f}" cy="{cy + dy * r:.1f}" r="{s * r:.1f}" fill="{shade}"/>' for dx, dy, s in bumps)
        return out + "</g>"
    back = f'<circle cx="128" cy="128" r="100" fill="{ic.rad([(0, "#DDE3EA", 0.6), (1, "#DDE3EA", 0)], 128, 128, 100)}"/>'
    back += cloud(84, 98, 34, 0.95) + cloud(170, 90, 32, 0.95) + cloud(128, 64, 26, 0.9)
    front = cloud(62, 182, 24, 0.92) + cloud(196, 180, 22, 0.92)
    for x, y, r in [(34, 132, 7), (224, 128, 6), (110, 216, 5), (150, 222, 4)]:
        front += f'<circle cx="{x}" cy="{y}" r="{r}" fill="#E9EDF2" opacity="0.85"/>'
    return back, front


def sparkle_dust(ic):
    back = f'<circle cx="128" cy="128" r="104" fill="{ic.rad([(0, "#FFE9A0", 0.55), (1, "#FFE9A0", 0)], 128, 128, 104)}"/>'
    back += f'<path d="M40 150 C40 70 120 30 190 60 C230 80 230 140 200 170" fill="none" stroke="{ic.lin([(0, "#FFD25E", 0), (0.5, "#FFD25E", 0.7), (1, "#FFF6CF", 0)], 40, 150, 200, 170)}" stroke-width="10" stroke-linecap="round"/>'
    front = ""
    for i in range(22):
        a = i * 2.4
        r = 60 + (i * 37) % 50
        x, y = 128 + r * math.cos(a), 128 + r * math.sin(a) * 0.9
        front += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{1.5 + (i % 4)}" fill="#FFE08A" opacity="0.9"/>'
    for x, y, r in [(54, 70, 12), (200, 64, 15), (214, 160, 10), (46, 180, 9), (128, 36, 10), (176, 210, 8)]:
        front += star4(x, y, r, "#FFFFFF")
    return back, front


def glass(ic):
    back = ""
    shard_fill = ic.lin([(0, "#FFFFFF", 0.95), (0.5, "#CDEFFF", 0.8), (1, "#7CC4E8", 0.75)], 0, 0, 40, 40)
    shards = [(46, 72, -30, 1.1), (200, 66, 40, 1.0), (222, 150, 80, 0.8), (36, 156, -80, 0.9), (128, 30, 10, 0.8), (90, 208, 160, 0.7), (180, 212, 200, 0.75), (70, 40, -60, 0.6)]
    for x, y, a, s in shards:
        back += (f'<g transform="translate({x} {y}) rotate({a}) scale({s})"><path d="M0 -24 L16 10 L-4 22 L-14 2Z" fill="{shard_fill}" stroke="#3C7FA8" stroke-width="2" stroke-linejoin="round"/>'
                 f'<path d="M-2 -16 L-9 2" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round"/></g>')
    for x, y, a in [(90, 76, -40), (168, 80, 30), (180, 128, 80), (76, 124, -100)]:
        back += f'<path d="M128 128 L{x} {y}" stroke="#BDEBFF" stroke-width="3" stroke-linecap="round" opacity="0.7"/>'
    front = star4(60, 100, 10, "#FFFFFF") + star4(196, 108, 12, "#FFFFFF") + star4(150, 214, 8, "#FFFFFF")
    return back, front


def embers(ic):
    back = f'<circle cx="128" cy="140" r="104" fill="{ic.rad([(0, "#FFB347", 0.6), (0.6, "#FF6A1A", 0.18), (1, "#FF6A1A", 0)], 128, 140, 104)}"/>'
    flame = ic.lin(["#FFF6B0", "#FFB02E", "#F0521A", "#A8200A"], 0, -40, 0, 10)
    for a in range(0, 360, 45):
        s = 1.25 if a % 90 == 0 else 0.95
        back += (f'<g transform="rotate({a} 128 140) translate(128 {58 if s > 1 else 64}) scale({s})">'
                 f'<path d="M0 -34 C6 -22 16 -10 12 4 C9 14 -9 14 -12 4 C-14 -6 -4 -14 -2 -22 C-1 -26 -1 -30 0 -34Z" fill="{flame}"/>'
                 f'<path d="M0 -14 C4 -6 7 0 5 6 C3 10 -3 10 -5 6 C-6 1 -2 -6 0 -14Z" fill="#FFF6C0" opacity="0.9"/></g>')
    front = ""
    for i in range(16):
        ang = i * 0.9 + 0.3
        r = 84 + (i * 23) % 30
        x, y = 128 + r * math.cos(ang), 140 + r * math.sin(ang)
        front += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{2 + (i % 3) * 1.4}" fill="{["#FFE08A", "#FFB02E", "#FF6A1A"][i % 3]}"/>'
    return back, front


def coins(ic):
    back = f'<circle cx="128" cy="128" r="100" fill="{ic.rad([(0, "#FFE9A0", 0.5), (1, "#FFE9A0", 0)], 128, 128, 100)}"/>'
    front = ""
    for x, y, a, s in [(52, 70, -20, 1.0), (204, 62, 25, 1.1), (222, 150, 60, 0.85), (36, 160, -50, 0.9), (128, 30, 0, 0.8), (186, 210, 30, 0.7), (72, 214, -30, 0.75)]:
        coin = ic.metal("gold", -18, -18, 18, 18)
        front += (f'<g transform="translate({x} {y}) rotate({a}) scale({s})"><ellipse cx="0" cy="3" rx="20" ry="20" fill="#A8661C" stroke="#6B3F12" stroke-width="3"/>'
                  f'<ellipse cx="0" cy="0" rx="20" ry="20" fill="{coin}" stroke="#6B3F12" stroke-width="3"/>'
                  f'<circle cx="0" cy="0" r="13" fill="none" stroke="#B87A1E" stroke-width="2"/>'
                  f'<path d="{star5(0, 0, 8)}" fill="#FFF6CF" stroke="#B87A1E" stroke-width="1.2"/></g>')
    front += star4(150, 70, 9, "#FFFFFF") + star4(96, 46, 7, "#FFFFFF")
    return back, front


def firework(ic):
    colors = ["#FF5470", "#FFD25E", "#4FD8C4", "#6FA8FF", "#FF9A3C", "#B8F25E"]
    back = f'<circle cx="128" cy="128" r="70" fill="{ic.rad([(0, "#FFFFFF", 0.8), (0.4, "#FFE9A0", 0.35), (1, "#FFE9A0", 0)], 128, 128, 70)}"/>'
    for i in range(16):
        a = math.radians(i * 22.5)
        c = colors[i % len(colors)]
        r1, r2 = 56, 104 if i % 2 == 0 else 88
        x1, y1, x2, y2 = 128 + r1 * math.cos(a), 128 + r1 * math.sin(a), 128 + r2 * math.cos(a), 128 + r2 * math.sin(a)
        back += f'<path d="M{x1:.1f} {y1:.1f} L{x2:.1f} {y2:.1f}" stroke="{c}" stroke-width="5" stroke-linecap="round"/>'
        back += f'<circle cx="{x2:.1f}" cy="{y2:.1f}" r="5.5" fill="{c}"/><circle cx="{x2:.1f}" cy="{y2:.1f}" r="2.2" fill="#FFFFFF"/>'
    front = star4(52, 52, 10, "#FFFFFF") + star4(208, 206, 9, "#FFFFFF") + star4(214, 56, 7, "#FFF3C4")
    return back, front


# --- Free hints -------------------------------------------------------------------------------------

def hints_icon():
    ic = Icon("hints")
    ic.shadow(cy=232, rx=56, ry=9)
    ic.add(f'<circle cx="118" cy="100" r="92" fill="{ic.rad([(0, "#FFE58A", 0.55), (1, "#FFE58A", 0)], 118, 100, 92)}"/>')
    for a in range(-150, 31, 30):
        r = math.radians(a)
        ic.add(f'<path d="M{118 + 70 * math.cos(r):.1f} {100 + 70 * math.sin(r):.1f} L{118 + 88 * math.cos(r):.1f} {100 + 88 * math.sin(r):.1f}" stroke="#F2B53A" stroke-width="7" stroke-linecap="round"/>')
    bulb = "M118 38 C152 38 176 62 176 94 C176 118 162 132 152 146 C146 154 144 162 144 170 H92 C92 162 90 154 84 146 C74 132 60 118 60 94 C60 62 84 38 118 38Z"
    ic.add(f'<path d="{bulb}" fill="{ic.rad(["#FFFBE0", "#FFE070", "#F2A12E"], 100, 76, 110)}" stroke="#8A5A0E" stroke-width="5"/>')
    ic.add('<path d="M80 92 C80 70 94 56 112 52" fill="none" stroke="#FFFFFF" stroke-width="7" stroke-linecap="round" opacity="0.85"/>')
    ic.add(f'<path d="M118 70 L144 102 H128 V136 H108 V102 H92Z" fill="{ic.metal("gold", 92, 70, 144, 136)}" stroke="#8A4A0A" stroke-width="3.5" stroke-linejoin="round"/>')
    base = ic.metal("silver", 92, 0, 144, 0)
    for i, yy in enumerate((172, 186, 200)):
        ic.add(f'<path d="{rrect(90 + i * 2, yy, 56 - i * 4, 12, 6)}" fill="{base}" stroke="#3E4652" stroke-width="3"/>')
    ic.add('<path d="M108 214 H128 L124 222 H112Z" fill="#3E4652"/>')
    # The "+2" seal.
    ic.add(f'<circle cx="184" cy="180" r="34" fill="{ic.lin(["#7BE39E", "#20A55A", "#0E6B38"], 160, 150, 200, 214)}" stroke="#FFFFFF" stroke-width="5"/>')
    ic.add('<circle cx="184" cy="180" r="27" fill="none" stroke="#B9F5CC" stroke-width="1.5" opacity="0.8"/>')
    ic.add('<path d="M160 180 H178 M169 171 V189" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round"/>')
    ic.add('<path d="M184 172 C184 163 200 163 200 172 C200 178 184 184 184 192 H201" fill="none" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>')
    ic.add(star4(206, 146, 9, "#FFFFFF"))
    return ic.svg()


ICONS = {
    "lockpicker": lambda: title_icon("lockpicker", "bronze", ["#B5473A", "#7E2A22", "#4A1410"], 1, key_emblem),
    "safecracker": lambda: title_icon("safecracker", "silver", ["#4F7FD9", "#2A4C9C", "#14265A"], 2, dial_emblem),
    "vault_lord": lambda: title_icon("vault_lord", "gold", ["#7A3FC7", "#4C1F8C", "#2A0D52"], 3, crown_emblem),
    "sparks": lambda: trail_icon("sparks", "sparks"),
    "petals": lambda: trail_icon("petals", "petals"),
    "lightning": lambda: trail_icon("lightning", "lightning"),
    "rope": lambda: skin_icon("rope", "rope"),
    "crystal": lambda: skin_icon("crystal", "crystal"),
    "royal_gold": lambda: skin_icon("royal_gold", "gold"),
    "starry_night": lambda: background_icon("starry_night", starry),
    "deep_ocean": lambda: background_icon("deep_ocean", ocean),
    "temple_stone": lambda: background_icon("temple_stone", temple),
    "bronze_plate": lambda: plate_icon("bronze_plate", "bronze", ["#F2B98A", "#C98150", "#8A4E2A"], studs=True),
    "silver_plate": lambda: plate_icon("silver_plate", "silver", ["#FFFFFF", "#D3DAE3", "#9AA6B6"], studs=True),
    "gold_plate": lambda: plate_icon("gold_plate", "gold", ["#FFF0B0", "#F2C35A", "#C08428"], gem="ruby"),
    "emerald_plate": lambda: plate_icon("emerald_plate", "gold", ["#5FE0A0", "#1C9A5E", "#0B5233"], gem="emerald"),
    "obsidian_plate": lambda: plate_icon("obsidian_plate", "gold", ["#B98AF0", "#6A2FB8", "#2E0F5E"], gem="amethyst"),
    "diamond_plate": lambda: plate_icon("diamond_plate", "silver", ["#FFFFFF", "#E4F6FF", "#A9D8F2"], gem="diamond", sparkle=True),
    "smoke_puff": lambda: break_icon("smoke_puff", smoke),
    "sparkle_dust": lambda: break_icon("sparkle_dust", sparkle_dust),
    "glass_shatter": lambda: break_icon("glass_shatter", glass),
    "ember_burst": lambda: break_icon("ember_burst", embers),
    "coin_burst": lambda: break_icon("coin_burst", coins),
    "firework": lambda: break_icon("firework", firework),
    "hints": hints_icon,
}

if __name__ == "__main__":
    out = {}
    for key, make in ICONS.items():
        svg = make()
        (HERE / f"{key}.svg").write_text(svg)
        out[key] = svg
    (HERE / "icons.json").write_text(json.dumps(out))
    print(len(out), "icons,", sum(len(v) for v in out.values()), "bytes")
