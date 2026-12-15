#!/usr/bin/env python3
"""Build the Cloudflare Pages deployment folder (dist-pages/).

Cloudflare Pages rejects any single file over 25 MiB, while Godot 4.8's
single-threaded web template ships a ~30.5 MiB index.wasm. This script:
  * copies the static export,
  * replaces index.wasm with a Brotli-compressed index.wasm.br (~7 MiB),
  * patches index.js so Emscripten requests index.wasm.br (the browser
    transparently decodes it via the Content-Encoding: br response header),
  * updates the GODOT_CONFIG fileSizes entry so the loading bar tracks the
    compressed download size,
  * writes _headers (wasm MIME + Content-Encoding: br + security/cache policy)
  * and a .gdignore so Godot never imports the staging folder.

Run with the system Python (needs `brotli`):
    python3 tools/web/make_pages.py
Deploy:
    wrangler pages deploy dist-pages --project-name rakkan --branch main
"""
import os, re, shutil, sys

try:
    import brotli
except ImportError:
    sys.exit("make_pages.py needs the 'brotli' module (system python3 has it here).")

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUILD = os.path.join(ROOT, "build")
DIST = os.path.join(ROOT, "dist-pages")

HEADERS = """/*
  X-Content-Type-Options: nosniff
  Referrer-Policy: strict-origin-when-cross-origin
  Permissions-Policy: camera=(), microphone=(), geolocation=(), payment=(), usb=()

/index.html
  Cache-Control: public, max-age=0, must-revalidate

/index.wasm.br
  Content-Type: application/wasm
  Content-Encoding: br
  Cache-Control: public, max-age=3600

/index.pck
  Cache-Control: public, max-age=3600

/index.js
  Cache-Control: public, max-age=0, must-revalidate
"""


def main() -> None:
    if not os.path.isfile(os.path.join(BUILD, "index.wasm")):
        sys.exit("build/index.wasm not found — export the Web build first.")
    if os.path.isdir(DIST):
        shutil.rmtree(DIST)
    os.makedirs(DIST)
    for name in sorted(os.listdir(BUILD)):
        if name in ("index.wasm", "index.apple-touch-icon.png.import", "index.icon.png.import", "index.png.import"):
            continue
        src = os.path.join(BUILD, name)
        if os.path.isfile(src):
            shutil.copy2(src, os.path.join(DIST, name))

    # 1) Brotli-compress the wasm so every Pages asset stays under 25 MiB.
    with open(os.path.join(BUILD, "index.wasm"), "rb") as f:
        raw = f.read()
    comp = brotli.compress(raw, quality=11, lgwin=24)
    with open(os.path.join(DIST, "index.wasm.br"), "wb") as f:
        f.write(comp)
    if len(comp) >= 25 * 1024 * 1024:
        sys.exit(f"compressed wasm is still {len(comp)} bytes (Pages limit is 25 MiB)")

    # 2) Patch index.js: Godot's Engine.load preloads `${loadPath}.wasm` via the
    # Preloader, and Emscripten's locateFile has a `.wasm` fallback. Point both at
    # index.wasm.br (the browser transparently decodes it via Content-Encoding: br).
    js_path = os.path.join(DIST, "index.js")
    with open(js_path, "r", encoding="utf-8") as f:
        js = f.read()
    needle = "preloader.loadPromise(`${loadPath}.wasm`, size, true)"
    if js.count(needle) != 1:
        sys.exit(f"unexpected index.js: Engine.load wasm preload found {js.count(needle)} times")
    js = js.replace(needle, "preloader.loadPromise(`${loadPath}.wasm.br`, size, true)")
    needle2 = "return `${loadPath}.wasm`;"
    if js.count(needle2) != 1:
        sys.exit(f"unexpected index.js: locateFile .wasm return found {js.count(needle2)} times")
    js = js.replace(needle2, "return `${loadPath}.wasm.br`;")
    with open(js_path, "w", encoding="utf-8") as f:
        f.write(js)

    # 3) Patch GODOT_CONFIG.fileSizes so the loading bar measures compressed bytes.
    html_path = os.path.join(DIST, "index.html")
    with open(html_path, "r", encoding="utf-8") as f:
        html = f.read()
    pattern = re.compile(r'"index\.wasm":\d+')
    if len(pattern.findall(html)) != 1:
        sys.exit("unexpected index.html: index.wasm fileSize entry missing")
    html = pattern.sub(f'"index.wasm":{len(comp)}', html)
    with open(html_path, "w", encoding="utf-8") as f:
        f.write(html)

    # 4) Pages headers + Godot ignore marker.
    with open(os.path.join(DIST, "_headers"), "w", encoding="utf-8") as f:
        f.write(HEADERS)
    with open(os.path.join(DIST, ".gdignore"), "w", encoding="utf-8") as f:
        f.write("")

    pck = os.path.getsize(os.path.join(DIST, "index.pck"))
    print(f"dist-pages ready: index.wasm {len(raw)/1048576:.1f} MiB -> index.wasm.br {len(comp)/1048576:.2f} MiB "
          f"({(1-len(comp)/len(raw))*100:.0f}% smaller), index.pck {pck/1048576:.2f} MiB")
    big = [(n, os.path.getsize(os.path.join(DIST, n))) for n in os.listdir(DIST) if os.path.isfile(os.path.join(DIST, n))]
    for n, sz in sorted(big, key=lambda t: -t[1])[:5]:
        print(f"  {sz/1048576:7.2f} MiB  {n}")


if __name__ == "__main__":
    main()
