# Credits & Licences — RAKKAN & THE MASK OF DAWN

## Original work
Game design, programming, story, English copy, Arabic adaptation, level design, UI, procedural 3D art/rigs/animation, shaders, VFX and the procedural sound effects were created for this project by **Alomair Works**. The characters, world, names and scripts are original; no assets, characters, logos, music or code from any commercial platformer are used.

## Music — Creative Commons CC0 1.0 (public domain dedication)
Downloaded from the FreePD archive (freepd.cn, mirroring FreePD.cc) and transcoded to Ogg Vorbis for the web build. CC0 places these tracks in the public domain; attribution is given as a courtesy.

| File | Track | Composer |
| --- | --- | --- |
| `assets/audio/music/title.ogg` | “Desert Fox” | Rafael Krux |
| `assets/audio/music/stage.ogg` | “Funky Energy Loop” | Kevin MacLeod |
| `assets/audio/music/invincible.ogg` | “Fireworks” (excerpt with fades) | Alexander Nakarada |
| `assets/audio/music/victory.ogg` | “Fanfare X” (excerpt with fades) | Alexander Nakarada |

Source URLs are recorded in `tools/audio/fetch_music.sh` (FreePD API endpoints). CC0 1.0 text: https://creativecommons.org/publicdomain/zero/1.0/

## Sound effects
All 33 files under `assets/audio/sfx/` are original procedural synthesis by `tools/audio/make_sfx.py` (Python + NumPy/SciPy), generated specifically for this game. Reverb, delay and soft-clipping are baked into the files because Godot 4's Web export does not support runtime audio-bus effect changes.

## Voice-over
English and Arabic dialogue lines under `assets/audio/vo/` were generated with Microsoft neural voices via the open-source `edge-tts` client (`tools/audio/make_vo.py`), then rendered to Ogg Vorbis. Four voice pairings give each character a distinct timbre in both languages. Voice files are **original performances of this game's original script**; they are included only as game dialogue and are not for standalone redistribution. Timings are recorded in `data/vo_timing.json`.

## Fonts — SIL Open Font License 1.1
| Font | File | Designer / source |
| --- | --- | --- |
| Cairo (variable) | `assets/fonts/Cairo-Variable.ttf` | The Cairo Project Authors |
| Lalezar | `assets/fonts/Lalezar-Regular.ttf` | Borna Izadpanah, Florian Karsten |
| Lilita One | `assets/fonts/LilitaOne-Regular.ttf` | Juan Montoreano |

The full licence texts are bundled next to the fonts as `OFL-Cairo.txt`, `OFL-Lalezar.txt` and `OFL-LilitaOne.txt`.

## Engine, tools and libraries
- **Godot Engine 4.8** (MIT licence) — GL Compatibility renderer, single-threaded Web export template.
- **Blender 5.0** (GPL v3) — headless procedural modelling, rigging, animation and Cycles PBR baking. Blender itself is a build tool, not shipped with the game; the `.glb` and `.png` outputs are original.
- **FFmpeg 9** (LGPL/GPL build used as a tool) — audio transcoding.
- **Python 3 / NumPy / SciPy / Pillow, Playwright + Chromium** — build and verification tooling only.

## QA
Browser verification was performed with Playwright driving headless Google Chrome (SwiftShader WebGL 2.0) against the static web export. Reports and screenshots live in `qa_report.json` and `qa_shots/` (not committed); curated captures are in `docs/screenshots/`.

## A note on the genre
RAKKAN & THE MASK OF DAWN is a loving original tribute to the 1990s mascot platformer era. It is not affiliated with, endorsed by, or derived from the assets or characters of any existing franchise.
