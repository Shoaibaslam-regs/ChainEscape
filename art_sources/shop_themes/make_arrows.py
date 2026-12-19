"""Board art for the Shop: cuts each Shop theme's arrow out of its Figma card
art (assets/shop/theme_*.svg), pointing up like the other arrow skins, with a
cooled-down picture for locked arrows, and the Royal Name Plate without its
end scrolls for Profile (the flag sits beside it).

Run: python3 art_sources/shop_themes/make_arrows.py, then import."""

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SHOP = ROOT / "assets" / "shop"
SKINS = ROOT / "assets" / "arrow_skins"

# theme file: (group holding the upward arrow, art box, locked recolouring)
EMBER_LOCKED = {"#6A5A55": "#A79C98", "#3A2E2C": "#756A67", "#241A19": "#564C4A", "#120B0A": "#332C2B",
                "#4A3C38": "#8A7F7B", "#2C211F": "#645957", "#1E1514": "#463D3B", "#100908": "#2E2726",
                "#FFD27A": "#CFC6C2", "#FF6A1F": "#8A7F7B"}
ARROWS = {
    "ember_forge": ("ember_arrow", "Arrow &#194;&#183; up", (40.2, 36.0, 19.2, 27.6), EMBER_LOCKED),
    "moonlit": ("moonlit_arrow", "Group_4", (17.0, 83.2, 22.0, 29.6),
                {"white": "#A9B7E4", "#C9D3EE": "#6A7BB8", "#7D8CB8": "#46558C"}),
    "coral_reef": ("coral_arrow", "Group_4", (17.0, 83.2, 22.0, 29.6),
                   {"white": "#9CC7C4", "#FFD3C2": "#9CC7C4", "#FF8C69": "#4F8583", "#D9523A": "#1F4A4D", "#5A1A10": "#0B2B30"}),
}


def group(svg, name):
    start = svg.index('<g id="%s"' % name)
    depth = 0
    for tag in re.finditer(r"<g\b|</g>", svg[start:]):
        depth += 1 if tag.group(0) == "<g" else -1
        if depth == 0:
            return svg[start:start + tag.end()]
    raise ValueError(name)


def without(svg, name):
    return svg.replace(group(svg, name), "")


def defs(svg, body):
    found = dict.fromkeys(re.findall(r"url\(#([^)]+)\)", body))
    return "\n".join(re.search(r'<(\w+) id="%s".*?</\1>' % re.escape(i), svg, re.S).group(0) for i in found)


def picture(svg, body, box):
    x, y, w, h = box
    scale = 512 / h
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="512" viewBox="%g %g %g %g" fill="none">\n%s\n<defs>\n%s\n</defs>\n</svg>\n'
            % (round(w * scale), x, y, w, h, body, defs(svg, body)))


for theme, (out, name, box, cold) in ARROWS.items():
    svg = (SHOP / ("theme_%s.svg" % theme)).read_text()
    arrow = group(svg, name)
    art = picture(svg, arrow, box)
    (SKINS / (out + ".svg")).write_text(art)
    locked = arrow
    if theme == "ember_forge":
        # Locked: the cracks are out and the embers gone.
        locked = without(without(locked, "Molten cracks_4"), "Embers_4")
        paths = re.findall(r"<path[^>]*/>", locked)
        for path in paths:
            if 'fill="#FF6A1F"' in path or "paint58" in path or 'fill="#FFF3B0"' in path or 'fill="#FFB02E"' in path:
                locked = locked.replace(path, "")
    art = picture(svg, locked, box)
    art = re.sub("|".join(re.escape(k) + r'(?=")' for k in cold), lambda m: cold[m.group(0)], art)
    (SKINS / (out + "_locked.svg")).write_text(art)

plate = (SHOP / "royal_plate.svg").read_text()
for name in ["Left scroll", "Right scroll", "Left sapphire", "Right sapphire"]:
    plate = without(plate, name)
(SHOP / "royal_plate_bare.svg").write_text(plate)
