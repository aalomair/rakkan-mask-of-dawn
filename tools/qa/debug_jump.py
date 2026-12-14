#!/usr/bin/env python3
"""Debug jump / double-jump / slam timing using the QA bridge."""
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
        page.on("console", lambda m: errs.append(m.text) if m.type == "error" else None)
        def call(m, a=None):
            r = page.evaluate("([m,a]) => window.rakkanDebug.call(m,a)", [m, a])
            return json.loads(r) if isinstance(r, str) else r
        def gs():
            return (call("getState") or {}).get("stage") or {}
        def tap(k, hold=0.1):
            page.keyboard.down(k); time.sleep(hold); page.keyboard.up(k)
        page.goto(f"http://127.0.0.1:{port}/index.html?qa=1", wait_until="load", timeout=60000)
        for _ in range(80):
            time.sleep(0.5)
            try:
                if page.evaluate("!!window.rakkanStateJson && typeof window.rakkanDebug === 'object' && !!window.rakkanDebug"): break
            except Exception: pass
        call("startStage")
        for _ in range(20):
            time.sleep(0.4)
            if gs().get("on_floor") is True: break
        call("teleport", {"s": 24.0, "lat": 0.0}); time.sleep(1.5)
        s = gs(); log("start", {k: s.get(k) for k in ("s", "y", "on_floor", "air_jumps")})
        # --- single + double jump
        tap("Space")
        t = time.time(); air = None
        while time.time() - t < 8.0:
            s = gs(); log("  after jump1", {k: s.get(k) for k in ("y", "on_floor", "air_jumps")})
            if s.get("on_floor") is False and s.get("air_jumps") == 1:
                air = s; break
            time.sleep(0.15)
        if air:
            tap("Space")
            t = time.time(); best = 0.0; saw_zero = False
            while time.time() - t < 6.0:
                s = gs(); log("  after jump2", {k: s.get(k) for k in ("y", "on_floor", "air_jumps", "slamming")})
                if s.get("air_jumps") == 0: saw_zero = True
                best = max(best, s.get("y", 0.0))
                if s.get("on_floor") is True and best > 0: break
                time.sleep(0.15)
            log("DOUBLE RESULT saw_zero=", saw_zero, "best_y=", best)
        # wait floor
        for _ in range(30):
            if gs().get("on_floor") is True:
                break
            time.sleep(0.3)
        time.sleep(1.2)
        log("floor before slam", {k: gs().get(k) for k in ("y", "on_floor", "air_jumps")})
        # --- slam
        tap("Space")
        t = time.time(); air = None
        while time.time() - t < 8.0:
            s = gs()
            if s.get("on_floor") is False and s.get("air_jumps") == 1 and s.get("y", 0.0) > 1.2:
                air = s; log("  air for slam", {k: s.get(k) for k in ("y", "on_floor", "air_jumps", "slamming")}); break
            time.sleep(0.12)
        if air:
            slam0 = s.get("slam_count", 0)
            tap("KeyC")
            t = time.time(); slammed = False
            while time.time() - t < 5.0:
                s = gs(); log("  after C", {k: s.get(k) for k in ("y", "on_floor", "air_jumps", "slamming", "slam_count")})
                if s.get("slam_count", 0) > slam0: slammed = True
                if s.get("on_floor") is True: break
                time.sleep(0.12)
            log("SLAM RESULT", slammed)
        log("errors", len(errs), errs[:3])
        browser.close()
    srv.shutdown()

if __name__ == "__main__":
    main()
