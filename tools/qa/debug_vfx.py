#!/usr/bin/env python3
"""Narrow the 'Lambda capture freed' source: clear active VFX mid-play and watch console."""
import http.server, socketserver, threading, functools, os, sys, time, json
from playwright.sync_api import sync_playwright
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUILD = os.path.join(ROOT, "build")
T0 = time.time()
ERRS = []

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
        def on_console(m):
            if m.type in ("error", "warning"):
                ERRS.append((round(time.time() - T0, 2), m.text)); log("CONSOLE", m.type, m.text[:160])
        page.on("console", on_console)
        def call(m, a=None):
            r = page.evaluate("([m,a]) => window.rakkanDebug.call(m,a)", [m, a])
            return json.loads(r) if isinstance(r, str) else r
        page.goto(f"http://127.0.0.1:{port}/index.html?qa=1", wait_until="load", timeout=60000)
        for _ in range(80):
            time.sleep(0.5)
            try:
                if page.evaluate("!!window.rakkanStateJson && typeof window.rakkanDebug === 'object' && !!window.rakkanDebug"): break
            except Exception: pass
        log("title ready", call("getState").get("mode"))
        call("startStage"); time.sleep(1.2); log("stage started", call("getState").get("mode"), "errs", len(ERRS))
        # trigger lots of VFX via teleporting and spins / crates
        call("teleport", {"s": 8.1, "lat": 0.0}); time.sleep(0.5)
        for i in range(3):
            page.keyboard.down("KeyJ"); time.sleep(0.1); page.keyboard.up("KeyJ"); time.sleep(0.8)
        log("after spin crates", (call("getState").get("stage") or {}).get("crates_broken"), "errs", len(ERRS))
        # spawn explicit vfx through clear: call award fruits doesn't make tweens. Trigger switch vfx then clear immediately.
        call("teleport", {"s": 400.0, "lat": 0.0}); time.sleep(0.8)
        call("activateSwitch"); 
        time.sleep(0.05)
        log("before clearVfx errs", len(ERRS)); call("clearVfx"); log("cleared vfx")
        for i in range(6):
            time.sleep(0.5); log("wait", i, "errs", len(ERRS))
        browser.close()
    srv.shutdown()
    log("TOTAL ERR", len(ERRS))

if __name__ == "__main__":
    main()
