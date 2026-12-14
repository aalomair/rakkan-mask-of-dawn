#!/usr/bin/env python3
"""Composite a transparent PNG on a solid background for preview. Usage: preview_png.py in out [bg_hex] [scale]"""
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGBA")
bg = Image.new("RGBA", im.size, tuple(int(sys.argv[3][i:i+2], 16) for i in (0, 2, 4)) + (255,)) if len(sys.argv) > 3 else Image.new("RGBA", im.size, (7, 24, 43, 255))
bg.alpha_composite(im)
if len(sys.argv) > 4:
    s = float(sys.argv[4]); bg = bg.resize((int(bg.width * s), int(bg.height * s)), Image.LANCZOS)
bg.convert("RGB").save(sys.argv[2])
print("saved", sys.argv[2], bg.size)
