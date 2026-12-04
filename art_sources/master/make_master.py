"""Writes the master arrow (free and locked), pointing up, and its twist icon.
Run from the project folder: python3 art_sources/master/make_master.py"""

FREE = dict(g0="#FFF7D6", g1="#F2BE4E", g2="#9A6414", ink="#2B1503",
            v0="#F3DEFF", v1="#C58BFF", v2="#8E3FF0", v3="#5A17B8", v4="#2E0870",
            d0="#FFFFFF", d1="#D5F3FF", d2="#8FD4FA", d3="#4D9FE0",
            ruby="#FF4F7B", ruby2="#9C1038")
LOCKED = dict(g0="#E9E4F2", g1="#AFA6C6", g2="#665C82", ink="#231C36",
              v0="#CFC6E2", v1="#A096BE", v2="#7B6F9E", v3="#594E7C", v4="#393054",
              d0="#E6E6F0", d1="#C3C6D8", d2="#9BA1BA", d3="#737A97",
              ruby="#9C8FB4", ruby2="#594E7C")
W, H = 300, 416


def mix(a, b, t):
    pairs = zip(bytes.fromhex(a[1:]), bytes.fromhex(b[1:]))
    return "#" + "".join("%02X" % round(x + (y - x) * t) for x, y in pairs)


# Still clearly royal while locked: a little of its colour shows through.
LOCKED = {name: mix(LOCKED[name], FREE[name], 0.38) for name in FREE}


def both(shape):
    """A right-side shape and its mirror image."""
    return shape + f'<g transform="translate({W} 0) scale(-1 1)">{shape}</g>'


def defs(c):
    return f'''<defs>
<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{c['g0']}"/><stop offset="0.45" stop-color="{c['g1']}"/><stop offset="1" stop-color="{c['g2']}"/></linearGradient>
<linearGradient id="goldx" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{c['g2']}"/><stop offset="0.3" stop-color="{c['g0']}"/><stop offset="0.6" stop-color="{c['g1']}"/><stop offset="1" stop-color="{c['g2']}"/></linearGradient>
<linearGradient id="shaft" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{c['v4']}"/><stop offset="0.3" stop-color="{c['v1']}"/><stop offset="0.55" stop-color="{c['v2']}"/><stop offset="1" stop-color="{c['v4']}"/></linearGradient>
<linearGradient id="wing" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{c['v1']}"/><stop offset="0.5" stop-color="{c['v2']}"/><stop offset="1" stop-color="{c['v4']}"/></linearGradient>
</defs>'''


def art(c):
    ink = c["ink"]
    # Arrow feathers: two sharp enamel vanes a side, gold-edged.
    vane = "M166 268 L212 318 V372 L166 328 Z"
    tip = "M166 326 L204 366 V408 L166 376 Z"
    wings = both("".join(
        f'<path d="{d}" fill="{ink}" stroke="{ink}" stroke-width="16" stroke-linejoin="round"/>' for d in (tip, vane)) + "".join(
        f'<path d="{d}" fill="url(#wing)" stroke="url(#gold)" stroke-width="8" stroke-linejoin="round"/>' for d in (tip, vane)))
    shaft = (f'<path d="M124 190 H176 L172 380 L150 406 L128 380 Z" fill="{ink}" stroke="{ink}" stroke-width="16" stroke-linejoin="round"/>'
             f'<path d="M124 190 H176 L172 380 L150 406 L128 380 Z" fill="url(#shaft)" stroke="url(#gold)" stroke-width="8" stroke-linejoin="round"/>'
             f'<path d="M150 262 L160 282 L150 302 L140 282 Z M150 314 L158 331 L150 348 L142 331 Z" fill="{c["d1"]}" stroke="url(#gold)" stroke-width="4" stroke-linejoin="round"/>')
    # The head: cut amethyst in a gold frame with swept barbs.
    frame = "M150 8 L268 214 L198 180 L182 204 H118 L102 180 L32 214 Z"
    head = (f'<path d="{frame}" fill="{ink}" stroke="{ink}" stroke-width="16" stroke-linejoin="round"/>'
            f'<path d="{frame}" fill="url(#gold)" stroke="url(#gold)" stroke-width="7" stroke-linejoin="round"/>'
            f'<path d="M150 36 L238 188 L194 164 L174 190 H126 L106 164 L62 188 Z" fill="{c["v4"]}"/>'
            f'<path d="M150 36 L62 188 L108 130 Z" fill="{c["v1"]}"/>'
            f'<path d="M150 36 L108 130 L150 96 Z" fill="{c["v0"]}"/>'
            f'<path d="M150 36 L150 96 L192 130 Z" fill="{c["v2"]}"/>'
            f'<path d="M150 36 L192 130 L238 188 Z" fill="{c["v3"]}"/>'
            f'<path d="M62 188 L108 130 L106 164 Z" fill="{c["v3"]}"/>'
            f'<path d="M238 188 L192 130 L194 164 Z" fill="{c["v2"]}"/>'
            f'<path d="M108 130 L150 190 H126 L106 164 Z" fill="{c["v2"]}"/>'
            f'<path d="M192 130 L150 190 H174 L194 164 Z" fill="{c["v3"]}"/>')
    # The diamond heart in its gold setting.
    diamond = (f'<path d="M150 82 L196 130 L150 184 L104 130 Z" fill="url(#gold)" stroke="{ink}" stroke-width="5" stroke-linejoin="round"/>'
               f'<path d="M150 96 L183 130 L150 170 L117 130 Z" fill="{c["d2"]}"/>'
               f'<path d="M150 96 L117 130 H140 Z" fill="{c["d0"]}"/><path d="M150 96 L140 130 H160 Z" fill="{c["d1"]}"/>'
               f'<path d="M150 96 L160 130 H183 Z" fill="{c["d2"]}"/><path d="M117 130 H140 L150 170 Z" fill="{c["d1"]}"/>'
               f'<path d="M140 130 H160 L150 170 Z" fill="{c["d0"]}"/><path d="M160 130 H183 L150 170 Z" fill="{c["d3"]}"/>')
    # The jewelled collar.
    crown = (f'<path d="M108 206 H192 L184 246 L150 258 L116 246 Z" fill="url(#goldx)" stroke="{ink}" stroke-width="6" stroke-linejoin="round"/>'
             f'<circle cx="150" cy="229" r="14" fill="{c["ruby"]}" stroke="{c["ruby2"]}" stroke-width="4"/><circle cx="146" cy="224" r="4.4" fill="#FFFFFF" fill-opacity="0.9"/>')
    return wings + shaft + head + diamond + crown


def save(path, c):
    with open(path, "w") as out:
        out.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W * 1.5:.0f}" height="{H * 1.5:.0f}" viewBox="-9 -10 318 441">{defs(c)}{art(c)}</svg>\n')


save("assets/arrow_skins/master_arrow.svg", FREE)
save("assets/arrow_skins/master_arrow_locked.svg", LOCKED)
