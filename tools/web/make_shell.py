#!/usr/bin/env python3
"""Generate web/shell.html — branded Godot web loading screen with the exported lockup embedded."""
import base64, io, os, re, zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TEMPLATE_ZIP = os.path.expanduser("~/.hermes/tools/godot/data/godot/export_templates/4.8.stable/web_nothreads_release.zip")
OUT = os.path.join(ROOT, "web", "shell.html")
os.makedirs(os.path.dirname(OUT), exist_ok=True)

with zipfile.ZipFile(TEMPLATE_ZIP) as z:
    tpl = z.read("godot.html").decode("utf-8")
m = re.search(r'(<script src="\$GODOT_URL"></script>\s*<script>.*?</script>)', tpl, re.S)
assert m, "template JS block not found"
ENGINE_JS = m.group(1)

from PIL import Image
im = Image.open(os.path.join(ROOT, "assets", "ui", "logo_en.png")).convert("RGBA")
w = 880
im = im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)
buf = io.BytesIO()
im.save(buf, "PNG", optimize=True)
LOGO = "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode()

HTML = r'''<!DOCTYPE html>
<html lang="en">
<head>
	<meta charset="utf-8">
	<meta name="viewport" content="width=device-width, user-scalable=no, initial-scale=1.0">
	<meta name="theme-color" content="#06121f">
	<title>$GODOT_PROJECT_NAME</title>
	<style>
html, body, #canvas { margin: 0; padding: 0; border: 0; }
html, body { width: 100%; height: 100%; }
body {
	color: #f8f1e2; background: #06121f; overflow: hidden; touch-action: none;
	font-family: "Segoe UI", Tahoma, system-ui, -apple-system, Arial, sans-serif;
}
#canvas { display: block; width: 100%; height: 100%; position: absolute; inset: 0; background: #06121f; }
#canvas:focus { outline: none; }
#status, #status-splash, #status-progress { position: absolute; }
#status {
	inset: 0; display: flex; flex-direction: column; justify-content: center; align-items: center;
	visibility: hidden; z-index: 10; overflow: hidden;
	background:
		radial-gradient(ellipse 78% 58% at 50% 66%, rgba(255, 152, 72, 0.45), rgba(255, 152, 72, 0) 63%),
		radial-gradient(circle at 50% 28%, #1b4c7d 0%, #0b2542 46%, #040c17 100%);
}
#status::before {
	content: ""; position: absolute; left: 50%; bottom: -4vh; width: 160vw; height: 58vh;
	transform: translateX(-50%);
	background: radial-gradient(ellipse at 50% 0%, rgba(255, 208, 124, 0.42), rgba(255, 208, 124, 0) 62%);
	pointer-events: none;
}
#status::after {
	content: ""; position: absolute; left: -12vw; right: -12vw; bottom: -17vh; height: 40vh;
	background: radial-gradient(ellipse at 50% 0%, #12606d 0%, #0b4259 36%, #07263d 68%, #04121f 100%);
	border-radius: 50% 50% 0 0 / 28% 28% 0 0; opacity: 0.92;
}
.status-inner {
	position: relative; z-index: 2; display: flex; flex-direction: column; align-items: center;
	width: min(90vw, 800px); padding: 0 18px; transform: translateY(-2vh); text-align: center;
}
.lockup {
	width: min(82vw, 560px); height: auto; display: block;
	filter: drop-shadow(0 16px 28px rgba(0, 0, 0, 0.5));
	animation: rakkanFloat 5.5s ease-in-out infinite;
}
@keyframes rakkanFloat { 0%, 100% { transform: translateY(0); } 50% { transform: translateY(-7px); } }
.subline {
	margin: 12px 0 30px; font-size: clamp(11px, 1.45vw, 15px); letter-spacing: 0.3em;
	color: #ffe3a6; text-transform: uppercase; opacity: 0.92; line-height: 1.9;
}
.subline span { display: inline-block; margin: 0 10px; color: #8ee8df; letter-spacing: 0.1em; }
#status-progress, #status-notice { display: none; }
#status-progress {
	-webkit-appearance: none; appearance: none; width: min(58vw, 430px); height: 11px;
	border: 1px solid rgba(255, 225, 160, 0.5); border-radius: 99px;
	background: rgba(4, 16, 30, 0.75); box-shadow: 0 4px 18px rgba(0, 0, 0, 0.45), inset 0 1px 3px rgba(0, 0, 0, 0.6);
	overflow: hidden; margin: 0; padding: 0;
}
#status-progress::-webkit-progress-bar { background: rgba(4, 16, 30, 0.75); border-radius: 99px; }
#status-progress::-webkit-progress-value {
	background: linear-gradient(90deg, #2fe0d0 0%, #ffd257 55%, #ff9a3c 100%);
	border-radius: 99px; box-shadow: 0 0 16px rgba(255, 190, 80, 0.65);
}
#status-progress::-moz-progress-bar { background: linear-gradient(90deg, #2fe0d0, #ffd257, #ff9a3c); border-radius: 99px; }
.loading-line {
	margin-top: 16px; display: flex; align-items: center; justify-content: center; gap: 8px;
	font-size: clamp(12px, 1.5vw, 15px); color: #cfe7ee; letter-spacing: 0.07em;
}
.loading-line .label { margin-left: 6px; }
.loading-line .dot { width: 7px; height: 7px; border-radius: 50%; background: #ffd257; box-shadow: 0 0 10px #ffd257; animation: rakkanPulse 1.15s infinite ease-in-out; }
.loading-line .dot:nth-child(2) { animation-delay: 0.18s; background: #2fe0d0; box-shadow: 0 0 10px #2fe0d0; }
.loading-line .dot:nth-child(3) { animation-delay: 0.36s; background: #ff9a3c; box-shadow: 0 0 10px #ff9a3c; }
@keyframes rakkanPulse { 0%, 100% { transform: scale(0.55); opacity: 0.45; } 50% { transform: scale(1.18); opacity: 1; } }
.foot {
	position: absolute; bottom: 20px; left: 0; right: 0; text-align: center; z-index: 2;
	font-size: 11px; letter-spacing: 0.24em; color: rgba(216, 236, 245, 0.55); text-transform: uppercase;
}
#status-splash { display: none !important; }
#status-notice {
	position: relative; z-index: 3; max-width: min(560px, 86vw); margin-top: 22px;
	background: rgba(84, 30, 42, 0.94); border: 1px solid #b6535a; border-radius: 12px;
	color: #ffe6e0; line-height: 1.45; padding: 14px 18px; font-size: 14px; text-align: center;
}
@media (max-height: 600px) {
	.lockup { width: min(62vw, 390px); }
	.subline { margin: 8px 0 18px; }
	.foot { bottom: 10px; }
}
	</style>
	$GODOT_HEAD_INCLUDE
</head>
<body>
	<canvas id="canvas">Your browser does not support the canvas tag.</canvas>
	<noscript>Your browser does not support JavaScript.</noscript>

	<div id="status">
		<img id="status-splash" class="$GODOT_SPLASH_CLASSES" src="$GODOT_SPLASH" alt="">
		<div class="status-inner">
			<img class="lockup" src="__LOGO__" alt="RAKKAN &amp; the Mask of Dawn">
			<div class="subline">SHORE OF THE FIRST DAWN <span>•</span> شاطئ الفجر الأوّل</div>
			<progress id="status-progress"></progress>
			<div class="loading-line">
				<span class="dot"></span><span class="dot"></span><span class="dot"></span>
				<span class="label">Loading the adventure  •  جارٍ التحميل</span>
			</div>
			<div id="status-notice"></div>
		</div>
		<div class="foot">An original 3D adventure &nbsp;•&nbsp; v2.1</div>
	</div>

	__ENGINE_JS__
</body>
</html>
'''
HTML = HTML.replace("__LOGO__", LOGO).replace("__ENGINE_JS__", ENGINE_JS)
open(OUT, "w", encoding="utf-8").write(HTML)
print("wrote", OUT, os.path.getsize(OUT), "bytes")
for ph in ["$GODOT_PROJECT_NAME", "$GODOT_HEAD_INCLUDE", "$GODOT_SPLASH_CLASSES", "$GODOT_SPLASH", "$GODOT_URL", "$GODOT_CONFIG", "$GODOT_THREADS_ENABLED"]:
    print(" placeholder", ph, HTML.count(ph))
