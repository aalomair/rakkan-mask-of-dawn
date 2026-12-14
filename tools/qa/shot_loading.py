#!/usr/bin/env python3
"""Capture the branded HTML loading overlay and report basic load health."""
import functools, http.server, os, socketserver, threading, time, json
from playwright.sync_api import sync_playwright

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUILD = os.path.join(ROOT, "build")
OUT = os.path.join(ROOT, "qa_shots")


class SlowHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def do_GET(self):
        if self.path.endswith(".pck") or self.path.endswith(".wasm"):
            time.sleep(6)
        super().do_GET()


socketserver.ThreadingTCPServer.allow_reuse_address = True
srv = socketserver.ThreadingTCPServer(("127.0.0.1", 0), functools.partial(SlowHandler, directory=BUILD))
port = srv.server_address[1]
srv.daemon_threads = True
threading.Thread(target=srv.serve_forever, daemon=True).start()

with sync_playwright() as p:
    browser = p.chromium.launch(executable_path="/usr/bin/google-chrome", headless=True, args=[
        "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
        "--ignore-gpu-blocklist", "--mute-audio"])
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    errs = []
    page.on("pageerror", lambda e: errs.append(str(e)))
    reqs = []
    page.on("request", lambda r: reqs.append(r.url.split("/")[-1]))
    page.goto(f"http://127.0.0.1:{port}/index.html?qa=1", wait_until="domcontentloaded")
    page.wait_for_function("() => { const s = document.getElementById('status'); return s && getComputedStyle(s).visibility === 'visible'; }", timeout=15000)
    time.sleep(1.2)
    page.screenshot(path=os.path.join(OUT, "00_loading.png"))
    counts = page.evaluate("""() => ({
        statusExists: !!document.querySelector('#status'),
        print: document.querySelector('#status') ? document.querySelector('#status').innerText.replace(/\\s+/g,' ').slice(0,220) : null,
        lockup: !!document.querySelector('.lockup'),
        subline: document.querySelector('.subline') ? document.querySelector('.subline').innerText : null,
        progress: !!document.querySelector('#status-progress'),
        foot: document.querySelector('.foot') ? document.querySelector('.foot').innerText : null
    })""")
    print("reqs:", reqs[:4])
    print(json.dumps(counts, ensure_ascii=False))
    print("errors:", errs[:2])
    browser.close()
srv.shutdown()
