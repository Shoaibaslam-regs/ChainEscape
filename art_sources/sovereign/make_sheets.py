"""Packs the Sovereign Crown pack (art_sources/sovereign/original_pack) into
phone-sized sprite sheets in art_sources/sovereign/sheets/ (then run
pack_sheets.gd, which packs them for the game).

Every frame of every sequence is kept (24 fps, spec.json). Each sequence is
cropped to the area it ever draws on (union of all frames), scaled, and laid
out in sheets no wider or taller than 4096. Prints the metadata block that
SovereignFrame.SHEETS holds.

v2 (2026-12-17): the still frame is sovereign_crown_v2_frame.png (same frame,
gold leaf scroll corners in place of the sapphire diamonds; same opening).
The pack's animations were drawn on the v1 corners, so two are fixed here:
- 06 legendary reveal: in each frame the four corner boxes are redrawn from
  v2, faded in and brightened as much as the v1 corners were in that frame;
- 04 metallic reflection: in the corner boxes the sweep is re-shaped to the
  v2 corners (the band's soft light times the v2 corner's shape).
The sparkles (03) sit on gold in both and are kept.

Run: python3 art_sources/sovereign/make_sheets.py
"""
import glob
import json
import os
import sys

from PIL import Image, ImageChops, ImageFilter, ImageStat

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "art_sources", "sovereign", "original_pack")
OUT = os.path.join(ROOT, "art_sources", "sovereign", "sheets")
GAME = os.path.join(ROOT, "assets", "frames", "sovereign")
CANVAS = 1400
MAX_SHEET = 4096
# Scale of each sequence (of the 1400 canvas).
SCALES = {
    "01_golden_energy_flow": 0.26,
    "02_crown_glow": 0.26,
    "03_gemstone_shimmer": 0.26,
    "04_metallic_reflection": 0.26,
    "05_magical_particles": 0.26,
    "06_legendary_reveal": 0.36,
}
BASE_SIZE = 504
V2 = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sovereign_crown_v2_frame.png")
## The corner boxes on the 1400 canvas: each holds one whole corner (v1
## diamond and v2 scroll alike) and nothing of the crown or the shield.
CORNERS = [(110, 190, 400, 440), (1000, 190, 1290, 440), (110, 1080, 400, 1340), (1000, 1080, 1290, 1340)]


def _mean(image, mask=None):
    return ImageStat.Stat(image, mask).mean[0] if image.getbbox() or mask else 0.0


def fix_reveal(frame, v1, v2):
    """Redraws the corners of one reveal frame from v2."""
    for box in CORNERS:
        old = v1.crop(box)
        now = frame.crop(box)
        new = v2.crop(box)
        # How much of the v1 corner has formed: its solid area that is solid
        # in this frame too, with the frame's colour close to the corner's
        # (a light line passing over does not count).
        body = old.getchannel("A").point(lambda a: 255 if a > 200 else 0)
        alike = ImageChops.difference(now.convert("RGB"), old.convert("RGB")).convert("L").point(lambda d: 255 if d < 60 else 0)
        formed = ImageChops.multiply(ImageChops.multiply(alike, now.getchannel("A").point(lambda a: 255 if a > 128 else 0)), body)
        # Under a tenth is only the faint ghost of the light-seed frames.
        cover = min(max((_mean(formed) / max(_mean(body), 1.0) - 0.1) / 0.8, 0.0), 1.0)
        solid = now.getchannel("A").point(lambda a: 255 if a > 128 else 0)
        gain = 1.0
        if solid.getbbox():
            lit = _mean(now.convert("L"), solid)
            base = _mean(old.convert("L"), old.getchannel("A").point(lambda a: 255 if a > 128 else 0))
            gain = max(1.0, lit / max(base, 1.0))
        rgb = new.convert("RGB").point(lambda v: min(255, int(v * gain)))
        alpha = new.getchannel("A").point(lambda a: int(a * cover))
        piece = Image.merge("RGBA", (*rgb.split(), alpha))
        # Take the v1 corner away as far as it has formed (the passing light
        # stays), then lay the v2 corner over it.
        shape = old.getchannel("A").filter(ImageFilter.MaxFilter(5)).point(lambda a: int(min(a * 2, 255) * cover))
        kept = ImageChops.multiply(now.getchannel("A"), ImageChops.invert(shape))
        now.putalpha(kept)
        now.alpha_composite(piece)
        frame.paste(now, box[:2])
    return frame


def fix_reflection(frame, v2):
    """Re-shapes the metal sweep in the corner boxes to the v2 corners."""
    for box in CORNERS:
        now = frame.crop(box)
        if not now.getchannel("A").getbbox():
            continue
        band = now.getchannel("A").filter(ImageFilter.GaussianBlur(18)).point(lambda a: min(255, a * 3))
        shape = v2.crop(box).getchannel("A")
        light = v2.crop(box).convert("L").point(lambda v: min(255, 90 + v))
        alpha = ImageChops.multiply(band, shape)
        sweep = Image.merge("RGBA", (light, light, light, alpha))
        frame.paste((0, 0, 0, 0), box)
        frame.paste(sweep, box[:2])
    return frame


def union_box(files):
    box = None
    for path in files:
        b = Image.open(path).getchannel("A").getbbox()
        if b:
            box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    return box or (0, 0, CANVAS, CANVAS)


def main():
    os.makedirs(OUT, exist_ok=True)
    meta = {}
    v1 = Image.open(os.path.join(SRC, "layers", "00_full_frame.png")).convert("RGBA")
    v2 = Image.open(V2).convert("RGBA")
    base = v2
    base.resize((BASE_SIZE, BASE_SIZE), Image.LANCZOS).save(os.path.join(GAME, "frame.png"), optimize=True)
    for name, scale in SCALES.items():
        files = sorted(glob.glob(os.path.join(SRC, "anim", name, "*.png")))
        box = union_box(files)
        w = max(1, round((box[2] - box[0]) * scale))
        h = max(1, round((box[3] - box[1]) * scale))
        cols = max(1, MAX_SHEET // w)
        rows = max(1, MAX_SHEET // h)
        per_sheet = cols * rows
        sheets = []
        for start in range(0, len(files), per_sheet):
            chunk = files[start:start + per_sheet]
            used_rows = (len(chunk) + cols - 1) // cols
            sheet = Image.new("RGBA", (w * min(cols, len(chunk)), h * used_rows), (0, 0, 0, 0))
            for index, path in enumerate(chunk):
                frame = Image.open(path).convert("RGBA")
                if name == "06_legendary_reveal":
                    frame = fix_reveal(frame, v1, v2)
                elif name == "04_metallic_reflection":
                    frame = fix_reflection(frame, v2)
                frame = frame.crop(box).resize((w, h), Image.LANCZOS)
                sheet.paste(frame, ((index % cols) * w, (index // cols) * h))
            file_name = "%s_%d.png" % (name, len(sheets))
            sheet.save(os.path.join(OUT, file_name), optimize=True)
            sheets.append(file_name)
        meta[name] = {
            "frames": len(files), "cols": cols, "per_sheet": per_sheet, "cell": [w, h],
            "box": [box[0] / CANVAS, box[1] / CANVAS, (box[2] - box[0]) / CANVAS, (box[3] - box[1]) / CANVAS],
            "sheets": sheets,
        }
        print(name, len(files), "frames", (w, h), len(sheets), "sheet(s)", file=sys.stderr)
    print(json.dumps(meta, indent=1))


if __name__ == "__main__":
    main()
