#!/usr/bin/env python3
"""The animated logo for the Android system splash (user's pick 2026-12-28):
two gold chain links click together, then CHAIN ESCAPE with a small
ENCODING STREAM under it. About one second:

  0.00-0.42  the two links slide in from the sides and meet
  0.42-0.68  they click together: a small scale pulse
  0.45-0.75  the gold rule draws out from the centre
  0.55-0.90  CHAIN ESCAPE rises and fades in, then ENCODING STREAM (0.65-1.00)

Android 12+ plays an AnimatedVectorDrawable in the splash's icon area (288 dp,
only a centred circle of 2/3 shows), so the words are glyph outlines from the
game's title font (Cairo). Older Androids get the still, finished logo.

Writes:
  android/build/res/drawable/company_splash_anim.xml      still (Android <= 11)
  android/build/res/drawable-v31/company_splash_anim.xml  the animation
  art_sources/company_splash/logo_final.svg               the finished logo
android/ is git-ignored: run again after reinstalling the Android template.
Then run make_png.gd (Godot) for assets/brand/company_splash.png.

Needs fontTools; run from the project root."""
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

NAVY = "#1B2440"
GOLD = "#C98A12"
GOLD_LIGHT = "#E9B14C"
CX = 144.0
FONT = "assets/fonts/Cairo-Variable.ttf"
RES = Path("android/build/res")
HERE = Path(__file__).parent


def instance(weight):
    return instantiateVariableFont(TTFont(FONT), {"wght": weight, "slnt": 0})


def text_path(font, text, size, baseline, tracking):
    """pathData of [text] centred on CX, its baseline at [baseline]."""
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


def ring(cx, cy, w, h):
    """A chain link: a stadium outline."""
    r = h / 2
    x0, x1 = cx - w / 2 + r, cx + w / 2 - r
    return (f"M{x0:.2f},{cy - r:.2f} L{x1:.2f},{cy - r:.2f} "
            f"A{r:.2f},{r:.2f} 0 0 1 {x1:.2f},{cy + r:.2f} L{x0:.2f},{cy + r:.2f} "
            f"A{r:.2f},{r:.2f} 0 0 1 {x0:.2f},{cy - r:.2f} Z")


TITLE, title_w = text_path(instance(800), "CHAIN ESCAPE", 24, 163, 1.2)
SMALL, small_w = text_path(instance(600), "ENCODING STREAM", 9.5, 187, 2.6)
LINK_Y = 117
LEFT = ring(CX - 15, LINK_Y, 40, 22)
RIGHT = ring(CX + 15, LINK_Y, 40, 22)
RULE_Y = 172
RULE = 30
SLIDE = 56
T_LINKS, T_CLICK, T_RULE, T_RULE_LEN = 420, 420, 450, 300
T_TOP, T_LOW, T_TEXT = 550, 650, 350


def vector(animated):
    a = animated
    return f"""<vector xmlns:android="http://schemas.android.com/apk/res/android"
        android:width="288dp" android:height="288dp"
        android:viewportWidth="288" android:viewportHeight="288">
        <group android:name="links" android:pivotX="{CX}" android:pivotY="{LINK_Y}">
            <group android:name="link_left" android:translateX="{-SLIDE if a else 0}">
                <path android:name="left" android:pathData="{LEFT}"
                    android:strokeColor="{GOLD}" android:strokeWidth="5" android:strokeAlpha="{0 if a else 1}"/>
            </group>
            <group android:name="link_right" android:translateX="{SLIDE if a else 0}">
                <path android:name="right" android:pathData="{RIGHT}"
                    android:strokeColor="{GOLD_LIGHT}" android:strokeWidth="5" android:strokeAlpha="{0 if a else 1}"/>
            </group>
        </group>
        <path android:name="rule_left" android:pathData="M{CX},{RULE_Y} L{CX - RULE},{RULE_Y}"
            android:strokeColor="{GOLD}" android:strokeWidth="2" android:strokeLineCap="round"
            android:trimPathEnd="{0 if a else 1}"/>
        <path android:name="rule_right" android:pathData="M{CX},{RULE_Y} L{CX + RULE},{RULE_Y}"
            android:strokeColor="{GOLD}" android:strokeWidth="2" android:strokeLineCap="round"
            android:trimPathEnd="{0 if a else 1}"/>
        <group android:name="top" android:translateY="{6 if a else 0}">
            <path android:name="title" android:pathData="{TITLE}"
                android:fillColor="{NAVY}" android:fillAlpha="{0 if a else 1}"/>
        </group>
        <group android:name="low" android:translateY="{6 if a else 0}">
            <path android:name="small" android:pathData="{SMALL}"
                android:fillColor="{GOLD}" android:fillAlpha="{0 if a else 1}"/>
        </group>
    </vector>"""


