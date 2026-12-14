# RAKKAN & THE MASK OF DAWN

**A commercial-quality, original 90s-style 3D corridor platformer — one complete flagship stage in a full game wrapper, playable in desktop web browsers, fully bilingual in English and Arabic.**

Built with headless Blender (procedural models, rigs, animation, Cycles-baked PBR) and Godot 4.8 (GL Compatibility / WebGL 2, single-threaded web export). Every model, texture, shader, sound effect, script and line of dialogue was produced for this project; the only third-party creative assets are four CC0 music tracks, three OFL fonts and Microsoft neural TTS voices.

![Title screen — English](docs/screenshots/title_en.png)

## Play

**Play online (GitHub Pages):** https://aalomair.github.io/rakkan-mask-of-dawn/ — the page redirects straight into the game build.

The shipped build lives in [`build/`](build) and is a plain static web export — **no COOP/COEP headers, no server-side code, no plugins**. Open `build/index.html` from any static host, or serve the folder locally:

```bash
cd build
python3 -m http.server 8080
# open http://localhost:8080/index.html
```

A root-level redirect (`index.html`) sends GitHub Pages visitors straight into `build/index.html`.

- **Best in:** Chrome, Edge, Brave, Firefox or Safari on a desktop/laptop (WebGL 2.0 required).
- **First load:** ~55 MB (`index.wasm` 31 MB, `index.pck` 24 MB) on the first visit, then cached by the browser.
- **Controls:** keyboard or gamepad. Sound starts after the first click/key press (browser autoplay rules).

## Screenshots

| | |
| --- | --- |
| ![Title — Arabic](docs/screenshots/title_ar.png) | ![Intro cutscene](docs/screenshots/intro_en.png) |
| **Title — العربية (RTL, mirrored menu, Lalezar display type)** | **Skippable in-engine intro cutscene** |
| ![Act I gameplay](docs/screenshots/gameplay_en.png) | ![Act II ruins](docs/screenshots/act2_en.png) |
| **Act I — Shore of the First Dawn** | **Act II — Halls of the Sleeping Sun** |
| ![Arabic gameplay HUD](docs/screenshots/gameplay_ar.png) | ![Act III gauntlet](docs/screenshots/act3_en.png) |
| **Arabic gameplay — RTL HUD, shaped Arabic, LTR numerals** | **Act III — The Gloom Gauntlet** |
| ![Pause menu](docs/screenshots/pause_en.png) | ![Stage Clear tally](docs/screenshots/tally_en.png) |
| **Pause menu** | **Stage Clear tally with Box Gem showcase** |

## What is in the game

### One complete flagship stage — “Shore of the First Dawn”
A ~420 m continuous rail/spline corridor in three acts, 2.5–4 minutes for a clean run:

- **Act I — Beach & Jungle (0–128 m):** onboarding hints, spring crates, Scuttlebots, first Spike Totem, TNT, Mystery crates, and a hidden palm-cove crate cluster tucked off the main path.
- **Act II — Ancient Ruins (128–284 m):** arches, pillars, a collapsing plank bridge over the sea, Gloom Hounds, Iron/TNT setups, Nitro crates and three Checkpoint crates (s = 172, 272, 324 m).
- **Act III — The Gloom Gauntlet (284–420 m):** the Golden Idol, the rolling Gloom Wall chase from s = 332 m, dense gaps and Nitro rows, the **Nitro Switch** at s = 404 m, and the **Warp Portal** at s = 412 m that ends the stage.

### Game feel
- **Spin Attack** (J / X) with a 0.34 s active window and 0.14 s cooldown; breaks crates, deflects bolts, kills enemies, and looks the part with a vortex ring, streaks and wind particles.
- **Jump + Double Jump** (Space / A) with **0.12 s coyote time**, **0.14 s jump buffering**, stomp bounces and a second mid-air jump that resets on every landing and every stomp bounce.
- **Body Slam** (C / Shift / B) in mid-air: a fast ground-pound with shockwave, dust and slam SFX that cracks nearby crates/enemies.
- **Rail/spline 3D camera:** trailing hero framing that drifts to a side-scroll angle at key moments and drops low for the Act III chase; projected **drop-shadow blob** under Rakkan at all times; optional screen shake; 3-point warm sun + fill + rim lighting, soft directional shadows, distance fog, ocean waves and animated foliage.

