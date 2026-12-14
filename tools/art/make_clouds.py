#!/usr/bin/env python3
"""Generate crisp stylised cloud billboards (transparent PNG): union of solid lobes, flat-ish base, soft top light."""
import os, numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "textures")
os.makedirs(OUT, exist_ok=True)


def make_cloud(seed, path, width=640, height=320, wide=True):
    rng = np.random.default_rng(seed)
    W, H = width, height
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    u = xx / W
    v = yy / H
    alpha = np.zeros((H, W), dtype=np.float32)
    # lobes along an arch: bigger in the middle, smaller at the shoulders
    n = 13 if wide else 11
    x0, x1 = 0.10, 0.90
    lobes = []
    for i in range(n):
        f = i / (n - 1)
        cx = x0 + (x1 - x0) * f + rng.uniform(-0.018, 0.018)
        arch = np.sin(np.pi * f) ** 0.8
        cy = (0.66 if wide else 0.68) - (0.22 if wide else 0.26) * arch * rng.uniform(0.72, 1.0)
        r = (0.075 + 0.085 * arch) * rng.uniform(0.86, 1.16)
        rx = r * rng.uniform(1.25, 1.65)
        ry = r * rng.uniform(0.95, 1.2)
        lobes.append((cx, cy, rx, ry))
    # a few extra top puffs for fluffiness
    for k in range(4):
        f = rng.uniform(0.25, 0.75)
        cx = x0 + (x1 - x0) * f
        cy = 0.48 - 0.08 * rng.random()
        r = rng.uniform(0.075, 0.105)
        lobes.append((cx, cy, r * 1.3, r))
    for cx, cy, rx, ry in lobes:
        d = np.sqrt(((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2)
        a = np.clip((1.0 - d) / 0.085, 0.0, 1.0)
        alpha = np.maximum(alpha, a)
    # flatten underside gently + fade at side borders
    base_line = 0.79 + 0.022 * np.sin(u * 13.0 + seed)
    under = np.clip((v - base_line) / 0.035, 0.0, 1.0)
    alpha *= (1.0 - 0.92 * under)
    alpha *= np.clip(u / 0.035, 0.0, 1.0) * np.clip((1.0 - u) / 0.035, 0.0, 1.0)
    # slight overall softening for painted edges
    alpha = gaussian_filter(alpha, sigma=1.1)
    # shading: bright cream top, cool blue-grey belly, subtle lobe highlights
    top_c = np.array([1.0, 0.985, 0.94], dtype=np.float32)
    bot_c = np.array([0.76, 0.83, 0.94], dtype=np.float32)
    t = np.clip((v - 0.38) / 0.42, 0.0, 1.0)[..., None]
    rgb = top_c * (1.0 - t) + bot_c * t
    # soft internal puff shading from metaball-like field
    field = np.zeros((H, W), dtype=np.float32)
    for cx, cy, rx, ry in lobes:
        field += np.exp(-(((u - cx) / (rx * 0.9)) ** 2 + ((v - cy) / (ry * 0.9)) ** 2) * 1.5)
    field = np.clip(field / 2.2, 0.0, 1.0)
    rgb = np.clip(rgb * (0.93 + 0.12 * field[..., None]) + 0.05 * np.exp(-((v - 0.42) / 0.16) ** 2)[..., None], 0.0, 1.0)
    img = np.zeros((H, W, 4), dtype=np.uint8)
    img[..., :3] = (rgb * 255).astype(np.uint8)
    img[..., 3] = (np.clip(alpha, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(path)
    cov = float((alpha > 0.5).mean())
    print("wrote", path, os.path.getsize(path), "coverage %.3f" % cov)


make_cloud(7, os.path.join(OUT, "cloud_a.png"), wide=True)
make_cloud(23, os.path.join(OUT, "cloud_b.png"), wide=False)
