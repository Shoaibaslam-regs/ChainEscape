"""The Achievements trophy: a gold cup between two laurel branches that
curve up from the bottom, leaf by leaf. Run from the project folder:
python3 art_sources/trophy/make_trophy.py"""
import math

W, H = 380, 200
TOP = 0
CX = W / 2


def bezier(p, t):
    u = 1 - t
    return tuple(u**3 * p[0][i] + 3 * u * u * t * p[1][i] + 3 * u * t * t * p[2][i] + t**3 * p[3][i] for i in (0, 1))


def tangent(p, t):
    u = 1 - t
    return tuple(3 * u * u * (p[1][i] - p[0][i]) + 6 * u * t * (p[2][i] - p[1][i]) + 3 * t * t * (p[3][i] - p[2][i]) for i in (0, 1))


def leaf(x, y, angle, length, width):
    """A pointed laurel leaf from (x, y), pointing along angle (degrees):
    a lit half and a shaded half either side of its midrib (solid golds)."""
    w, n = width, length
    left = f"M0 0 C{-w:.1f} {-n * 0.22:.1f} {-w:.1f} {-n * 0.72:.1f} 0 {-n:.1f} Z"
    right = f"M0 0 C{w:.1f} {-n * 0.22:.1f} {w:.1f} {-n * 0.72:.1f} 0 {-n:.1f} Z"
    whole = f"M0 0 C{w:.1f} {-n * 0.22:.1f} {w:.1f} {-n * 0.72:.1f} 0 {-n:.1f} C{-w:.1f} {-n * 0.72:.1f} {-w:.1f} {-n * 0.22:.1f} 0 0 Z"
    return (f'<g transform="translate({x:.1f} {y:.1f}) rotate({angle:.1f})">'
            f'<path d="{whole}" fill="#8A5A10" stroke="#6E460C" stroke-width="3" stroke-linejoin="round"/>'
            f'<path d="{left}" fill="#FFD66B"/><path d="{right}" fill="#D99A2B"/>'
            f'<path d="M{-w * 0.5:.1f} {-n * 0.3:.1f} Q{-w * 0.62:.1f} {-n * 0.55:.1f} {-w * 0.25:.1f} {-n * 0.78:.1f}" fill="none" stroke="#FFF6D6" stroke-width="2.4" stroke-linecap="round"/>'
            f'<line x1="0" y1="{-n * 0.06:.1f}" x2="0" y2="{-n * 0.9:.1f}" stroke="#A86F14" stroke-width="1.6" stroke-linecap="round"/>'
            '</g>')


def branch(side):
    """One branch: a stem from under the cup curving out and up, leaves in
    pairs along it (larger at the bottom), and one leaf at the tip."""
    m = lambda x: CX + side * x
    stem = [(m(26), 192), (m(130), 194), (m(178), 140), (m(150), 86)]
    out = []
    d = "M" + " L".join("%.1f %.1f" % bezier(stem, i / 30) for i in range(31))
    out.append(f'<path d="{d}" fill="none" stroke="#7A4E0E" stroke-width="7" stroke-linecap="round"/>')
    out.append(f'<path d="{d}" fill="none" stroke="#E8B04A" stroke-width="3.5" stroke-linecap="round"/>')
    count = 5
    for k in range(count):
        t = 0.16 + k * 0.72 / (count - 1)
        x, y = bezier(stem, t)
        tx, ty = tangent(stem, t)
        along = math.degrees(math.atan2(ty, tx)) + 90  # leaf "up" = stem direction
        size = 1.0 - 0.3 * k / (count - 1)
        for lean in (-1, 1):
            out.append(leaf(x, y, along + lean * side * 46, 40 * size, 13 * size))
    x, y = bezier(stem, 1.0)
    tx, ty = tangent(stem, 1.0)
    out.append(leaf(x, y, math.degrees(math.atan2(ty, tx)) + 90, 34, 11))
    return "".join(out)


def cup():
    ox, oy = CX - 150, 22  # the cup was drawn around x = 150
    return f'''<g transform="translate({ox} {oy})">
<path d="M112 34 C82 34 80 74 118 84" fill="none" stroke="#7A4E0E" stroke-width="14" stroke-linecap="round"/>
<path d="M188 34 C218 34 220 74 182 84" fill="none" stroke="#7A4E0E" stroke-width="14" stroke-linecap="round"/>
<path d="M112 34 C82 34 80 74 118 84" fill="none" stroke="url(#cup)" stroke-width="8" stroke-linecap="round"/>
<path d="M188 34 C218 34 220 74 182 84" fill="none" stroke="url(#cup)" stroke-width="8" stroke-linecap="round"/>
<path d="M106 18 H194 V44 C194 82 174 104 150 106 C126 104 106 82 106 44 Z" fill="url(#cup)" stroke="#7A4E0E" stroke-width="4" stroke-linejoin="round"/>
<rect x="104" y="12" width="92" height="12" rx="5" fill="url(#cup)" stroke="#7A4E0E" stroke-width="3.5"/>
<path d="M120 30 V48 C120 70 130 86 140 92" fill="none" stroke="#FFF6D8" stroke-opacity=".85" stroke-width="7" stroke-linecap="round"/>
<rect x="141" y="104" width="18" height="20" fill="url(#cup)" stroke="#7A4E0E" stroke-width="3"/>
<rect x="120" y="122" width="60" height="14" rx="5" fill="url(#cup)" stroke="#7A4E0E" stroke-width="3"/>
<rect x="110" y="134" width="80" height="22" rx="6" fill="#7A4E12" stroke="#5A380A" stroke-width="3"/>
<rect x="128" y="140" width="44" height="9" rx="3" fill="#E8B04A"/>
<path d="M150 42 l6.5 13 14 2 -10.2 9.8 2.5 14 -12.8 -6.7 -12.8 6.7 2.5 -14 -10.2 -9.8 14 -2z" fill="#FFF8E0" stroke="#B9791A" stroke-width="2" stroke-linejoin="round"/>
</g>'''


svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>
<linearGradient id="cup" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#C98A1E"/><stop offset=".35" stop-color="#FFE7A0"/><stop offset=".6" stop-color="#F2BE48"/><stop offset="1" stop-color="#B9791A"/></linearGradient>
<linearGradient id="leaf" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFEFB0"/><stop offset=".45" stop-color="#F0B947"/><stop offset="1" stop-color="#B97A16"/></linearGradient>
</defs><g transform="translate(0 {TOP})">{branch(-1)}{branch(1)}{cup()}</g></svg>
'''
open("assets/icons/trophy_laurels.svg", "w").write(svg)
