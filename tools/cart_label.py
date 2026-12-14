#!/usr/bin/env python3
"""Draws the cartridges' label art, carts/<id>/label.png (docs/dev/packs-plan.md).

Each label is the cart's own: crystals over a sky and the title, drawn here
from polygons on a 125x110 grid and scaled by four, with nothing taken from
the ROM or from anyone's art (the same recipe as Gleaming Crystal's own
cartridge label).  The launcher's Game Boy Color labels are 500x441, so that
is the size written.

    python3 tools/cart_label.py [<cart id>...]     (default: every cart)

Needs Pillow and DejaVu Sans Bold.
"""
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFont

W, H, SCALE = 125, 110, 4
SIZE = (500, 441)
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
INK = (14, 10, 34)
BLUE = ((150, 220, 255), (90, 170, 240), (60, 90, 190), (228, 246, 255))
VIOLET = ((210, 170, 255), (160, 110, 230), (100, 60, 170), (240, 226, 255))
RED = ((255, 160, 150), (226, 80, 80), (140, 30, 50), (255, 228, 220))
GOLD_WORD = ((255, 246, 190), (255, 222, 110), (232, 160, 50)), (70, 40, 10)
BLUE_WORD = ((230, 248, 255), (160, 222, 255), (96, 170, 240)), (20, 30, 90)
RED_WORD = ((255, 230, 220), (255, 150, 130), (220, 70, 70)), (70, 10, 20)


def sky(im, top, bottom):
    bands = 9
    px = im.load()
    for y in range(H):
        t = round(y / (H - 1) * bands) / bands
        colour = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(W):
            px[x, y] = colour


def crystal(d, cx, cy, w, h, pal):
    light, mid, dark, shine = pal
    top, bottom, shoulder = (cx, cy - h), (cx, cy + h // 2), cy - h + h // 3
    left, right = (cx - w, shoulder), (cx + w, shoulder)
    ml, mr = (cx - w // 3, shoulder), (cx + w // 3, shoulder)
    d.polygon([top, left, ml], fill=mid)
    d.polygon([top, ml, mr], fill=shine)
    d.polygon([top, mr, right], fill=light)
    d.polygon([left, ml, bottom], fill=dark)
    d.polygon([ml, mr, bottom], fill=mid)
    d.polygon([mr, right, bottom], fill=dark)
    d.line([top, left, bottom, right, top], fill=INK)
    d.line([ml, bottom], fill=INK)


def gleam(d, x, y, r):
    d.line([(x - r, y), (x + r, y)], fill=(255, 255, 255))
    d.line([(x, y - r), (x, y + r)], fill=(255, 255, 255))
    if r > 3:
        d.point([(x - 1, y - 1), (x + 1, y - 1), (x - 1, y + 1), (x + 1, y + 1)], fill=(200, 230, 255))


def word(im, cx, y, text, size, style):
    """One word in hard pixels: three bands of colour and a dark outline."""
    shades, outline = style
    mask = Image.new("1", (W, H), 0)
    d = ImageDraw.Draw(mask)
    d.fontmode = "1"
    font = ImageFont.truetype(FONT, size)
    d.text((int(cx - d.textlength(text, font=font) / 2), y), text, font=font, fill=1)
    m, px = mask.load(), im.load()
    cells = [(x, yy) for x in range(W) for yy in range(H) if m[x, yy]]
    for x, yy in cells:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1, 2):
                if 0 <= x + dx < W and 0 <= yy + dy < H:
                    px[x + dx, yy + dy] = outline
    y0, y1 = min(c[1] for c in cells), max(c[1] for c in cells)
    for x, yy in cells:
        t = (yy - y0) / max(1, y1 - y0)
        px[x, yy] = shades[0] if t < 0.34 else shades[1] if t < 0.67 else shades[2]


def stars(d, seed, count):
    rng = random.Random(seed)
    for _ in range(count):
        d.point((rng.randrange(W), rng.randrange(72)),
                fill=rng.choice([(255, 255, 255), (170, 170, 230), (120, 110, 190)]))


def band(im, d, title, style):
    d.rectangle([0, 76, W, H], fill=INK)
    d.line([(0, 76), (W, 76)], fill=style[0][1])
    d.line([(0, 78), (W, 78)], fill=style[1])
    word(im, 63, 79, "GLEAMING", 17, GOLD_WORD)
    word(im, 63, 96, title, 11, style)


def complete():
    """Every mod: a ring of five crystals, one for each kind of mod."""
    im = Image.new("RGB", (W, H))
    sky(im, (12, 18, 48), (40, 70, 140))
    d = ImageDraw.Draw(im)
    stars(d, 5, 60)
    for r, colour in ((32, (30, 50, 110)), (24, (40, 66, 136)), (16, (54, 86, 164))):
        d.ellipse([63 - r, 44 - r, 63 + r, 44 + r], fill=colour)
    crystal(d, 18, 60, 7, 15, VIOLET)
    crystal(d, 108, 60, 7, 15, VIOLET)
    crystal(d, 38, 56, 9, 22, BLUE)
    crystal(d, 88, 56, 9, 22, BLUE)
    crystal(d, 63, 50, 16, 40, VIOLET)
    gleam(d, 70, 20, 5)
    gleam(d, 30, 36, 2)
    gleam(d, 96, 38, 2)
    gleam(d, 12, 14, 1)
    gleam(d, 112, 20, 1)
    band(im, d, "COMPLETE", BLUE_WORD)
    return im


def hard():
    """The hard game: one red crystal between two dark ones, under a red sky."""
    im = Image.new("RGB", (W, H))
    sky(im, (30, 6, 16), (110, 30, 40))
    d = ImageDraw.Draw(im)
    stars(d, 11, 35)
    for r, colour in ((30, (80, 18, 30)), (23, (104, 26, 38)), (16, (130, 36, 46))):
        d.ellipse([63 - r, 44 - r, 63 + r, 44 + r], fill=colour)
    dark = ((120, 110, 150), (80, 70, 110), (44, 36, 70), (170, 160, 200))
    crystal(d, 36, 58, 9, 20, dark)
    crystal(d, 90, 58, 9, 20, dark)
    crystal(d, 63, 50, 16, 40, RED)
    gleam(d, 70, 20, 5)
    gleam(d, 20, 22, 1)
    gleam(d, 104, 30, 1)
    band(im, d, "HARD", RED_WORD)
    return im


CARTS = {"gleaming_complete": complete, "gleaming_hard": hard}


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    for cid in sys.argv[1:] or sorted(CARTS):
        if cid not in CARTS:
            sys.exit(f"error: no label for {cid} (cartridges: {', '.join(sorted(CARTS))})")
        out = os.path.join(root, "carts", cid, "label.png")
        small = CARTS[cid]().resize((W * SCALE, H * SCALE), Image.NEAREST)
        label = Image.new("RGB", SIZE, INK)
        label.paste(small, (0, 0))
        label.save(out, optimize=True)
        print(f"wrote {out}: {SIZE[0]}x{SIZE[1]}, {os.path.getsize(out)} bytes")


if __name__ == "__main__":
    main()
