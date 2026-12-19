"""Premium twist state art (Figma twist pages, "Visual state library").

Every twist is drawn on the Burning Arrow's body (finned tail, dark capsule
core with a glowing emblem, two gold bands, a faceted head), recoloured
per twist, with each state's effect around it. 256 x 256, transparent;
glows are radial gradients (no blur filters, so the game can render them).

Run: python3 art_sources/twists/make_twist_states.py
Writes svgs/<twist>_<n>.svg.
"""
import math
from pathlib import Path

OUT = Path(__file__).parent / "svgs"
INK = "#1A0A06"


class Art:
    def __init__(self, key):
        self.key, self.defs, self.body, self.n = key, [], [], 0

    def _id(self):
        self.n += 1
        return f"{self.key}_{self.n}"

    def lin(self, stops, x1, y1, x2, y2):
        i = self._id()
        self.defs.append(f'<linearGradient id="{i}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" gradientUnits="userSpaceOnUse">'
                         + "".join(_stop(*s) for s in _norm(stops)) + "</linearGradient>")
        return f"url(#{i})"

    def rad(self, stops, cx, cy, r):
        i = self._id()
        self.defs.append(f'<radialGradient id="{i}" cx="{cx}" cy="{cy}" r="{r}" gradientUnits="userSpaceOnUse">'
                         + "".join(_stop(*s) for s in _norm(stops)) + "</radialGradient>")
        return f"url(#{i})"

    def glow(self, cx, cy, rx, ry, color, a):
        g = self.rad([(0, color, a), (0.55, color, a * 0.45), (1, color, 0)], 0, 0, 1)
        self.body.append(f'<ellipse cx="0" cy="0" rx="1" ry="1" fill="{g}" transform="translate({cx} {cy}) scale({rx} {ry})"/>')

    def add(self, *p):
        self.body.extend(p)

    def svg(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">'
                f'<defs>{"".join(self.defs)}</defs>{"".join(self.body)}</svg>')


def _norm(stops):
    if isinstance(stops[0], str):
        return [(round(i / (len(stops) - 1), 3), c, 1) for i, c in enumerate(stops)]
    return [s if len(s) == 3 else (s[0], s[1], 1) for s in stops]


def _stop(o, c, a):
    return f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>'


def sparkle(cx, cy, r, fill="#FFFFFF", op=1.0):
    k = r * 0.18
    return (f'<path d="M{cx} {cy - r} C{cx + k} {cy - k} {cx + k} {cy - k} {cx + r} {cy} C{cx + k} {cy + k} {cx + k} {cy + k} {cx} {cy + r} '
            f'C{cx - k} {cy + k} {cx - k} {cy + k} {cx - r} {cy} C{cx - k} {cy - k} {cx - k} {cy - k} {cx} {cy - r}Z" fill="{fill}" opacity="{op}"/>')


# --- The arrow body (Burning Arrow's geometry) --------------------------------------------

