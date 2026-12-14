#!/usr/bin/env python3
"""Crop (pixel coords) and upscale for close inspection. Usage: crop_up.py in out x0 y0 x1 y1 [scale]"""
import sys
from PIL import Image
im = Image.open(sys.argv[1])
out = sys.argv[2]
x0, y0, x1, y1 = [int(v) for v in sys.argv[3:7]]
scale = float(sys.argv[7]) if len(sys.argv) > 7 else 2.5
c = im.crop((x0, y0, x1, y1))
c = c.resize((int(c.width * scale), int(c.height * scale)), Image.LANCZOS)
c.save(out)
print("saved", out, c.size)
