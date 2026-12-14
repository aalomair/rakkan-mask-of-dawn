#!/usr/bin/env python3
"""Quick smoke test: serve build/, open in headless Chrome, collect console + state + title screenshot."""
import http.server, socketserver, threading, functools, os, sys, time, json
from playwright.sync_api import sync_playwright

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUILD = os.path.join(ROOT, "build")
OUT = os.path.join(ROOT, "qa_shots")
os.makedirs(OUT, exist_ok=True)

class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass

def serve():
    handler = functools.partial(Quiet, directory=BUILD)
    socketserver.TCPServer.allow_reuse_address = True
    srv = socketserver.TCPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    return srv

def main():
    srv = serve()
    port = srv.server_address[1]
    console = []
    failed = []
    with sync_playwright() as p:
        browser = p.chromium.launch(
            executable_path="/usr/bin/google-chrome", headless=True,
            args=["--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
                  "--ignore-gpu-blocklist", "--enable-webgl", "--disable-dev-shm-usage", "--autoplay-policy=no-user-gesture-required"])
        ctx = browser.new_context(viewport={"width": 1440, "height": 900}, device_scale_factor=1)
        page = ctx.new_page()
        page.on("console", lambda m: console.append((m.type, m.text)))
        page.on("pageerror", lambda e: console.append(("pageerror", str(e))))
        page.on("requestfailed", lambda r: failed.append((r.url, r.failure)))
        page.on("response", lambda r: failed.append((r.url, r.status)) if r.status >= 400 else None)
        page.goto(f"http://127.0.0.1:{port}/index.html?qa=1", wait_until="load", timeout=60000)
        ok = False
        for _ in range(60):
            time.sleep(1)
            try:
                if page.evaluate("typeof window.rakkanDebug === 'object' && window.rakkanDebug !== null"):
                    ok = True
                    break
            except Exception:
                pass
        print("bridge ready:", ok)
        r = page.evaluate("window.rakkanDebug.call('getState', null)")
        print("raw state type:", type(r).__name__, repr(r)[:700])
        print("bridge dbg:", page.evaluate("[typeof window.rakkanQA, typeof window.rakkanDebug, window.rakkanQA ? String(window.rakkanQA).slice(0,80) : 'none', String(window.rakkanDebug.call).slice(0,160)]"))
        print("direct call:", page.evaluate("(() => { try { let x = window.rakkanQA('getState', 'null'); return [typeof x, Object.prototype.toString.call(x), String(x).slice(0,300)]; } catch(e) { return 'ERR ' + e; } })()"))
        try:
            st = r if isinstance(r, str) else json.dumps(r)
            print("state:", st[:800])
        except Exception as e:
            print("state parse err", e)
        gl = page.evaluate("""(() => { const c=document.createElement('canvas'); const g=c.getContext('webgl2'); if(!g) return 'NO_WEBGL2'; return g.getParameter(g.VERSION)+' | '+g.getParameter(g.RENDERER); })()""")
        print("webgl2:", gl)
        time.sleep(2.5)
        page.screenshot(path=os.path.join(OUT, "smoke_title.png"))
        print("shot saved")
        browser.close()
    srv.shutdown()
    print("--- console (%d) ---" % len(console))
    for t, m in console[-40:]:
        print(f"[{t}] {m[:400]}")
    print("--- failed (%d) ---" % len(failed))
    for u, f in failed[:20]:
        print(u, f)

if __name__ == "__main__":
    main()
