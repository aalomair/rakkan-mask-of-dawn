#!/usr/bin/env python3
"""Focused debug run: focus navigation, intro timing, and when the lambda console error first appears."""
import http.server, socketserver, threading, functools, os, sys, time, json
from playwright.sync_api import sync_playwright

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUILD = os.path.join(ROOT, "build")
OUT = os.path.join(ROOT, "qa_shots")
T0 = time.time()
ERRS = []


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a):
        pass


def log(*a):
    print("[%6.2f]" % (time.time() - T0), *a, flush=True)


def serve():
    socketserver.TCPServer.allow_reuse_address = True
    srv = socketserver.TCPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=BUILD))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    return srv


def main():
    srv = serve()
    port = srv.server_address[1]
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path="/usr/bin/google-chrome", headless=True,
            args=["--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
                  "--ignore-gpu-blocklist", "--enable-webgl", "--disable-dev-shm-usage", "--autoplay-policy=no-user-gesture-required", "--mute-audio"])
        page = browser.new_context(viewport={"width": 1280, "height": 720}).new_page()

        def on_console(m):
            if m.type in ("error", "warning") or "Lambda" in m.text:
                ERRS.append((round(time.time() - T0, 2), m.type, m.text))
                log("CONSOLE", m.type, m.text[:180])
        page.on("console", on_console)
        page.on("pageerror", lambda e: log("PAGEERROR", str(e)))

        def call(method, payload=None):
            r = page.evaluate("([m,a]) => window.rakkanDebug.call(m,a)", [method, payload])
            if isinstance(r, str):
                return json.loads(r)
            return r

        def st():
            return call("getState") or {}

        def brief(s):
            sg = s.get("stage") or {}
            return "mode=%s lang=%s focus=%s cut=%s idx=%s el=%s dur=%s lives=%s deaths=%s s=%s y=%s" % (
                s.get("mode"), s.get("lang"), s.get("focus"), s.get("cutscene"), s.get("cut_idx"), s.get("cut_elapsed"), s.get("cut_dur"),
                sg.get("lives"), sg.get("deaths"), sg.get("s"), sg.get("y"))

        page.goto(f"http://127.0.0.1:{port}/index.html?qa=1", wait_until="load", timeout=60000)
        for _ in range(80):
            time.sleep(0.5)
            try:
                if page.evaluate("!!window.rakkanStateJson && typeof window.rakkanDebug === 'object' && !!window.rakkanDebug"):
                    break
            except Exception:
                pass
        time.sleep(2.0)
        s = st(); log("TITLE", brief(s), "rect", s.get("play_rect"), "errs", len(ERRS))
        # focus navigation
        for i in range(4):
            page.keyboard.press("ArrowDown"); time.sleep(0.6); log("DOWN", i + 1, "focus=", st().get("focus"))
        page.keyboard.press("ArrowDown"); time.sleep(0.6); log("DOWN wrap focus=", st().get("focus"))
        page.keyboard.press("ArrowUp"); time.sleep(0.6); log("UP focus=", st().get("focus"))
        # back to Play with Up x? print and then click Play with mouse using rect if available
        # go to top: press Home? just press ArrowUp until focus PlayButton
        for i in range(6):
            if st().get("focus") == "PlayButton":
                break
            page.keyboard.press("ArrowUp"); time.sleep(0.5)
        log("before play", brief(st()))
        page.keyboard.down("Enter"); time.sleep(0.1); page.keyboard.up("Enter")
        for i in range(16):
            time.sleep(0.35)
            s = st()
            log("after enter +%.2f" % (i * 0.35), brief(s), "errs", len(ERRS))
            if s.get("mode") == "intro" and i >= 2:
                page.screenshot(path=os.path.join(OUT, "dbg_intro.png"))
                break
        log("skipping intro via bridge")
        call("skipCutscene")
        for i in range(10):
            time.sleep(0.5)
            s = st(); log("post skip", brief(s), "errs", len(ERRS))
            if s.get("mode") == "playing":
                break
        time.sleep(1.0)
        log("stage", brief(st()), "errs", len(ERRS))
        # trigger a spin at crate
        call("teleport", {"s": 8.1, "lat": 0.0}); time.sleep(0.8)
        page.keyboard.down("KeyJ"); time.sleep(0.1); page.keyboard.up("KeyJ"); time.sleep(1.5)
        log("after spin", brief(st()), "errs", len(ERRS))
        # go act2
        call("teleport", {"s": 140.0, "lat": 0.0}); time.sleep(2.0)
        log("act2", brief(st()), "errs", len(ERRS))
        # pause and language
        page.keyboard.press("Escape"); time.sleep(1.0); log("paused", brief(st()), "errs", len(ERRS))
        page.keyboard.press("Escape"); time.sleep(1.0); log("resumed", brief(st()), "errs", len(ERRS))
        call("setLang", {"lang": "ar"}); time.sleep(1.5); log("ar", brief(st()), "errs", len(ERRS))
        call("setLang", {"lang": "en"}); time.sleep(1.0)
        # finish
        call("finishStage")
        for i in range(14):
            time.sleep(0.5)
            s = st(); log("finishwait", brief(s), "errs", len(ERRS))
            if s.get("mode") in ("clear_cut", "tally"):
                break
        call("skipCutscene"); time.sleep(2.0); log("tally", brief(st()), "errs", len(ERRS))
        browser.close()
    srv.shutdown()
    log("TOTAL CONSOLE ERR/WARN:", len(ERRS))
    for t, ty, tx in ERRS[:12]:
        log("  ", t, ty, tx[:140])


if __name__ == "__main__":
    main()