def animator(prop, frm, to, duration, offset=0, interp="decelerate_cubic"):
    return (f'<objectAnimator android:propertyName="{prop}" android:valueFrom="{frm}" android:valueTo="{to}" '
            f'android:duration="{duration}" android:startOffset="{offset}" android:valueType="floatType" '
            f'android:interpolator="@android:interpolator/{interp}"/>')


def target(name, *animators):
    if len(animators) == 1:
        body = animators[0].replace("<objectAnimator ", '<objectAnimator xmlns:android="http://schemas.android.com/apk/res/android" ', 1)
    else:
        body = '<set xmlns:android="http://schemas.android.com/apk/res/android">' + "".join(animators) + "</set>"
    return f'<target android:name="{name}"><aapt:attr name="android:animation">{body}</aapt:attr></target>'


targets = [
    target("link_left", animator("translateX", -SLIDE, 0, T_LINKS)),
    target("link_right", animator("translateX", SLIDE, 0, T_LINKS)),
    target("left", animator("strokeAlpha", 0, 1, 220, interp="linear")),
    target("right", animator("strokeAlpha", 0, 1, 220, interp="linear")),
    target("links",
           animator("scaleX", 1, 1.1, 100, T_CLICK, "decelerate_quad"),
           animator("scaleY", 1, 1.1, 100, T_CLICK, "decelerate_quad"),
           animator("scaleX", 1.1, 1, 160, T_CLICK + 100, "accelerate_decelerate"),
           animator("scaleY", 1.1, 1, 160, T_CLICK + 100, "accelerate_decelerate")),
    target("rule_left", animator("trimPathEnd", 0, 1, T_RULE_LEN, T_RULE)),
    target("rule_right", animator("trimPathEnd", 0, 1, T_RULE_LEN, T_RULE)),
    target("top", animator("translateY", 6, 0, T_TEXT, T_TOP)),
    target("title", animator("fillAlpha", 0, 1, T_TEXT, T_TOP, "linear")),
    target("low", animator("translateY", 6, 0, T_TEXT, T_LOW)),
    target("small", animator("fillAlpha", 0, 1, T_TEXT, T_LOW, "linear")),
]

(RES / "drawable-v31").mkdir(parents=True, exist_ok=True)
(RES / "drawable").mkdir(parents=True, exist_ok=True)
(RES / "drawable-v31" / "company_splash_anim.xml").write_text(f"""<?xml version="1.0" encoding="utf-8"?>
<animated-vector xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:aapt="http://schemas.android.com/aapt">
    <aapt:attr name="android:drawable">
    {vector(True)}
    </aapt:attr>
    {"".join(targets)}
</animated-vector>
""")
(RES / "drawable" / "company_splash_anim.xml").write_text('<?xml version="1.0" encoding="utf-8"?>\n' + vector(False))
(HERE / "logo_final.svg").write_text(f"""<svg xmlns="http://www.w3.org/2000/svg" width="288" height="288" viewBox="0 0 288 288">
<path d="{LEFT}" fill="none" stroke="{GOLD}" stroke-width="5"/>
<path d="{RIGHT}" fill="none" stroke="{GOLD_LIGHT}" stroke-width="5"/>
<path d="M{CX - RULE},{RULE_Y} L{CX + RULE},{RULE_Y}" stroke="{GOLD}" stroke-width="2" stroke-linecap="round"/>
<path d="{TITLE}" fill="{NAVY}"/>
<path d="{SMALL}" fill="{GOLD}"/>
</svg>""")
print(f"CHAIN ESCAPE {title_w:.1f} wide, ENCODING STREAM {small_w:.1f} wide (circle fits ~180)")
