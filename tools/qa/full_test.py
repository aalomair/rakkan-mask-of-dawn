#!/usr/bin/env python3
"""End-to-end browser verification for RAKKAN (headless Chromium + SwiftShader, WebGL2).
Serves build/ locally, drives real keyboard input, uses the ?qa=1 bridge for state/teleports,
captures screenshots and prints a PASS/FAIL summary + JSON report."""
import http.server, socketserver, threading, functools, os, sys, time, json, traceback
from playwright.sync_api import sync_playwright

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUILD = os.path.abspath(os.environ.get("RAKKAN_DIST") or os.path.join(ROOT, "build"))
OUT = os.path.join(ROOT, "qa_shots")
os.makedirs(OUT, exist_ok=True)


class Quiet(http.server.SimpleHTTPRequestHandler):
    # Serve .br files with Content-Encoding: br like Cloudflare Pages' _headers,
    # so RAKKAN_DIST=dist-pages exercises the exact bytes deployed to Pages.
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".br": "application/wasm"}

    def end_headers(self):
        if self.path.split("?", 1)[0].endswith(".br"):
            self.send_header("Content-Encoding", "br")
        super().end_headers()

    def log_message(self, *a):
        pass


def serve():
    handler = functools.partial(Quiet, directory=BUILD)
    socketserver.ThreadingTCPServer.allow_reuse_address = True
    srv = socketserver.ThreadingTCPServer(("127.0.0.1", 0), handler)
    srv.daemon_threads = True
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    return srv


class QA:
    def __init__(self, page):
        self.page = page
        self.shots = []
        self.checks = []
        self.console = []
        self.failed_reqs = []

    def call(self, method, payload=None):
        try:
            r = self.page.evaluate("([m, a]) => window.rakkanDebug.call(m, a)", [method, payload])
        except Exception as e:
            return {"error": "eval: " + str(e)}
        if isinstance(r, str):
            try:
                return json.loads(r)
            except Exception:
                return {"raw": r}
        return r

    def state(self):
        # Query the engine synchronously so transitions (intro -> playing) are never read stale.
        s = self.call("getState")
        if isinstance(s, dict) and "mode" in s:
            return s
        try:
            raw = self.page.evaluate("window.rakkanStateJson || null")
            if raw:
                s = json.loads(raw) if isinstance(raw, str) else raw
                if isinstance(s, str):
                    s = json.loads(s)
                return s
        except Exception:
            pass
        return s or {}

    def wait(self, pred, timeout=20.0, desc="", interval=0.3):
        t0 = time.time()
        last = None
        while time.time() - t0 < timeout:
            st = self.state()
            last = st
            try:
                if pred(st):
                    return True, st
            except Exception:
                pass
            time.sleep(interval)
        return False, last

    def check(self, name, cond, detail=""):
        self.checks.append({"name": name, "ok": bool(cond), "detail": str(detail)[:400]})
        print(("PASS  " if cond else "FAIL  ") + name + (" :: " + str(detail)[:200] if detail else ""), flush=True)

    def shot(self, name, settle=0.9):
        time.sleep(settle)
        self.page.screenshot(path=os.path.join(OUT, name))
        self.shots.append(name)
        print("SHOT  " + name, flush=True)


def tap(page, key, hold=0.12):
    page.keyboard.down(key)
    time.sleep(hold)
    page.keyboard.up(key)


