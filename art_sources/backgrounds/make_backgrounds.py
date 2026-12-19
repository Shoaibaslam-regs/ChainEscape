#!/usr/bin/env python3
"""Paints the three Vault board backgrounds as SVG (1080 x 2340, phone
portrait): Starry Night (a moonlit valley), Deep Ocean (a sunken vault) and
Temple Stone (a lost temple sanctum).

Each scene is framed around the edges, top and bottom; the middle, where the
board sits, is a deep, nearly colourless dark so every arrow theme reads as
clearly as on the normal background. Animated parts (twinkles, rays,
bubbles, flames) are added in the game on top of these.

    python3 art_sources/backgrounds/make_backgrounds.py
"""
import math
import random
from pathlib import Path

W, H = 1080, 2340
OUT = Path(__file__).resolve().parents[2] / "assets" / "backgrounds"


def svg(defs, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" '
            f'viewBox="0 0 {W} {H}"><defs>{defs}</defs>{body}</svg>\n')


def lin(gid, stops, x1=0, y1=0, x2=0, y2=1):
    s = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    return f'<linearGradient id="{gid}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{s}</linearGradient>'


def rad(gid, stops, cx=0.5, cy=0.5, r=0.5):
    s = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    return f'<radialGradient id="{gid}" cx="{cx}" cy="{cy}" r="{r}">{s}</radialGradient>'


def glow(x, y, r, gid):
    return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="url(#{gid})"/>'


def sparkle(x, y, r, color, opacity=1.0):
    k = r * 0.16
    return (f'<path d="M{x} {y-r} Q{x+k} {y-k} {x+r} {y} Q{x+k} {y+k} {x} {y+r} '
            f'Q{x-k} {y+k} {x-r} {y} Q{x-k} {y-k} {x} {y-r} Z" fill="{color}" opacity="{opacity}"/>')


def ridge(rng, y_base, amp, step, roughness, x0=-40, x1=W + 40):
    """A mountain ridge line from left to right, closed down to the bottom."""
    pts = []
    x = x0
    y = y_base
    while x <= x1:
        y = y_base - amp * (0.5 + 0.5 * math.sin(x * 0.006 + rng.random())) - rng.uniform(0, roughness)
        pts.append((x, y))
        x += step * rng.uniform(0.6, 1.4)
    d = f"M{x0} {H} " + " ".join(f"L{px:.0f} {py:.0f}" for px, py in pts) + f" L{x1} {H} Z"
    return d


def pine(x, y, h, color):
    """A pine silhouette: stacked, slightly ragged tiers on a thin trunk."""
    w = h * 0.36
    parts = [f'<rect x="{x - h*0.02:.1f}" y="{y - h*0.12:.1f}" width="{h*0.04:.1f}" height="{h*0.14:.1f}" fill="{color}"/>']
    tiers = 5
    for t in range(tiers):
        top = y - h + t * h * 0.16
        bottom = top + h * 0.34
        tw = w * (0.35 + 0.65 * t / (tiers - 1))
        parts.append(f'<path d="M{x:.1f} {top:.1f} L{x + tw*0.55:.1f} {bottom - h*0.06:.1f} L{x + tw:.1f} {bottom:.1f} '
                     f'L{x - tw:.1f} {bottom:.1f} L{x - tw*0.55:.1f} {bottom - h*0.06:.1f} Z" fill="{color}"/>')
    return "".join(parts)


