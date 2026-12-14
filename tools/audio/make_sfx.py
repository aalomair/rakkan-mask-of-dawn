#!/usr/bin/env python3
"""Procedurally synthesize all original Rakkan SFX as clean 44.1 kHz WAV files.

No runtime bus effects are used: reverb/echo/soft-clipping are baked into these files.
Run with:  ~/.venvs/video/bin/python tools/audio/make_sfx.py
"""
import math
import os
import random
import struct
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "sfx")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(777)


def t(dur):
    return np.linspace(0, dur, int(SR * dur), endpoint=False)


def env_adsr(n, a=0.005, d=0.08, s=0.0, r=0.08, peak=1.0):
    a_n, d_n, r_n = int(SR * a), int(SR * d), int(SR * r)
    s_n = max(0, n - a_n - d_n - r_n)
    out = np.concatenate([
        np.linspace(0, 1, a_n, endpoint=False),
        np.linspace(1, 0.35, d_n, endpoint=False) * (1 - s) + s,
        np.full(s_n, s),
        np.linspace(s, 0, r_n) if r_n else np.array([]),
    ])
    if len(out) < n:
        out = np.pad(out, (0, n - len(out)))
    return out[:n] * peak


def sine(freq, dur, phase=0.0):
    x = t(dur)
    if callable(freq):
        f = freq(x, dur)
        ph = 2 * np.pi * np.cumsum(f) / SR
    else:
        ph = 2 * np.pi * freq * x + phase
    return np.sin(ph)


def square(freq, dur, duty=0.5):
    return np.tanh(4.0 * sine(freq, dur)) * 0.8


def tri(freq, dur):
    x = t(dur)
    ph = (x * freq) % 1.0 if not callable(freq) else np.cumsum(freq(x, dur)) / SR % 1.0
    return 2 * np.abs(2 * ph - 1) - 1


def noise(dur, color="white"):
    n = int(SR * dur)
    w = rng.standard_normal(n)
    if color == "pink":
        # cheap pink-ish filter
        b = np.zeros(n)
        acc = 0.0
        for i in range(n):
            acc = 0.985 * acc + w[i] * 0.15
            b[i] = acc
        w = b
    return w


def lowpass(x, cutoff):
    """One-pole low-pass with cutoff in Hz (scalar or array)."""
    if np.ndim(cutoff) == 0:
        a = float(np.exp(-2 * np.pi * float(cutoff) / SR))
        try:
            from scipy.signal import lfilter
            return lfilter([1.0 - a], [1.0, -a], x)
        except Exception:
            y = np.empty_like(x)
            acc = 0.0
            for i in range(len(x)):
                acc = (1 - a) * x[i] + a * acc
                y[i] = acc
            return y
    a = np.exp(-2 * np.pi * np.asarray(cutoff, dtype=np.float64) / SR)
    y = np.zeros_like(x, dtype=np.float64)
    acc = 0.0
    for i in range(len(x)):
        acc = (1.0 - a[i]) * x[i] + a[i] * acc
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def sweep(f0, f1, dur, curve=1.0):
    def f(x, d):
        u = (x / d) ** curve
        return f0 + (f1 - f0) * u
    return f


def norm(x, peak=0.88):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * peak


def softclip(x, drive=1.4):
    return np.tanh(x * drive) / np.tanh(drive)


def delay(x, ms, fb=0.35, mix=0.3, taps=4):
    d = int(SR * ms / 1000)
    y = x.copy()
    for k in range(1, taps + 1):
        if d * k >= len(x):
            break
        y[d * k:] += x[:-d * k] * mix * (fb ** (k - 1))
    return y


def save(name, x, peak=0.88):
    x = norm(np.asarray(x, dtype=np.float64), peak)
    # tiny fade in/out to avoid clicks
    f = min(64, len(x) // 8)
    if f:
        x[:f] *= np.linspace(0, 1, f)
        x[-f:] *= np.linspace(1, 0, f)
    pcm = np.int16(np.clip(x, -1, 1) * 32767)
    data = pcm.astype("<i2").tobytes()
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)
    print(f"  {name}.wav {len(x)/SR:.2f}s")


