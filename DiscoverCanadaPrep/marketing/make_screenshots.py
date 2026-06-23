#!/usr/bin/env python3
"""
Composite raw simulator screenshots (marketing/images/01..08.png) into captioned
App Store frames (marketing/out-01..08.png) at 1320×2868 (6.9").

  python3 marketing/make_screenshots.py
"""

import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "images")
W, H = 1320, 2868
TOP_TINT, BOTTOM_TINT = (203, 42, 33), (150, 18, 14)

CAPTIONS = [
    ("Pass on your first try", "Your readiness score, at a glance"),
    ("Real exam practice", "20 questions · 15 to pass · timed"),
    ("Every answer, explained", "Learn the why — in plain English"),
    ("Small parts. Steady wins.", "Track your mastery as you go"),
    ("Beat forgetting", "Flashcards with spaced repetition"),
    ("Make memorizing fun", "Match capitals, dates & firsts"),
    ("Your province, current", "PM, premier, mayor — fully offline"),
    ("The official guide, organized", "Skim, then dive into the source"),
]

FONT_CANDIDATES_BOLD = [
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    "/System/Library/Fonts/SFNSDisplay-Bold.otf",
    "/Library/Fonts/Arial Bold.ttf",
    "/System/Library/Fonts/Helvetica.ttc",
]
FONT_CANDIDATES_REG = [
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/SFNS.ttf",
    "/System/Library/Fonts/Helvetica.ttc",
]


def load_font(paths, size):
    for p in paths:
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, size)
            except Exception:
                pass
    return ImageFont.load_default()


def gradient(w, h, top, bottom):
    col = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / (h - 1)
        col.putpixel((0, y), tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return col.resize((w, h))


def wrap(draw, text, font, max_w):
    words, lines, cur = text.split(), [], ""
    for word in words:
        trial = (cur + " " + word).strip()
        if draw.textlength(trial, font=font) <= max_w:
            cur = trial
        else:
            if cur:
                lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0], img.size[1]], radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def make(index, shot_path, headline, sub):
    canvas = gradient(W, H, TOP_TINT, BOTTOM_TINT).convert("RGBA")
    draw = ImageDraw.Draw(canvas)

    head_font = load_font(FONT_CANDIDATES_BOLD, 96)
    sub_font = load_font(FONT_CANDIDATES_REG, 46)

    # Caption block, centered, within the top ~560px.
    y = 150
    for line in wrap(draw, headline, head_font, W - 180):
        tw = draw.textlength(line, font=head_font)
        draw.text(((W - tw) / 2, y), line, font=head_font, fill=(255, 255, 255, 255))
        y += 112
    y += 16
    tw = draw.textlength(sub, font=sub_font)
    draw.text(((W - tw) / 2, y), sub, font=sub_font, fill=(255, 255, 255, 225))

    # Device screenshot, scaled to fit below the caption.
    shot = Image.open(shot_path).convert("RGB")
    target_h = H - 600 - 96
    scale = target_h / shot.height
    new_w = int(shot.width * scale)
    shot = shot.resize((new_w, target_h), Image.LANCZOS)
    shot = rounded(shot, 56)

    x = (W - new_w) // 2
    sy = 600

    # Soft shadow behind the device.
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([x, sy + 24, x + new_w, sy + target_h + 24], 56, fill=(0, 0, 0, 120))
    shadow = shadow.filter(ImageFilter.GaussianBlur(40))
    canvas = Image.alpha_composite(canvas, shadow)

    canvas.alpha_composite(shot, (x, sy))

    out = os.path.join(HERE, f"out-{index:02d}.png")
    canvas.convert("RGB").save(out, "PNG")
    print("wrote", os.path.basename(out))


def main():
    for i, (head, sub) in enumerate(CAPTIONS, start=1):
        shot = os.path.join(SRC, f"{i:02d}.png")
        if os.path.exists(shot):
            make(i, shot, head, sub)
        else:
            print("missing", shot)


if __name__ == "__main__":
    main()
