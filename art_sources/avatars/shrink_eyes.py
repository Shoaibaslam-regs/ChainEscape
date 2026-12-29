"""Makes the painted avatars' eyes smaller with a smooth local warp.

Reads art_sources/avatars/painted_original/*.png, writes OUT_DIR/*.png.
Each eye: centre (x, y) in the 512 px picture, its half size (rx, ry) and
how far the warp may reach (reach; small inside glasses so frames stay put).
"""
import glob, os, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SCALE = 0.76  # user chose this (picture 428) over 0.56
# name prefix: [(x, y, rx, ry, reach)]
EYES = {
    "01": [(255, 237, 30, 25, 1.55), (352, 249, 30, 25, 1.55)],
    "02": [(232, 249, 30, 25, 1.55)],
    "03": [(215, 247, 29, 25, 1.28), (310, 250, 29, 25, 1.28)],
    "04": [(240, 240, 30, 25, 1.55), (332, 251, 28, 24, 1.55)],
    "05": [(257, 254, 30, 26, 1.55), (347, 227, 28, 26, 1.55)],
    "06": [(250, 266, 29, 25, 1.28)],
    "07": [(260, 220, 33, 27, 1.5), (352, 222, 31, 27, 1.5)],
    "08": [(235, 237, 31, 26, 1.5), (320, 251, 29, 26, 1.5)],
    "09": [(267, 230, 31, 26, 1.5), (357, 242, 29, 26, 1.5)],
    "10": [],
    "11": [(185, 250, 30, 26, 1.5)],
    "12": [(215, 252, 30, 26, 1.5)],
}
# Behind glasses a warp would bend the frame, so there the old eye is
# painted over with skin and a smaller copy of it is laid in the middle.
# name prefix: [(eye x, y, half w, half h), (lens x, y, inner half w, half h,
# roundness: 2 round, 4 rounded square)]
# Not used at SCALE 0.76 (the gentle warp fits inside the lenses).
GLASSES_SMALL = {
    "03": [((214, 246, 30, 23), (210, 251, 40, 26, 4)), ((309, 257, 28, 22), (318, 261, 36, 28, 4))],
    "06": [((252, 270, 31, 24), (257, 270, 38, 32, 2))],
}


def _ellipse(h, w, cx, cy, a, b, p=2):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float64)
    return (np.abs((xx - cx) / a) ** p + np.abs((yy - cy) / b) ** p) ** (1.0 / p)


def repaint_eyes(img, glasses):
    import cv2
    src = np.asarray(img.convert("RGBA")).copy()
    out = src.copy()
    h, w = src.shape[:2]
    for (eye, lens) in glasses:
        cx, cy, ex, ey = eye
        lens_d = _ellipse(h, w, lens[0], lens[1], lens[2] - 2, lens[3] - 2, lens[4])
        inner = lens_d < 1
        hole = (_ellipse(h, w, cx, cy, ex * 1.35, ey * 1.35) < 1) & inner
        # Grow the lens's own skin outward and into the eye, then lay it in
        # with a soft edge so its shading meets the skin around it.
        rgb = out[..., :3].astype(float)
        dist0 = _ellipse(h, w, cx, cy, ex, ey)
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        around = (dist0 > 1.4) & (dist0 < 2.6) & (r > 150) & (r - b > 45) & (r - g > 20)
        tone = np.median(rgb[around], axis=0)
        clean = around & (np.sqrt(((rgb - tone) ** 2).sum(axis=2)) < 30)
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float64)
        u, v = (xx - cx) / 40.0, (yy - cy) / 40.0
        terms = np.stack([np.ones_like(u), u, v, u * u, u * v, v * v], axis=-1)
        coef, *_ = np.linalg.lstsq(terms[clean], rgb[clean], rcond=None)
        fill = np.clip(terms @ coef, 0, 255)
        dist = _ellipse(h, w, cx, cy, ex * 1.35, ey * 1.35)
        edge = np.clip((1.0 - lens_d) / 0.04, 0, 1)
        soft = edge[..., None]
        out[..., :3] = np.clip(out[..., :3] * (1 - soft) + fill * soft + 0.5, 0, 255).astype(np.uint8)
        # The smaller eye, from the untouched picture.
        bw, bh = int(ex * 1.3), int(ey * 1.3)
        crop = src[cy - bh:cy + bh, cx - bw:cx + bw]
        sw, sh = max(2, round(2 * bw * SCALE)), max(2, round(2 * bh * SCALE))
        small = cv2.resize(crop, (sw, sh), interpolation=cv2.INTER_AREA).astype(float)
        d = _ellipse(sh, sw, sw / 2 - 0.5, sh / 2 - 0.5, ex * SCALE * 1.05, ey * SCALE * 1.05)
        alpha = np.clip((1.0 - d) / 0.18, 0, 1)[..., None]
        x0, y0 = cx - sw // 2, cy - sh // 2
        region = out[y0:y0 + sh, x0:x0 + sw].astype(float)
        region[..., :3] = region[..., :3] * (1 - alpha) + small[..., :3] * alpha
        out[y0:y0 + sh, x0:x0 + sw] = np.clip(region + 0.5, 0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def shrink(img, eyes):
    a = np.asarray(img.convert("RGBA")).astype(np.float64) / 255.0
    rgb = a[..., :3] * a[..., 3:4]  # premultiplied
    src = np.concatenate([rgb, a[..., 3:4]], axis=2)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float64)
    sx, sy = xx.copy(), yy.copy()
    for (cx, cy, rx, ry, reach) in eyes:
        dx, dy = (xx - cx) / rx, (yy - cy) / ry
        d = np.sqrt(dx * dx + dy * dy)
        inner = SCALE  # the eye, shrunk, ends here
        out = reach
        # where each output pixel reads from (distance, in eye units)
        f = np.where(d <= inner, d / SCALE,
                     1.0 + (d - inner) * (out - 1.0) / (out - inner))
        f = np.where(d >= out, d, f)
        ratio = np.where(d > 1e-6, f / np.maximum(d, 1e-6), 1 / SCALE)
        sx = np.where(d < out, cx + (xx - cx) * ratio, sx)
        sy = np.where(d < out, cy + (yy - cy) * ratio, sy)
    x0 = np.clip(np.floor(sx).astype(int), 0, w - 2)
    y0 = np.clip(np.floor(sy).astype(int), 0, h - 2)
    fx = np.clip(sx - x0, 0, 1)[..., None]
    fy = np.clip(sy - y0, 0, 1)[..., None]
    p = (src[y0, x0] * (1 - fx) * (1 - fy) + src[y0, x0 + 1] * fx * (1 - fy)
         + src[y0 + 1, x0] * (1 - fx) * fy + src[y0 + 1, x0 + 1] * fx * fy)
    alpha = p[..., 3:4]
    rgb = np.where(alpha > 1e-6, p[..., :3] / np.maximum(alpha, 1e-6), 0)
    out_img = np.concatenate([rgb, alpha], axis=2)
    return Image.fromarray((np.clip(out_img, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    out_dir = sys.argv[1]
    os.makedirs(out_dir, exist_ok=True)
    for f in sorted(glob.glob(os.path.join(HERE, "painted_original", "*.png"))):
        name = os.path.basename(f)
        out = shrink(Image.open(f), EYES[name[:2]])
        if SCALE < 0.7 and name[:2] in GLASSES_SMALL:
            out = repaint_eyes(out, GLASSES_SMALL[name[:2]])
        out.save(os.path.join(out_dir, name))