def arrow(a, pal, emblem, opacity=1.0, transform="", core_glow=0.0, dashed=False):
    """pal: fin [light, mid, dark], head [light, mid, dark], head_shine, core [top, mid, bottom], accent."""
    f, h, c = pal["fin"], pal["head"], pal["core"]
    stroke = f'stroke="{INK}"' if not dashed else f'stroke="{pal["accent"]}" stroke-dasharray="6 5"'
    fin_fill = a.lin(f, 44, 0, 100, 0) if not dashed else "none"
    g = f'<g opacity="{opacity}" transform="{transform}">'
    g += f'<path d="M98 112C84 106 68 90 48 80C58 98 62 108 56 116C70 116 86 116 98 118V112Z" fill="{fin_fill}" stroke-width="3.5" stroke-linejoin="round" {stroke}/>'
    g += f'<path d="M98 144C84 150 68 166 48 176C58 158 62 148 56 140C70 140 86 140 98 138V144Z" fill="{fin_fill}" stroke-width="3.5" stroke-linejoin="round" {stroke}/>'
    g += f'<path d="M102 128C86 121 68 121 44 128C68 135 86 135 102 128Z" fill="{pal["fin_core"] if not dashed else "none"}" stroke-width="3" stroke-linejoin="round" {stroke}/>'
    g += (f'<path d="M146 108H90C83.4 108 78 113.4 78 120V136C78 142.6 83.4 148 90 148H146C152.6 148 158 142.6 158 136V120C158 113.4 152.6 108 146 108Z" '
          f'fill="{a.lin(c, 0, 108, 0, 148) if not dashed else "none"}" stroke-width="3.5" {stroke}/>')
    if not dashed:
        if core_glow > 0:
            g += f'<ellipse cx="0" cy="0" rx="1" ry="1" fill="{a.rad([(0, pal["accent"], core_glow), (1, pal["accent"], 0)], 0, 0, 1)}" transform="translate(110 128) scale(34 18)"/>'
        g += '<path d="M86 115H150" stroke-width="2.5" stroke-linecap="round" stroke="#FFFFFF" stroke-opacity="0.28"/>'
        g += emblem
        for x in (134, 146):
            g += (f'<path d="M{x + 5} 103H{x + 3}C{x + 1.3} 103 {x} 104.3 {x} 106V150C{x} 151.7 {x + 1.3} 153 {x + 3} 153H{x + 5}C{x + 6.7} 153 {x + 8} 151.7 {x + 8} 150V106C{x + 8} 104.3 {x + 6.7} 103 {x + 5} 103Z" '
                  f'fill="{a.lin(["#FFE7A3", "#E8B24A", "#A8701C"], 0, 104, 0, 152)}" stroke-width="2.5" stroke="{INK}"/>')
            g += f'<path d="M{x + 2.5} 108V120" stroke="#FFFBE6" stroke-width="1.6" stroke-linecap="round" opacity="0.85"/>'
    g += f'<path d="M216 128L154 76L162 110L152 112V144L162 146L154 180L216 128Z" fill="{a.lin(h, 214, 100, 140, 160) if not dashed else "none"}" stroke-width="4" stroke-linejoin="round" {stroke}/>'
    if not dashed:
        g += f'<path d="M207 127L159 87L167 114L188 123L207 127Z" fill="{pal["head_shine"]}" fill-opacity="0.75"/>'
        g += f'<path d="M168 141L200 131" stroke-width="2.5" stroke-linecap="round" stroke="{h[2]}" stroke-opacity="0.55"/>'
        g += f'<circle cx="172" cy="128" r="4.2" fill="{pal["head_shine"]}" stroke="{h[2]}" stroke-opacity="0.5"/>'
        g += f'<path d="M100 150C84 156 66 170 50 176" stroke="#FFFFFF" stroke-width="0" />'
    return g + "</g>"


def speed_lines(a, color, n=4, x0=20, x1=70, op=0.8):
    out = ""
    for i in range(n):
        y = 100 + i * (56 / max(n - 1, 1))
        L = 20 + (i * 13) % 26
        out += f'<path d="M{x1 - L} {y:.0f} H{x1}" stroke="{color}" stroke-width="{4 - i % 2 * 1.5}" stroke-linecap="round" opacity="{op}"/>'
    return out


def meter(state):  # not drawn in the tile; Figma adds pips
    return ""


# --- Palettes -------------------------------------------------------------------------------------

def pal(fin, head, shine, core, accent, fin_core):
    return {"fin": fin, "head": head, "head_shine": shine, "core": core, "accent": accent, "fin_core": fin_core}


BOMB = pal(["#FF8A6A", "#D8362A", "#7A1010"], ["#7C8594", "#454C5A", "#1C2029"], "#C9D2DE", ["#4A4F5C", "#262A33", "#101217"], "#FF4A3A", "#FFC0A8")
HEAVY = pal(["#E6C9A0", "#A8794A", "#5A3A1E"], ["#B8C2CE", "#6E7A88", "#343B46"], "#F2F6FA", ["#6E737E", "#3E424B", "#1E2026"], "#F2B04A", "#F2DDB8")
GHOST = pal(["#C9FFF4", "#5FD8C4", "#1E7A74"], ["#D9FFF8", "#6FD8CC", "#1E6E70"], "#FFFFFF", ["#2F5A66", "#183842", "#0B1C24"], "#8AF7E6", "#E6FFFB")
ELECTRIC = pal(["#9FE6FF", "#2F9BEA", "#0E3E8A"], ["#8FD8FF", "#2A7FE0", "#0E2E78"], "#E6F8FF", ["#2C3E66", "#18243F", "#0A1022"], "#6FE3FF", "#FFF4A0")
KEY = pal(["#FFE7A3", "#E8A93A", "#8A5A12"], ["#7FE3C4", "#1FA884", "#0A4E3E"], "#D9FFF2", ["#3E4A4A", "#222B2C", "#0E1414"], "#FFD25E", "#FFF1C4")
WIND = pal(["#E6FBFF", "#8FD4F0", "#3A84B0"], ["#C9F1FF", "#5CB8E6", "#1E5E8A"], "#FFFFFF", ["#3A5A70", "#21384A", "#0E1C28"], "#BFEFFF", "#FFFFFF")
MAGNET = pal(["#FF9A9A", "#E0303A", "#7A0E14"], ["#9AB8FF", "#3A62E0", "#14286E"], "#E1EAFF", ["#4A4A58", "#2A2A34", "#121218"], "#FF5A5A", "#FFD0D0")
FREEZE = pal(["#E6F8FF", "#8ED4F2", "#3A86B8"], ["#DDF6FF", "#7CCBF0", "#2C6E9E"], "#FFFFFF", ["#2E4E6A", "#1A3048", "#0A1626"], "#9FE8FF", "#F0FCFF")


