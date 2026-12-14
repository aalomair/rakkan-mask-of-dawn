#!/usr/bin/env python3
"""Targeted UI keyboard test: focus chain, Enter on Language (must not start game), toggling back."""
import http.server, socketserver, threading, functools, os, time, json
from playwright.sync_api import sync_playwright
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUILD = os.path.join(ROOT, "build")
T0 = time.time()

class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass
def log(*a): print("[%6.2f]" % (time.time() - T0), *a, flush=True)

def main():
    socketserver.TCPServer.allow_reuse_address = True
    srv = socketserver.TCPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=BUILD))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    port = srv.server_address[1]
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path="/usr/bin/google-chrome", headless=True,
            args=["--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
                  "--ignore-gpu-blocklist", "--enable-webgl", "--disable-dev-shm-usage", "--autoplay-policy=no-user-gesture-required", "--mute-audio"])
        page = browser.new_context(viewport={"width": 1280, "height": 720}).new_page()
        errs = []
        page.on("console", lambda m: errs.append(m.text) if m.type in ("error", "warning") else None)
        def call(m, a=None):
            r = page.evaluate("([m,a]) => window.rakkanDebug.call(m,a)", [m, a])
            return json.loads(r) if isinstance(r, str) else r
        def st():
            return call("getState") or {}
        def tap(k, hold=0.1):
            page.keyboard.down(k); time.sleep(hold); page.keyboard.up(k)
        page.goto(f"http://127.0.0.1:{port}/index.html?qa=1", wait_until="load", timeout=60000)
        for _ in range(80):
            time.sleep(0.5)
            try:
                if page.evaluate("!!window.rakkanStateJson && typeof window.rakkanDebug === 'object' && !!window.rakkanDebug"): break
            except Exception: pass
        time.sleep(1.5)
        log("initial", {k: st().get(k) for k in ("mode", "lang", "focus", "audio_unlocked")})
        call("openPanel", {"panel": "settings"}); time.sleep(0.8)
        log("panel", {k: st().get(k) for k in ("mode", "lang", "panel", "focus")})
        call("closePanel"); time.sleep(1.2)
        log("after closePanel", {k: st().get(k) for k in ("mode", "lang", "panel", "focus")})
        for i in range(3):
            tap("ArrowDown"); time.sleep(0.45)
        log("after 3 downs", {k: st().get(k) for k in ("mode", "lang", "focus")})
        tap("Enter")
        for i in range(6):
            time.sleep(0.6)
            log("after Enter on lang +%d" % i, {k: st().get(k) for k in ("mode", "lang", "rtl", "focus")})
            if st().get("lang") == "ar": break
        time.sleep(0.8)
        log("focus in AR", {k: st().get(k) for k in ("mode", "lang", "focus")})
        for i in range(3):
            tap("ArrowDown"); time.sleep(0.45)
        log("AR after 3 downs", {k: st().get(k) for k in ("mode", "lang", "focus")})
        tap("Enter")
        for i in range(6):
            time.sleep(0.6)
            log("AR Enter +%d" % i, {k: st().get(k) for k in ("mode", "lang", "focus")})
            if st().get("lang") == "en" and st().get("mode") == "title": break
        # Start with Enter on Play
        time.sleep(0.5)
        for i in range(6):
            if st().get("focus") == "PlayButton": break
            tap("ArrowUp"); time.sleep(0.4)
        log("before Play", {k: st().get(k) for k in ("mode", "lang", "focus")})
        tap("Enter")
        for i in range(10):
            time.sleep(0.4)
            s = st(); log("after Play Enter", {k: s.get(k) for k in ("mode", "cutscene", "cut_idx", "cut_elapsed", "cut_dur", "focus")})
            if s.get("mode") == "intro" and i >= 1: break
        log("errors", len(errs), errs[:2])
        browser.close()
    srv.shutdown()

if __name__ == "__main__":
    main()
