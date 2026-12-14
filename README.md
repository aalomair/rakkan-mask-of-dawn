# RAKKAN & THE MASK OF DAWN

**A commercial-quality, original 90s-style 3D corridor platformer — one complete flagship stage in a full game wrapper, playable in desktop web browsers, fully bilingual in English and Arabic.**

Built with headless Blender (procedural models, rigs, animation, Cycles-baked PBR) and Godot 4.8 (GL Compatibility / WebGL 2, single-threaded web export). Every model, texture, logo, shader, sound effect, script and line of dialogue was produced for this project; the only third-party creative assets are four CC0 music tracks, three OFL fonts and Microsoft neural TTS voices.

**v2.0 “Golden Hour” polish pass** adds a finale boss (the **Gloom Engine**), painted bilingual title lockups, a branded loading screen, clouds/gulls/floating islands/the Sunspire landmark, festive stage decor and ambient particle life, a screen-space mood/vignette/grain layer, a flowing scarf-ribbon trail, squash-and-stretch/lean/footsteps, variable jump height and apex hang, camera kick/bank/dip feedback, a boss health bar, and a fullscreen option — on top of a full 41-check browser test suite.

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
- **First load:** ~55 MB (`index.wasm` 31 MB, `index.pck` 24 MB) on the first visit, then cached by the browser. A branded loading screen with progress bar covers the download.
- **Controls:** keyboard or gamepad. Sound starts after the first click/key press (browser autoplay rules). **Fullscreen** is available in Settings → Fullscreen.
- **Version:** 2.0.0.

## Screenshots

| | |
| --- | --- |
| ![Loading screen](docs/screenshots/loading.png) | ![Title — Arabic](docs/screenshots/title_ar.png) |
| **Branded bilingual loading screen** | **Title — العربية (RTL, mirrored menu, Arabic lockup)** |
| ![Act I gameplay](docs/screenshots/gameplay_en.png) | ![Arabic gameplay HUD](docs/screenshots/gameplay_ar.png) |
| **Act I — Shore of the First Dawn** | **Arabic gameplay — RTL HUD, shaped Arabic, LTR numerals** |
| ![Boss encounter](docs/screenshots/boss_en.png) | ![Portal opening](docs/screenshots/portal_open_en.png) |
| **Finale — the Gloom Engine boss and Dawn Jar health bar** | **Victory — the Warp Portal ignites** |
| ![Act II ruins](docs/screenshots/act2_en.png) | ![Act III gauntlet](docs/screenshots/act3_en.png) |
| **Act II — Halls of the Sleeping Sun** | **Act III — The Gloom Gauntlet** |
| ![Intro cutscene](docs/screenshots/intro_en.png) | ![Stage Clear tally](docs/screenshots/tally_en.png) |
| **Skippable in-engine intro cutscene** | **Stage Clear tally with Box Gem showcase** |

More captures (settings, controls, credits, pause EN/AR, game over, boss hit, tally AR, Time Trial) live in `qa_shots/` after a test run; curated frames are committed under `docs/screenshots/`.

## What is in the game

### One complete flagship stage — “Shore of the First Dawn”
A ~420 m continuous rail/spline corridor in three acts, 2.5–4 minutes for a clean run:

- **Act I — Beach & Jungle (0–128 m):** onboarding hints, spring crates, Scuttlebots, first Spike Totem, TNT, Mystery crates, and a hidden palm-cove crate cluster tucked off the main path. Grass, wildflowers, shells, teal banners and drifting pollen frame the route.
- **Act II — Ancient Ruins (128–284 m):** arches, pillars, a collapsing plank bridge over the sea, Gloom Hounds, Iron/TNT setups, Nitro crates, three Checkpoint crates (s = 172, 272, 324 m), glowing rune stones, hanging banners, a checkpoint beacon crystal and falling leaves.
- **Act III — The Gloom Gauntlet (284–420 m):** the Golden Idol, the rolling Gloom Wall chase from s = 332 m, dense gaps and Nitro rows, the **Nitro Switch** at s = 404 m, and then the **Gloom Engine boss** guarding the **Warp Portal** at s = 412 m. Embers, violet rune stones and the distant Sunspire skyline mark the sunset storm.

