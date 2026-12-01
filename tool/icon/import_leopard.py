"""Turns a generated picture (a drawing on white inside a dark ring) into apps/rosebase/assets/icon/leopard.png.

The ring is found and its ellipse mapped onto the icon geometry, the white background around the
drawing becomes transparent, and everything from the ring outwards is cut off: the ring and the
background are layers of their own (apps/rosebase/assets/icon/README.md). With --axis the drawing is moved so
that this vertical line of the source (px) runs through the icon's centre.

Usage: python3 tool/icon/import_leopard.py SOURCE [--axis X] [--output PATH]
"""

import argparse

import numpy as np
from PIL import Image
from scipy import ndimage

# Shared with apps/rosebase/assets/icon/*.svg: canvas size, ring centre, ring outer radius and width (px).
SIZE = 1024
CENTER = 512
RING_OUTER = 496
RING_WIDTH = 15
# The drawing ends under the ring, short of its outer edge, so that the old ring never shows
# beside the new one and the drawing never stops short of it.
CUT_RADIUS = RING_OUTER - RING_WIDTH + 3

# How far the fitted ellipse may stray from the drawn ring (px).
RING_WOBBLE = 2

# Background detection, on the darkest channel (0-255).
LIGHT = 214  # brighter than this may be background
PAPER = 238  # brighter than this is background, fully transparent
CLOSE_RADIUS = 4  # whiskers and hatching thinner than twice this join the background region


def fit_ring(gray):
    """Fits the ring's outer edge with an axis-aligned ellipse.

    Returns (cx, cy, ax, ay, width) in source px, width being the ring's median width.
    """
    h, w = gray.shape
    cx0, cy0 = w / 2, h / 2
    reach = 0.55 * max(w, h)
    points, widths = [], []
    for t in np.linspace(0, 2 * np.pi, 720, endpoint=False):
        rs = np.arange(reach, reach * 0.6, -0.5)
        xs, ys = cx0 + np.cos(t) * rs, cy0 + np.sin(t) * rs
        inside = (xs >= 0) & (xs < w) & (ys >= 0) & (ys < h)
        dark = np.zeros(len(rs), bool)
        dark[inside] = gray[ys[inside].astype(int), xs[inside].astype(int)] < 110
        hit = np.argmax(dark)
        if dark[hit]:
            points.append((xs[hit], ys[hit]))
            widths.append(np.argmin(dark[hit:]) * 0.5)
    p = np.array(points)
    x, y = p[:, 0], p[:, 1]
    # a x^2 + c y^2 + d x + e y = 1
    a, c, d, e = np.linalg.lstsq(np.c_[x * x, y * y, x, y], np.ones(len(x)), rcond=None)[0]
    cx, cy = -d / (2 * a), -e / (2 * c)
    k = 1 + a * cx * cx + c * cy * cy
    return cx, cy, np.sqrt(k / a), np.sqrt(k / c), float(np.median(widths))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('source')
    parser.add_argument('--axis', type=float, help='source x (px) to put on the vertical centre line')
    parser.add_argument('--output', default='apps/rosebase/assets/icon/leopard.png')
    args = parser.parse_args()

    image = Image.open(args.source).convert('RGB')
    cx, cy, ax, ay, width = fit_ring(np.asarray(image.convert('L')).astype(float))
    print(f'ring: centre ({cx:.1f}, {cy:.1f}), semi-axes {ax:.1f} x {ay:.1f}, width {width:.1f}')

    # Source px per icon px once the ring is round and RING_OUTER wide.
    sx, sy = ax / RING_OUTER, ay / RING_OUTER
    shift = 0.0 if args.axis is None else (args.axis - cx) / sx
    # A shifted drawing would bring the old ring inside the cut on one side and leave a gap
    # between the body and the new ring: zoom in until the cut disc lies within the old ring.
    inner = RING_OUTER - width / max(sx, sy) - RING_WOBBLE
    zoom = max(1.0, CUT_RADIUS / (inner - abs(shift)))
    print(f'axis: shift {shift:+.1f} px, zoom {zoom:.4f}')

    image = image.transform(
        (SIZE, SIZE),
        Image.Transform.AFFINE,
        (
            sx / zoom, 0, cx + shift * sx - CENTER * sx / zoom,
            0, sy / zoom, cy - CENTER * sy / zoom,
        ),
        resample=Image.Resampling.BICUBIC,
        fillcolor=(255, 255, 255),
    )
    rgb = np.asarray(image).astype(float) / 255
    low = rgb.min(axis=2) * 255

    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    radius = np.hypot(xx - CENTER + 0.5, yy - CENTER + 0.5)

    # Background: light regions reaching the ring above the shoulders. Lower down the body
    # touches the ring, and light fur there must not count.
    labels, _ = ndimage.label(low > LIGHT)
    seeds = (radius > CUT_RADIUS - 20) & (radius < CUT_RADIUS - 6) & (yy < CENTER + 0.25 * RING_OUTER)
    ids = np.unique(labels[seeds & (labels > 0)])
    background = np.isin(labels, ids)
    disk = ndimage.generate_binary_structure(2, 1)
    background = ndimage.binary_closing(background, disk, iterations=CLOSE_RADIUS)

    # In the background the drawing is ink on white: take the white out, keep the ink.
    ink = np.clip((PAPER - low) / PAPER, 0, 1)
    alpha = np.where(background, ink, 1.0)
    alpha *= np.clip(CUT_RADIUS - radius + 0.5, 0, 1)
    with np.errstate(divide='ignore', invalid='ignore'):
        color = np.where(alpha[..., None] > 0, 1 - (1 - rgb) / alpha[..., None], 0)
    color = np.where(background[..., None], np.clip(color, 0, 1), rgb)

    rgba = np.dstack([color, alpha]) * 255
    Image.fromarray(rgba.round().astype(np.uint8), 'RGBA').save(args.output, optimize=True)
    print(f'written {args.output}')


if __name__ == '__main__':
    main()
