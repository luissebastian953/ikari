#!/usr/bin/env python3
"""Fit the mood icons into MoodIndicator's box, ready for the watch.

Reads the full-size icons in resources/drawables/icons/ (enraged, irritated, normal, resting .png),
trims their transparent margins and shrinks each to fit a BOX x BOX square, keeping its proportions.
Writes them to resources/drawables/icons/sized/, which drawables.xml uses.

Shrinking here instead of with scaleX/scaleY in drawables.xml keeps the edges smooth: the Connect IQ
compiler scales in one bicubic step, which skips most source pixels when shrinking this much.
Needs Pillow (pip install pillow).

Usage:
    python3 tools/icons.py [--box 150]
"""
import argparse
import os

from PIL import Image

ICONS = ["enraged", "irritated", "normal", "resting"]
FOLDER = os.path.join(os.path.dirname(__file__), "..", "resources", "drawables", "icons")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--box", type=int, default=150, help="size of MoodIndicator's box (MainView)")
    args = parser.parse_args()

    out_folder = os.path.join(FOLDER, "sized")
    os.makedirs(out_folder, exist_ok=True)

    for name in ICONS:
        image = Image.open(os.path.join(FOLDER, name + ".png")).convert("RGBA")
        image = image.crop(image.getchannel("A").getbbox())

        scale = args.box / max(image.size)
        size = (round(image.width * scale), round(image.height * scale))

        # Premultiplied alpha, so transparent pixels don't darken the edges.
        sized = image.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
        sized.save(os.path.join(out_folder, name + ".png"), optimize=True)

        print(f"{name}: {image.width}x{image.height} -> {size[0]}x{size[1]}")


if __name__ == "__main__":
    main()