### Boss encounter — The Gloom Engine
- Throwing the Nitro Switch clears every Nitro crate and **awakens the Gloom Engine** (at s = 407 m), a floating brass-and-glass boss with a violet key light and three orbiting **Dawn Jars** (amber, emerald, gold).
- **Three hits**: Spin Attack (J / X) or Body Slam (C / Shift) near the machine shatters one jar per hit (with a 0.9 s hit cooldown, shatter VFX, camera kick/shake and a bounce for Rakkan).
- **Gloom bolts**: slow violet projectiles aimed at Rakkan; they can be jumped, dodged, or swatted back with a Spin. The boss fires faster and adds a three-bolt fan at its last jar.
- **Boss HUD**: a dedicated top-centre bar with localised name, objective line and three colour-coded jar pips; it hides the act banner if one is still on screen, keeps toasts below itself, and rebuilds for Arabic.
- **Defeat**: a tumbling, shrinking implosion with triple glow bursts, shockwaves, `boss_down` SFX, a toast and the portal-opening fanfare. The **Warp Portal** ignites; stepping through ends the stage.
- **Fairness**: falling during the fight resets the boss when Rakkan returns to the arena, while the Switch stays thrown. The portal stays a guarded barrier until the engine falls.
- Works in both English and Arabic (`boss_name`, `boss_sub`, `hint_boss`, `toast_jar`, `toast_boss_blocks`, `toast_boss_down`, `hint_portal`, `portal_guarded`).

### Game feel (v2.0 upgrades)
- **Spin Attack** (J / X) with a 0.34 s active window and 0.14 s cooldown; breaks crates, deflects bolts, kills enemies, and drives a vortex ring, streaks, wind particles and a **teal scarf-ribbon trail** that follows and swirls with every move (gold during Golden Noon).
- **Jump + Double Jump** (Space / A) with **0.12 s coyote time**, **0.14 s jump buffering**, **variable jump height** (release early to short-hop), **apex hang** (lower gravity near the arc peak), stomp bounces and a mid-air jump that resets on every landing/stomp.
- **Body Slam** (C / Shift / B) in mid-air: a fast ground-pound with shockwave, dust, slam SFX, a strong camera dip and FOV kick.
- **Character motion:** squash-and-stretch on jump/landing, lean into forward/lateral momentum, sand-footstep SFX and dust kicks, landing impact dust, golden sparkle particles that orbit Rakkan during Golden Noon, and a soft warm hero key light.
- **Camera:** trailing rail camera with side-scroll cuts, low chase framing, **FOV kick** on jump/spin/slam/boss hits, **velocity banking** (subtle roll), **landing dip**, screen shake, and a projected **drop-shadow blob** under Rakkan at all times.
- **Post-processing:** a lightweight canvas shader adds warm/cool act grading, cinematic vignette, fine grain, and a pulsing edge glow during Golden Noon (gold), the Gloom Wall chase (rose) and the boss fight (violet). Menus, cutscenes and tally use their own moods.

### Crates, pickups and scoring
Seven crate types — **Standard, Multi-Bounce, Mystery, Checkpoint, TNT (3-2-1), Nitro, Iron** — plus **56 breakable crates** in total, sunfruit (100 = +1 life), the **Box Gem** for 100 % crates, shield tiers and **Golden Noon** 12-second invincibility. TNT and Nitro chain-react; the Nitro Switch clears every remaining Nitro crate safely, wakes the boss, and the portal opens once the boss falls.

### Enemies and hazards
- **Scuttlebot** — weaving patrol bot (spin / stomp / slam).
- **Spike Totem** — spin-only armoured totem; stomps and slams hurt.
- **Gloom Hound** — charges in a line and fires jaw bolts (projectiles can be spun away).
- **Gloom Engine** — finale boss; three orbiting Dawn Jars, violet bolts.
- **Gloom Wall** — the Act III pursuer; it damages on contact unless Golden Noon is active.
- Bottomless gaps, collapsing planks, TNT blasts, Nitro and sealed-portal barriers.

