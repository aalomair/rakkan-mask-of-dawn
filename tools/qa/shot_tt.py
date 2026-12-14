#!/usr/bin/env python3
"""Capture Time Trial opening (act banner + time-trial toast) to verify no overlap."""
import http.server, socketserver, threading, functools, os, time, json
from playwright.sync_api import sync_playwright
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUILD = os.path.join(ROOT, "build")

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
        errs = []
        page.on("console", lambda m: errs.append(m.text) if m.type in ("error", "warning") else None)
        def call(m, a=None):
            r = page.evaluate("([m,a]) => window.rakkanDebug.call(m,a)", [m, a])
            return json.loads(r) if isinstance(r, str) else r
        page.goto(f"http://127.0.0.1:{port}/index.html?qa=1", wait_until="load", timeout=60000)
        for _ in range(90):
            time.sleep(0.5)
            try:
                if page.evaluate("!!window.rakkanStateJson && typeof window.rakkanDebug === 'object' && !!window.rakkanDebug"): break
            except Exception: pass
        call("setTimeTrial", {"enabled": True})
        call("startStage")
        time.sleep(2.2)
        page.screenshot(path=os.path.join(ROOT, "qa_shots", "layout_time_trial.png"))
        print("state", (call("getState") or {}).get("mode"), "errs", len(errs), [e[:160] for e in errs], flush=True)
        browser.close()
    srv.shutdown()

if __name__ == "__main__":
    main()
