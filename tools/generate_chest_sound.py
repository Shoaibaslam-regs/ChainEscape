#!/usr/bin/env python3
"""The Vault chest opening sound ("Magic Build", the user's choice, 2026-12-09).

Synced to VaultChestPanel's timeline (t = 0 when the opening starts; its
design seconds times TIME_SCALE 0.45): a shimmering hum that swells with each
of the chest's pulses, ticks as the padlock jiggles, a click as the shackle
pops, a breath in as the chest gathers itself, a burst of bells with the
flash, sparkles, a rising whistle as the prize flies up and a bell as it
lands. Keep the moments here in step with vault_chest_panel.gd.

Run from the project root: python3 tools/generate_chest_sound.py"""
import math, random, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_sounds as g
tone, env, RATE = g.tone, g.envelope, g.RATE
K = 0.45  # TIME_SCALE: design seconds -> real seconds
JIGGLE = [2.15 * K, 2.25 * K, 2.35 * K, 2.45 * K]
SHACKLE = 2.6 * K
GATHER = 2.85 * K
BURST = 3.05 * K
RISE = 5.45 * K
LAND = 7.75 * K
DUR = 4.3

def build(t):
    """0..1 how far the build-up is (the chest's swells and tremble)."""
    return min(max((t / K - 0.9) / 2.0, 0.0), 1.0)

def pulse(t):
    b = build(t)
    return 0.5 - 0.5 * math.cos(2 * math.pi * (1.6 * b + 2.2 * b * b)) if t < 2.9 * K else 0.0

# The swells' peaks (for hits on each one).
PEAKS = [i / RATE for i in range(1, int(BURST * RATE)) if pulse(i / RATE) > 0.999 and pulse((i - 1) / RATE) <= pulse(i / RATE) >= pulse((i + 1) / RATE)]

rng = random.Random("chest-sync")
noise = [rng.uniform(-1, 1) for _ in range(RATE)]
def nz(t):
    return noise[int(t * RATE) % RATE]
def hp(t, a=0.9):
    i = int(t * RATE)
    return noise[i % RATE] - a * noise[(i - 1) % RATE]

def tick(t, at, f=3400, amp=0.25):
    d = t - at
    return (hp(t) * env(d, 0.0002, 0.004) * 0.6 + tone(f, d) * env(d, 0.0003, 0.02) * 0.5) * amp if d >= 0 else 0.0

def keys(t, amp=0.25):
    v = sum(tick(t, a, 3000 + 300 * k, amp) for k, a in enumerate(JIGGLE))
    d = t - SHACKLE
    if d >= 0:  # the shackle pops: a bright metal click with a short ring
        v += (hp(t, 0.95) * env(d, 0.0002, 0.006) * 0.8 + (tone(2900, d) * 0.5 + tone(4350, d) * 0.3) * env(d, 0.0005, 0.08)) * amp * 1.6
    return v

def bell(f, d, decay=0.8):
    if d < 0:
        return 0.0
    return (tone(f, d) + 0.35 * tone(f * 2.0, d) * math.exp(-d / 0.25) + 0.12 * tone(f * 3.01, d) * math.exp(-d / 0.12)) * env(d, 0.004, decay)

def inhale(t, amp=0.4):
    """A short reverse swell into the burst (the chest gathers itself)."""
    if GATHER - 0.1 <= t < BURST:
        p = (t - (GATHER - 0.1)) / (BURST - GATHER + 0.1)
        return nz(t) * p ** 3 * amp + tone(200 + 600 * p, t) * p ** 2 * amp * 0.3
    return 0.0

def whoosh_up(t, start, end, amp=0.3):
    if start <= t < end:
        p = (t - start) / (end - start)
        return (hp(t, 0.6 + 0.35 * p) * 0.5) * math.sin(math.pi * p) * amp
    return 0.0

def saw(f, t, n=6):
    return sum(tone(f * k, t) / k for k in range(1, n + 1)) * 0.6

def square(f, t):
    return 0.6 if math.sin(2 * math.pi * f * t) >= 0 else -0.6

C_MAJ = (523.25, 659.25, 783.99, 1046.5)

# Magic Build: a shimmering riser breathing with each swell, burst of light, sparkle rising with the prize.
sparkles = [(BURST + rng.random() * 2.6, rng.uniform(2500, 6500)) for _ in range(60)]
def s1(t):
    b, p = build(t), pulse(t)
    v = 0.0
    if t < BURST:
        for k, f in enumerate((392.0, 587.33, 783.99)):
            v += tone(f * (1 + 0.5 * b), t) * (0.03 + 0.12 * b * (0.4 + 0.6 * p)) * (1 + 0.3 * tone(7 + 9 * b, t))
    v += keys(t) + inhale(t)
    d = t - BURST
    if d >= 0:
        v += hp(t, 0.5) * env(d, 0.003, 0.15) * 0.35 + tone(80, d) * env(d, 0.003, 0.2) * 0.5
        for k, f in enumerate(C_MAJ):
            v += bell(f, d - k * 0.025, 1.4) * 0.14
        if t < LAND + 1:
            v += sum(tone(f, d) for f in (261.63, 392.0)) * env(d, 0.3, 1.8) * 0.05
    for at, f in sparkles:
        dd = t - at
        if 0 <= dd < 0.25:
            v += tone(f, dd) * env(dd, 0.002, 0.05) * 0.05
    if RISE <= t < LAND:  # a glissando up with the prize
        q = (t - RISE) / (LAND - RISE)
        f = 700 * 2 ** (2 * q)
        v += tone(f, t) * math.sin(math.pi * q) * 0.06
    v += bell(2093.0, t - LAND, 1.2) * 0.25 + bell(2637.0, t - LAND - 0.06, 1.0) * 0.16
    return v


if __name__ == "__main__":
    samples = g.render(DUR, s1)
    peak = max(abs(x) for x in samples) or 1
    g.save("chest_open", [x / peak * 0.9 for x in samples], 0.85)