### World & visual polish (v2.0)
- **Sky & horizon:** 24 billboard clouds drifting through each act, five animated gulls, **three floating islands** with palms and particle waterfalls, and Dr. Qatran's distant **Sunspire** (gold ring platforms, glowing windows, captive emerald and golden dawn orbs) looming beyond the portal.
- **Along the corridor:** ~600 instanced grass blades in three greens, wildflower scatter, shells on the beaches, 16 glow-lit rune stones across ruins and gauntlet, 23 swaying cloth banners and pennants, a festive start gate with pennant line, checkpoint beacon crystals and pulsing torches — all built procedurally in-engine or from the project's own GLB kit.
- **Ambient life:** drifting pollen in Act I, falling amber leaves in Acts I–II, rising embers in Act III, and per-act palette/fog grading with colour adjustment.
- **Title diorama:** sun disc + halo on the horizon, stylised clouds, gliding gulls, hero dais with gold/teal rings, crate-and-sunfruit still life, contact shadows, extra cast scale, and timed Victory/Surge/Taunt flourishes between the looping poses.
- **Logos & loading:** painted bilingual title lockups (emblem + gradient wordmark + subtitle + chapter line) and a custom branded HTML loading screen with bilingual copy, animated logo, styled progress bar and error notice.
- **HUD & UI:** compact act banner, equal-width settings controls (including **Fullscreen**), and the boss bar; all localised.

### Full game wrapper
- **Animated 3D Title Screen** on a dedicated diorama: hero Rakkan, floating mask Wahij, Dr. Qatran, the humming Gloom Engine, swaying palms, pulsing warp portal, ocean, clouds, gulls, sun, particles and torches under a slow orbit camera. The diorama pans so the cast sits opposite the menu in both LTR and RTL.
- **Menus:** Play, Settings, Controls, **EN / العربية**, Credits — keyboard, mouse and gamepad focus navigation with a complete focus chain.
- **Settings:** music volume, SFX volume, Time Trial toggle, screen shake toggle, dynamic shadows toggle, **Fullscreen** button (browser Fullscreen API on web, native fullscreen on desktop), language switch. Preferences persist via `user://rakkan_save.cfg` (fullscreen is applied on demand because browsers require a user gesture).
- **Cutscenes:** skippable in-engine 3D intro and Stage Clear scenes with timed bilingual subtitles, letterbox bars, speaker colour coding and voiced dialogue.
- **HUD:** auto-hiding top bar with lives, sunfruit bar, crate counter, Wahij tier, shield pips / Golden Noon countdown and optional Time Trial clock; act banners; tutorial hints; toast messages; boss bar; `H` reveals the HUD.
- **Pause** (resume, restart stage, settings, controls, quit to title), **Game Over** (Try Again / Title Screen), **Stage Clear tally** (Box Gem showcase, fruit, crates, time, best time, falls, New Record badge, Play Again / Title Screen) and **Credits**.
- **Time Trial:** live timer, persistent best time, new-record flag on the tally.
- **Save data:** volumes, language, time-trial preference, screen shake, shadows, best time, best fruit count and Box Gem possession.

### First-class Arabic
- Every menu, HUD string, hint, toast, boss bar line, subtitle, result line and credits block is authored in **English and Arabic** (see `scripts/loc.gd`). The Arabic script is an original adaptation with its own jokes and cadence, not machine translation. The loading screen and both title lockups are bilingual.
- **Arabic display font Lalezar**, **Cairo variable** for UI/body (Latin display: Lilita One), all under SIL OFL; Godot's `TextServerAdvanced` (HarfBuzz/ICU) shapes Arabic correctly, including tashkeel.
- Switching language at any time **rebuilds the UI in place**: `LAYOUT_DIRECTION_RTL` across menus, HUD, boss bar, cutscenes and tally; mirrored column order, alignment and anchors; the title diorama re-frames; on-screen glyphs and numbers stay LTR where they should.
- All cutscene lines are **voiced in both languages** with distinct character timbres (18 OGG clips: 9 lines × 2 languages).

### Audio
- **Music (CC0):** title “Desert Fox”, stage “Funky Energy Loop”, invincibility “Fireworks”, tally “Fanfare X”; loops are seamless OGG Vorbis with baked fades.
- **40 original SFX** synthesised in NumPy/SciPy with reverb, delay and soft clipping baked into the files (Godot Web has no runtime bus effects): jump, double jump, land, spin, slam, crate breaks, TNT, Nitro, switches, portal, shield hits, tier-up, fruit, checkpoint, UI, three sand footsteps, glass shatter, and three Gloom Engine boss cues (roar, hit, defeat).
- **Bilingual VO:** four character voices per language rendered with `edge-tts`; cutscene lines use the actual VO length for subtitle timing.