# ---------------------------------------------------------------------------
def starry_night():
    rng = random.Random(11)
    defs = "".join([
        lin("sky", [(0, "#13234F", 1), (0.22, "#0B1430", 1), (0.5, "#070A16", 1), (0.78, "#08101F", 1), (1, "#0C1A2A", 1)]),
        rad("moonHalo", [(0, "#FFF1C2", 0.55), (0.35, "#FFE39A", 0.18), (1, "#FFE39A", 0)]),
        rad("moon", [(0, "#FFF8E1", 1), (0.7, "#F6E3A6", 1), (1, "#E2C47C", 1)], cx=0.42, cy=0.4, r=0.6),
        lin("auroraA", [(0, "#21E0B4", 0), (0.3, "#21E0B4", 0.55), (0.6, "#2FB6E8", 0.35), (1, "#2FB6E8", 0)], 0, 0, 1, 0),
        lin("auroraB", [(0, "#7CF5C8", 0), (0.5, "#7CF5C8", 0.32), (1, "#7CF5C8", 0)], 0, 0, 1, 0),
        lin("curtain", [(0, "#3BF0C0", 0.28), (1, "#3BF0C0", 0)]),
        rad("milky", [(0, "#C8D8FF", 0.16), (0.5, "#C8D8FF", 0.06), (1, "#C8D8FF", 0)]),
        lin("far", [(0, "#2A4370", 1), (1, "#16243F", 1)]),
        lin("mid", [(0, "#1A2C4E", 1), (1, "#0E182C", 1)]),
        lin("near", [(0, "#0D1626", 1), (1, "#070B14", 1)]),
        lin("mist", [(0, "#9FC2E8", 0), (0.5, "#9FC2E8", 0.16), (1, "#9FC2E8", 0)], 0, 0, 1, 0),
        lin("lake", [(0, "#1D3358", 1), (1, "#0A1222", 1)]),
        lin("reflect", [(0, "#FFE7A6", 0.7), (1, "#FFE7A6", 0)]),
        rad("firefly", [(0, "#FFE58A", 0.9), (0.3, "#FFD24A", 0.35), (1, "#FFD24A", 0)]),
        rad("stage", [(0, "#06080F", 0.78), (0.6, "#06080F", 0.62), (1, "#06080F", 0)]),
        rad("nebula", [(0, "#2A62C8", 0.22), (1, "#2A62C8", 0)]),
    ])
    b = [f'<rect width="{W}" height="{H}" fill="url(#sky)"/>']
    b.append(f'<ellipse cx="760" cy="420" rx="620" ry="260" fill="url(#nebula)" transform="rotate(-24 760 420)"/>')
    b.append('<ellipse cx="560" cy="560" rx="900" ry="190" fill="url(#milky)" transform="rotate(-42 560 560)"/>')
    # Aurora: soft, uneven ribbons with hanging curtains across the top.
    for i, (y, amp, gid, sw, alpha) in enumerate([(270, 70, "auroraA", 140, 0.75), (230, 55, "auroraB", 70, 0.8), (320, 45, "auroraA", 60, 0.5)]):
        phase = rng.uniform(0, 6)
        pts = [(x, y + amp * math.sin(x * 0.0042 + phase) + 0.45 * amp * math.sin(x * 0.011 + phase * 2)) for x in range(-60, W + 80, 40)]
        d = f"M{pts[0][0]} {pts[0][1]:.0f}" + "".join(f" L{x} {yy:.0f}" for x, yy in pts[1:])
        b.append(f'<path d="{d}" stroke="url(#{gid})" stroke-width="{sw}" fill="none" stroke-linecap="round" stroke-linejoin="round" opacity="{alpha}"/>')
    for k in range(34):
        x = 20 + k * 31 + rng.uniform(-8, 8)
        top = 250 + 60 * math.sin(x * 0.0042 + 1.3)
        b.append(f'<rect x="{x:.0f}" y="{top:.0f}" width="{rng.uniform(6, 18):.0f}" height="{rng.uniform(120, 280):.0f}" rx="6" '
                 f'fill="url(#curtain)" opacity="{rng.uniform(0.2, 0.6):.2f}"/>')
    # Stars: dense at the top and the edges, sparse over the board.
    for _ in range(520):
        x, y = rng.uniform(0, W), rng.uniform(0, H * 0.82)
        centre = 120 < x < W - 120 and 620 < y < 1760
        if centre and rng.random() < 0.8:
            continue
        r = rng.uniform(0.8, 2.6) * (0.7 if centre else 1)
        b.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r:.1f}" fill="#FFF8E6" opacity="{rng.uniform(0.3, 0.95) * (0.5 if centre else 1):.2f}"/>')
    for x, y, r in [(170, 520, 18), (930, 760, 14), (90, 1180, 12), (1010, 1420, 13), (520, 140, 11), (300, 330, 10)]:
        b.append(glow(x, y, r * 3, "moonHalo") + sparkle(x, y, r, "#FFF3C4"))
    # Constellation shaped like a little key, top-left.
    key = [(110, 460), (180, 420), (250, 450), (230, 520), (160, 530), (110, 460), (300, 470), (380, 495), (420, 470), (380, 495), (395, 545)]
    b.append('<polyline points="' + " ".join(f"{x},{y}" for x, y in key) + '" fill="none" stroke="#CFE0FF" stroke-opacity="0.28" stroke-width="2.5"/>')
    for x, y in set(key):
        b.append(f'<circle cx="{x}" cy="{y}" r="4.5" fill="#FFF8E6"/>')
    # The moon, top right.
    b.append(glow(820, 300, 330, "moonHalo"))
    b.append('<circle cx="820" cy="300" r="118" fill="url(#moon)"/>')
    for cx, cy, r in [(780, 270, 22), (850, 335, 16), (860, 250, 11), (800, 350, 9)]:
        b.append(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#D8BC78" opacity="0.45"/>')
    # Shooting star.
    b.append('<path d="M330 140 L560 60" stroke="#FFFFFF" stroke-opacity="0.55" stroke-width="4" stroke-linecap="round"/>')
    b.append(sparkle(560, 60, 12, "#FFFFFF"))
    # Mountains, mist and the lake at the bottom.
    b.append(f'<path d="{ridge(rng, 1930, 170, 70, 60)}" fill="url(#far)"/>')
    b.append(f'<rect x="0" y="1830" width="{W}" height="120" fill="url(#mist)"/>')
    b.append(f'<path d="{ridge(rng, 2030, 140, 55, 50)}" fill="url(#mid)"/>')
    b.append(f'<rect x="0" y="2160" width="{W}" height="180" fill="url(#lake)"/>')
    for i in range(9):
        y = 2185 + i * 17
        w = 160 - i * 12
        b.append(f'<rect x="{820 - w/2:.0f}" y="{y}" width="{w}" height="5" rx="2.5" fill="url(#reflect)" opacity="{0.8 - i*0.07:.2f}"/>')
    b.append(f'<path d="M-40 {H} L-40 2150 Q 200 2120 360 2170 Q 470 2200 520 {H} Z" fill="url(#near)"/>')
    b.append(f'<path d="M{W+40} {H} L{W+40} 2120 Q 900 2110 760 2190 Q 690 2230 650 {H} Z" fill="url(#near)"/>')
    # Pines framing both sides.
    for x, y, h in [(40, 2200, 520), (150, 2230, 420), (240, 2260, 300), (330, 2290, 210),
                    (1050, 2190, 540), (950, 2230, 430), (860, 2265, 300), (780, 2295, 200)]:
        b.append(pine(x, y, h, "#050912"))
    for _ in range(16):
        x = rng.choice([rng.uniform(30, 300), rng.uniform(780, 1050)])
        y = rng.uniform(1880, 2230)
        b.append(glow(x, y, 26, "firefly") + f'<circle cx="{x:.0f}" cy="{y:.0f}" r="3" fill="#FFF2B0"/>')
    b.append(f'<ellipse cx="540" cy="1180" rx="640" ry="760" fill="url(#stage)"/>')
    return svg(defs, "".join(b))


# ---------------------------------------------------------------------------
def deep_ocean():
    rng = random.Random(23)
    defs = "".join([
        lin("sea", [(0, "#38C4D6", 1), (0.08, "#1690A8", 1), (0.24, "#0B4F6C", 1), (0.48, "#06202F", 1), (0.8, "#051521", 1), (1, "#0A2430", 1)]),
        lin("ray", [(0, "#D8FBFF", 0.34), (0.6, "#D8FBFF", 0.06), (1, "#D8FBFF", 0)]),
        rad("sun", [(0, "#FFFFFF", 0.9), (0.25, "#E2FFFF", 0.45), (1, "#E2FFFF", 0)]),
        lin("sand", [(0, "#2E5D5A", 0), (0.35, "#21423F", 0.9), (1, "#142826", 1)]),
        lin("dune", [(0, "#3C6E66", 1), (1, "#183330", 1)]),
        lin("kelp", [(0, "#1F7A5C", 1), (1, "#0B3A2E", 1)]),
        lin("kelpDark", [(0, "#145A46", 1), (1, "#06231C", 1)]),
        rad("jelly", [(0, "#A8FFF6", 0.75), (0.6, "#4FE3E0", 0.35), (1, "#4FE3E0", 0)]),
        rad("chestGlow", [(0, "#FFD36A", 0.65), (0.4, "#FFB83A", 0.25), (1, "#FFB83A", 0)]),
        lin("stone", [(0, "#4E6F6C", 1), (1, "#22383A", 1)]),
        lin("wood", [(0, "#6A4A2A", 1), (1, "#3A2614", 1)]),
        rad("stage", [(0, "#040A10", 0.8), (0.6, "#040A10", 0.62), (1, "#040A10", 0)]),
    ])
    b = [f'<rect width="{W}" height="{H}" fill="url(#sea)"/>']
    b.append(glow(640, -40, 420, "sun"))
    # Light shafts fanning down from the surface.
    for x, w, lean, a in [(120, 70, 260, 0.8), (330, 46, 200, 0.6), (520, 110, 150, 1.0), (700, 60, 80, 0.7), (880, 90, 20, 0.8), (1010, 40, -40, 0.5)]:
        b.append(f'<path d="M{x} -20 L{x + w} -20 L{x + w + lean} 1500 L{x + lean - w * 0.8} 1500 Z" fill="url(#ray)" opacity="{a}"/>')
    # Surface ripples (caustics).
    for k in range(7):
        y = 40 + k * 34
        d = f"M-20 {y}"
        for x in range(0, W + 61, 60):
            d += f" Q{x - 30} {y + (12 if (x // 60 + k) % 2 else -12)} {x} {y}"
        b.append(f'<path d="{d}" stroke="#E8FFFF" stroke-opacity="{0.42 - k * 0.055:.3f}" stroke-width="{4 - k * 0.4:.1f}" fill="none"/>')
    # A school of small fish, top right.
    for i in range(9):
        x, y, s = 700 + i * 34 + rng.uniform(-12, 12), 420 + rng.uniform(-50, 50), rng.uniform(0.7, 1.1)
        b.append(f'<g transform="translate({x:.0f} {y:.0f}) scale({s:.2f})" opacity="0.55"><path d="M0 0 Q 18 -11 36 0 Q 18 11 0 0 Z M36 0 L48 -9 L48 9 Z" fill="#9EE6F0"/></g>')
    # Jellyfish drifting at the sides.
    for x, y, s in [(130, 700, 1.0), (960, 1050, 0.8), (90, 1460, 0.65)]:
        b.append(glow(x, y, 120 * s, "jelly"))
        b.append(f'<path d="M{x - 46*s} {y} Q {x} {y - 70*s} {x + 46*s} {y} Q {x} {y - 14*s} {x - 46*s} {y} Z" fill="#B9FFF8" opacity="0.75"/>')
        for t in range(5):
            tx = x - 34 * s + t * 17 * s
            b.append(f'<path d="M{tx:.0f} {y:.0f} q {10*s:.0f} {40*s:.0f} 0 {80*s:.0f} t 0 {80*s:.0f}" stroke="#9FF5F0" stroke-opacity="0.45" stroke-width="{3*s:.1f}" fill="none"/>')
    # Rising bubbles along the edges.
    for _ in range(46):
        x = rng.choice([rng.uniform(20, 150), rng.uniform(930, 1060)])
        y, r = rng.uniform(300, 2100), rng.uniform(4, 15)
        b.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r:.1f}" fill="#DFFBFF" fill-opacity="0.08" stroke="#DFFBFF" stroke-opacity="0.6" stroke-width="2"/>'
                 f'<circle cx="{x - r*0.35:.0f}" cy="{y - r*0.35:.0f}" r="{r*0.25:.1f}" fill="#FFFFFF" opacity="0.7"/>')
    for _ in range(120):
        b.append(f'<circle cx="{rng.uniform(0, W):.0f}" cy="{rng.uniform(0, H):.0f}" r="{rng.uniform(1, 2.6):.1f}" fill="#E8FFFF" opacity="{rng.uniform(0.1, 0.35):.2f}"/>')
    # Ruins: a broken stone arch, bottom left; a column, bottom right.
    b.append('<path d="M60 2340 L60 1950 Q 60 1830 180 1800 Q 300 1830 300 1950 L300 2340 L250 2340 L250 1960 Q 250 1870 180 1855 Q 110 1870 110 1960 L110 2340 Z" fill="url(#stone)" opacity="0.85"/>')
    b.append('<path d="M880 2340 L880 1880 L900 1860 L1010 1860 L1030 1880 L1030 2340 Z" fill="url(#stone)" opacity="0.8"/>')
    for i in range(4):
        b.append(f'<rect x="{898 + i*30}" y="1880" width="8" height="460" fill="#16282A" opacity="0.5"/>')
    b.append('<path d="M870 1860 L1040 1860 L1030 1830 L1000 1840 L960 1815 L930 1838 L880 1830 Z" fill="#22383A"/>')
    # Sand dunes and the sunken treasure chest.
    b.append(f'<path d="M-20 2340 L-20 2150 Q 260 2080 540 2150 Q 820 2210 1100 2120 L1100 2340 Z" fill="url(#dune)"/>')
    b.append(glow(560, 2170, 200, "chestGlow"))
    b.append('<g transform="translate(560 2190) rotate(-6)">'
             '<rect x="-110" y="-60" width="220" height="110" rx="10" fill="url(#wood)" stroke="#20140A" stroke-width="5"/>'
             '<path d="M-110 -60 Q 0 -150 110 -60 Z" fill="#7A5632" stroke="#20140A" stroke-width="5"/>'
             '<rect x="-112" y="-64" width="224" height="16" fill="#C9973A"/><rect x="-14" y="-70" width="28" height="44" rx="4" fill="#E8B04A" stroke="#7A5418" stroke-width="3"/>'
             '<circle cx="0" cy="-48" r="5" fill="#3A2614"/>'
             '<rect x="-80" y="-60" width="14" height="110" fill="#C9973A" opacity="0.8"/><rect x="66" y="-60" width="14" height="110" fill="#C9973A" opacity="0.8"/></g>')
    for i in range(9):
        x, y = 440 + rng.uniform(0, 240), 2225 + rng.uniform(0, 40)
        b.append(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="13" ry="6" fill="#F2C65A" stroke="#9A6A1C" stroke-width="2"/>')
    # Kelp forests on both sides.
    for x, h, lean, gid in [(20, 900, 70, "kelpDark"), (70, 1150, -60, "kelp"), (150, 700, 50, "kelpDark"),
                            (1060, 1000, -70, "kelpDark"), (1000, 760, 60, "kelp"), (930, 560, -40, "kelpDark")]:
        d = f"M{x} {H} C {x + lean} {H - h*0.35}, {x - lean} {H - h*0.65}, {x + lean*0.5} {H - h}"
        b.append(f'<path d="{d}" stroke="url(#{gid})" stroke-width="16" fill="none" stroke-linecap="round"/>')
        for k in range(8):
            t = (k + 1) / 9
            yy = H - h * t
            xx = x + lean * math.sin(t * math.pi * 1.4) * 0.8
            side = 1 if k % 2 else -1
            b.append(f'<path d="M{xx:.0f} {yy:.0f} q {side*50} -30 {side*80} -10 q {-side*40} 10 {-side*80} 10 Z" fill="url(#{gid})"/>')
    # Coral fans in the bottom corners.
    for cx, cy, s, col in [(240, 2260, 1.0, "#C8663F"), (840, 2240, 0.8, "#B8553A")]:
        for k in range(7):
            a = -math.pi / 2 + (k - 3) * 0.28
            b.append(f'<path d="M{cx} {cy} Q {cx + math.cos(a)*90*s:.0f} {cy + math.sin(a)*90*s:.0f} {cx + math.cos(a)*170*s:.0f} {cy + math.sin(a)*170*s:.0f}" stroke="{col}" stroke-width="{9*s:.0f}" stroke-linecap="round" fill="none" opacity="0.75"/>')
    b.append(f'<ellipse cx="540" cy="1150" rx="620" ry="740" fill="url(#stage)"/>')
    return svg(defs, "".join(b))


# ---------------------------------------------------------------------------
def temple_stone():
    rng = random.Random(37)
    defs = "".join([
        lin("wall", [(0, "#3A2C1E", 1), (0.5, "#1A130C", 1), (1, "#120D08", 1)]),
        lin("pillar", [(0, "#2A2016", 1), (0.25, "#6E5A40", 1), (0.5, "#8A7352", 1), (0.75, "#5A4832", 1), (1, "#221A11", 1)], 0, 0, 1, 0),
        lin("arch", [(0, "#7A6446", 1), (1, "#3A2C1E", 1)]),
        lin("gold", [(0, "#FFF0BF", 1), (0.5, "#E8B04A", 1), (1, "#9C6B1C", 1)]),
        rad("fire", [(0, "#FFE7A8", 0.95), (0.25, "#FFB347", 0.55), (0.6, "#FF8A2A", 0.18), (1, "#FF8A2A", 0)]),
        lin("beam", [(0, "#FFE2A0", 0.22), (1, "#FFE2A0", 0)]),
        lin("step", [(0, "#5A4832", 1), (1, "#2A2016", 1)]),
        lin("leaf", [(0, "#4F7A36", 1), (1, "#2A4420", 1)]),
        rad("stage", [(0, "#0B0906", 0.82), (0.6, "#0B0906", 0.66), (1, "#0B0906", 0)]),
        rad("keyGlow", [(0, "#FFD36A", 0.55), (1, "#FFD36A", 0)]),
    ])
    b = [f'<rect width="{W}" height="{H}" fill="url(#wall)"/>']
    # Back wall blocks, faint in the dark.
    bh = 90
    for r in range(H // bh + 1):
        off = -90 if r % 2 else 0
        for x in range(off, W, 180):
            shade = rng.uniform(-0.05, 0.05)
            b.append(f'<rect x="{x + 3}" y="{r * bh + 3}" width="174" height="{bh - 6}" rx="6" '
                     f'fill="{"#FFFFFF" if shade > 0 else "#000000"}" fill-opacity="{abs(shade):.3f}" stroke="#0C0805" stroke-opacity="0.6" stroke-width="4"/>')
    # Light falling from a crack above.
    b.append('<path d="M470 0 L610 0 L760 1500 L320 1500 Z" fill="url(#beam)"/>')
    for _ in range(70):
        x, y = rng.uniform(380, 720), rng.uniform(80, 1400)
        b.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{rng.uniform(1.2, 3):.1f}" fill="#FFE7B0" opacity="{rng.uniform(0.15, 0.5):.2f}"/>')
    # Great carved arch across the top, with the padlock keystone.
    b.append('<path d="M0 0 L1080 0 L1080 520 Q 1080 260 540 230 Q 0 260 0 520 Z" fill="url(#arch)"/>')
    b.append('<path d="M0 520 Q 0 260 540 230 Q 1080 260 1080 520" stroke="#C9973A" stroke-width="10" fill="none"/>')
    b.append('<path d="M0 470 Q 20 300 540 280 Q 1060 300 1080 470" stroke="#1A130C" stroke-width="6" fill="none" opacity="0.7"/>')
    for k in range(13):
        a = math.pi + k * math.pi / 12
        x1, y1 = 540 + math.cos(a) * 560, 520 + math.sin(a) * 300
        x2, y2 = 540 + math.cos(a) * 470, 520 + math.sin(a) * 230
        b.append(f'<line x1="{x1:.0f}" y1="{y1:.0f}" x2="{x2:.0f}" y2="{y2:.0f}" stroke="#2A2016" stroke-width="5"/>')
    # Glyph band.
    for k in range(18):
        x = 30 + k * 58
        b.append(f'<g transform="translate({x} 90)" opacity="0.55"><circle r="14" fill="none" stroke="#C9973A" stroke-width="3"/>'
                 f'<path d="M-8 0 L8 0 M0 -8 L0 8" stroke="#C9973A" stroke-width="3" transform="rotate({k * 25})"/></g>')
    b.append(glow(540, 230, 170, "keyGlow"))
    b.append('<path d="M470 140 L610 140 L590 300 L490 300 Z" fill="#6E5A40" stroke="#1A130C" stroke-width="5"/>')
    b.append('<path d="M515 205 L515 182 A25 25 0 0 1 565 182 L565 205" stroke="url(#gold)" stroke-width="12" fill="none"/>'
             '<rect x="500" y="200" width="80" height="62" rx="10" fill="url(#gold)" stroke="#7A5418" stroke-width="4"/>'
             '<circle cx="540" cy="226" r="8" fill="#3A2614"/><rect x="535" y="228" width="10" height="20" rx="3" fill="#3A2614"/>')
    # Pillars on both sides, with gold bands, capitals and bases.
    for x in (0, 930):
        b.append(f'<rect x="{x}" y="400" width="150" height="1940" fill="url(#pillar)"/>')
        for k in range(5):
            b.append(f'<rect x="{x + 18 + k * 26}" y="470" width="8" height="1760" fill="#000000" opacity="0.18"/>')
        b.append(f'<rect x="{x - 14}" y="400" width="178" height="70" rx="6" fill="url(#arch)" stroke="#1A130C" stroke-width="4"/>')
        b.append(f'<rect x="{x - 14}" y="455" width="178" height="12" fill="#C9973A"/>')
        for y in (900, 1500):
            b.append(f'<rect x="{x}" y="{y}" width="150" height="16" fill="url(#gold)" opacity="0.85"/>')
            b.append(f'<g transform="translate({x + 75} {y + 8}) rotate(45)"><rect x="-14" y="-14" width="28" height="28" fill="#2A2016" stroke="#E8B04A" stroke-width="4"/></g>')
        b.append(f'<rect x="{x - 20}" y="2180" width="190" height="60" rx="6" fill="url(#arch)" stroke="#1A130C" stroke-width="4"/>')
    # Wall torches with flames and smoke.
    for x in (205, 875):
        b.append(glow(x, 640, 260, "fire"))
        b.append(f'<path d="M{x - 30} 690 L{x + 30} 690 L{x + 14} 760 L{x - 14} 760 Z" fill="#2A1F14" stroke="#C9973A" stroke-width="4"/>'
                 f'<rect x="{x - 8}" y="760" width="16" height="70" fill="#2A1F14"/>')
        b.append(f'<path d="M{x} 560 Q {x + 34} 620 {x + 22} 660 Q {x + 14} 690 {x} 692 Q {x - 14} 690 {x - 22} 660 Q {x - 34} 620 {x} 560 Z" fill="#FF9A3A"/>'
                 f'<path d="M{x} 600 Q {x + 18} 640 {x + 10} 668 Q {x} 690 {x - 10} 668 Q {x - 18} 640 {x} 600 Z" fill="#FFE7A8"/>')
    # Vines hanging from the arch.
    for x0, length in [(160, 520), (300, 300), (800, 360), (930, 560)]:
        pts = []
        for k in range(12):
            t = k / 11
            pts.append((x0 + math.sin(t * 5 + x0) * 26, 360 + t * length))
        b.append('<polyline points="' + " ".join(f"{x:.0f},{y:.0f}" for x, y in pts) + '" stroke="#2E4A22" stroke-width="7" fill="none"/>')
        for k, (x, y) in enumerate(pts[1:]):
            side = 1 if k % 2 else -1
            b.append(f'<path d="M{x:.0f} {y:.0f} q {side*30} -18 {side*46} 4 q {-side*24} 14 {-side*46} -4 Z" fill="url(#leaf)"/>')
    # Steps and treasure at the bottom.
    for k, (y, inset) in enumerate([(2060, 150), (2140, 100), (2220, 50)]):
        b.append(f'<rect x="{inset}" y="{y}" width="{W - inset * 2}" height="84" fill="url(#step)" stroke="#120D08" stroke-width="5"/>')
        b.append(f'<rect x="{inset}" y="{y}" width="{W - inset * 2}" height="8" fill="#C9973A" opacity="0.5"/>')
    for _ in range(26):
        x, y = rng.uniform(220, 860), rng.uniform(2075, 2120)
        b.append(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="15" ry="7" fill="#F2C65A" stroke="#9A6A1C" stroke-width="2"/>')
    b.append(f'<ellipse cx="540" cy="1260" rx="560" ry="760" fill="url(#stage)"/>')
    return svg(defs, "".join(b))


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, paint in [("starry_night", starry_night), ("deep_ocean", deep_ocean), ("temple_stone", temple_stone)]:
        (OUT / f"{name}.svg").write_text(paint())
        print("wrote", OUT / f"{name}.svg")


if __name__ == "__main__":
    main()