def layer(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def bell(freq, dur, decay=6.0, bright=1.0):
    x = t(dur)
    e = np.exp(-decay * x / dur)
    return e * (np.sin(2*np.pi*freq*x) + 0.45*bright*np.sin(2*np.pi*freq*2.01*x) + 0.22*bright*np.sin(2*np.pi*freq*3.98*x) + 0.1*bright*np.sin(2*np.pi*freq*6.1*x))


def pluck_arp(notes, step=0.07, dur=0.3, kind="bell"):
    total = step * (len(notes) - 1) + dur
    out = np.zeros(int(SR * total) + 4)
    for i, f in enumerate(notes):
        tone = bell(f, dur, decay=5.0) if kind == "bell" else (tri(f, dur) + 0.5 * sine(f * 2, dur)) * env_adsr(int(SR*dur), 0.005, 0.08, 0.25, 0.12)
        a = int(i * step * SR)
        out[a:a + len(tone)] += tone * (0.95 ** i)
    return out


print("Synthesizing SFX →", os.path.abspath(OUT))

# --- UI ---
n = int(SR * 0.09); x = t(0.09)
save("ui_move", layer(
    (sine(sweep(660, 880, 0.09), 0.09) * env_adsr(n, 0.003, 0.03, 0.1, 0.04)),
    0.35 * noise(0.09) * env_adsr(n, 0.001, 0.02, 0.0, 0.03) * 0.4,
))

n = int(SR * 0.38)
save("ui_select", delay(layer(
    bell(784, 0.38, 7.0) * 0.7,
    np.concatenate([np.zeros(int(SR*0.07)), bell(1175, 0.31, 6.0) * 0.65]),
    np.concatenate([np.zeros(int(SR*0.14)), bell(1568, 0.24, 7.0) * 0.45]),
    sine(sweep(300, 900, 0.12), 0.12) * env_adsr(int(SR*0.12), 0.003, 0.05, 0.2, 0.04) * 0.35,
), 85, 0.3, 0.22))

n = int(SR * 0.22)
save("ui_back", sine(sweep(520, 260, 0.22), 0.22) * env_adsr(n, 0.004, 0.07, 0.15, 0.1))

# --- movement ---
n = int(SR * 0.29)
f = sweep(330, 780, 0.29, 0.7)
save("jump", layer(
    sine(f, 0.29) * 0.6,
    tri(sweep(165, 390, 0.29, 0.7), 0.29) * 0.35,
    highpass(noise(0.29), 1800) * env_adsr(n, 0.004, 0.06, 0.05, 0.1) * 0.18,
) * env_adsr(n, 0.006, 0.09, 0.35, 0.12))

n = int(SR * 0.34)
f = sweep(520, 1320, 0.34, 0.65)
save("double_jump", layer(
    sine(f, 0.34) * 0.55,
    sine(sweep(780, 1980, 0.34, 0.65), 0.34) * 0.3,
    # vortex air flutter
    sine(95, 0.34) * np.sin(2*np.pi*18*t(0.34)) * 0.25,
    highpass(noise(0.34), 2500) * env_adsr(n, 0.004, 0.06, 0.06, 0.12) * 0.2,
) * env_adsr(n, 0.005, 0.1, 0.3, 0.14))

n = int(SR * 0.2)
save("land", layer(
    sine(sweep(120, 55, 0.2), 0.2) * env_adsr(n, 0.002, 0.06, 0.0, 0.09) * 1.0,
    lowpass(noise(0.2), 900) * env_adsr(n, 0.002, 0.07, 0.0, 0.08) * 0.6,
))

# spin: band-swept noise whoosh + whirling tone
n = int(SR * 0.46)
x = t(0.46)
whoosh = noise(0.46)
# time-varying lowpass around 900 -> 3500 -> 700 Hz
cut = 900 + 2800 * np.sin(np.pi * x / 0.46) ** 1.5
w1 = lowpass(whoosh, cut)
w1 = highpass(w1, 300)
whirl = np.sin(2*np.pi*(260 + 160*np.sin(np.pi*x/0.46)) * x + 6*np.sin(2*np.pi*12*x)) * 0.25
flutter = (0.55 + 0.45*np.sin(2*np.pi*9*x)) * np.sin(np.pi * x / 0.46) ** 0.6
save("spin", layer(w1 * flutter * 2.4, whirl * env_adsr(n, 0.03, 0.1, 0.5, 0.15)))

n = int(SR * 0.28)
save("slam_start", sine(sweep(980, 180, 0.28, 0.8), 0.28) * env_adsr(n, 0.005, 0.08, 0.28, 0.1)
     + highpass(noise(0.28), 1500) * env_adsr(n, 0.005, 0.05, 0.05, 0.08) * 0.15)

n = int(SR * 0.55)
save("slam_hit", softclip(layer(
    sine(sweep(150, 38, 0.55, 0.5), 0.55) * env_adsr(n, 0.002, 0.14, 0.0, 0.25) * 1.4,
    lowpass(noise(0.55), 1400) * env_adsr(n, 0.002, 0.12, 0.0, 0.25) * 0.9,
    highpass(noise(0.2), 2200) * env_adsr(int(SR*0.2), 0.001, 0.04, 0.0, 0.08) * 0.45,
), 1.3))

# --- crates ---
n = int(SR * 0.38)
x = t(0.38)
crack = layer(
    highpass(noise(0.38), 1100) * (np.exp(-x * 24) + 0.5*np.exp(-np.abs(x-0.07)*55) + 0.35*np.exp(-np.abs(x-0.15)*70)),
    lowpass(noise(0.38), 500) * np.exp(-x * 16) * 1.2,
    sine(sweep(190, 80, 0.38, 0.6), 0.38) * np.exp(-x * 10) * 0.8,
    sine(1240, 0.38) * np.exp(-x * 40) * 0.2,
)
save("crate_break", softclip(crack, 1.3))

n = int(SR * 0.3); x = t(0.3)
clank = sum(a * np.sin(2*np.pi*f*x) * np.exp(-x * d) for f, a, d in [(523, .5, 18), (811, .35, 22), (1270, .28, 28), (1903, .2, 36), (2710, .12, 45)])
clank += lowpass(noise(0.3), 1800) * np.exp(-x * 35) * 0.5
save("crate_clank", clank)

n = int(SR * 0.42); x = t(0.42)
# cartoon spring "boing"
fspring = 150 + 130 * np.exp(-x * 5) * np.cos(2*np.pi*9*x) + 130
boing = np.sin(2*np.pi*np.cumsum(fspring)/SR) * np.exp(-x * 7.5) * 0.9
boing += 0.3 * np.sin(2*np.pi*np.cumsum(fspring*2)/SR) * np.exp(-x * 11)
save("spring_bounce", boing)

# --- fruit ---
n = int(SR * 0.2)
save("fruit", delay(layer(bell(1318.5, 0.2, 8.0) * 0.7, np.concatenate([np.zeros(int(SR*0.055)), bell(1760, 0.145, 8.0) * 0.65])), 55, 0.25, 0.18))
arps = [523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0, 2093.0]
n = int(SR * (0.09 * 7 + 0.5))
save("fruit_big", delay(layer(pluck_arp(arps, 0.075, 0.5), lowpass(noise(n/SR), 4000) * np.exp(-t(n/SR) * 4) * 0.05), 110, 0.3, 0.25))

# --- TNT / explosions ---
n = int(SR * 0.14)
save("tnt_tick", layer(sine(1320, 0.14) * env_adsr(n, 0.002, 0.03, 0.55, 0.05), square(660, 0.14) * env_adsr(n, 0.002, 0.03, 0.2, 0.04) * 0.25))

n = int(SR * 1.35); x = t(1.35)
boom = layer(
    sine(sweep(120, 28, 1.35, 0.45), 1.35) * np.exp(-x * 2.8) * 1.5,
    lowpass(noise(1.35), 2600) * np.exp(-x * 4.0) * 1.5,
    highpass(noise(1.35), 2500) * np.exp(-x * 15) * 0.8,
    lowpass(noise(1.35), 300) * np.exp(-x * 1.9) * 1.3,
)
boom = delay(softclip(boom, 2.0), 70, 0.3, 0.18, 3)
save("explosion", boom, 0.95)

n = int(SR * 0.55); x = t(0.55)
hiss = highpass(noise(0.55), 2400) * (0.5 + 0.5*np.sin(2*np.pi*30*x)) * np.exp(-x * 4.2)
hiss += lowpass(noise(0.55), 500) * np.exp(-x * 6) * 0.5
save("nitro_hiss", hiss * 0.7)

# --- player damage / mask ---
n = int(SR * 0.5); x = t(0.5)
save("hurt", layer(
    sine(sweep(440, 110, 0.5, 0.7), 0.5) * env_adsr(n, 0.004, 0.1, 0.3, 0.2) * 0.7,
    tri(sweep(330, 82, 0.5, 0.7), 0.5) * env_adsr(n, 0.004, 0.1, 0.25, 0.2) * 0.4,
    lowpass(noise(0.5), 700) * env_adsr(n, 0.002, 0.08, 0.0, 0.12) * 0.6,
))

n = int(SR * 0.55)
save("shield_hit", delay(layer(bell(1480, 0.55, 8.0), bell(1975, 0.5, 10.0) * 0.55, sine(sweep(220, 90, 0.25), 0.25) * env_adsr(int(SR*0.25), 0.002, 0.05, 0, 0.1) * 0.5), 45, 0.35, 0.22))

save("shield_refill", delay(layer(pluck_arp([880, 1108.7, 1318.5, 1760], 0.075, 0.45), lowpass(noise(0.8), 5000) * np.exp(-t(0.8) * 5) * 0.04), 95, 0.3, 0.22))

# --- progression ---
n = int(SR * 1.1)
save("checkpoint", delay(layer(pluck_arp([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.105, 0.7, "tri"), bell(523.25, 1.1, 2.5) * 0.3), 150, 0.3, 0.22))
save("tier_up", delay(layer(pluck_arp([392, 523.25, 659.25, 783.99, 1046.5, 1318.5, 1568], 0.085, 0.8), bell(392, 1.1, 2.0) * 0.28, lowpass(noise(1.1), 3000) * np.exp(-t(1.1) * 3) * 0.08), 130, 0.35, 0.25))

n = int(SR * 1.25); x = t(1.25)
shimmer = sum(a * np.sin(2*np.pi*f*(1 + 0.006*np.sin(2*np.pi*6*x))*x) * np.exp(-x * d) for f, a, d in [(523.25, .35, 2.2), (784, .3, 2.4), (1046.5, .28, 2.6), (1318.5, .22, 3.0), (1568, .2, 3.2), (2093, .16, 3.6)])
shimmer += highpass(noise(1.25), 5000) * (0.5 + 0.5*np.sin(2*np.pi*14*x)) * np.exp(-x * 3) * 0.15
save("golden_start", delay(shimmer, 90, 0.4, 0.22), 0.85)
save("golden_end", delay(pluck_arp([1568, 1318.5, 1046.5, 784, 523.25], 0.075, 0.4), 90, 0.3, 0.2))

n = int(SR * 0.8); x = t(0.8)
lever = layer(
    lowpass(noise(0.8), 1100) * np.exp(-np.maximum(0, x-0.05) * 80) * (x > 0.05) * 1.2,
    sine(sweep(140, 60, 0.8, 0.4), 0.8) * np.where(x < 0.15, np.exp(-x * 30), 0.0),
    np.concatenate([np.zeros(int(SR*0.16)), bell(659.25, 0.64, 4.0) * 0.35, np.zeros(int(SR*0.12)), bell(987.77, 0.52, 4.0) * 0.32, np.zeros(int(SR*0.1)), bell(1318.5, 0.42, 4.5) * 0.3]),
)
save("switch", delay(lever, 100, 0.3, 0.2))
save("nitro_clear", delay(layer(pluck_arp([1046.5, 1318.5, 1568, 2093, 2637], 0.06, 0.5), lowpass(noise(0.9), 2400) * np.exp(-t(0.9) * 3) * 0.12), 80, 0.3, 0.22))
save("portal", delay(layer(
    sine(sweep(80, 300, 1.1, 1.6), 1.1) * env_adsr(int(SR*1.1), 0.25, 0.2, 0.5, 0.3) * 0.5,
    lowpass(noise(1.1), 1800) * (0.4 + 0.6*np.sin(2*np.pi*(4 + t(1.1)*5)*t(1.1))**2) * env_adsr(int(SR*1.1), 0.3, 0.2, 0.6, 0.25) * 0.9,
), 160, 0.35, 0.28))

# --- enemies ---
n = int(SR * 0.32); x = t(0.32)
save("enemy_hit", layer(
    lowpass(noise(0.32), 1500) * np.exp(-x * 20) * 0.9,
    sum(a * np.sin(2*np.pi*f*x) * np.exp(-x*d) for f, a, d in [(340, .5, 14), (510, .35, 18), (760, .3, 24), (1210, .2, 30)]),
    sine(sweep(220, 60, 0.32, 0.6), 0.32) * np.exp(-x * 9) * 0.6,
))
n = int(SR * 0.28)
save("projectile", sine(sweep(1500, 420, 0.28, 0.8), 0.28) * env_adsr(n, 0.003, 0.06, 0.3, 0.08) * 0.6 + square(sweep(750, 210, 0.28, 0.8), 0.28) * env_adsr(n, 0.003, 0.06, 0.15, 0.08) * 0.25)
n = int(SR * 0.24)
save("stomp", layer(sine(sweep(170, 380, 0.24, 0.6), 0.24) * env_adsr(n, 0.003, 0.08, 0.2, 0.1) * 0.7, sine(sweep(90, 50, 0.24), 0.24) * env_adsr(n, 0.002, 0.06, 0, 0.1) * 0.6, tri(sweep(340, 760, 0.24, 0.6), 0.24) * env_adsr(n, 0.003, 0.08, 0.15, 0.1) * 0.3))

# --- collapsing bridge ---
n = int(SR * 0.75); x = t(0.75)
creak = sum(a * np.sin(2*np.pi*np.cumsum(f*(1 + 0.04*np.sin(2*np.pi*3*x)))/SR) * np.exp(-x * d) for f, a, d in [(410, .5, 8), (523, .35, 10), (790, .22, 14)])
creak += highpass(noise(0.75), 1200) * (np.exp(-np.abs(x-0.05)*45) + 0.7*np.exp(-np.abs(x-0.35)*38)) * 0.5
creak += lowpass(noise(0.75), 350) * np.exp(-np.maximum(0, x-0.45)*18) * (x > 0.45) * 0.9
save("collapse", creak)

# --- game over ---
n = int(SR * 1.5); x = t(1.5)
go = sum(sine(sweep(f0, f1, 1.5, 0.8), 1.5) * env_adsr(n, 0.02, 0.2, 0.4, 0.5) * a for f0, f1, a in [(392, 196, .4), (294, 147, .32), (196, 98, .3)])
save("game_over", delay(go, 190, 0.35, 0.25))

# --- wind ambience loop (short seamless-ish wind bed for cutscene/diorama) ---
n = int(SR * 4.0); x = t(4.0)
w = lowpass(noise(4.0), 650) * 1.5 + lowpass(noise(4.0), 240) * 1.1
w *= 0.75 + 0.25*np.sin(2*np.pi*0.25*x) * np.sin(2*np.pi*0.13*x + 0.5)
# crossfade ends for seamless loop
xf = int(SR * 0.5)
w[:xf] = w[:xf] * np.linspace(0, 1, xf) + w[-xf:] * np.linspace(1, 0, xf)
w = w[:-xf]
save("ambience_wind", w, 0.5)

print("Done:", len(os.listdir(OUT)), "wav files")