### Crates, pickups and scoring
Seven crate types — **Standard, Multi-Bounce, Mystery, Checkpoint, TNT (3-2-1), Nitro, Iron** — plus **56 breakable crates** in total, sunfruit (100 = +1 life), the **Box Gem** for 100 % crates, shield tiers and **Golden Noon** 12-second invincibility. TNT and Nitro chain-react; the Nitro Switch clears every remaining Nitro crate safely and lights the portal.

### Enemies and hazards
- **Scuttlebot** — weaving patrol bot (spin / stomp / slam).
- **Spike Totem** — spin-only armoured totem; stomps and slams hurt.
- **Gloom Hound** — charges in a line and fires jaw bolts (projectiles can be spun away).
- **Gloom Wall** — the Act III pursuer; it damages on contact unless Golden Noon is active.
- Bottomless gaps, collapsing planks, TNT blasts, Nitro and sealed-portal barriers.

### Full game wrapper
- **Animated 3D Title Screen** on a dedicated diorama: hero Rakkan, floating mask Wahij, Dr. Qatran, the humming Gloom Engine, swaying palms, pulsing warp portal, ocean, fireflies, torches and a slow orbit camera. The diorama pans so the cast sits opposite the menu in both LTR and RTL.
- **Menus:** Play, Settings, Controls, **EN / العربية**, Credits — keyboard, mouse and gamepad focus navigation with a complete focus chain.
- **Settings:** music volume, SFX volume, Time Trial toggle, screen shake toggle, dynamic shadows toggle, language switch. Everything persists via `user://rakkan_save.cfg`.
- **Cutscenes:** skippable in-engine 3D intro and Stage Clear scenes with timed bilingual subtitles, letterbox bars, speaker colour coding and voiced dialogue.
- **HUD:** auto-hiding top bar with lives, sunfruit bar, crate counter, Wahij tier, shield pips / Golden Noon countdown and optional Time Trial clock; act banners; tutorial hints; toast messages; `H` reveals the HUD.
- **Pause** (resume, restart stage, settings, controls, quit to title), **Game Over** (Try Again / Title Screen), **Stage Clear tally** (Box Gem showcase, fruit, crates, time, best time, falls, New Record badge, Play Again / Title Screen) and **Credits**.
- **Time Trial:** live timer, persistent best time, new-record flag on the tally.
- **Save data:** volumes, language, time-trial preference, screen shake, shadows, best time, best fruit count and Box Gem possession.

### First-class Arabic
- Every menu, HUD string, hint, toast, subtitle, result line and credits block is authored in **English and Arabic** (see `scripts/loc.gd`). The Arabic script is an original adaptation with its own jokes and cadence, not machine translation.
- **Arabic display font Lalezar**, **Cairo variable** for UI/body (Latin display: Lilita One), all under SIL OFL; Godot's `TextServerAdvanced` (HarfBuzz/ICU) shapes Arabic correctly, including tashkeel.
- Switching language at any time **rebuilds the UI in place**: `LAYOUT_DIRECTION_RTL` across menus, HUD, cutscenes and tally; mirrored column order, alignment and anchors; the title diorama re-frames; on-screen glyphs and numbers stay LTR where they should.
- All cutscene lines are **voiced in both languages** with distinct character timbres (18 OGG clips: 9 lines × 2 languages).

