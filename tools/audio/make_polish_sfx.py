#!/usr/bin/env python3
"""Extra SFX for the v2 polish pass: footsteps, boss growl/hit/defeat, glass shards."""
import os, wave
import numpy as np
from scipy import signal

SR = 44100
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "sfx"))
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(20261215)

def t(dur): return np.arange(int(SR * dur), dtype=np.float64) / SR
def adsr(n, a=0.004, d=0.05, s=0.0, r=0.05):
    out = np.zeros(n)
    an, dn, rn = int(SR*a), int(SR*d), int(SR*r)
    an = min(an, n); dn = min(dn, n - an); rn = min(rn, n - an - dn); sn = n - an - dn - rn
    if an: out[:an] = np.linspace(0, 1, an)
    if dn: out[an:an+dn] = np.linspace(1, s, dn)
    if sn: out[an+dn:an+dn+sn] = s
    if rn: out[-rn:] = np.linspace(s, 0, rn)
    return out

def sinesweep(f0, f1, dur, curve=1.0):
    x = t(dur); f = f0 + (f1 - f0) * (x / dur) ** curve
    return np.sin(2 * np.pi * np.cumsum(f) / SR)

def onepole_lp(x, cutoff):
    a = np.exp(-2.0 * np.pi * cutoff / SR)
    return signal.lfilter([1 - a], [1, -a], x)

def onepole_hp(x, cutoff):
    a = np.exp(-2.0 * np.pi * cutoff / SR)
    return signal.lfilter([(1 + a) / 2, -(1 + a) / 2], [1, -a], x)

def reverb(x, delays=((0.031, 0.26), (0.047, 0.2), (0.073, 0.14), (0.119, 0.09))):
    n = len(x) + int(SR * 0.25)
    out = np.zeros(n); out[:len(x)] += x
    for d, g in delays:
        k = int(d * SR)
        out[k:k+len(x)] += x * g
    return out

