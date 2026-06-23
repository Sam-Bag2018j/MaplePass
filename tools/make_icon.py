#!/usr/bin/env python3
"""
Generate the DiscoverCanadaPrep app icon: a bold maple leaf on a Canada-red
gradient with a soft shadow. Produces light / dark / tinted 1024px variants.

Run:  python3 tools/make_icon.py
"""

import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "DiscoverCanadaPrep", "DiscoverCanadaPrep",
                   "Assets.xcassets", "AppIcon.appiconset")

SS = 4                      # supersample factor for smooth edges
SIZE = 1024 * SS

# The official 11-point Canadian maple leaf, digitised from the flag's leaf
# geometry (Wikimedia "Flag of Canada (leaf).svg") and normalised to its own
# bounding box. Origin top-left, leaf upright, stem at bottom.
LEAF_ASPECT = 0.923  # width / height
FULL_LEAF = [
    (0.4758, 1.0000), (0.4879, 0.7859), (0.4581, 0.7615), (0.2272, 0.7990),
    (0.2583, 0.7196), (0.2530, 0.7015), (0.0000, 0.5124), (0.0570, 0.4878),
    (0.0661, 0.4682), (0.0161, 0.3263), (0.1618, 0.3548), (0.1815, 0.3454),
    (0.2097, 0.2841), (0.3234, 0.3968), (0.3532, 0.3826), (0.2984, 0.1216),
    (0.3863, 0.1685), (0.4108, 0.1618), (0.5000, 0.0000), (0.5892, 0.1618),
    (0.6137, 0.1685), (0.7016, 0.1216), (0.6468, 0.3826), (0.6766, 0.3968),
    (0.7903, 0.2841), (0.8185, 0.3454), (0.8382, 0.3548), (0.9839, 0.3263),
    (0.9339, 0.4682), (0.9430, 0.4878), (1.0000, 0.5124), (0.7470, 0.7015),
    (0.7417, 0.7196), (0.7728, 0.7990), (0.5419, 0.7615), (0.5121, 0.7859),
    (0.5242, 1.0000),
]


def leaf_points(size):
    box_w = 0.64 * size
    box_h = box_w / LEAF_ASPECT
    x0 = (size - box_w) / 2
    y0 = (size - box_h) / 2
    return [(x0 + nx * box_w, y0 + ny * box_h) for nx, ny in FULL_LEAF]


def vertical_gradient(size, top, bottom):
    col = Image.new("RGB", (1, size))
    for y in range(size):
        t = y / (size - 1)
        col.putpixel((0, y), tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return col.resize((size, size))


# Checkmark stroke (normalised icon coords), sits inside the leaf's body.
CHECK = [(0.405, 0.545), (0.475, 0.630), (0.620, 0.450)]


def draw_check(target, size, color):
    d = ImageDraw.Draw(target)
    pts = [(x * size, y * size) for x, y in CHECK]
    w = int(0.070 * size)
    d.line(pts, fill=color, width=w, joint="curve")
    r = w // 2
    for (x, y) in pts:                       # rounded caps/joints
        d.ellipse([x - r, y - r, x + r, y + r], fill=color)


def make(top, bottom, leaf, filename, highlight=True, check=True):
    clean = vertical_gradient(SIZE, top, bottom)

    # Soft radial highlight near the top for depth.
    if highlight:
        glow = Image.new("L", (SIZE, SIZE), 0)
        d = ImageDraw.Draw(glow)
        r = int(SIZE * 0.55)
        cx, cy = SIZE // 2, int(SIZE * 0.34)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=70)
        glow = glow.filter(ImageFilter.GaussianBlur(SIZE * 0.12))
        white = Image.new("RGB", (SIZE, SIZE), (255, 255, 255))
        clean = Image.composite(white, clean, glow)
    clean = clean.convert("RGBA")

    pts = leaf_points(SIZE)

    # Drop shadow under the leaf (kept off the `clean` layer so the cutout
    # reveals the bright background, not the shadow).
    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    offset = int(SIZE * 0.012)
    sd.polygon([(x, y + offset) for x, y in pts], fill=(0, 0, 0, 110))
    shadow = shadow.filter(ImageFilter.GaussianBlur(SIZE * 0.02))

    img = Image.alpha_composite(clean, shadow)
    ImageDraw.Draw(img).polygon(pts, fill=leaf)
    if check:
        mask = Image.new("L", (SIZE, SIZE), 0)
        draw_check(mask, SIZE, 255)
        img.paste(clean, (0, 0), mask)

    img = img.convert("RGB").resize((1024, 1024), Image.LANCZOS)
    path = os.path.join(OUT, filename)
    img.save(path, "PNG")
    print("wrote", path)


def main():
    # Light: white leaf on bright→deep Canada red, with a checkmark cutout.
    make((226, 46, 33), (150, 20, 14), (255, 255, 255), "AppIcon-1024.png")
    # Dark: red leaf on near-black.
    make((34, 12, 10), (12, 5, 4), (230, 58, 50), "AppIcon-1024-dark.png", highlight=False)
    # Tinted: light-grey leaf on black (system applies the tint).
    make((20, 20, 20), (0, 0, 0), (220, 220, 220), "AppIcon-1024-tinted.png", highlight=False)


if __name__ == "__main__":
    main()
