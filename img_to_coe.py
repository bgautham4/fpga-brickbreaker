#!/usr/bin/env python

from PIL import Image
from sys import argv

INPUT_IMAGE = argv[1]
OUTPUT_COE = "image.coe"

WIDTH = 160
HEIGHT = 120

def rgb888_to_rgb444(r, g, b):
    r4 = r >> 4
    g4 = g >> 4
    b4 = b >> 4
    return (r4 << 8) | (g4 << 4) | b4


img = Image.open(INPUT_IMAGE).convert("RGB")
img = img.resize((WIDTH, HEIGHT), Image.LANCZOS)

with open(OUTPUT_COE, "w") as f:
    f.write("memory_initialization_radix=16;\n")
    f.write("memory_initialization_vector=\n")

    for y in range(HEIGHT):
        for x in range(WIDTH):

            r, g, b = img.getpixel((x, y))
            rgb444 = rgb888_to_rgb444(r, g, b)

            value = f"{rgb444:03X}"

            if not (y == HEIGHT-1 and x == WIDTH-1):
                f.write(value + ",\n")
            else:
                f.write(value + ";\n")

print("Generated:", OUTPUT_COE)
