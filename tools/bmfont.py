#!/usr/bin/env python3
"""Render a TrueType font into a Connect IQ bitmap font (BMFont text .fnt + RGBA .png).

Output matches resources/fonts/kana.fnt: white glyphs with coverage in the alpha
channel, printable ASCII, 2 px spacing. Needs Pillow (pip install pillow).

Usage:
    python3 tools/bmfont.py FONT.ttf SIZE OUT [--style Regular] [--tracking 2] [--kana]

    OUT is the output path without extension, e.g. resources/fonts/inter_regular_32.
    --style picks a named style of a variable font (Regular, Bold, ...).
    --tracking adds that many pixels after every character (letter spacing).
    --kana adds hiragana, katakana and Japanese punctuation (the same set as kana.fnt).
"""
import argparse
import os

from PIL import Image, ImageDraw, ImageFont

ASCII = [chr(c) for c in range(32, 127)]
KANA_RANGES = [
    (0x3000, 0x3003), (0x3005, 0x3015), (0x301C, 0x301D), (0x301F, 0x301F),
    (0x3041, 0x3093), (0x309B, 0x309E), (0x30A1, 0x30F6), (0x30FB, 0x30FE),
]
KANA = [chr(c) for start, end in KANA_RANGES for c in range(start, end + 1)]
SPACING = 2


def render_glyphs(font, chars, tracking):
    ascent, _ = font.getmetrics()
    glyphs = []
    for ch in chars:
        x0, y0, x1, y1 = font.getbbox(ch, anchor="ls")
        glyph = {
            "id": ord(ch),
            "xadvance": round(font.getlength(ch)) + tracking,
            "xoffset": x0,
            "yoffset": ascent + y0,
            "image": None,
        }
        if x1 > x0 and y1 > y0:
            image = Image.new("L", (x1 - x0, y1 - y0), 0)
            ImageDraw.Draw(image).text((-x0, -y0), ch, font=font, fill=255, anchor="ls")
            glyph["image"] = image
        glyphs.append(glyph)
    return glyphs


def pack(glyphs):
    """Shelf-pack glyph images into the smallest power-of-two square atlas that fits."""
    images = sorted((g for g in glyphs if g["image"]), key=lambda g: -g["image"].height)
    size = 64
    while True:
        x = y = row_height = 0
        fits = True
        for g in images:
            w, h = g["image"].size
            if x + w > size:
                x, y, row_height = 0, y + row_height + SPACING, 0
            if y + h > size:
                fits = False
                break
            g["x"], g["y"] = x, y
            x += w + SPACING
            row_height = max(row_height, h)
        if fits:
            return size
        size *= 2


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("font")
    parser.add_argument("size", type=int)
    parser.add_argument("out")
    parser.add_argument("--style", help="named style of a variable font, e.g. Regular")
    parser.add_argument("--tracking", type=int, default=0, help="extra pixels after every character")
    parser.add_argument("--kana", action="store_true", help="also render hiragana and katakana")
    args = parser.parse_args()

    font = ImageFont.truetype(args.font, args.size)
    if args.style:
        font.set_variation_by_name(args.style)

    ascent, descent = font.getmetrics()
    glyphs = render_glyphs(font, ASCII + (KANA if args.kana else []), args.tracking)
    atlas_size = pack(glyphs)

    alpha = Image.new("L", (atlas_size, atlas_size), 0)
    for g in glyphs:
        if g["image"]:
            alpha.paste(g["image"], (g["x"], g["y"]))
    white = Image.new("L", alpha.size, 255)
    Image.merge("RGBA", (white, white, white, alpha)).save(args.out + ".png", optimize=True)

    family, style = font.getname()
    png_name = os.path.basename(args.out) + ".png"
    lines = [
        f'info face="{family} {args.style or style}" size={args.size} bold=0 italic=0 charset="" unicode=1 '
        f"stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing={SPACING},{SPACING} outline=0",
        f"common lineHeight={ascent + descent} base={ascent} scaleW={atlas_size} scaleH={atlas_size} pages=1 "
        "packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4",
        f'page id=0 file="{png_name}"',
        f"chars count={len(glyphs)}",
    ]
    for g in glyphs:
        image = g["image"]
        w, h = image.size if image else (0, 0)
        lines.append(
            f"char id={g['id']} x={g.get('x', 0)} y={g.get('y', 0)} width={w} height={h} "
            f"xoffset={g['xoffset']} yoffset={g['yoffset']} xadvance={g['xadvance']} page=0 chnl=15"
        )
    with open(args.out + ".fnt", "w") as f:
        f.write("\n".join(lines) + "\n")

    print(f"{args.out}.fnt: lineHeight={ascent + descent} atlas={atlas_size}x{atlas_size}")


if __name__ == "__main__":
    main()