### Audio
- **Music (CC0):** title “Desert Fox”, stage “Funky Energy Loop”, 12 s invincibility “Fireworks”, tally “Fanfare X”; loops are seamless OGG Vorbis with baked fades.
- **33 original SFX** synthesised in NumPy/SciPy with reverb, delay and soft clipping baked into the files (Godot Web has no runtime bus effects): jump, double jump, land, spin, slam, crate breaks, TNT, Nitro, switches, portal, shield hits, tier-up, fruit, checkpoint, UI and more.
- **Bilingual VO:** four character voices per language rendered with `edge-tts`; cutscene lines use the actual VO length for subtitle timing.

## Controls

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move on the rail | `W A S D` / Arrow Keys | Left stick, D-pad |
| Jump / Double Jump | `Space` | A |
| Spin Attack | `J` / `X` | X |
| Body Slam (in air) | `C` / `Shift` | B |
| Pause | `Esc` / `P` | Start |
| Reveal HUD | `H` | — |
| Skip cutscene | `Enter` / `Space` / `Esc` | — |
| Menus | Arrows + Enter, or mouse | D-pad / stick + A |

## Project layout

```
rakkan/
├─ build/                  # shipped web export (index.html + .js + .wasm + .pck + worklets)
├─ assets/
│  ├─ models/              # GLB characters, crates, pickups, environment (+ .import metadata)
│  ├─ textures/            # Cycles-baked PBR maps for crates and ground tiles
│  ├─ audio/{sfx,music,vo}/# 33 WAVs, 4 OGG music loops, 18 OGG voice clips
│  └─ fonts/               # Cairo, Lalezar, Lilita One + OFL licence texts
├─ data/vo_timing.json     # measured VO durations
├─ docs/LORE.md            # world bible + full EN/AR cutscene scripts
├─ docs/screenshots/       # curated QA captures
├─ scenes/main.tscn        # bootstrap scene (Main node)
├─ scripts/                # GDScript: main, stage, player, enemy, crate, diorama, hud, vfx, rail, ui_kit, loc, audio, save_data, assets
├─ shaders/                # ocean, portal, gloom wall, glow, ring, spin vortex, blob shadow
├─ tools/
│  ├─ blender/             # headless Blender asset builders (common, hero, characters, crates, env)
│  ├─ audio/               # make_sfx.py, fetch_music.sh, make_vo.py
│  ├─ qa/                  # full_test.py + debugging/capture helpers
│  └─ zip_range_fetch.py   # fetches only the needed Godot export template members
├─ project.godot           # Godot 4.8, GL Compatibility, autoloads Loc/SaveData/Audio
├─ export_presets.cfg      # Web preset, thread_support=false, exclude tools/docs/qa_shots
├─ CREDITS.md              # licences and attribution
└─ index.html              # redirect for GitHub Pages
```

## Rebuilding from source

Prerequisites used here: Godot **4.8 stable** with the web export templates installed, Blender **5.0**, FFmpeg **9**, Python 3 + NumPy/SciPy (`make_sfx.py`), `edge-tts` and network access (`make_vo.py`, `fetch_music.sh`).

```bash
# 0) one-time: fetch only the single-threaded web template (no 1.35 GB download)
python3 tools/zip_range_fetch.py --fetch web_nothreads_release.zip version.txt
# installs into $XDG_DATA_HOME/godot/export_templates/4.8.stable/

# 1) regenerate original assets (optional — they are committed)
~/.venvs/video/bin/python -u tools/audio/make_sfx.py
blender -b --python tools/blender/build_hero.py
blender -b --python tools/blender/build_characters.py
blender -b --python tools/blender/build_crates.py
blender -b --python tools/blender/build_env.py
bash tools/audio/fetch_music.sh
python3 -u tools/audio/make_vo.py

# 2) import + headless sanity check
XDG_DATA_HOME=$HOME/.hermes/tools/godot/data godot --headless --path . --import
XDG_DATA_HOME=$HOME/.hermes/tools/godot/data godot --headless --path . --quit-after 3

# 3) web export (single-threaded, GL Compatibility; works without COOP/COEP)
XDG_DATA_HOME=$HOME/.hermes/tools/godot/data godot --headless --path . --export-release "Web" "$PWD/build/index.html"
```

