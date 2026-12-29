#!/usr/bin/env python3
"""A unique first window (proposal 2026-12-29): "the escape".

The game's gold arrow sits threaded through a navy chain link. The link
strains (a small wobble), snaps in two, sparks fly, and the arrow darts
free to the centre leaving two speed streaks; then CHAIN ESCAPE rises with
a gold rule and ENCODING STREAM. About one second, all inside the Android
splash icon area (288 dp, only a centred circle of 192 dp shows).

The design is data: shapes (paths in groups) and animators, the same ones an
AnimatedVectorDrawable plays. preview(t) gives an SVG of any moment, so the
preview video is exactly what the phone will play.

  python3 escape_design.py preview OUT_DIR   frames for the preview video
"""
import math, sys
from pathlib import Path

NAVY = "#1B2440"
STEEL = "#2E3B63"
GOLD = "#C98A12"
GOLD_LIGHT = "#E9B14C"
CREAM = "#FFFEFA"
CX, EY = 144.0, 106.0          # the emblem's centre
LINK_X = 114.0                 # where the arrow is threaded at the start
SHIFT = 24.0                   # how far the arrow darts to the centre


def stadium_half(cx, cy, r, half, side):
    """One side ("left"/"right") of a vertical link: top arc, side, bottom arc."""
    top, bot = cy - half, cy + half
    if side == "left":
        return (f"M{cx},{top - r} A{r},{r} 0 0 0 {cx - r},{top} L{cx - r},{bot} "
                f"A{r},{r} 0 0 0 {cx},{bot + r}")
    return (f"M{cx},{top - r} A{r},{r} 0 0 1 {cx + r},{top} L{cx + r},{bot} "
            f"A{r},{r} 0 0 1 {cx},{bot + r}")


def instance(weight):
    from fontTools.ttLib import TTFont
    from fontTools.varLib.instancer import instantiateVariableFont
    return instantiateVariableFont(TTFont("assets/fonts/Cairo-Variable.ttf"), {"wght": weight, "slnt": 0})


def text_path(font, text, size, baseline, tracking):
    """pathData of [text] centred on CX, its baseline at [baseline] (as make_anim.py)."""
    from fontTools.pens.svgPathPen import SVGPathPen
    from fontTools.pens.transformPen import TransformPen
    glyphs = font.getGlyphSet()
    cmap = font.getBestCmap()
    scale = size / font["head"].unitsPerEm
    names = [cmap[ord(c)] for c in text]
    width = sum(glyphs[n].width * scale for n in names) + tracking * (len(names) - 1)
    x = CX - width / 2
    parts = []
    for n in names:
        pen = SVGPathPen(glyphs)
        glyphs[n].draw(TransformPen(pen, (scale, 0, 0, -scale, x, baseline)))
        parts.append(pen.getCommands())
        x += glyphs[n].width * scale + tracking
    return " ".join(p for p in parts if p), width


# --- Shapes ----------------------------------------------------------------------
# Each group: name, transform (pivot, translate, rotate, scale), children.
# Each path: name, d, stroke/fill colour, width, start alpha, trims.

def shapes(title_d, small_d):
    ax0 = CX - 46                                    # arrow tail x (final)
    return [
        ("group", "emblem", dict(px=CX, py=EY, sx=0.86, sy=0.86), [
            # The link's back half (under the arrow).
            ("group", "half_l", dict(px=LINK_X, py=EY), [
                ("path", "link_l", stadium_half(LINK_X, EY, 13, 12, "left"),
                 dict(stroke=STEEL, width=7, alpha=0, cap="round")),
            ]),
            # Speed streaks behind the arrow (drawn and wiped as it darts).
            ("path", "streak_a", f"M{CX - 78},{EY - 9} L{CX - 52},{EY - 9}",
             dict(stroke=GOLD_LIGHT, width=3, alpha=1, cap="round", trim_end=0)),
            ("path", "streak_b", f"M{CX - 72},{EY + 9} L{CX - 50},{EY + 9}",
             dict(stroke=GOLD_LIGHT, width=3, alpha=1, cap="round", trim_end=0)),
            # The gold arrow.
            ("group", "arrow", dict(tx=-SHIFT), [
                ("path", "fletch", f"M{ax0 + 12},{EY} L{ax0},{EY - 12} M{ax0 + 12},{EY} L{ax0},{EY + 12}",
                 dict(stroke=GOLD_LIGHT, width=6, alpha=0, cap="round")),
                ("path", "shaft", f"M{ax0 + 4},{EY} L{CX + 22},{EY}",
                 dict(stroke=GOLD, width=9, alpha=0, cap="round")),
                ("path", "head", f"M{CX + 18},{EY - 17} L{CX + 46},{EY} L{CX + 18},{EY + 17} Z",
                 dict(fill=GOLD, alpha=0, stroke=GOLD, width=4, join="round")),
            ]),
            # The link's front half (over the arrow): threaded.
            ("group", "half_r", dict(px=LINK_X, py=EY), [
                ("path", "link_r", stadium_half(LINK_X, EY, 13, 12, "right"),
                 dict(stroke=NAVY, width=7, alpha=0, cap="round")),
            ]),
            # Sparks where it snaps.
            *[("path", f"spark{i}", _spark(i), dict(stroke=GOLD, width=3, alpha=1, cap="round", trim_end=0))
              for i in range(5)],
        ]),
        ("path", "rule_l", f"M{CX},172 L{CX - 30},172", dict(stroke=GOLD, width=2, alpha=1, cap="round", trim_end=0)),
        ("path", "rule_r", f"M{CX},172 L{CX + 30},172", dict(stroke=GOLD, width=2, alpha=1, cap="round", trim_end=0)),
        ("group", "top", dict(ty=6), [("path", "title", title_d, dict(fill=NAVY, alpha=0))]),
        ("group", "low", dict(ty=6), [("path", "small", small_d, dict(fill=GOLD, alpha=0))]),
    ]