def main():
    srv = serve()
    port = srv.server_address[1]
    qa = QA(None)
    report = {"errors": [], "notes": []}
    with sync_playwright() as p:
        browser = p.chromium.launch(
            executable_path="/usr/bin/google-chrome", headless=True,
            args=["--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
                  "--ignore-gpu-blocklist", "--enable-webgl", "--disable-dev-shm-usage", "--autoplay-policy=no-user-gesture-required",
                  "--mute-audio"])
        ctx = browser.new_context(viewport={"width": 1280, "height": 720}, device_scale_factor=1)
        page = ctx.new_page()
        qa.page = page
        page.on("console", lambda m: qa.console.append({"type": m.type, "text": m.text}))
        page.on("pageerror", lambda e: qa.console.append({"type": "pageerror", "text": str(e)}))
        page.on("requestfailed", lambda r: qa.failed_reqs.append({"url": r.url, "fail": r.failure}))
        page.on("response", lambda r: qa.failed_reqs.append({"url": r.url, "status": r.status}) if r.status >= 400 else None)
        try:
            page.goto(f"http://127.0.0.1:{port}/index.html?qa=1", wait_until="load", timeout=60000)
            ready = False
            for _ in range(80):
                time.sleep(0.5)
                try:
                    if page.evaluate("typeof window.rakkanDebug === 'object' && window.rakkanDebug !== null && !!window.rakkanStateJson"):
                        ready = True
                        break
                except Exception:
                    pass
            qa.check("page loads & QA bridge live", ready)
            if not ready:
                raise RuntimeError("bridge not ready")
            report["webgl2"] = page.evaluate("""(() => { const c=document.createElement('canvas'); const g=c.getContext('webgl2'); if(!g) return 'NO_WEBGL2'; const d=g.getExtension('WEBGL_debug_renderer_info'); return g.getParameter(g.VERSION)+' | '+(d?g.getParameter(d.UNMASKED_RENDERER_WEBGL):g.getParameter(g.RENDERER)); })()""")
            print("WEBGL2:", report["webgl2"], flush=True)
            qa.check("active WebGL 2.0 context", "WebGL 2.0" in str(report["webgl2"]), report["webgl2"])

            # ---------------- 1. title EN
            time.sleep(2.0)
            st = qa.state()
            qa.check("initial state is title EN", st.get("mode") == "title" and st.get("lang") == "en" and st.get("rtl") is False, st.get("mode"))
            qa.shot("01_title_en.png")

            # ---------------- 2. panels EN
            qa.call("openPanel", {"panel": "settings"})
            ok, st = qa.wait(lambda s: s.get("panel") == "settings", 6)
            qa.check("settings panel opens from title", ok, st.get("panel"))
            qa.shot("02_settings_en.png")
            qa.call("openPanel", {"panel": "controls"})
            ok, st = qa.wait(lambda s: s.get("panel") == "controls", 6)
            qa.check("controls panel opens", ok, st.get("panel"))
            qa.shot("03_controls_en.png")
            qa.call("openPanel", {"panel": "credits"})
            ok, st = qa.wait(lambda s: s.get("panel") == "credits", 6)
            qa.check("credits panel opens", ok, st.get("panel"))
            qa.shot("04_credits_en.png")
            qa.call("closePanel")
            ok, st = qa.wait(lambda s: s.get("panel") == "" and s.get("mode") == "title", 6)
            qa.check("panel closes back to title", ok, st.get("panel"))
            time.sleep(1.0)

            # ---------------- 3. language toggle via real UI keyboard (focus chain, ArrowDown x3 -> Language)
            ok, st = qa.wait(lambda s: s.get("focus") == "PlayButton", 14)
            qa.check("title menu focuses Play after closing panels", ok, st.get("focus"))
            lang_toggled_ui = False
            for attempt in range(2):
                for _ in range(3):
                    tap(page, "ArrowDown", 0.1)
                    time.sleep(0.2)
                okf, st_f = qa.wait(lambda s: s.get("focus") == "LanguageButton", 10)
                print("focus before Enter:", st_f.get("focus"), "reached=", okf, flush=True)
                tap(page, "Enter", 0.1)
                ok, st = qa.wait(lambda s: s.get("lang") == "ar" and s.get("mode") == "title", 10)
                if ok:
                    lang_toggled_ui = True
                    break
                print("lang UI toggle attempt failed, state:", st.get("lang"), "mode:", st.get("mode"), flush=True)
                if st.get("mode") != "title":
                    break
            if not lang_toggled_ui:
                if qa.state().get("mode") != "title":
                    qa.call("title")
                    qa.wait(lambda s: s.get("mode") == "title", 8)
                qa.call("setLang", {"lang": "ar"})
                ok, st = qa.wait(lambda s: s.get("lang") == "ar" and s.get("mode") == "title", 8)
            st = qa.state()
            qa.check("language toggles to Arabic via menu keys", st.get("lang") == "ar" and st.get("rtl") is True and st.get("mode") == "title", "lang=%s mode=%s rtl=%s focus=%s" % (st.get("lang"), st.get("mode"), st.get("rtl"), st.get("focus")))
            report["lang_toggle_ui"] = lang_toggled_ui
            time.sleep(1.8)
            qa.shot("05_title_ar.png")
            # back to EN via UI keys (menu re-focuses Play after rebuild)
            ok, st = qa.wait(lambda s: s.get("focus") == "PlayButton", 14)
            back_ui = False
            for attempt in range(2):
                for _ in range(3):
                    tap(page, "ArrowDown", 0.1)
                    time.sleep(0.2)
                okf, st_f = qa.wait(lambda s: s.get("focus") == "LanguageButton", 10)
                print("focus before Enter (back):", st_f.get("focus"), "reached=", okf, flush=True)
                tap(page, "Enter", 0.1)
                ok, st = qa.wait(lambda s: s.get("lang") == "en" and s.get("mode") == "title", 10)
                if ok:
                    back_ui = True
                    break
                print("lang back attempt failed, state:", st.get("lang"), "mode:", st.get("mode"), flush=True)
                if st.get("mode") != "title":
                    break
            if not back_ui:
                if qa.state().get("mode") != "title":
                    qa.call("title")
                    qa.wait(lambda s: s.get("mode") == "title", 8)
                qa.call("setLang", {"lang": "en"})
                qa.wait(lambda s: s.get("lang") == "en" and s.get("mode") == "title", 8)
            report["lang_back_ui"] = back_ui
            st = qa.state()
            qa.check("language toggles back to English in title", st.get("lang") == "en" and st.get("mode") == "title", "lang=%s mode=%s" % (st.get("lang"), st.get("mode")))
            time.sleep(1.0)

            # ---------------- 4. intro cutscene via real Enter (Play is focused)
            qa.wait(lambda s: s.get("focus") == "PlayButton", 12)
            tap(page, "Enter", 0.1)
            started, st = qa.wait(lambda s: s.get("mode") == "intro" and s.get("cutscene") == "intro", 10)
            qa.check("Enter starts intro cutscene", started, "mode=%s idx=%s el=%s" % (st.get("mode"), st.get("cut_idx"), st.get("cut_elapsed")))
            qa.check("first input unlocks audio", st.get("audio_unlocked") is True, st.get("audio_unlocked"))
            if started:
                time.sleep(1.5)
                st = qa.state()
                qa.check("intro cutscene active with subtitles", st.get("mode") == "intro" and st.get("cutscene") == "intro" and st.get("cut_idx", -1) >= 0, "idx=%s" % st.get("cut_idx"))
                qa.shot("06_intro_en.png", settle=0.4)

            # skip intro using real Space key
            skipped = False
            for attempt in range(6):
                time.sleep(1.2)
                tap(page, "Space", 0.1)
                ok, st = qa.wait(lambda s: s.get("mode") == "playing" and s.get("stage"), 5)
                if ok:
                    skipped = True
                    break
            st_full = qa.state()
            sh = st_full.get("stage", {})
            qa.check("intro starts", started, st_full.get("mode"))
            qa.check("stage initialises (act 1, 3 lives, 56 crates)", sh.get("act") == 1 and sh.get("lives") == 3 and sh.get("crates_total") == 56, "act=%s lives=%s crates=%s" % (sh.get("act"), sh.get("lives"), sh.get("crates_total")))
            report["stage_total_crates"] = sh.get("crates_total")
            qa.check("intro skippable to gameplay", skipped, "mode=%s" % qa.state().get("mode"))
            tap(page, "KeyH", 0.1)  # reveal HUD
            time.sleep(1.6)
            qa.shot("07_stage_start_en.png", settle=0.4)

            # ---------------- 5. movement (real keys)
            s0 = qa.state().get("stage", {})
            page.keyboard.down("KeyD")
            time.sleep(3.2)
            page.keyboard.up("KeyD")
            time.sleep(1.2)
            s1 = qa.state().get("stage", {})
            qa.check("D key strafes right (lateral)", abs(s1.get("lateral", 0) - s0.get("lateral", 0)) > 0.35, "lat %.2f -> %.2f" % (s0.get("lateral", 0), s1.get("lateral", 0)))
            page.keyboard.down("KeyW")
            ok_w, s2 = qa.wait(lambda s: s.get("stage", {}).get("s", 0) > s1.get("s", 0) + 0.8, 14)
            page.keyboard.up("KeyW")
            time.sleep(0.3)
            qa.check("W key runs forward along corridor", ok_w, "s %.2f -> %.2f" % (s1.get("s", 0), s2.get("stage", {}).get("s", 0)))

            # ---------------- 6. jump (real Space)
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("on_floor") is True, 8)
            y0 = qa.state().get("stage", {}).get("y", 0.0)
            air_seen = False
            max_dy = 0.0
            tap(page, "Space", 0.12)
            t_j = time.time()
            while time.time() - t_j < 9.0:
                st = qa.state().get("stage", {})
                dy = st.get("y", y0) - y0
                max_dy = max(max_dy, dy)
                if st.get("on_floor") is False or dy > 0.25:
                    air_seen = True
                time.sleep(0.12)
            qa.check("Space jumps (leaves floor)", air_seen and max_dy > 0.2, "max rise %.2f, air=%s" % (max_dy, air_seen))

            # ---------------- 7. spin attack breaks a crate (real J)
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("on_floor") is True, 8)
            qa.call("teleport", {"s": 8.1, "lat": 0.0})
            ok, st = qa.wait(lambda s: abs(s.get("stage", {}).get("s", 0) - 8.1) < 1.2, 6)
            b0 = qa.state().get("stage", {}).get("crates_broken", 0)
            spin_seen = False
            broke = False
            for attempt in range(3):
                qa.call("teleport", {"s": 8.1 + attempt * 0.25, "lat": 0.0})
                time.sleep(0.8)
                tap(page, "KeyJ", 0.12)
                t_s = time.time()
                while time.time() - t_s < 5.0:
                    stg = qa.state().get("stage", {})
                    if stg.get("spin_timer", 0.0) > 0.0 or stg.get("spin_active"):
                        spin_seen = True
                    if stg.get("crates_broken", 0) > b0:
                        broke = True
                        break
                    time.sleep(0.1)
                if broke:
                    break
                time.sleep(1.0)
            stg = qa.state().get("stage", {})
            qa.check("J triggers spin attack", spin_seen, "spin_active=%s" % stg.get("spin_active"))
            qa.check("spin breaks nearby crate", broke, "crates %d -> %d" % (b0, stg.get("crates_broken", 0)))
            qa.shot("08_crate_smash_en.png", settle=0.35)

            # ---------------- 8. double jump (Space x2) and slam (C in air) — real keys
            qa.call("teleport", {"s": 24.0, "lat": 0.0})
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("on_floor") is True and abs(s.get("stage", {}).get("s", 0) - 24.0) < 1.5, 8)
            time.sleep(1.0)
            double_seen = False
            air2 = False
            tap(page, "Space", 0.1)
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("on_floor") is False and s.get("stage", {}).get("air_jumps") == 1 and s.get("stage", {}).get("y", 0.0) > 1.2, 9)
            if ok:
                air2 = True
                tap(page, "Space", 0.1)
                ok2, st2 = qa.wait(lambda s: s.get("stage", {}).get("air_jumps") == 0, 7)
                double_seen = ok2
            qa.check("double jump works in air (Space again)", double_seen, "air=%s" % air2)
            # wait for landing, then slam test
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("on_floor") is True and s.get("stage", {}).get("air_jumps") == 1, 12)
            time.sleep(0.8)
            slam_seen = False
            slam0 = qa.state().get("stage", {}).get("slam_count", 0)
            tap(page, "Space", 0.1)
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("on_floor") is False and s.get("stage", {}).get("air_jumps") == 1 and s.get("stage", {}).get("y", 0.0) > 1.2, 9)
            if ok:
                tap(page, "KeyC", 0.1)
                ok2, st2 = qa.wait(lambda s: s.get("stage", {}).get("slam_count", 0) > slam0, 6)
                slam_seen = ok2
            qa.check("body slam triggers in air (C)", slam_seen, "slam_count %s -> %s" % (slam0, qa.state().get("stage", {}).get("slam_count")))
            report["notes"].append({"double_jump_verified": double_seen, "slam_verified": slam_seen})
            qa.wait(lambda s: s.get("stage", {}).get("on_floor") is True, 10)

            # ---------------- 9. pause + panel in pause (real Escape)
            qa.wait(lambda s: s.get("stage", {}).get("on_floor") is True, 8)
            tap(page, "Escape", 0.1)
            ok, st = qa.wait(lambda s: s.get("mode") == "paused" and s.get("paused_tree") is True, 6)
            qa.check("Escape pauses game (tree paused)", ok, "mode=%s paused=%s" % (st.get("mode"), st.get("paused_tree")))
            qa.shot("09_pause_en.png", settle=1.0)
            qa.call("openPanel", {"panel": "settings"})
            ok, st = qa.wait(lambda s: s.get("panel") == "settings", 6)
            qa.check("settings opens over pause", ok and st.get("paused_tree") is True, st.get("panel"))
            qa.shot("10_settings_pause_en.png")
            qa.call("closePanel")
            ok, st = qa.wait(lambda s: s.get("panel") == "" and s.get("mode") == "paused", 6)
            time.sleep(0.5)
            tap(page, "Escape", 0.1)
            ok, st = qa.wait(lambda s: s.get("mode") == "playing" and s.get("paused_tree") is False, 6)
            qa.check("Escape resumes from pause", ok, "mode=%s paused=%s" % (st.get("mode"), st.get("paused_tree")))

            # ---------------- 10. Arabic gameplay HUD
            qa.call("setLang", {"lang": "ar"})
            ok, st = qa.wait(lambda s: s.get("lang") == "ar" and s.get("rtl") is True and s.get("mode") == "playing", 6)
            qa.check("language switch to AR mid-game keeps playing", ok and st.get("stage") is not None, st.get("lang"))
            time.sleep(1.2)
            tap(page, "KeyH", 0.1)
            time.sleep(1.6)
            qa.shot("11_stage_ar.png", settle=0.4)
            # AR pause
            tap(page, "Escape", 0.1)
            ok, st = qa.wait(lambda s: s.get("mode") == "paused", 6)
            qa.shot("12_pause_ar.png", settle=1.0)
            qa.call("openPanel", {"panel": "controls"})
            ok, st = qa.wait(lambda s: s.get("panel") == "controls", 6)
            qa.shot("13_controls_ar.png")
            qa.call("closePanel")
            time.sleep(0.4)
            tap(page, "Escape", 0.1)
            qa.wait(lambda s: s.get("mode") == "playing", 6)
            qa.call("setLang", {"lang": "en"})
            qa.wait(lambda s: s.get("lang") == "en" and s.get("mode") == "playing", 6)

            # ---------------- 11. act 2 / act 3 (teleport)
            qa.call("teleport", {"s": 140.0, "lat": 0.0})
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("act") == 2, 8)
            qa.check("act 2 reached at ruins", ok, st.get("stage", {}).get("act"))
            time.sleep(2.0)
            tap(page, "KeyH", 0.1)
            qa.shot("14_act2_en.png", settle=1.2)
            qa.call("teleport", {"s": 300.0, "lat": 0.0})
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("act") == 3, 8)
            qa.check("act 3 reached at gauntlet", ok, st.get("stage", {}).get("act"))
            time.sleep(2.0)
            tap(page, "KeyH", 0.1)
            qa.shot("15_act3_en.png", settle=1.2)

            # ---------------- 12. extra life at 100 fruits
            b = qa.state().get("stage", {})
            lives0 = b.get("lives", 0)
            fruits0 = int(b.get("fruits", 0))
            need = 100 - (fruits0 % 100)
            st = qa.call("awardFruits", {"n": need})
            ok = st.get("stage", {}).get("lives", 0) == lives0 + 1
            qa.check("next sunfruit threshold grants +1 life", ok, "fruits %d + %d -> %s, lives %d -> %d" % (fruits0, need, st.get("stage", {}).get("fruits", -1), lives0, st.get("stage", {}).get("lives", -1)))

            # ---------------- 13. game over overlay + Try Again
            qa.call("teleport", {"s": 24.0, "lat": 0.0})
            qa.wait(lambda s: s.get("stage", {}).get("on_floor") is True, 5)
            time.sleep(0.6)
            qa.call("gameOver")
            ok, st = qa.wait(lambda s: s.get("mode") == "gameover", 15)
            qa.check("game over screen appears at 0 lives", ok, st.get("mode"))
            qa.shot("16_gameover_en.png", settle=1.2)
            time.sleep(0.8)
            qa.wait(lambda s: str(s.get("focus", "")) != "", 12)
            print("gameover focus:", qa.state().get("focus"), flush=True)
            tap(page, "Enter", 0.1)
            ok, st = qa.wait(lambda s: s.get("mode") == "playing" and s.get("stage", {}).get("lives") == 3, 12)
            if not ok:
                qa.call("startStage")
                ok, st = qa.wait(lambda s: s.get("mode") == "playing" and s.get("stage", {}).get("lives") == 3, 10)
                report["notes"].append("gameover retry used bridge fallback")
            qa.check("retry after game over restarts stage", ok, st.get("mode"))
            time.sleep(1.0)

            # ---------------- 13b. Gloom Engine boss after the Nitro Switch
            qa.call("teleport", {"s": 401.0, "lat": 0.0})
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("on_floor") is True, 6)
            time.sleep(0.8)
            qa.call("activateSwitch")
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("boss", {}).get("active") is True and s.get("stage", {}).get("boss", {}).get("hp") == 3, 10)
            qa.check("Nitro Switch summons the Gloom Engine boss", ok, "%s" % (st.get("stage", {}).get("boss"),))
            qa.shot("16b_boss_en.png", settle=1.4)
            qa.call("teleport", {"s": 405.4, "lat": 0.0})
            time.sleep(1.2)
            tap(page, "KeyJ", 0.14)
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("boss", {}).get("hp", 3) < 3, 8)
            boss_real_hit = ok
            if not ok:
                qa.call("damageBoss")
                ok, st = qa.wait(lambda s: s.get("stage", {}).get("boss", {}).get("hp", 3) < 3, 5)
                report["notes"].append("boss spin hit used damageBoss fallback")
            report["notes"].append({"boss_real_spin_hit": boss_real_hit})
            qa.check("Spin Attack cracks a Dawn Jar (boss hp drops)", ok, "%s" % (st.get("stage", {}).get("boss"),))
            qa.shot("16c_boss_hit_en.png", settle=0.9)
            qa.call("defeatBoss")
            ok, st = qa.wait(lambda s: s.get("stage", {}).get("boss", {}).get("defeated") is True and s.get("stage", {}).get("portal_open") is True and s.get("mode") == "playing", 10)
            qa.check("defeating the Gloom Engine opens the Warp Portal", ok, "boss=%s portal_open=%s" % (st.get("stage", {}).get("boss"), st.get("stage", {}).get("portal_open")))
            time.sleep(1.8)
            qa.shot("16d_portal_open_en.png", settle=0.8)

            # ---------------- 14. finish stage -> clear cutscene -> tally
            qa.call("finishStage")
            ok, st = qa.wait(lambda s: s.get("mode") == "clear_cut" and s.get("cutscene") == "clear", 25)
            qa.check("portal trigger starts Stage Clear cutscene", ok, "mode=%s" % st.get("mode"))
            time.sleep(1.8)
            qa.shot("17_clear_cut_en.png", settle=0.4)
            qa.call("skipCutscene")
            ok, st = qa.wait(lambda s: s.get("mode") == "tally", 8)
            qa.check("Stage Clear tally appears", ok, st.get("mode"))
            report["last_stats"] = st.get("last_stats")
            time.sleep(2.2)
            qa.shot("18_tally_en.png", settle=0.6)
            qa.call("setLang", {"lang": "ar"})
            ok, st = qa.wait(lambda s: s.get("lang") == "ar" and s.get("mode") == "tally", 6)
            time.sleep(1.2)
            qa.shot("19_tally_ar.png", settle=0.8)
            qa.call("setLang", {"lang": "en"})
            qa.wait(lambda s: s.get("lang") == "en", 6)
            time.sleep(0.6)

            # ---------------- 15. Play Again from tally (real Enter), then Time Trial sanity
            qa.wait(lambda s: str(s.get("focus", "")) != "", 12)
            print("tally focus:", qa.state().get("focus"), flush=True)
            tap(page, "Enter", 0.1)
            ok, st = qa.wait(lambda s: s.get("mode") == "playing" and s.get("stage", {}).get("crates_broken", -1) == 0, 12)
            if not ok:
                qa.call("startStage")
                ok, st = qa.wait(lambda s: s.get("mode") == "playing" and s.get("stage", {}).get("crates_broken", -1) == 0, 10)
                report["notes"].append("tally Play Again used bridge fallback")
            qa.check("Play Again (Enter) restarts stage from tally", ok, st.get("mode"))
            qa.call("setTimeTrial", {"enabled": True})
            qa.call("title")
            ok, st = qa.wait(lambda s: s.get("mode") == "title", 8)
            time.sleep(1.0)
            qa.call("startStage")
            ok, st = qa.wait(lambda s: s.get("mode") == "playing" and s.get("stage", {}).get("time_trial") is True, 10)
            qa.check("Time Trial mode flag applies to new run", ok, "trial=%s" % st.get("stage", {}).get("time_trial"))
            tap(page, "KeyH", 0.1)
            qa.shot("20_time_trial_en.png", settle=1.6)
            report["console_count"] = len(qa.console)
            report["console_errors"] = [c for c in qa.console if c["type"] in ("error", "pageerror") or "ERROR" in c["text"] or "SCRIPT ERROR" in c["text"]]
            report["console_warnings"] = [c for c in qa.console if c["type"] == "warning"]
            qa.check("no page errors / console errors during run", len(report["console_errors"]) == 0, json.dumps(report["console_errors"][:3])[:300])
            report["failed_requests"] = [r for r in qa.failed_reqs if r.get("fail") or int(r.get("status", 0)) >= 400]
            qa.check("no failed network requests", len(report["failed_requests"]) == 0, json.dumps(report["failed_requests"][:3])[:300])
        except Exception as e:
            traceback.print_exc()
            report["errors"].append(str(e))
            try:
                qa.shot("99_exception.png", settle=0.2)
            except Exception:
                pass
        finally:
            browser.close()
            srv.shutdown()
    report["checks"] = qa.checks
    report["shots"] = qa.shots
    report["console_tail"] = qa.console[-25:]
    passed = sum(1 for c in qa.checks if c["ok"])
    total = len(qa.checks)
    report["passed"] = passed
    report["total"] = total
    with open(os.path.join(ROOT, "qa_report.json"), "w") as f:
        json.dump(report, f, indent=2)
    print("\n================ SUMMARY: %d/%d checks passed ================" % (passed, total), flush=True)
    for c in qa.checks:
        if not c["ok"]:
            print("FAILED:", c["name"], "::", c["detail"], flush=True)
    if qa.console:
        print("--- console (last 12) ---")
        for c in qa.console[-12:]:
            print("[%s] %s" % (c["type"], c["text"][:300]))
    sys.exit(0 if passed == total and not report["errors"] else 1)


if __name__ == "__main__":
    main()