# --- Emblems on the core ---------------------------------------------------------------------------

def display(a, text, color, glow):
    out = f'<rect x="90" y="117" width="38" height="22" rx="5" fill="#0A0B0F" stroke="{color}" stroke-width="2.2"/>'
    out += f'<rect x="90" y="117" width="38" height="22" rx="5" fill="{a.rad([(0, color, glow), (1, color, 0)], 109, 128, 22)}"/>'
    out += f'<text x="109" y="134" text-anchor="middle" font-family="Arial, Helvetica, sans-serif" font-weight="bold" font-size="15" fill="{color}">{text}</text>'
    return out


def weight_emblem(a):
    return (f'<path d="M98 136 L104 120 H124 L130 136Z" fill="{a.lin(["#C9D0DA", "#6E7A88"], 0, 120, 0, 136)}" stroke="{INK}" stroke-width="2"/>'
            f'<circle cx="114" cy="117" r="4" fill="none" stroke="#C9D0DA" stroke-width="2.5"/>'
            f'<text x="114" y="133" text-anchor="middle" font-family="Arial, Helvetica, sans-serif" font-weight="bold" font-size="9" fill="#1E2026">KG</text>')


def ghost_emblem(a, op=1.0):
    return (f'<g opacity="{op}"><path d="M102 138 V126 C102 117 126 117 126 126 V138 L122 134 L118 138 L114 134 L110 138 L106 134Z" fill="{a.lin(["#FFFFFF", "#A8F2E6"], 0, 118, 0, 138)}"/>'
            f'<circle cx="109" cy="127" r="2.2" fill="#183842"/><circle cx="119" cy="127" r="2.2" fill="#183842"/></g>')


def bolt_emblem(color="#FFE45A", op=1.0):
    return (f'<path d="M116 114 L104 130 H113 L108 143 L124 125 H115 L120 114Z" fill="{color}" stroke="#7A5A0A" stroke-width="1.5" stroke-linejoin="round" opacity="{op}"/>')


def lock_emblem(a, open_=False):
    sh = "M106 124 V119 A8 8 0 0 1 122 119 V124" if not open_ else "M106 124 V116 A8 8 0 0 1 122 116 V112"
    return (f'<path d="{sh}" fill="none" stroke="#E6ECF3" stroke-width="3.2" stroke-linecap="round"/>'
            f'<rect x="102" y="123" width="24" height="17" rx="3.5" fill="{a.lin(["#FFE7A3", "#E8A93A", "#A8661C"], 0, 123, 0, 140)}" stroke="{INK}" stroke-width="1.8"/>'
            f'<circle cx="114" cy="130" r="2.4" fill="#4A2A0E"/><path d="M114 131 V135" stroke="#4A2A0E" stroke-width="2"/>')


def swirl_emblem(op=1.0):
    return (f'<g opacity="{op}" fill="none" stroke="#E6FBFF" stroke-width="2.6" stroke-linecap="round">'
            f'<path d="M96 122 H118 C126 122 126 112 119 113"/><path d="M96 130 H126 C134 130 134 141 126 140"/><path d="M100 137 H112"/></g>')


def magnet_emblem(a):
    return (f'<path d="M102 118 V128 A12 12 0 0 0 126 128 V118 H119 V128 A5 5 0 0 1 109 128 V118Z" fill="{a.lin(["#FF8A8A", "#D02A34"], 0, 118, 0, 140)}" stroke="{INK}" stroke-width="1.8"/>'
            f'<rect x="102" y="116" width="7" height="6" fill="#E6ECF3" stroke="{INK}" stroke-width="1.4"/><rect x="119" y="116" width="7" height="6" fill="#E6ECF3" stroke="{INK}" stroke-width="1.4"/>')


