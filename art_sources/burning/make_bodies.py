"""Writes the Burning Arrow body in its heat stages (assets/burning/body_*.svg).

Same art as the Figma component "BURNING ARROW / Arrow body" (page BURNING
ARROW): a charred shaft with magma cracks, gold bands, a molten broadhead
and flame fletching, in a 256 tile pointing right (arrow spans x 44..216).
"""
from pathlib import Path

HEATS = {
    "ignition": dict(vein=0.35, head=("#F4B064", "#C9572A", "#6E2414"), tip="#FFD49A"),
    "burning": dict(vein=0.78, head=("#FFD27A", "#F2702C", "#8E2E12"), tip="#FFF0C0"),
    "critical": dict(vein=0.95, head=("#FFE28E", "#FF7A2E", "#A33414"), tip="#FFF8DA"),
    "escape": dict(vein=0.9, head=("#FFF3B8", "#FFC04A", "#B5701A"), tip="#FFFFFF"),
}


def svg(h: dict) -> str:
    head = h["head"]
    return f'''<svg width="256" height="256" viewBox="0 0 256 256" fill="none" xmlns="http://www.w3.org/2000/svg">
<defs>
<linearGradient id="fl" x1="44" y1="0" x2="100" y2="0" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFB347"/><stop offset="0.55" stop-color="#F0582A"/><stop offset="1" stop-color="#9C2414"/></linearGradient>
<linearGradient id="sh" x1="0" y1="108" x2="0" y2="148" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#55433E"/><stop offset="0.4" stop-color="#2E2220"/><stop offset="1" stop-color="#140D0E"/></linearGradient>
<linearGradient id="hd" x1="214" y1="100" x2="140" y2="160" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="{head[0]}"/><stop offset="0.5" stop-color="{head[1]}"/><stop offset="1" stop-color="{head[2]}"/></linearGradient>
<linearGradient id="bd" x1="0" y1="104" x2="0" y2="152" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFE7A3"/><stop offset="1" stop-color="#A8701C"/></linearGradient>
</defs>
<path d="M98 112 C84 106 68 90 48 80 C58 98 62 108 56 116 C70 116 86 116 98 118 Z" fill="url(#fl)" stroke="#1A0A06" stroke-width="3.5" stroke-linejoin="round"/>
<path d="M98 144 C84 150 68 166 48 176 C58 158 62 148 56 140 C70 140 86 140 98 138 Z" fill="url(#fl)" stroke="#1A0A06" stroke-width="3.5" stroke-linejoin="round"/>
<path d="M102 128 C86 121 68 121 44 128 C68 135 86 135 102 128 Z" fill="#FFC870" stroke="#1A0A06" stroke-width="3" stroke-linejoin="round"/>
<rect x="78" y="108" width="80" height="40" rx="12" fill="url(#sh)" stroke="#1A0A06" stroke-width="3.5"/>
<path d="M86 115 H150" stroke="#9A8580" stroke-opacity="0.55" stroke-width="2.5" stroke-linecap="round"/>
<path d="M88 134 L98 124 L106 135 L116 122 L124 134 L132 124" stroke="#FF8A2E" stroke-opacity="{h['vein']}" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M88 134 L98 124 L106 135 L116 122 L124 134 L132 124" stroke="#FFE0A0" stroke-opacity="{h['vein'] * 0.75:.2f}" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="134" y="103" width="8" height="50" rx="3" fill="url(#bd)" stroke="#1A0A06" stroke-width="2.5"/>
<rect x="146" y="103" width="8" height="50" rx="3" fill="url(#bd)" stroke="#1A0A06" stroke-width="2.5"/>
<path d="M216 128 L154 76 L162 110 L152 112 L152 144 L162 146 L154 180 Z" fill="url(#hd)" stroke="#1A0A06" stroke-width="4" stroke-linejoin="round"/>
<path d="M207 127 L159 87 L167 114 L188 123 Z" fill="{h['tip']}" fill-opacity="0.75"/>
<path d="M168 141 L200 131" stroke="#5A1A0C" stroke-opacity="0.45" stroke-width="2.5" stroke-linecap="round"/>
<circle cx="172" cy="128" r="4.2" fill="{h['tip']}" stroke="#5A1A0C" stroke-opacity="0.4" stroke-width="1"/>
</svg>
'''


if __name__ == "__main__":
    out = Path(__file__).resolve().parents[2] / "assets" / "burning"
    for name, heat in HEATS.items():
        (out / f"body_{name}.svg").write_text(svg(heat))
        print("wrote", name)
