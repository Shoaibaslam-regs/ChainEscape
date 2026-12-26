"""Premium Crimsonite arrows, polished (v2). Same 240x512 canvas and pear-cut
ruby head as assets/arrow_skins/ruby_lance.svg.
Every gold part is bevelled (lit inner edge top-left, shaded bottom-right);
the big gem sits in a beaded (milgrain) bezel; small rubies are faceted with
a star glint; the gold is engraved.
A = Royal Scepter, B = Crimson Crystal."""
import math, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else "."
INK = "#1E0508"
_clip = [0]
_defs = []

BASE_DEFS = '''
<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF6D8"/><stop offset="0.3" stop-color="#F6CB66"/><stop offset="0.62" stop-color="#D89A32"/><stop offset="1" stop-color="#8E5A14"/></linearGradient>
<linearGradient id="goldx" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#5E3606"/><stop offset="0.18" stop-color="#C88A2A"/><stop offset="0.36" stop-color="#FFF6D8"/><stop offset="0.55" stop-color="#F2C25A"/><stop offset="0.82" stop-color="#A8701C"/><stop offset="1" stop-color="#4E2C05"/></linearGradient>
<linearGradient id="goldd" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFF6D8"/><stop offset="0.35" stop-color="#F2C25A"/><stop offset="0.7" stop-color="#C08024"/><stop offset="1" stop-color="#6A3E08"/></linearGradient>
<radialGradient id="cab" cx="0.38" cy="0.32" r="0.78"><stop offset="0" stop-color="#FFE0E5"/><stop offset="0.22" stop-color="#FF3A5A"/><stop offset="0.6" stop-color="#9A0A24"/><stop offset="1" stop-color="#3A010C"/></radialGradient>
<radialGradient id="fire" cx="0.5" cy="0.64" r="0.5"><stop offset="0" stop-color="#FF6A80" stop-opacity="0.55"/><stop offset="1" stop-color="#FF8FA0" stop-opacity="0"/></radialGradient>
<linearGradient id="sheen" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.35"/><stop offset="0.45" stop-color="#FFFFFF" stop-opacity="0"/></linearGradient>
'''

def clip_of(d):
    _clip[0] += 1
    cid = f"c{_clip[0]}"
    _defs.append(f'<clipPath id="{cid}"><path d="{d}"/></clipPath>')
    return cid

def bevel(d, w=4.0, shift=2.2, light="#FFF8E0", dark="#5A3204", lo=0.85, do=0.7):
    cid = clip_of(d)
    return (f'<g clip-path="url(#{cid})">'
            f'<path d="{d}" transform="translate({shift} {shift})" fill="none" stroke="{light}" stroke-width="{w}" stroke-opacity="{lo}" stroke-linejoin="round"/>'
            f'<path d="{d}" transform="translate({-shift} {-shift})" fill="none" stroke="{dark}" stroke-width="{w}" stroke-opacity="{do}" stroke-linejoin="round"/>'
            f'</g>')

def metal(d, fill="url(#gold)", ink=12, w=4.0, shift=2.2):
    """A gold part: dark outline, metal fill, bevel, fine gold edge."""
    return (f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{ink}" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="{fill}"/>' + bevel(d, w, shift) +
            f'<path d="{d}" fill="none" stroke="#7A4A0E" stroke-width="1.2" stroke-opacity="0.8" stroke-linejoin="round"/>')

def star(x, y, r, o=0.95):
    k = r * 0.22
    return (f'<path d="M{x} {y - r} L{x + k} {y - k} L{x + r} {y} L{x + k} {y + k} L{x} {y + r} L{x - k} {y + k} L{x - r} {y} L{x - k} {y - k} Z" fill="#FFFFFF" opacity="{o}"/>')