SPARK_ANGLES = [-70, -20, 25, 160, 210]


def _spark(i):
    a = math.radians(SPARK_ANGLES[i])
    r0, r1 = 26, 38
    x, y = LINK_X, EY
    return (f"M{x + r0 * math.cos(a):.2f},{y + r0 * math.sin(a):.2f} "
            f"L{x + r1 * math.cos(a):.2f},{y + r1 * math.sin(a):.2f}")


# --- Animators (target, property, from, to, ms, offset, interpolator) ---------------
APPEAR = 200
A = []
A += [("emblem", "scaleX", 0.86, 1, 320, 0, "decelerate_cubic"), ("emblem", "scaleY", 0.86, 1, 320, 0, "decelerate_cubic")]
for p in ["link_l", "link_r", "fletch", "shaft"]:
    A.append((p, "strokeAlpha", 0, 1, APPEAR, 0, "linear"))
A += [("head", "fillAlpha", 0, 1, APPEAR, 0, "linear"), ("head", "strokeAlpha", 0, 1, APPEAR, 0, "linear")]
# The strain: the link wobbles on the arrow.
for half in ["half_l", "half_r"]:
    A += [(half, "rotation", 0, -9, 80, 240, "accelerate_decelerate"),
          (half, "rotation", -9, 7, 90, 320, "accelerate_decelerate"),
          (half, "rotation", 7, 0, 60, 410, "accelerate_decelerate")]
# The snap: the halves fly apart and fade.
BREAK = 470
A += [("half_l", "translateX", 0, -18, 300, BREAK, "decelerate_cubic"),
      ("half_l", "translateY", 0, 12, 300, BREAK, "decelerate_cubic"),
      ("half_l", "rotation", 0, -34, 300, BREAK, "decelerate_cubic"),
      ("link_l", "strokeAlpha", 1, 0, 240, BREAK + 60, "linear"),
      ("half_r", "translateX", 0, 18, 300, BREAK, "decelerate_cubic"),
      ("half_r", "translateY", 0, -12, 300, BREAK, "decelerate_cubic"),
      ("half_r", "rotation", 0, 34, 300, BREAK, "decelerate_cubic"),
      ("link_r", "strokeAlpha", 1, 0, 240, BREAK + 60, "linear")]
for i in range(5):
    A += [(f"spark{i}", "trimPathEnd", 0, 1, 120, BREAK, "decelerate_quad"),
          (f"spark{i}", "trimPathStart", 0, 1, 200, BREAK + 90, "accelerate_decelerate")]
# The escape: the arrow darts to the centre, streaks behind it.
A += [("arrow", "translateX", -SHIFT, 0, 320, BREAK + 20, "overshoot")]
for s, d in [("streak_a", 0), ("streak_b", 30)]:
    A += [(s, "trimPathEnd", 0, 1, 150, BREAK + 20 + d, "decelerate_quad"),
          (s, "trimPathStart", 0, 1, 220, BREAK + 150 + d, "accelerate_decelerate")]
# The words.
A += [("rule_l", "trimPathEnd", 0, 1, 280, 640, "decelerate_cubic"),
      ("rule_r", "trimPathEnd", 0, 1, 280, 640, "decelerate_cubic"),
      ("top", "translateY", 6, 0, 330, 620, "decelerate_cubic"),
      ("title", "fillAlpha", 0, 1, 330, 620, "linear"),
      ("low", "translateY", 6, 0, 300, 720, "decelerate_cubic"),
      ("small", "fillAlpha", 0, 1, 300, 720, "linear")]
LENGTH_MS = max(a[4] + a[5] for a in A)