## Controls

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move on the rail | `W A S D` / Arrow Keys | Left stick, D-pad |
| Jump / Double Jump (hold for height) | `Space` | A |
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
├─ web/shell.html          # branded Godot HTML loading shell (generated by tools/web/make_shell.py)
├─ assets/
│  ├─ models/              # GLB characters, crates, pickups, environment (+ .import metadata)
│  ├─ textures/            # Cycles-baked PBR maps + procedural cloud billboards
│  ├─ ui/                  # painted EN/AR title lockups
│  ├─ audio/{sfx,music,vo}/# 40 WAVs, 4 OGG music loops, 18 OGG voice clips
│  └─ fonts/               # Cairo, Lalezar, Lilita One + OFL licence texts
├─ data/vo_timing.json     # measured VO durations
├─ docs/LORE.md            # world bible, boss lore + full EN/AR cutscene scripts
├─ docs/screenshots/       # curated QA captures
├─ scenes/main.tscn        # bootstrap scene (Main node)
├─ scripts/                # GDScript: main, stage, boss, player, enemy, crate, diorama, hud, post_fx, vfx, rail, ui_kit, loc, audio, save_data, assets
├─ shaders/                # ocean, portal, gloom wall, glow, ring, spin vortex, blob shadow, post_fx
├─ tools/
│  ├─ art/                 # make_logo.py, make_clouds.py
│  ├─ blender/             # headless Blender asset builders (common, hero, characters, crates, env)
│  ├─ audio/               # make_sfx.py, make_polish_sfx.py, fetch_music.sh, make_vo.py
│  ├─ web/                 # make_shell.py (branded loading screen generator)
│  ├─ qa/                  # full_test.py + loading/visual/debug helpers
│  └─ zip_range_fetch.py   # fetches only the needed Godot export template members
├─ project.godot           # Godot 4.8, GL Compatibility, autoloads Loc/SaveData/Audio
├─ export_presets.cfg      # Web preset, thread_support=false, custom HTML shell, excludes tools/docs/qa_shots
├─ CREDITS.md              # licences and attribution
└─ index.html              # redirect for GitHub Pages
```

## Rebuilding from source

Prerequisites used here: Godot **4.8 stable** with the web export templates installed, Blender **5.0**, FFmpeg **9**, Python 3 + NumPy/SciPy/Pillow (`make_sfx.py`, `make_polish_sfx.py`, `make_logo.py`, `make_clouds.py`), `edge-tts` and network access (`make_vo.py`, `fetch_music.sh`), Playwright + Google Chrome for QA.

```bash
# 0) one-time: fetch only the single-threaded web template (no 1.35 GB download)
python3 tools/zip_range_fetch.py --fetch web_nothreads_release.zip version.txt
# installs into $XDG_DATA_HOME/godot/export_templates/4.8.stable/

# 1) regenerate original assets (optional — they are committed)
~/.venvs/video/bin/python -u tools/audio/make_sfx.py
~/.venvs/video/bin/python -u tools/audio/make_polish_sfx.py
~/.venvs/video/bin/python tools/art/make_clouds.py
~/.venvs/video/bin/python tools/art/make_logo.py
blender -b --python tools/blender/build_hero.py
blender -b --python tools/blender/build_characters.py
blender -b --python tools/blender/build_crates.py
blender -b --python tools/blender/build_env.py
bash tools/audio/fetch_music.sh
python3 -u tools/audio/make_vo.py

# 2) import + headless sanity checks (needed after new art before the shell embeds the logo)
XDG_DATA_HOME=$HOME/.hermes/tools/godot/data godot --headless --path . --import
XDG_DATA_HOME=$HOME/.hermes/tools/godot/data godot --headless --path . --quit-after 4
XDG_DATA_HOME=$HOME/.hermes/tools/godot/data godot --headless --path . -s tools/qa/headless_stage.gd
~/.venvs/video/bin/python tools/web/make_shell.py     # rebuilds web/shell.html with the fresh logo

