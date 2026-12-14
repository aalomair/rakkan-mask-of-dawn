#!/usr/bin/env python3
"""Pixel stats + optional crop for a screenshot. Usage: stats.py <img> [out_crop.png x0 y0 x1 y1]"""
import sys
from PIL import Image
import numpy as np

im = Image.open(sys.argv[1]).convert("RGB")
a = np.asarray(im).astype(float)
h, w, _ = a.shape
print("size", w, h, "mean", a.mean(axis=(0, 1)).round(1))
print("grid: mean-luma / %pixels>245 (rows top->bottom, cols left->right)")
rows, cols = 4, 6
for r in range(rows):
    row = []
    for c in range(cols):
        cell = a[r * h // rows:(r + 1) * h // rows, c * w // cols:(c + 1) * w // cols]
        lum = cell.mean(axis=2)
        row.append("%3d/%2d" % (int(lum.mean()), int((lum > 245).mean() * 100)))
    print(" ".join(row))
if len(sys.argv) >= 7:
    x0, y0, x1, y1 = [float(v) for v in sys.argv[3:7]]
    box = (int(w * x0), int(h * y0), int(w * x1), int(h * y1))
    im.crop(box).save(sys.argv[2])
    print("crop saved", sys.argv[2], box)
