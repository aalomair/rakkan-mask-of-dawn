#!/usr/bin/env python3
"""Focused boss-HUD probe: starts the stage, triggers the switch, saves screenshots."""
import functools, http.server, os, socketserver, threading, time
from playwright.sync_api import sync_playwright

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUILD = os.path.join(ROOT, "build")
OUT = os.path.join(ROOT, "qa_shots")


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a):
        pass


socketserver.ThreadingTCPServer.allow_reuse_address = True
srv = socketserver.ThreadingTCPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=BUILD))
srv.daemon_threads = True
port = srv.server_address[1]
threading.Thread(target=srv.serve_forever, daemon=True).start()

with sync_playwright() as p:
    browser = p.chromium.launch(executable_path="/usr/bin/google-chrome", headless=True, args=[
        "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
        "--ignore-gpu-blocklist", "--mute-audio"])
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    page.goto(f"http://127.0.0.1:{port}/index.html?qa=1", wait_until="domcontentloaded")
    page.wait_for_function("() => { try { return JSON.parse(window.rakkanStateJson).mode === 'title'; } catch(e) { return false; } }", timeout=60000)
    page.evaluate("() => window.rakkanDebug.call('startStage')")
    page.wait_for_function("() => { try { return JSON.parse(window.rakkanStateJson).mode === 'playing'; } catch(e) { return false; } }", timeout=20000)
    page.evaluate("() => window.rakkanDebug.call('teleport', {s: 401.0, lat: 0.0})")
    time.sleep(4.0)
    page.evaluate("() => window.rakkanDebug.call('activateSwitch')")
    page.wait_for_function("() => { try { return JSON.parse(window.rakkanStateJson).stage.boss.active === true; } catch(e) { return false; } }", timeout=15000)
    time.sleep(2.5)
    page.screenshot(path=os.path.join(OUT, "boss_probe.png"))
    print("boss probe saved")
    browser.close()
srv.shutdown()