# 3) web export (single-threaded, GL Compatibility, branded custom shell; works without COOP/COEP)
XDG_DATA_HOME=$HOME/.hermes/tools/godot/data godot --headless --path . --export-release "Web" "$PWD/build/index.html"
```

`export_presets.cfg` excludes `tools/`, `docs/`, `qa_shots/`, `qa_report.json`, `build/` and stray `.mp3` files while including `data/*.json` and the custom HTML shell.

## Verification

- **Engine:** `godot --headless --import`, a headless boot and `tools/qa/headless_stage.gd` (boots the app, starts Stage 1, spawns the boss, verifies a hit, defeats it and confirms the portal opens) all complete without script or parse errors.
- **Export:** Web release export exits 0 with the custom shell; `build/index.html` (branded loading screen with embedded lockup), `index.js` + `index.wasm` + `index.pck` + audio worklets are produced; the build uses the single-threaded template (`variant/thread_support=false`).
- **Loading screen:** `tools/qa/shot_loading.py` delays the `.wasm/.pck` responses, confirms the branded overlay with logo, bilingual copy and progress bar renders with zero page errors, and saves `qa_shots/00_loading.png`.
- **Browser (Playwright + headless Google Chrome, WebGL 2.0 via SwiftShader):** the final run of `tools/qa/full_test.py` passed **41/41 checks with 0 console/page errors, 0 warnings and 0 failed network requests**. The script serves `build/` locally and drives real keyboard input while using the web-only `?qa=1` bridge for live state telemetry, teleports and diagnostics. It covers:
  - load, QA bridge, active WebGL 2.0 context and zero failed requests;
  - EN title, settings/controls/credits panels, menu focus chain and keyboard language toggle EN → AR → EN (state stays `title`);
  - Enter → intro cutscene (voiced, subtitled) and real Space-to-skip → stage start (act 1, 3 lives, 56 crates);
  - real W/A/S/D movement, Space jump, double jump (air-jump allowance 1 → 0), J spin breaking a real crate, C body slam in air;
  - Escape pause / resume, settings over pause, Arabic switch mid-game with HUD rebuild, Arabic pause/controls;
  - Act II / Act III transitions, 100 sunfruit extra life, Game Over at zero lives + Enter retry;
  - **boss flow:** teleport to the arena, activate the Nitro Switch, confirm the Gloom Engine spawns with 3 HP, land a **real Spin Attack** hit to crack a Dawn Jar (HP 3 → 2), defeat it and confirm the Warp Portal opens;
  - portal → Stage Clear cutscene → tally, Play Again via Enter, Time Trial flag + HUD clock;
  - zero console/page errors during the whole run.
- **Screenshots:** the suite captures **23 frames** in `qa_shots/` (title EN/AR, settings/controls/credits, intro, gameplay EN/AR, crate smash, pause EN/AR, controls AR, acts 2 & 3, game over, boss spawn / hit / portal open, clear cutscene, tally EN/AR, Time Trial) plus the loading screen; the curated README set is committed under `docs/screenshots/`.
- **Limitation of the test environment:** this machine has no GPU acceleration for headless Chrome, so the suite runs on SwiftShader at roughly 1–2 FPS and advances the game in slow motion. The suite therefore waits on live state rather than wall-clock timings; it does not measure real-GPU frame rate. On hardware WebGL 2.0 the renderer is still the lightweight GL Compatibility path (mid-poly geometry, instanced grass, unshaded particle/glow shaders, baked PBR, one full-screen 2D overlay).

Run it yourself (needs `playwright` + Google Chrome; adjust the executable path at the top of the script if needed):

```bash
~/.venvs/video/bin/python -u tools/qa/full_test.py
# writes qa_report.json and qa_shots/*.png, exits non-zero if any check fails
~/.venvs/video/bin/python tools/qa/shot_loading.py
# writes qa_shots/00_loading.png
```

The QA bridge is **web-only** and **disabled unless `?qa=1` is in the page URL** (`scripts/main.gd::_setup_qa_bridge`). It exposes `window.rakkanDebug.call(method, payload)` for `getState`, `teleport`, `setLang`, `openPanel`, `closePanel`, `skipCutscene`, `startStage`, `finishStage`, `activateSwitch`, `defeatBoss`, `damageBoss`, `gameOver`, `setTimeTrial`, `awardFruits`, etc. Without `?qa=1` none of it is installed.

## Credits & licences

See [`CREDITS.md`](CREDITS.md) and [`docs/LORE.md`](docs/LORE.md). Short form:

- **Game, art pipeline, logos, cloud textures, SFX, story, English & Arabic copy:** original work by Alomair Works.
- **Music:** CC0 1.0 — “Desert Fox” (Rafael Krux), “Funky Energy Loop” (Kevin MacLeod), “Fireworks” (Alexander Nakarada), “Fanfare X” (Alexander Nakarada).
- **Fonts:** SIL OFL 1.1 — Cairo, Lalezar, Lilita One.
- **Voice:** Microsoft neural voices rendered with `edge-tts` from this game's original script.
- **Engine/tools:** Godot 4.8 (MIT), Blender 5.0, FFmpeg, NumPy/SciPy/Pillow, Playwright/Chromium.