def fade(x, fin=0.004, fout=0.03):
    n = len(x); a = min(int(SR*fin), n//4); b = min(int(SR*fout), n//4)
    if a: x[:a] *= np.linspace(0, 1, a)
    if b: x[-b:] *= np.linspace(1, 0, b)
    return x

def write(name, x, peak=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * peak
    x = np.tanh(x * 1.15) / np.tanh(1.15)
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())
    print("wrote", path, "%.2fs" % (len(data) / SR))

def step(seed, tone=1.0):
    local = np.random.default_rng(seed)
    dur = 0.13
    n = int(SR * dur)
    noise = local.standard_normal(n)
    crunch = onepole_lp(noise, 2600) - 0.7 * onepole_lp(noise, 500)
    crunch *= adsr(n, 0.002, 0.035, 0.0, 0.085)
    thump = np.sin(2 * np.pi * (110 * tone) * t(dur) * (1 - 0.35 * t(dur) / dur)) * adsr(n, 0.002, 0.04, 0.0, 0.07)
    grain = np.zeros(n)
    for k in range(9):
        p = local.integers(0, n - 300)
        grain[p:p+300] += local.standard_normal(300) * np.hanning(300) * 0.55
    grain = onepole_hp(grain, 1400)
    return reverb(fade(crunch * 0.55 + thump * 0.5 + grain * 0.35, 0.001, 0.02), ((0.021, 0.1), (0.04, 0.06)))

def boss_roar():
    dur = 1.5; n = int(SR * dur); x = t(dur)
    # growling low sawtooth cluster + metallic whine
    f0 = 62 + 18 * np.sin(2 * np.pi * 3.2 * x) - 14 * (x / dur)
    base = np.zeros(n)
    for k, amp in [(1, 0.8), (1.5, 0.35), (2, 0.45), (2.5, 0.25), (3, 0.3)]:
        base += amp * signal.sawtooth(2 * np.pi * np.cumsum(f0 * k) / SR + 0.4 * np.sin(2 * np.pi * 11 * x))
    base = np.tanh(base * 1.4) * adsr(n, 0.05, 0.25, 0.72, 0.45)
    growl = onepole_lp(rng.standard_normal(n), 320) * (0.65 + 0.35 * np.sin(2 * np.pi * 23 * x)) * 1.7
    growl *= adsr(n, 0.06, 0.2, 0.65, 0.4)
    whine = sinesweep(880, 320, dur, 0.6) * adsr(n, 0.25, 0.35, 0.15, 0.4) * 0.16
    hiss = onepole_hp(rng.standard_normal(n), 2400) * adsr(n, 0.2, 0.2, 0.2, 0.5) * 0.12
    return reverb(fade(base * 0.55 + growl * 0.45 + whine + hiss, 0.01, 0.12), ((0.045, 0.28), (0.09, 0.18), (0.17, 0.1)))

def glass_break():
    dur = 0.75; n = int(SR * dur)
    out = np.zeros(n)
    times = [0.0, 0.035, 0.07, 0.12, 0.17, 0.24, 0.32, 0.45, 0.55]
    for i, ti in enumerate(times):
        ln = int(SR * (0.08 + rng.uniform(0.02, 0.09)))
        f = rng.uniform(1800, 5200) * (1.0 - 0.1 * i / len(times))
        g = np.sin(2 * np.pi * f * (np.arange(ln) / SR)) * np.exp(-np.linspace(0, 7, ln))
        g += 0.4 * np.sin(2 * np.pi * f * 1.48 * (np.arange(ln) / SR)) * np.exp(-np.linspace(0, 9, ln))
        st = int(ti * SR)
        if st + ln <= n: out[st:st+ln] += g * rng.uniform(0.35, 0.8)
    burst = onepole_hp(rng.standard_normal(n), 2200) * adsr(n, 0.001, 0.05, 0.0, 0.28) * 0.5
    return reverb(fade(out * 0.5 + burst, 0.001, 0.08), ((0.033, 0.22), (0.061, 0.15), (0.105, 0.08)))

def boss_hit():
    dur = 0.9; n = int(SR * dur); x = t(dur)
    boom = sinesweep(120, 38, dur, 0.55) * adsr(n, 0.002, 0.14, 0.2, 0.4) * 0.95
    metal = np.zeros(n)
    for f, d, a in [(310, 0.55, 0.3), (467, 0.42, 0.22), (842, 0.35, 0.18), (1327, 0.28, 0.12), (2140, 0.2, 0.08)]:
        det = 1 + rng.uniform(-0.01, 0.01)
        metal += a * np.sin(2 * np.pi * f * det * x) * np.exp(-x * (6.0 / (d * 3 + 0.4)))
    zap = onepole_hp(rng.standard_normal(n), 1200) * adsr(n, 0.001, 0.08, 0.0, 0.2) * 0.35
    crack = np.zeros(n); crack[:int(SR*0.05)] = rng.standard_normal(int(SR*0.05)) * np.hanning(int(SR*0.05))
    return reverb(fade(boom + metal * 0.5 + zap + crack * 0.6, 0.001, 0.12), ((0.04, 0.25), (0.082, 0.16), (0.14, 0.1)))

def boss_down():
    dur = 2.6; n = int(SR * dur); x = t(dur)
    boom = sinesweep(95, 26, 1.9, 0.5) * adsr(int(SR * 1.9), 0.003, 0.35, 0.25, 0.9)
    out = np.zeros(n); out[:len(boom)] += boom * 0.95
    # crackling explosion noise
    noise = onepole_lp(rng.standard_normal(n), 1800) * np.exp(-x * 2.2) * adsr(n, 0.002, 0.3, 0.1, 1.1) * 0.55
    out += noise
    # descending shatter gliss
    gl = sinesweep(1500, 180, 1.4, 0.7) * adsr(int(SR * 1.4), 0.01, 0.4, 0.2, 0.7) * 0.2
    out[:len(gl)] += gl
    # shimmering dawn sparkle arpeggio (D major pentatonic-ish)
    for i, f in enumerate([587.33, 739.99, 880.0, 987.77, 1174.66, 1479.98, 1760.0]):
        st = int(SR * (0.35 + i * 0.085))
        ln = int(SR * 0.7)
        if st + ln > n: break
        env = np.exp(-np.linspace(0, 5.5, ln)) * np.linspace(0, 1, ln, endpoint=False) ** 0.3
        out[st:st+ln] += (np.sin(2 * np.pi * f * (np.arange(ln) / SR)) + 0.3 * np.sin(2 * np.pi * f * 2 * (np.arange(ln) / SR))) * env * 0.15
    return reverb(fade(out, 0.002, 0.4), ((0.052, 0.3), (0.11, 0.18), (0.21, 0.1)))

if __name__ == "__main__":
    write("step_1", step(1, 1.0), 0.55)
    write("step_2", step(2, 1.08), 0.55)
    write("step_3", step(3, 0.94), 0.55)
    write("glass_break", glass_break(), 0.8)
    write("boss_roar", boss_roar(), 0.92)
    write("boss_hit", boss_hit(), 0.95)
    write("boss_down", boss_down(), 0.95)
    print("polish sfx done")
