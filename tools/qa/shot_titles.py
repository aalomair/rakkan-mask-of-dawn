#!/usr/bin/env python3
"""Capture title EN/AR + AR panels at 1280x720 for layout review."""
import http.server, socketserver, threading, functools, os, time, json
from playwright.sync_api import sync_playwright
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUILD = os.path.join(ROOT, "build")
OUT = os.path.join(ROOT, "qa_shots")

class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass

def main():
    socketserver.TCPServer.allow_reuse_address = True
    srv = socketserver.TCPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=BUILD))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    port = srv.server_address[1]
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path="/usr/bin/google-chrome", headless=True,
            args=["--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
                  "--ignore-gpu-blocklist", "--enable-webgl", "--disable-dev-shm-usage", "--mute-audio"])
        page = browser.new_context(viewport={"width": 1280, "height": 720}).new_page()
        def call(m, a=None):
            r = page.evaluate("([m,a]) => window.rakkanDebug.call(m,a)", [m, a])
            return json.loads(r) if isinstance(r, str) else r
        page.goto(f"http://127.0.0.1:{port}/index.html?qa=1", wait_until="load", timeout=60000)
        for _ in range(90):
            time.sleep(0.5)
            try:
                if page.evaluate("!!window.rakkanStateJson && typeof window.rakkanDebug === 'object' && !!window.rakkanDebug"): break
            except Exception: pass
        time.sleep(2.0)
        page.screenshot(path=os.path.join(OUT, "layout_title_en.png"))
        call("setLang", {"lang": "ar"}); time.sleep(2.0)
        page.screenshot(path=os.path.join(OUT, "layout_title_ar.png"))
        call("openPanel", {"panel": "settings"}); time.sleep(1.4)
        page.screenshot(path=os.path.join(OUT, "layout_settings_ar.png"))
        call("openPanel", {"panel": "controls"}); time.sleep(1.4)
        page.screenshot(path=os.path.join(OUT, "layout_controls_ar.png"))
        call("openPanel", {"panel": "credits"}); time.sleep(1.4)
        page.screenshot(path=os.path.join(OUT, "layout_credits_ar.png"))
        call("closePanel"); time.sleep(1.0)
        call("setLang", {"lang": "en"}); time.sleep(1.2)
        # Settings at 1280x720 EN
        call("openPanel", {"panel": "settings"}); time.sleep(1.4)
        page.screenshot(path=os.path.join(OUT, "layout_settings_en.png"))
        browser.close()
    srv.shutdown()

if __name__ == "__main__":
    main()