def gem(cx, cy, r, ring=3.5, glint=True):
    """A faceted round ruby in a bevelled gold bezel."""
    s = [f'<circle cx="{cx}" cy="{cy}" r="{r + ring + 2.2}" fill="{INK}"/>',
         f'<circle cx="{cx}" cy="{cy}" r="{r + ring}" fill="url(#gold)"/>',
         f'<circle cx="{cx}" cy="{cy}" r="{r + ring - 0.8}" fill="none" stroke="#FFF6D8" stroke-width="1" stroke-opacity="0.7"/>',
         f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#cab)"/>']
    # Facets: an octagon table and spokes.
    t = r * 0.5
    pts = [(cx + t * math.cos(math.pi / 8 + i * math.pi / 4), cy + t * math.sin(math.pi / 8 + i * math.pi / 4)) for i in range(8)]
    s.append('<path d="M' + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + ' Z" fill="#FF5470" fill-opacity="0.35" stroke="#FFC0CB" stroke-width="0.8" stroke-opacity="0.6"/>')
    for i, (x, y) in enumerate(pts):
        a = math.pi / 8 + i * math.pi / 4
        s.append(f'<path d="M{x:.1f} {y:.1f} L{cx + r * math.cos(a):.1f} {cy + r * math.sin(a):.1f}" stroke="#FFC0CB" stroke-width="0.7" stroke-opacity="0.45"/>')
    s.append(f'<path d="M{cx - r * 0.6:.1f} {cy - r * 0.2:.1f} Q{cx - r * 0.45:.1f} {cy - r * 0.62:.1f} {cx - r * 0.05:.1f} {cy - r * 0.72:.1f}" stroke="#FFFFFF" stroke-width="{max(1.2, r * 0.18):.1f}" stroke-linecap="round" fill="none" opacity="0.9"/>')
    if glint and r >= 7:
        s.append(star(cx + r * 0.35, cy - r * 0.45, r * 0.55))
    return "".join(s)

def mirror(svg):
    return f'<g transform="translate(240 0) scale(-1 1)">{svg}</g>'

def beads(points, step=11.0, r=2.1):
    """Milgrain: small gold beads along a closed polygon."""
    out = []
    pts = points + [points[0]]
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        n = max(1, int(math.hypot(x2 - x1, y2 - y1) / step))
        for i in range(n):
            t = i / n
            x, y = x1 + (x2 - x1) * t, y1 + (y2 - y1) * t
            out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r + 0.9}" fill="{INK}" opacity="0.55"/><circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="url(#gold)"/><circle cx="{x - 0.6:.1f}" cy="{y - 0.7:.1f}" r="{r * 0.4:.1f}" fill="#FFF8E0"/>')
    return "".join(out)

GEM_PTS = [(120, 26), (184, 118), (200, 172), (180, 228), (120, 262), (60, 228), (40, 172), (56, 118)]
GEM = "M" + " L".join(f"{x} {y}" for x, y in GEM_PTS) + " Z"

def head():
    s = []
    claw = "M188 148 Q216 158 228 198 Q232 222 222 240 Q214 216 196 206 Q206 190 188 148 Z"
    c = metal(claw, "url(#goldx)", 12) + \
        '<path d="M196 164 Q214 180 220 214" stroke="#7A4A0E" stroke-width="1.6" fill="none" opacity="0.7"/>' + \
        '<path d="M200 168 Q212 182 216 204" stroke="#FFF6D8" stroke-width="1.2" fill="none" opacity="0.6"/>' + \
        gem(221, 233, 5.5, 2.5, glint=False)
    s += [c, mirror(c)]
    cup = "M54 244 Q84 282 120 284 Q156 282 186 244 L198 258 Q182 308 120 314 Q58 308 42 258 Z"
    s.append(metal(cup, "url(#gold)", 14, 5, 2.6))
    # Engraved scrolls on the cup.
    s.append('<path d="M66 270 Q78 290 98 292 M174 270 Q162 290 142 292" stroke="#7A4A0E" stroke-width="2" fill="none" opacity="0.75" stroke-linecap="round"/>')
    s.append('<path d="M74 284 q6 6 14 4 M166 284 q-6 6 -14 4" stroke="#7A4A0E" stroke-width="1.6" fill="none" opacity="0.6" stroke-linecap="round"/>')
    s.append('<path d="M64 266 Q80 286 104 289" stroke="#FFF6D8" stroke-width="1.2" fill="none" opacity="0.55"/>')
    s.append(gem(56, 262, 7, 3) + gem(184, 262, 7, 3) + gem(120, 299, 7.5, 3.2))
    # The gem in a thick bevelled bezel with milgrain.
    s.append(f'<path d="{GEM}" fill="{INK}" stroke="{INK}" stroke-width="26" stroke-linejoin="round"/>')
    s.append(f'<path d="{GEM}" fill="none" stroke="url(#gold)" stroke-width="16" stroke-linejoin="round"/>')
    s.append(f'<path d="{GEM}" fill="none" stroke="#5A3204" stroke-width="3" stroke-linejoin="round" opacity="0.6"/>')
    for d, f in [("M120 26 L56 118 L88 166 L120 104 Z", "#FF5470"), ("M120 26 L120 104 L152 166 L184 118 Z", "#B4102E"),
                 ("M56 118 L40 172 L88 166 Z", "#E8203F"), ("M184 118 L152 166 L200 172 Z", "#7A061D"),
                 ("M40 172 L60 228 L88 166 Z", "#B4102E"), ("M200 172 L152 166 L180 228 Z", "#3E010D"),
                 ("M60 228 L120 262 L120 222 L88 166 Z", "#7A061D"), ("M180 228 L152 166 L120 222 L120 262 Z", "#3E010D"),
                 ("M120 104 L152 166 L120 222 L88 166 Z", "#E8203F")]:
        s.append(f'<path d="{d}" fill="{f}"/>')
    # Step facets inside the table, the fire glow and a sheen.
    s.append('<path d="M120 122 L142 166 L120 206 L98 166 Z" fill="#FF3D5C" opacity="0.8"/>')
    s.append('<path d="M120 140 L132 166 L120 188 L108 166 Z" fill="#FF8296" opacity="0.7"/>')
    s.append(f'<path d="{GEM}" fill="url(#fire)"/>')
    s.append(f'<path d="{GEM}" fill="url(#sheen)"/>')
    s.append('<path d="M120 26 L120 104 M56 118 L88 166 M184 118 L152 166 M40 172 L88 166 M200 172 L152 166 M60 228 L88 166 M180 228 L152 166 M120 262 L120 222 M120 104 L152 166 L120 222 L88 166 Z" stroke="#FFB3C0" stroke-width="1.6" stroke-opacity="0.55" fill="none" stroke-linejoin="round"/>')
    s.append('<path d="M98 94 Q108 70 117 50" stroke="#FFFFFF" stroke-width="5.5" stroke-linecap="round" fill="none" opacity="0.92"/>')
    s.append('<path d="M94 122 Q97 113 101 107" stroke="#FFFFFF" stroke-width="3.5" stroke-linecap="round" fill="none" opacity="0.7"/>')
    s.append(star(150, 92, 11) + star(78, 196, 6, 0.75))
    # Bezel: the gold rim with a lit inner edge, then the beads.
    s.append(f'<path d="{GEM}" fill="none" stroke="url(#goldd)" stroke-width="9" stroke-linejoin="round"/>')
    s.append(f'<path d="{GEM}" fill="none" stroke="#FFF6D8" stroke-width="1.4" stroke-opacity="0.8" stroke-linejoin="round" transform="translate(0.8 0.8)"/>')
    s.append(beads(GEM_PTS, 12.5, 2.0))
    # Crown cap with a little gem.
    s.append(metal("M120 4 L142 40 L131 51 L120 39 L109 51 L98 40 Z", "url(#gold)", 12, 3.5, 1.8))
    s.append(gem(120, 26, 4, 2, glint=False))
    return "".join(s)

# --- A: Royal Scepter ------------------------------------------------------
def scepter():
    s = []
    # Tail: a fan of three gold feathers.
    side = "M112 436 Q84 444 60 476 Q54 494 68 502 Q86 478 116 470 Z"
    f = metal(side, "url(#goldd)", 12) + \
        '<path d="M106 446 Q84 458 68 488 M100 452 L86 446 M94 460 L80 456 M88 468 L74 466" stroke="#7A4A0E" stroke-width="1.6" fill="none" opacity="0.75" stroke-linecap="round"/>' + \
        gem(74, 488, 5.5, 2.5, glint=False)
    s += [f, mirror(f)]
    mid = "M102 436 H138 L134 486 L120 508 L106 486 Z"
    s.append(metal(mid, "url(#goldx)", 12))
    s.append('<path d="M120 470 V500 M112 476 L120 484 L128 476 M112 488 L120 496 L128 488" stroke="#7A4A0E" stroke-width="1.6" fill="none" opacity="0.7" stroke-linecap="round"/>')
    s.append(gem(120, 454, 12, 4))
    # Shaft: 56 px gold with a step-cut ruby baguette channel.
    shaft = "M92 300 H148 V434 H92 Z"
    s.append(metal(shaft, "url(#goldx)", 12, 4, 2))
    s.append('<path d="M96 322 V410 M144 322 V410" stroke="#7A4A0E" stroke-width="1.2" opacity="0.6"/>')
    ch = "M102 318 H138 V416 H102 Z"
    s.append(f'<path d="{ch}" fill="{INK}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    s.append('<path d="M102 318 L110 328 V406 L102 416 Z" fill="#E8203F"/>')
    s.append('<path d="M138 318 L130 328 V406 L138 416 Z" fill="#4A0210"/>')
    s.append('<path d="M102 318 H138 L130 328 H110 Z" fill="#FF8FA0"/>')
    s.append('<path d="M102 416 H138 L130 406 H110 Z" fill="#7A061D"/>')
    s.append('<path d="M110 328 H130 V406 H110 Z" fill="#C8102E"/>')
    s.append('<path d="M110 328 L116 336 V398 L110 406 Z" fill="#FF3D5C" opacity="0.85"/>')
    s.append('<path d="M130 328 L124 336 V398 L130 406 Z" fill="#7A061D" opacity="0.85"/>')
    s.append('<path d="M116 336 H124 V398 H116 Z" fill="#E8203F"/>')
    s.append('<path d="M102 318 L110 328 M138 318 L130 328 M102 416 L110 406 M138 416 L130 406 M110 328 L116 336 M130 328 L124 336 M110 406 L116 398 M130 406 L124 398" stroke="#FFB3C0" stroke-width="1" stroke-opacity="0.55"/>')
    s.append('<path d="M106 330 V396" stroke="#FFE0E5" stroke-width="2.5" stroke-linecap="round" opacity="0.8"/>')
    s.append(star(118, 344, 7))
    s.append(f'<path d="{ch}" fill="none" stroke="url(#gold)" stroke-width="3"/>')
    # Collars.
    for y in (302, 426):
        s.append(metal(f"M80 {y - 9} H160 V{y + 9} H80 Z", "url(#goldx)", 8, 3, 1.6))
        s.append(f'<path d="M86 {y} H106 M134 {y} H154" stroke="#7A4A0E" stroke-width="1.4" opacity="0.6"/>')
        s.append(gem(120, y, 5.5, 2.5, glint=False))
    return "".join(s)

# --- B: Crimson Crystal -----------------------------------------------------
def crystal():
    s = []
    wing = "M118 428 Q94 436 72 456 Q56 474 50 506 Q72 488 96 484 Q108 482 120 494 Z"
    w = metal(wing, "url(#goldd)", 12) + \
        '<path d="M112 440 Q88 454 68 488" stroke="#7A4A0E" stroke-width="1.8" fill="none" opacity="0.75"/>' + \
        '<path d="M108 456 q-12 6 -18 16 q8 -2 12 -8" stroke="#7A4A0E" stroke-width="1.5" fill="none" opacity="0.65" stroke-linecap="round"/>' + \
        gem(60, 494, 5.5, 2.5, glint=False)
    s += [w, mirror(w)]
    s.append(gem(120, 458, 15, 5))
    s.append(metal("M120 484 L131 497 L120 510 L109 497 Z", "url(#gold)", 8, 2.5, 1.2))
    hexp = "M120 300 L146 316 V420 L120 438 L94 420 V316 Z"
    s.append(f'<path d="{hexp}" fill="{INK}" stroke="{INK}" stroke-width="14" stroke-linejoin="round"/>')
    s.append('<path d="M120 300 L94 316 V420 L120 438 Z" fill="#E8203F"/>')
    s.append('<path d="M120 300 L146 316 V420 L120 438 Z" fill="#6A0418"/>')
    s.append('<path d="M107 311 L120 303 L133 311 V425 L120 434 L107 425 Z" fill="#B4102E"/>')
    s.append('<path d="M107 311 L120 303 V434 L107 425 Z" fill="#FF5470" opacity="0.85"/>')
    s.append('<path d="M113 318 L120 313 V424 L113 419 Z" fill="#FF8FA0" opacity="0.6"/>')
    s.append('<path d="M120 304 V432 M107 312 V424 M133 312 V424" stroke="#FFB3C0" stroke-width="1.2" stroke-opacity="0.5"/>')
    s.append('<path d="M100 326 V408" stroke="#FFE0E5" stroke-width="3" stroke-linecap="round" opacity="0.8"/>')
    s.append(star(114, 360, 8))
    s.append(f'<path d="{hexp}" fill="none" stroke="url(#goldd)" stroke-width="4.5" stroke-linejoin="round"/>')
    for y in (342, 400):
        band = f"M88 {y - 8} Q120 {y - 15} 152 {y - 8} V{y + 7} Q120 {y} 88 {y + 7} Z"
        s.append(metal(band, "url(#goldx)", 8, 3, 1.5))
        s.append(f'<path d="M92 {y} Q120 {y - 6} 148 {y}" stroke="#7A4A0E" stroke-width="1.2" fill="none" opacity="0.6"/>')
        s.append(gem(120, y - 4, 5, 2.5, glint=False))
    s.append(metal("M84 302 H156 L148 318 H92 Z", "url(#gold)", 8, 3, 1.5))
    return "".join(s)

def svg(body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="240" height="512" viewBox="0 0 240 512"><defs>{BASE_DEFS}{"".join(_defs)}</defs>{body}</svg>')

if __name__ == "__main__":
    # python3 art_sources/ruby/make_premium.py <folder>: both options;
    # the game uses Royal Scepter (assets/arrow_skins/ruby_scepter*.svg).
    for name, part in (("ruby_scepter_v2", scepter), ("ruby_crystal_v2", crystal)):
        _defs.clear(); _clip[0] = 0
        body = part() + head()
        open(f"{OUT}/{name}.svg", "w").write(svg(body))
    print("ok")


def steel(svg_text):
    """The locked look: every colour turned into blue-grey steel by its
    brightness (as ruby_lance_locked.svg was)."""
    import re
    dark, light = (0x2A, 0x2C, 0x33), (0xD6, 0xDD, 0xF2)
    def swap(m):
        h = m.group(1)
        if len(h) == 3:
            h = "".join(c * 2 for c in h)
        r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
        lum = (0.3 * r + 0.59 * g + 0.11 * b) ** 0.85
        return "#" + "".join(f"{round(d + (l - d) * lum):02X}" for d, l in zip(dark, light))
    return re.sub(r"#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{3})\b", swap, svg_text)
