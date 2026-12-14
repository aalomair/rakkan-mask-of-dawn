#!/usr/bin/env python3
"""Render the EN/AR title lockups as transparent PNGs with headless Chromium (SVG + bundled fonts)."""
import base64, math, os, time
from playwright.sync_api import sync_playwright

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "ui")
os.makedirs(OUT, exist_ok=True)
ICON = os.path.join(ROOT, "icon.svg")
FONTS = os.path.join(ROOT, "assets", "fonts")

def data_uri(path, mime):
    return f"data:{mime};base64," + base64.b64encode(open(path, "rb").read()).decode()

ICON_URI = data_uri(ICON, "image/svg+xml")
LILITA = data_uri(os.path.join(FONTS, "LilitaOne-Regular.ttf"), "font/ttf")
LALEZAR = data_uri(os.path.join(FONTS, "Lalezar-Regular.ttf"), "font/ttf")

def defs(font_uri, family):
    return f'''
  <defs>
    <linearGradient id="gold" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#fff9e6"/><stop offset="0.30" stop-color="#ffe27f"/>
      <stop offset="0.60" stop-color="#ffc13b"/><stop offset="1" stop-color="#ef7714"/>
    </linearGradient>
    <linearGradient id="sub" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#fff6da"/><stop offset="1" stop-color="#ffb443"/>
    </linearGradient>
    <linearGradient id="ribbon" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0" stop-color="#2fe0d0"/><stop offset="1" stop-color="#2fe0d0" stop-opacity="0"/>
    </linearGradient>
    <radialGradient id="sun" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="#fff6cf" stop-opacity="0.9"/><stop offset="0.5" stop-color="#ffc857" stop-opacity="0.35"/>
      <stop offset="1" stop-color="#ffc857" stop-opacity="0"/>
    </radialGradient>
    <filter id="shadow" x="-25%" y="-25%" width="150%" height="160%">
      <feDropShadow dx="0" dy="9" stdDeviation="0" flood-color="#02080f" flood-opacity="0.65"/>
    </filter>
    <style>
      @font-face {{ font-family: '{family}'; src: url('{font_uri}') format('truetype'); }}
      .word {{ font-family: '{family}'; }}
    </style>
  </defs>'''

def rays(cx, cy, r0, r1, count=12, opacity=0.28):
    out = []
    for i in range(count):
        a = (i / count) * math.tau
        da = math.radians(4.2)
        out.append(f'<polygon points="{cx + r0 * math.cos(a - da):.1f},{cy + r0 * math.sin(a - da):.1f} {cx + r1 * math.cos(a):.1f},{cy + r1 * math.sin(a):.1f} {cx + r0 * math.cos(a + da):.1f},{cy + r0 * math.sin(a + da):.1f}" fill="#ffc857" opacity="{opacity}"/>')
    return "".join(out)

def svg_en():
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="1020" height="420" viewBox="0 0 1020 420">
{defs(LILITA, "Lilita")}
<circle cx="176" cy="152" r="140" fill="url(#sun)"/>
{rays(176, 152, 104, 144)}
<image href="{ICON_URI}" x="26" y="8" width="280" height="280"/>
<g filter="url(#shadow)">
  <text x="326" y="212" class="word" font-size="160" letter-spacing="5" fill="#071a2e" stroke="#071a2e" stroke-width="30" stroke-linejoin="round">RAKKAN</text>
  <text x="326" y="204" class="word" font-size="160" letter-spacing="5" fill="url(#gold)" stroke="#071a2e" stroke-width="19" stroke-linejoin="round" paint-order="stroke fill">RAKKAN</text>
  <text x="326" y="204" class="word" font-size="160" letter-spacing="5" fill="none" stroke="#fff9e8" stroke-opacity="0.5" stroke-width="2.2" paint-order="stroke">RAKKAN</text>
</g>
<g filter="url(#shadow)">
  <text x="334" y="280" class="word" font-size="44" letter-spacing="5" fill="url(#sub)" stroke="#071a2e" stroke-width="9" stroke-linejoin="round" paint-order="stroke fill">&#38; THE MASK OF DAWN</text>
</g>
<rect x="336" y="306" width="620" height="5" rx="2.5" fill="url(#ribbon)"/>
<g transform="translate(336,306)">
  <polygon points="0,-9 9,0 0,9 -9,0" fill="#2fe0d0" stroke="#071a2e" stroke-width="3"/>
</g>
<g opacity="0.94">
  <rect x="336" y="336" width="56" height="4" rx="2" fill="#ffc857"/>
  <rect x="400" y="336" width="22" height="4" rx="2" fill="#2fe0d0"/>
  <text x="438" y="346" class="word" font-size="26" fill="#d8ecf5" letter-spacing="2.4">SHORE OF THE FIRST DAWN</text>
</g>
</svg>'''

def svg_ar():
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="900" height="450" viewBox="0 0 900 450">
{defs(LALEZAR, "Lalezar")}
<circle cx="178" cy="160" r="146" fill="url(#sun)"/>
{rays(178, 160, 108, 152)}
<image href="{ICON_URI}" x="20" y="14" width="280" height="280"/>
<g filter="url(#shadow)">
  <text x="312" y="228" class="word" font-size="268" fill="#071a2e" stroke="#071a2e" stroke-width="32" stroke-linejoin="round">رَكّان</text>
  <text x="312" y="218" class="word" font-size="268" fill="url(#gold)" stroke="#071a2e" stroke-width="20" stroke-linejoin="round" paint-order="stroke fill">رَكّان</text>
  <text x="312" y="218" class="word" font-size="268" fill="none" stroke="#fff9e8" stroke-opacity="0.42" stroke-width="2.2" paint-order="stroke">رَكّان</text>
</g>
<g filter="url(#shadow)">
  <text x="322" y="316" class="word" font-size="76" fill="url(#sub)" stroke="#071a2e" stroke-width="11" stroke-linejoin="round" paint-order="stroke fill">وقناعُ الشُّروق</text>
</g>
<rect x="320" y="340" width="540" height="5" rx="2.5" fill="url(#ribbon)"/>
<g transform="translate(320,340)">
  <polygon points="0,-9 9,0 0,9 -9,0" fill="#2fe0d0" stroke="#071a2e" stroke-width="3"/>
</g>
<g opacity="0.94">
  <rect x="322" y="372" width="56" height="4" rx="2" fill="#ffc857"/>
  <rect x="386" y="372" width="22" height="4" rx="2" fill="#2fe0d0"/>
  <text x="424" y="384" class="word" font-size="31" fill="#d8ecf5">شاطئ الفجر الأوّل</text>
</g>
</svg>'''

def main():
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path="/usr/bin/google-chrome", headless=True, args=["--no-sandbox", "--force-color-profile=srgb"])
        for name, svg, w, h in [("logo_en", svg_en(), 1020, 420), ("logo_ar", svg_ar(), 900, 450)]:
            page = browser.new_page(viewport={"width": w, "height": h}, device_scale_factor=2)
            page.set_content(f'<!doctype html><html><head><meta charset="utf-8"><style>html,body{{margin:0;padding:0;background:transparent;}}svg{{display:block;}}</style></head><body>{svg}</body></html>', wait_until="load")
            page.evaluate("document.fonts.ready")
            time.sleep(0.8)
            out = os.path.join(OUT, name + ".png")
            page.screenshot(path=out, omit_background=True, clip={"x": 0, "y": 0, "width": w, "height": h})
            print("wrote", out, os.path.getsize(out))
            page.close()
        browser.close()

if __name__ == "__main__":
    main()