`export_presets.cfg` excludes `tools/`, `docs/`, `qa_shots/`, `qa_report.json`, `build/` and stray `.mp3` files while including `data/*.json`.

## Verification

- **Engine:** `godot --headless --import` and a three-frame headless boot complete without script or parse errors.
- **Export:** Web release export exits 0; `build/index.html` + `index.js` + `index.wasm` + `index.pck` + audio worklets are produced; the build uses the single-threaded template (`variant/thread_support=false`).
- **Browser (Playwright + headless Google Chrome, WebGL 2.0 via SwiftShader):** the final run of `tools/qa/full_test.py` passed **38/38 checks with 0 console/page errors, 0 warnings and 0 failed network requests**. The script serves `build/` locally and drives real keyboard input while using the web-only `?qa=1` bridge for live state telemetry, teleports and diagnostics. It covers:
  - load, QA bridge, active WebGL 2.0 context and zero failed requests;
  - EN title, settings/controls/credits panels, menu focus chain and keyboard language toggle EN → AR → EN (state stays `title`);
  - Enter → intro cutscene (voiced, subtitled) and real Space-to-skip → stage start (act 1, 3 lives, 56 crates);
  - real W/A/S/D movement, Space jump, double jump (air-jump allowance 1 → 0), J spin breaking a real crate, C body slam in air;
  - Escape pause / resume, settings over pause, Arabic switch mid-game with HUD rebuild, Arabic pause/controls;
  - Act II / Act III transitions, 100 sunfruit extra life, Game Over at zero lives + Enter retry, portal → Stage Clear cutscene → tally, Play Again via Enter, Time Trial flag + HUD clock;
  - zero console/page errors during the whole run.
- **Screenshots:** the suite captures 20 frames in `qa_shots/` covering Title EN/AR, settings/controls/credits, intro, gameplay EN/AR, crate smash, pause EN/AR, controls AR, acts 2 & 3, game over, clear cutscene, tally EN/AR and Time Trial; the curated set used in this README is committed under `docs/screenshots/`.
- **Limitation of the test environment:** this machine has no GPU acceleration for headless Chrome, so the suite runs on SwiftShader at roughly 1–2 FPS and advances the game in slow motion. The suite therefore waits on live state rather than wall-clock timings; it does not measure real-GPU frame rate. On hardware WebGL 2.0 the renderer is the lightweight GL Compatibility path (mid-poly geometry, unshaded particle/glow shaders, baked PBR).

Run it yourself (needs `playwright` + Google Chrome; adjust the executable path at the top of the script if needed):

```bash
~/.venvs/video/bin/python -u tools/qa/full_test.py
# writes qa_report.json and qa_shots/*.png, exits non-zero if any check fails
```

The QA bridge is **web-only** and **disabled unless `?qa=1` is in the page URL** (`scripts/main.gd::_setup_qa_bridge`). It exposes `window.rakkanDebug.call(method, payload)` for `getState`, `teleport`, `setLang`, `openPanel`, `closePanel`, `skipCutscene`, `startStage`, `finishStage`, `gameOver`, `setTimeTrial`, `awardFruits`, etc. Without `?qa=1` none of it is installed.

## Credits & licences

See [`CREDITS.md`](CREDITS.md) and [`docs/LORE.md`](docs/LORE.md). Short form:

- **Game, art pipeline, SFX, story, English & Arabic copy:** original work by Alomair Works.
- **Music:** CC0 1.0 — “Desert Fox” (Rafael Krux), “Funky Energy Loop” (Kevin MacLeod), “Fireworks” (Alexander Nakarada), “Fanfare X” (Alexander Nakarada).
- **Fonts:** SIL OFL 1.1 — Cairo, Lalezar, Lilita One.
- **Voice:** Microsoft neural voices rendered with `edge-tts` from this game's original script.
- **Engine/tools:** Godot 4.8 (MIT), Blender 5.0, FFmpeg, NumPy/SciPy, Playwright.
