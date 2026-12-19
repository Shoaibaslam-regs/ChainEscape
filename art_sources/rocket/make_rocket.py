"""Writes the Black theme's rocket (free and locked) as SVG, pointing up.
Run from the project folder: python3 art_sources/rocket/make_rocket.py"""

FREE = dict(
    g0="#FFF3C4", g1="#EDB84C", g2="#8A5A14", ink="#2A1A05",
    h0="#05050A", h1="#5B5F7C", h2="#15151F", h3="#2B2740", h4="#08080D",
    f=["#FFFFFF", "#A9B2D6", "#3D4064", "#12121E", "#7A63D8", "#24203C"],
    r0="#FFFFFF", r1="#D7A6FF", r2="#8A35F0", r3="#2C0A66",
    inlay="#A868FF", glow="#FFB347", spark="#FFFFFF")
LOCKED = dict(
    g0="#DCD3FF", g1="#9685E6", g2="#4A3A9A", ink="#1D1547",
    h0="#33277A", h1="#8D7FE0", h2="#4B3DA0", h3="#5B4CB8", h4="#2C216B",
    f=["#C4B9FF", "#8E80E2", "#6253C0", "#3B2E8C", "#7666D2", "#4A3CA0"],
    r0="#8E80E2", r1="#5B4CB8", r2="#3B2E8C", r3="#241A5E",
    inlay="#8E80E2", glow="#4A3CA0", spark="#C4B9FF")


## The diamond nose's size (1: as first drawn, wider than the body).
NOSE_SCALE = 0.8


def both(shape):
    """A right-side shape and its mirror image."""
    return shape + f'<g transform="translate(260 0) scale(-1 1)">{shape}</g>'


def rocket(c):
    f = c["f"]
    defs = f'''<defs>
<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{c['g0']}"/><stop offset="0.45" stop-color="{c['g1']}"/><stop offset="1" stop-color="{c['g2']}"/></linearGradient>
<linearGradient id="goldx" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{c['g2']}"/><stop offset="0.3" stop-color="{c['g0']}"/><stop offset="0.6" stop-color="{c['g1']}"/><stop offset="1" stop-color="{c['g2']}"/></linearGradient>
<linearGradient id="hull" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{c['h0']}"/><stop offset="0.24" stop-color="{c['h1']}"/><stop offset="0.42" stop-color="{c['h2']}"/><stop offset="0.78" stop-color="{c['h3']}"/><stop offset="1" stop-color="{c['h4']}"/></linearGradient>
<linearGradient id="fin" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{c['h1']}"/><stop offset="0.5" stop-color="{c['h2']}"/><stop offset="1" stop-color="{c['h0']}"/></linearGradient>
<radialGradient id="core" cx="0.42" cy="0.36" r="0.7"><stop offset="0" stop-color="{c['r0']}"/><stop offset="0.3" stop-color="{c['r1']}"/><stop offset="0.65" stop-color="{c['r2']}"/><stop offset="1" stop-color="{c['r3']}"/></radialGradient>
</defs>'''
    # Swept fins, with a lit inlay.
    fins = both(f'<path d="M166 280 C186 304 202 344 208 414 L201 438 C192 418 180 406 160 400 Z" fill="url(#fin)" stroke="url(#gold)" stroke-width="9" stroke-linejoin="round"/>'
                f'<path d="M184 326 C191 344 195 364 197 394" fill="none" stroke="{c["inlay"]}" stroke-width="6" stroke-linecap="round"/>')
    # The engine bell.
    bell = (f'<path d="M108 392 H152 L164 440 H96 Z" fill="url(#goldx)" stroke="{c["ink"]}" stroke-width="4" stroke-linejoin="round"/>'
            f'<ellipse cx="130" cy="440" rx="31" ry="8" fill="{c["glow"]}"/>'
            f'<path d="M104 414 H156" stroke="{c["ink"]}" stroke-width="4"/>')
    # Slim boosters against the hull.
    boosters = both(f'<path d="M166 250 C176 262 182 280 182 300 V384 L176 404 H160 V250 Z" fill="url(#hull)" stroke="url(#gold)" stroke-width="5" stroke-linejoin="round"/>')
    hull = (f'<path d="M96 160 C88 226 88 320 100 398 H160 C172 320 172 226 164 160 Z" fill="url(#hull)" stroke="url(#gold)" stroke-width="8" stroke-linejoin="round"/>'
            # gold chevrons and a seam
            f'<path d="M99 336 L130 312 L161 336" fill="none" stroke="url(#gold)" stroke-width="9" stroke-linejoin="round"/>'
            f'<path d="M102 366 L130 344 L158 366" fill="none" stroke="url(#gold)" stroke-width="7" stroke-linejoin="round"/>')
    # The reactor window: an amethyst in a gold ring.
    up = 168 * (1 - NOSE_SCALE) * 0.5
    window = (f'<g transform="translate(0 {-up:g})"><circle cx="130" cy="230" r="31" fill="{c["ink"]}"/>'
              f'<circle cx="130" cy="230" r="27" fill="url(#core)" stroke="url(#gold)" stroke-width="9"/>'
              f'<ellipse cx="121" cy="220" rx="8" ry="5" fill="{c["spark"]}" fill-opacity="0.85"/></g>')
    # The black diamond nose: cut facets, light from the upper left.
    nose = (f'<path d="M130 10 L216 140 L166 178 H94 L44 140 Z" fill="{f[3]}" stroke="url(#gold)" stroke-width="15" stroke-linejoin="round"/>'
            f'<path d="M130 14 L50 138 L102 122 Z" fill="{f[1]}"/>'
            f'<path d="M130 14 L102 122 L130 130 Z" fill="{f[0]}"/>'
            f'<path d="M130 14 L130 130 L158 122 Z" fill="{f[2]}"/>'
            f'<path d="M130 14 L158 122 L210 138 Z" fill="{f[4]}"/>'
            f'<path d="M50 138 L102 122 L96 174 Z" fill="{f[2]}"/>'
            f'<path d="M102 122 L130 130 L130 174 H96 Z" fill="{f[5]}"/>'
            f'<path d="M130 130 L158 122 L164 174 H130 Z" fill="{f[3]}"/>'
            f'<path d="M158 122 L210 138 L164 174 Z" fill="{f[1]}" fill-opacity="0.55"/>')
    # The nose at NOSE_SCALE about its tip (a shorter head, same length).
    nose = f'<g transform="translate(130 10) scale({NOSE_SCALE}) translate(-130 -10)">{nose}</g>'
    # The collar sits under the nose's base.
    lift = 168 * (1 - NOSE_SCALE)
    collar = (f'<g transform="translate(0 {-lift:g})"><path d="M94 172 H166 L162 194 H98 Z" fill="url(#goldx)" stroke="{c["ink"]}" stroke-width="3" stroke-linejoin="round"/></g>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="260" height="416" viewBox="0 0 260 416">'
            f'{defs}<g transform="translate(0 -44)">{fins}{bell}{boosters}{hull}</g>{window}{nose}{collar}</svg>\n')


open("assets/arrow_skins/rocket_arrow.svg", "w").write(rocket(FREE))
open("assets/arrow_skins/rocket_arrow_locked.svg", "w").write(rocket(LOCKED))