def ease(kind, x):
    x = min(max(x, 0.0), 1.0)
    if kind == "linear":
        return x
    if kind == "decelerate_quad":
        return 1 - (1 - x) ** 2
    if kind == "decelerate_cubic":
        return 1 - (1 - x) ** 3
    if kind == "accelerate_decelerate":
        return math.cos((x + 1) * math.pi) / 2 + 0.5
    if kind == "overshoot":
        t = 2.0
        y = x - 1
        return y * y * ((t + 1) * y + t) + 1
    raise ValueError(kind)


PROP_KEY = {"translateX": "tx", "translateY": "ty", "rotation": "rot", "scaleX": "sx", "scaleY": "sy",
            "strokeAlpha": "salpha", "fillAlpha": "falpha", "trimPathStart": "trim_start", "trimPathEnd": "trim_end"}


def value_at(name, prop, start, ms):
    """The property's value at [ms]: the last animator that has started wins
    (like an AnimatorSet with no overlap per property)."""
    v = start
    for (n, p, f, to, dur, off, interp) in A:
        if n == name and p == prop and ms >= off:
            v = f + (to - f) * ease(interp, (ms - off) / dur)
    return v


def _length(d):
    # Straight-line paths only (streaks, sparks, rules).
    nums = [float(v) for v in d.replace("M", " ").replace("L", " ").replace(",", " ").split()]
    return math.dist(nums[0:2], nums[2:4])


def svg_node(node, ms):
    kind, name = node[0], node[1]
    if kind == "group":
        o = node[2]
        px, py = o.get("px", 0), o.get("py", 0)
        tx = value_at(name, "translateX", o.get("tx", 0), ms)
        ty = value_at(name, "translateY", o.get("ty", 0), ms)
        rot = value_at(name, "rotation", o.get("rot", 0), ms)
        sx = value_at(name, "scaleX", o.get("sx", 1), ms)
        sy = value_at(name, "scaleY", o.get("sy", 1), ms)
        # Android: translate(t + pivot) rotate scale translate(-pivot).
        tr = f"translate({tx + px:.3f},{ty + py:.3f}) rotate({rot:.3f}) scale({sx:.4f},{sy:.4f}) translate({-px},{-py})"
        return f'<g transform="{tr}">' + "".join(svg_node(c, ms) for c in node[3]) + "</g>"
    d, o = node[2], node[3]
    base = o.get("alpha", 1)
    sa = value_at(name, "strokeAlpha", base, ms)
    fa = value_at(name, "fillAlpha", base, ms)
    attrs = [f'd="{d}"']
    attrs.append(f'fill="{o["fill"]}" fill-opacity="{fa:.3f}"' if "fill" in o else 'fill="none"')
    if "stroke" in o:
        attrs.append(f'stroke="{o["stroke"]}" stroke-width="{o["width"]}" stroke-opacity="{sa:.3f}" '
                     f'stroke-linecap="{o.get("cap", "butt")}" stroke-linejoin="{o.get("join", "miter")}"')
    if "trim_end" in o:
        t0 = value_at(name, "trimPathStart", 0, ms)
        t1 = value_at(name, "trimPathEnd", o["trim_end"], ms)
        if t1 - t0 <= 0.001:
            return ""
        L = _length(d)
        attrs.append(f'stroke-dasharray="0 {t0 * L:.3f} {(t1 - t0) * L:.3f} {L * 2:.3f}"')
    return "<path " + " ".join(attrs) + "/>"


def words():
    title, _ = text_path(instance(800), "CHAIN ESCAPE", 24, 163, 1.2)
    small, _ = text_path(instance(600), "ENCODING STREAM", 9.5, 187, 2.6)
    return title, small


def icon_svg(ms, tree):
    return "".join(svg_node(n, ms) for n in tree)


def phone_frame(ms, tree, w=1080, h=2400, dp=2.625, logo_alpha=1.0):
    """The whole A05s window at [ms]: cream, the icon area centred and its
    circle mask (192 dp) as Android shows it."""
    side = 288 * dp
    x0, y0 = (w - side) / 2, (h - side) / 2
    k = side / 288
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            f'<rect width="{w}" height="{h}" fill="{CREAM}"/>'
            f'<defs><clipPath id="c"><circle cx="{CX}" cy="144" r="96"/></clipPath></defs>'
            f'<g transform="translate({x0},{y0}) scale({k})" opacity="{logo_alpha:.3f}"><g clip-path="url(#c)">'
            + icon_svg(ms, tree) + "</g></g></svg>")


if __name__ == "__main__":
    import os
    os.chdir(Path(__file__).parents[2])
    if sys.argv[1] == "preview":
        out = Path(sys.argv[2])
        out.mkdir(parents=True, exist_ok=True)
        tree = shapes(*words())
        fps = 75
        hold = 0.5
        total = LENGTH_MS / 1000 + hold
        n = int(total * fps)
        for i in range(n):
            ms = i * 1000 / fps
            (out / f"f{i:04d}.svg").write_text(phone_frame(ms, tree))
        print("frames", n, "length ms", LENGTH_MS)