def clock_emblem(a, frost=0.0):
    out = (f'<circle cx="114" cy="128" r="12" fill="{a.rad(["#FFFFFF", "#CDEFFF", "#7CC4E8"], 110, 124, 14)}" stroke="{INK}" stroke-width="1.8"/>'
           f'<path d="M114 128 V120 M114 128 L119 131" stroke="#1A3048" stroke-width="2" stroke-linecap="round"/>')
    for i in range(4):
        ang = math.radians(i * 90)
        out += f'<circle cx="{114 + 9 * math.sin(ang):.1f}" cy="{128 - 9 * math.cos(ang):.1f}" r="1" fill="#1A3048"/>'
    return out


# --- State effects ------------------------------------------------------------------------------------

def fuse(a, spark):
    out = '<path d="M98 108 C96 98 104 92 100 84" fill="none" stroke="#5A3A1E" stroke-width="5" stroke-linecap="round"/>'
    out += '<path d="M98 108 C96 98 104 92 100 84" fill="none" stroke="#C89A5A" stroke-width="2.5" stroke-linecap="round" stroke-dasharray="3 3"/>'
    if spark:
        out += f'<circle cx="100" cy="82" r="{10 * spark}" fill="{a.rad([(0, "#FFF6B0", 0.9), (1, "#FF8A2E", 0)], 100, 82, 10 * spark)}"/>'
        out += sparkle(100, 82, 8 * spark, "#FFFFFF") + sparkle(108, 76, 4 * spark, "#FFE08A") + sparkle(93, 76, 3 * spark, "#FFE08A")
    return out


