#!/usr/bin/env python3
"""Bilingual EN + AR TTS voice-over for intro/outro cutscenes using Microsoft Edge neural voices
(edge-tts). Distinct character voices; outputs OGG Vorbis, pre-normalised for Web export.
Writes assets/audio/vo/vo_{scene}_{i}_{lang}.ogg and data/vo_timing.json.
"""
import json
import os
import subprocess
import sys
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
VO = os.path.join(ROOT, "assets", "audio", "vo")
DATA = os.path.join(ROOT, "data")
os.makedirs(VO, exist_ok=True)
os.makedirs(DATA, exist_ok=True)

VOICES = {
    "en": {
        "narrator": ("en-GB-SoniaNeural", "-4%", "-2Hz"),
        "qatran": ("en-GB-RyanNeural", "-6%", "-6Hz"),
        "rakkan": ("en-US-GuyNeural", "+6%", "+4Hz"),
        "wahij": ("en-US-JennyNeural", "-6%", "+6Hz"),
    },
    "ar": {
        "narrator": ("ar-SA-ZariyahNeural", "-8%", "-3Hz"),
        "qatran": ("ar-EG-ShakirNeural", "-6%", "-5Hz"),
        "rakkan": ("ar-SA-HamedNeural", "+2%", "+0Hz"),
        "wahij": ("ar-EG-SalmaNeural", "-6%", "+6Hz"),
    },
}

SCENES = {
    "intro": [
        ("narrator", "en", "At the edge of the Sundial Coast, dawn rises three times—and the whole oasis wakes with it."),
        ("narrator", "ar", "على أطرافِ ساحلِ الشمس، تُشرقُ الشمسُ ثلاثَ مرّات، فتستيقظُ الواحةُ كلُّها مع كلِّ إشراقة."),
        ("qatran", "en", "Three dawns? Too much light for simple folk. I'll bottle every ray and sell it back to them—by the drop!"),
        ("qatran", "ar", "ثلاثُ شموسٍ دفعةً واحدة؟ ضوءٌ أكثرُ ممّا يستحقُّ هؤلاء البسطاء! سأحتجزُ كلَّ شعاعٍ في قارورة، ثمّ أبيعُهُ لهم قطرةً قطرة!"),
        ("rakkan", "en", "Hey, tin-whiskers! That's our morning you're stuffing in a jar!"),
        ("rakkan", "ar", "يا صاحبَ الشواربِ الصفيحيّة! هذا صباحُنا الذي تحشرهُ في قارورة!"),
        ("wahij", "en", "Rakkan, son of the shore—take heart. I am Wahij, the Mask of Dawn. Carry me, and my three dawns will guard your every step."),
        ("wahij", "ar", "رَكّان، يا ابنَ الشاطئ، لا تخف. أنا وَهيج، قناعُ الشروق. احملني، وستحرسُ فجورِي الثلاثةُ كلَّ خطوةٍ تخطوها."),
        ("qatran", "en", "Catch me if you can—if the tide doesn't catch you first! Bwahaha!"),
        ("qatran", "ar", "أمسِكْني إن استطعت... إن لم يسبقْكَ المدُّ أوّلًا! ها ها ها ها!"),
    ],
    "clear": [
        ("wahij", "en", "The first dawn breathes again! Feel it, Rakkan? The shore remembers its colors."),
        ("wahij", "ar", "تنفّسَ الفجرُ الأوّلُ من جديد! أتشمُّها يا ركّان؟ لقد تذكّرَ الشاطئُ ألوانَه."),
        ("qatran", "en", "Enjoy your little sunrise! My Sunspire still holds the emerald and golden dawns—and I am just getting warmed up!"),
        ("qatran", "ar", "استمتعْ بشروقِكَ الصغير! فبرجُ الشمسِ ما زال يحتجزُ الفجرينِ الزمرديَّ والذهبيّ... وها أنا أُشعلُ أعظمَ ألعابي!"),
        ("wahij", "en", "Through the warp gate, then. Two dawns remain—and you, my windy child, have only begun to spin."),
        ("wahij", "ar", "إذًا، فليكنِ العبورُ عبرَ البوابة. بقيَ فجرانِ اثنان... وأنتَ، يا ولدي الزوبَعيّ، لم تبدأْ دورانَك بعد."),
        ("rakkan", "en", "Then what are we waiting for? Second dawn, here we come!"),
        ("rakkan", "ar", "فما الذي ننتظره؟ إلى الفجرِ الثاني، هيّا بنا!"),
    ],
}


def run(cmd, timeout=120):
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=timeout)
    if p.returncode != 0:
        raise RuntimeError(f"cmd failed ({p.returncode}): {' '.join(cmd[:4])}...\n{p.stderr[-800:]}")
    return p


def duration(path):
    out = subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path], text=True).strip()
    return round(float(out), 3)


def main():
    force = "--force" in sys.argv
    timing = {}
    try:
        timing = json.load(open(os.path.join(DATA, "vo_timing.json")))
    except Exception:
        pass
    for scene, rows in SCENES.items():
        # group by speaker turns: each unique (speaker, lang index) has its own line
        for lang in ("en", "ar"):
            lines = [r for r in rows if r[1] == lang]
            durs = []
            for i, (speaker, _, text) in enumerate(lines):
                name = f"vo_{scene}_{i}_{lang}"
                ogg = os.path.join(VO, name + ".ogg")
                mp3 = os.path.join("/tmp", name + ".mp3")
                if force or not (os.path.exists(ogg) and os.path.getsize(ogg) > 2000):
                    voice, rate, pitch = VOICES[lang][speaker]
                    ok = False
                    for attempt in range(4):
                        try:
                            run(["edge-tts", "--voice", voice, f"--rate={rate}", f"--pitch={pitch}", "--text", text, "--write-media", mp3], timeout=90)
                            if os.path.exists(mp3) and os.path.getsize(mp3) > 1500:
                                ok = True
                                break
                        except Exception as e:
                            print(f"  retry {name} ({attempt + 1}): {e}", flush=True)
                            time.sleep(2)
                    if not ok:
                        raise RuntimeError(f"TTS failed for {name}")
                    run(["ffmpeg", "-y", "-v", "error", "-i", mp3, "-af", "loudnorm=I=-17:TP=-1.5:LRA=7", "-c:a", "libvorbis", "-q:a", "4", ogg])
                    print(f"  made {name}.ogg {duration(ogg):.2f}s  [{speaker}/{voice}]", flush=True)
                durs.append(duration(ogg))
            timing[f"{scene}_{lang}"] = durs
            print(f"{scene}/{lang}: total {sum(durs):.1f}s  {durs}", flush=True)
    with open(os.path.join(DATA, "vo_timing.json"), "w") as f:
        json.dump(timing, f, indent=2)
    print("VO DONE")


if __name__ == "__main__":
    main()
