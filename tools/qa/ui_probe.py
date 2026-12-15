#!/usr/bin/env python3
"""Quick UI probe: opens title / settings / controls and saves screenshots + QA state."""
import functools, http.server, os, socketserver, threading, time, json
from playwright.sync_api import sync_playwright

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUILD = os.path.abspath(os.environ.get("RAKKAN_DIST") or os.path.join(ROOT, "build"))
OUT = os.path.join(ROOT, "qa_shots")


class Quiet(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".br": "application/wasm"}

    def end_headers(self):
        if self.path.split("?", 1)[0].endswith(".br"):
            self.send_header("Content-Encoding", "br")
        super().end_headers()

    def log_message(self, *a):
        pass


socketserver.ThreadingTCPServer.allow_reuse_address = True
srv = socketserver.ThreadingTCPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=BUILD))
srv.daemon_threads = True
port = srv.server_address[1]
threading.Thread(target=srv.serve_forever, daemon=True).start()

def state(page):
    return page.evaluate("() => { try { return JSON.parse(window.rakkanStateJson); } catch(e) { return null; } }")

with sync_playwright() as p:
    browser = p.chromium.launch(executable_path="/usr/bin/google-chrome", headless=True, args=[
        "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
        "--ignore-gpu-blocklist", "--mute-audio"])
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    page.goto(f"http://127.0.0.1:{port}/index.html?qa=1", wait_until="domcontentloaded")
    page.wait_for_function("() => { try { return JSON.parse(window.rakkanStateJson).mode === 'title'; } catch(e) { return false; } }", timeout=60000)
    time.sleep(1.0)
    page.screenshot(path=os.path.join(OUT, "ui_title.png"))
    for panel, fn in [("settings", "ui_settings.png"), ("controls", "ui_controls.png"), ("credits", "ui_credits.png")]:
        page.evaluate("(pn) => window.rakkanDebug.call('openPanel', {panel: pn})", panel)
        time.sleep(1.2)
        page.screenshot(path=os.path.join(OUT, fn))
        page.evaluate("() => window.rakkanDebug.call('closePanel')")
        time.sleep(0.3)
    print("UI probe saved")
    browser.close()
srv.shutdown()