def rings(cx, cy, color, radii, op=0.6, w=3):
    return "".join(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{color}" stroke-width="{w}" opacity="{op * (1 - i * 0.25):.2f}"/>' for i, r in enumerate(radii))


def explosion(a):
    out = f'<circle cx="128" cy="128" r="110" fill="{a.rad([(0, "#FFFFFF", 0.95), (0.25, "#FFE08A", 0.85), (0.55, "#FF8A2E", 0.5), (1, "#FF4A1A", 0)], 128, 128, 110)}"/>'
    pts = []
    for i in range(24):
        ang = math.radians(i * 15)
        r = 96 if i % 2 == 0 else 52
        pts.append(f"{128 + r * math.cos(ang):.1f} {128 + r * math.sin(ang):.1f}")
    out += f'<path d="M{" L".join(pts)}Z" fill="{a.rad(["#FFFBE0", "#FFC23E", "#F05A1A"], 128, 128, 96)}" stroke="#8A2A0A" stroke-width="3" stroke-linejoin="round"/>'
    out += f'<circle cx="128" cy="128" r="30" fill="#FFFBE6"/>'
    for i, (x, y, rot) in enumerate([(40, 60, 20), (214, 66, -30), (224, 190, 60), (36, 196, -60), (128, 24, 0), (130, 236, 45)]):
        out += f'<path d="M{x} {y - 8} L{x + 9} {y + 4} L{x - 7} {y + 7}Z" fill="#3E424B" stroke="{INK}" stroke-width="2" transform="rotate({rot} {x} {y})"/>'
    return out


def ledge(a, crack):
    out = f'<path d="M58 168 H198 L190 196 H66Z" fill="{a.lin(["#B8A07E", "#7E6648", "#4E3E2A"], 0, 168, 0, 196)}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'
    out += '<path d="M62 174 H194" stroke="#E8D6B4" stroke-width="2" opacity="0.6"/>'
    if crack >= 1:
        out += '<path d="M120 168 L126 178 L120 186 L128 196" fill="none" stroke="#2A1E12" stroke-width="2.4" stroke-linejoin="round"/>'
    if crack >= 2:
        out += '<path d="M152 168 L146 180 L154 190" fill="none" stroke="#2A1E12" stroke-width="2.4" stroke-linejoin="round"/>'
        out += '<path d="M120 168 L126 178 L120 186 L128 196" fill="none" stroke="#FFB347" stroke-width="1" opacity="0.8"/>'
        for x, y, r in [(92, 204, 4), (170, 206, 3), (136, 212, 3.5)]:
            out += f'<circle cx="{x}" cy="{y}" r="{r}" fill="#7E6648" stroke="{INK}" stroke-width="1.2"/>'
    return out


def dust(a, cx, cy, s=1.0):
    out = ""
    for dx, dy, r in [(-30, 4, 16), (-8, -4, 20), (18, 2, 17), (38, 8, 12)]:
        out += f'<circle cx="{cx + dx * s}" cy="{cy + dy * s}" r="{r * s}" fill="{a.rad(["#F4EBDD", "#C9B8A0"], cx + dx * s - 4, cy + dy * s - 6, r * s * 1.4)}" opacity="0.85"/>'
    return out


def wisps(a, op):
    out = ""
    for y, d in ((96, -1), (160, 1)):
        out += f'<path d="M40 {y} C80 {y + 16 * d} 120 {y - 10 * d} 170 {y + 6 * d}" fill="none" stroke="{a.lin([(0, "#8AF7E6", 0), (0.5, "#8AF7E6", op), (1, "#8AF7E6", 0)], 40, 0, 170, 0)}" stroke-width="4" stroke-linecap="round"/>'
    return out


def bolt_path(points, color, w=4):
    d = "M" + " L".join(f"{x} {y}" for x, y in points)
    return (f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w * 3}" stroke-linejoin="round" stroke-linecap="round" opacity="0.25"/>'
            f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'
            f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="{w * 0.4}" stroke-linejoin="round" stroke-linecap="round"/>')


def chain_wrap(a, loose=False):
    out = ""
    for i, x in enumerate((92, 112, 132)):
        dy = 6 if loose else 0
        out += f'<ellipse cx="{x}" cy="{128 + dy + (i % 2) * 2}" rx="10" ry="26" fill="none" stroke="#3E4652" stroke-width="7" transform="rotate({-14 + i * 6} {x} 128)"/>'
        out += f'<ellipse cx="{x}" cy="{128 + dy + (i % 2) * 2}" rx="10" ry="26" fill="none" stroke="{a.lin(["#FFFFFF", "#AEB9C7", "#6E7988"], x - 10, 0, x + 10, 0)}" stroke-width="4" transform="rotate({-14 + i * 6} {x} 128)"/>'
    return out


def padlock(a, cx, cy, open_=False):
    sh = f"M{cx - 9} {cy - 4} V{cy - 12} A9 9 0 0 1 {cx + 9} {cy - 12} V{cy - 4}" if not open_ else f"M{cx - 9} {cy - 4} V{cy - 18} A9 9 0 0 1 {cx + 9} {cy - 18} V{cy - 12}"
    return (f'<path d="{sh}" fill="none" stroke="#3E4652" stroke-width="7" stroke-linecap="round"/>'
            f'<path d="{sh}" fill="none" stroke="#E6ECF3" stroke-width="3.5" stroke-linecap="round"/>'
            f'<rect x="{cx - 15}" y="{cy - 6}" width="30" height="24" rx="5" fill="{a.lin(["#FFF0B0", "#F2C35A", "#A8661C"], 0, cy - 6, 0, cy + 18)}" stroke="{INK}" stroke-width="2.5"/>'
            f'<circle cx="{cx}" cy="{cy + 4}" r="3" fill="#4A2A0E"/><path d="M{cx} {cy + 5} V{cy + 11}" stroke="#4A2A0E" stroke-width="2.5"/>')


def key(a, cx, cy, rot=0, s=1.0):
    fill = a.lin(["#FFF0B0", "#F2C35A", "#A8661C"], -12, -12, 12, 12)
    return (f'<g transform="translate({cx} {cy}) rotate({rot}) scale({s})">'
            f'<circle cx="-16" cy="0" r="11" fill="none" stroke="{INK}" stroke-width="8"/><circle cx="-16" cy="0" r="11" fill="none" stroke="{fill}" stroke-width="5"/>'
            f'<path d="M-5 -3 H24 V3 H18 V10 H12 V3 H-5Z" fill="{fill}" stroke="{INK}" stroke-width="2.2" stroke-linejoin="round"/></g>')


def gusts(a, op, n=3, y0=88, spread=40, color="#BFEFFF"):
    out = ""
    for i in range(n):
        y = y0 + i * spread
        out += (f'<path d="M30 {y} C70 {y - 6} 110 {y + 6} 140 {y} C156 {y - 3} 160 {y - 16} 148 {y - 18} C140 {y - 19} 136 {y - 10} 142 {y - 7}" '
                f'fill="none" stroke="{color}" stroke-width="{4 - i * 0.6:.1f}" stroke-linecap="round" opacity="{op}"/>')
    return out


def field_lines(a, color, inward=True, op=0.75):
    out = ""
    for r in (70, 90, 110):
        out += f'<path d="M{128 - r * 0.2} {128 - r} A{r} {r * 0.75} 0 0 1 {128 - r * 0.2} {128 + r}" fill="none" stroke="{color}" stroke-width="3" stroke-dasharray="7 7" opacity="{op}" transform="translate({30 if inward else 0} 0)"/>'
    for i, y in enumerate((70, 128, 186)):
        x = 36 if inward else 26
        d = 1 if inward else -1
        out += f'<path d="M{x} {y} l{12 * d} -6 v12Z" fill="{color}" opacity="{op}"/>'
    return out


def ice_block(a, cracks=0, alpha=0.55):
    out = f'<path d="M36 82 L64 64 H196 L224 86 V172 L198 194 H60 L32 170Z" fill="{a.lin([(0, "#E6FBFF", alpha), (0.5, "#9FDDF6", alpha * 0.8), (1, "#5FB2DE", alpha)], 0, 64, 0, 194)}" stroke="#E6FBFF" stroke-width="3" stroke-linejoin="round"/>'
    out += '<path d="M44 86 L66 72 H130" fill="none" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" opacity="0.9"/>'
    out += '<path d="M200 182 L216 168 V120" fill="none" stroke="#FFFFFF" stroke-width="2.5" stroke-linecap="round" opacity="0.6"/>'
    if cracks:
        out += '<path d="M128 64 L120 96 L136 118 L122 150 L132 194 M120 96 L94 108 M136 118 L170 112 M122 150 L92 170" fill="none" stroke="#FFFFFF" stroke-width="2.6" stroke-linejoin="round"/>'
    return out


def snowflake(cx, cy, r, op=1.0):
    out = f'<g opacity="{op}" stroke="#FFFFFF" stroke-width="{max(1.6, r / 5):.1f}" stroke-linecap="round">'
    for i in range(3):
        ang = math.radians(i * 60)
        dx, dy = r * math.cos(ang), r * math.sin(ang)
        out += f'<path d="M{cx - dx:.1f} {cy - dy:.1f} L{cx + dx:.1f} {cy + dy:.1f}"/>'
    return out + "</g>"


def frost_edges():
    out = ""
    for x, y, r in [(60, 96, 7), (68, 164, 6), (150, 100, 6), (206, 118, 5), (90, 104, 4)]:
        out += snowflake(x, y, r, 0.95)
    return out


def drops():
    out = ""
    for x, y in [(80, 182), (118, 196), (160, 186), (196, 170)]:
        out += f'<path d="M{x} {y - 9} C{x + 6} {y - 1} {x + 6} {y + 5} {x} {y + 5} C{x - 6} {y + 5} {x - 6} {y - 1} {x} {y - 9}Z" fill="#BFEFFF" stroke="#3A86B8" stroke-width="1.5"/>'
    return out


# --- The 40 states -------------------------------------------------------------------------------------

def state(twist, n):
    a = Art(f"{twist}{n}")
    if twist == "bomb":
        if n == 5:
            a.add(explosion(a))
            return a
        text, col, spark = [("03", "#FF5A4A", 0.7), ("02", "#FF5A4A", 1.0), ("01", "#FF3A2A", 1.3), ("OK", "#4FE08A", 0)][n - 1]
        a.glow(132, 128, 100, 64, "#FF3A2A" if n < 4 else "#3FD07A", [0.12, 0.2, 0.4, 0.22][n - 1])
        if n == 3:
            a.add(rings(110, 128, "#FF3A2A", [46, 60, 74], 0.7))
        if n == 2:
            a.add(rings(110, 128, "#FF5A4A", [50], 0.4))
        a.add(arrow(a, BOMB, display(a, text, col, 0.5), core_glow=0.25 if n == 3 else 0))
        a.add(fuse(a, spark))
        if n == 4:
            a.add(sparkle(204, 92, 10) + '<path d="M184 72 l6 6 l12 -14" fill="none" stroke="#4FE08A" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>')
    elif twist == "heavy":
        if n <= 3:
            a.glow(128, 186, 90, 20, "#3A2A1A", 0.35)
            a.add(ledge(a, n - 1))
            a.add(arrow(a, HEAVY, weight_emblem(a), transform="translate(0 4)" if n < 3 else "translate(0 8) rotate(3 128 128)"))
            if n == 2:
                a.add(dust(a, 128, 196, 0.6))
            if n == 3:
                a.add(dust(a, 110, 200, 0.8) + sparkle(200, 96, 8, "#FFE08A"))
        elif n == 4:
            a.add('<g stroke="#C9B8A0" stroke-width="4" stroke-linecap="round" opacity="0.8"><path d="M90 50 V86"/><path d="M128 40 V82"/><path d="M166 50 V86"/></g>')
            a.add(arrow(a, HEAVY, weight_emblem(a), transform="translate(0 28)"))
            for x, y in [(70, 214), (186, 222), (128, 232)]:
                a.add(f'<path d="M{x} {y - 7} L{x + 8} {y + 3} L{x - 6} {y + 6}Z" fill="#7E6648" stroke="{INK}" stroke-width="1.6"/>')
        else:
            a.add(dust(a, 54, 168, 0.9))
            a.add(speed_lines(a, "#C9D0DA", 4, 10, 60))
            a.glow(150, 128, 90, 50, "#F2B04A", 0.25)
            a.add(arrow(a, HEAVY, weight_emblem(a), transform="translate(16 0)"))
    elif twist == "ghost":
        op = [1.0, 0.55, 0.0, 0.6, 1.0][n - 1]
        a.glow(130, 128, 104, 66, "#5FE8D2", [0.22, 0.16, 0.12, 0.2, 0.35][n - 1])
        a.add(wisps(a, [0.6, 0.8, 0.5, 0.8, 0.9][n - 1]))
        if n == 3:
            a.add(arrow(a, GHOST, "", dashed=True, opacity=0.5))
        else:
            a.add(arrow(a, GHOST, ghost_emblem(a), opacity=op, core_glow=0.3))
        if n == 4:
            a.add(rings(132, 128, "#8AF7E6", [70], 0.55, 2.5))
        if n == 5:
            a.add(speed_lines(a, "#8AF7E6", 4, 10, 50))
        for x, y, r in [(60, 78, 5), (196, 70, 6), (214, 180, 4), (78, 190, 5), (150, 58, 3.5)]:
            a.add(sparkle(x, y, r * (1.5 if n == 3 else 1), "#D9FFF8", 0.9))
    elif twist == "electric":
        a.glow(130, 128, 104, 64, "#3FB8FF", [0.16, 0.28, 0.3, 0.34, 0.45][n - 1])
        if n >= 2:
            a.add(bolt_path([(70, 86), (84, 100), (78, 106), (94, 116)], "#6FE3FF", 3))
            a.add(bolt_path([(74, 176), (88, 160), (82, 154), (98, 142)], "#6FE3FF", 3))
        if n == 3:
            a.add(bolt_path([(216, 128), (226, 118), (222, 112), (240, 104)], "#FFE45A", 4))
        if n == 4:
            a.add(bolt_path([(200, 100), (214, 74), (206, 70), (220, 40)], "#FFE45A", 4))
            a.add('<circle cx="222" cy="36" r="9" fill="#FFE45A" stroke="#7A5A0A" stroke-width="2"/>')
            a.add(rings(222, 36, "#FFE45A", [16, 24], 0.6, 2))
        if n == 5:
            a.add(speed_lines(a, "#6FE3FF", 4, 10, 50))
        a.add(arrow(a, ELECTRIC, bolt_emblem(op=[0.7, 1, 1, 1, 1][n - 1]), core_glow=[0.1, 0.35, 0.4, 0.45, 0.55][n - 1]))
        for x, y in [(60, 120), (200, 170), (186, 80)] if n == 1 else [(56, 120), (204, 172), (190, 78), (120, 70), (128, 196)]:
            a.add(sparkle(x, y, 6, "#E6F8FF"))
    elif twist == "key":
        a.glow(130, 128, 104, 64, "#FFD25E", [0.12, 0.2, 0.22, 0.3, 0.42][n - 1])
        a.add(arrow(a, KEY, lock_emblem(a, open_=n >= 4), core_glow=0.2 if n == 5 else 0))
        if n <= 3:
            a.add(chain_wrap(a) + padlock(a, 118, 172))
        if n == 4:
            a.add(chain_wrap(a, loose=True) + padlock(a, 118, 180, open_=True))
            a.add(sparkle(150, 182, 9, "#FFF6CF"))
        if n == 2:
            a.add(f'<circle cx="190" cy="56" r="30" fill="{a.rad([(0, "#FFE58A", 0.7), (1, "#FFE58A", 0)], 190, 56, 30)}"/>' + key(a, 196, 56, -20))
            a.add(sparkle(222, 36, 8) + sparkle(164, 40, 5))
        if n == 3:
            a.add('<path d="M206 48 C190 80 160 120 138 150" fill="none" stroke="#FFE58A" stroke-width="6" stroke-linecap="round" stroke-dasharray="2 10" opacity="0.9"/>')
            a.add(key(a, 150, 132, 50, 0.9))
        if n == 5:
            a.add(speed_lines(a, "#FFE58A", 4, 10, 50))
            for x, y, r in [(70, 76, 9), (206, 72, 11), (210, 186, 8), (80, 186, 7)]:
                a.add(sparkle(x, y, r, "#FFF6CF"))
    elif twist == "wind":
        a.glow(130, 128, 104, 64, "#9FE0FF", [0.14, 0.2, 0.22, 0.28, 0.35][n - 1])
        rot = {3: "rotate(-40 128 128)"}.get(n, "")
        if n == 1:
            a.add(gusts(a, 0.45, 2, 96, 64))
        if n == 2:
            a.add(gusts(a, 0.8, 3, 84, 44))
        if n == 3:
            a.add('<path d="M128 36 A92 92 0 0 1 220 128" fill="none" stroke="#BFEFFF" stroke-width="5" stroke-linecap="round" opacity="0.85"/>'
                  '<path d="M220 128 l-10 -14 l18 0Z" fill="#BFEFFF"/>'
                  '<path d="M128 220 A92 92 0 0 1 36 128" fill="none" stroke="#BFEFFF" stroke-width="5" stroke-linecap="round" opacity="0.85"/>'
                  '<path d="M36 128 l10 14 l-18 0Z" fill="#BFEFFF"/>')
        if n == 4:
            a.add(gusts(a, 0.95, 4, 70, 40, "#FFFFFF"))
        if n == 5:
            a.add(speed_lines(a, "#BFEFFF", 4, 10, 54))
        a.add(arrow(a, WIND, swirl_emblem(), transform=rot + (" translate(14 0)" if n == 5 else "")))
        for x, y in [(70, 70), (200, 196), (210, 70)]:
            a.add(f'<path d="M{x} {y} q6 -8 12 0 q-6 8 -12 0Z" fill="#E6FBFF" opacity="0.9" transform="rotate(30 {x} {y})"/>')
    elif twist == "magnet":
        a.glow(130, 128, 104, 64, "#FF5A5A" if n != 4 else "#7A9AFF", [0.14, 0.22, 0.22, 0.32, 0.35][n - 1])
        if n == 2:
            a.add(field_lines(a, "#FF7A7A", inward=True))
        if n == 3:
            a.add(field_lines(a, "#7A9AFF", inward=False))
        if n == 4:
            a.add(rings(114, 128, "#9AB8FF", [52, 70, 88], 0.7, 3))
        if n == 5:
            a.add(speed_lines(a, "#FF9A9A", 4, 10, 50))
        a.add(arrow(a, MAGNET, magnet_emblem(a), core_glow=0.3 if n >= 2 else 0, transform="translate(14 0)" if n == 5 else ""))
        if n in (2, 3):
            for x, y in [(60, 80), (60, 176)]:
                a.add(sparkle(x, y, 7, "#FFD0D0"))
    elif twist == "freeze":
        a.glow(130, 128, 104, 64, "#9FE8FF", [0.12, 0.22, 0.3, 0.26, 0.4][n - 1])
        a.add(arrow(a, FREEZE, clock_emblem(a), core_glow=0.3 if n == 5 else 0))
        if n == 2:
            a.add(frost_edges())
            for x, y, r in [(52, 64, 9), (208, 60, 11), (216, 196, 8)]:
                a.add(snowflake(x, y, r))
        if n == 3:
            a.add(ice_block(a))
            a.add(sparkle(200, 76, 10) + sparkle(60, 176, 7))
        if n == 4:
            a.add(ice_block(a, cracks=1, alpha=0.45))
            for x, y, r in [(28, 60, 1.0), (230, 70, 0.8), (226, 206, 0.9)]:
                a.add(f'<path d="M{x} {y - 12 * r} L{x + 10 * r} {y + 6 * r} L{x - 8 * r} {y + 8 * r}Z" fill="#E6FBFF" stroke="#7CC4E8" stroke-width="2"/>')
        if n == 5:
            a.add(drops() + speed_lines(a, "#BFEFFF", 4, 10, 50))
            a.add(sparkle(206, 80, 10) + sparkle(60, 80, 7))
    return a


TWISTS = ["bomb", "heavy", "ghost", "electric", "key", "wind", "magnet", "freeze"]

if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for t in TWISTS:
        for n in range(1, 6):
            (OUT / f"{t}_{n}.svg").write_text(state(t, n).svg())
    print(len(TWISTS) * 5, "states")
