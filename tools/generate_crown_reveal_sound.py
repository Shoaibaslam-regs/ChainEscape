#!/usr/bin/env python3
"""The Sovereign Crown reveal sound (Shop), one stereo track in step with
ShopScreen._open_reveal (t = 0 when the reveal opens). Kept soft and light.

  0.00  the cinema bars close: a soft air swoosh and a gentle settle
  0.15  summoning: an airy rise, a pad climbing, sparkles closing in from the
        sides to the middle, a low tremble growing with the shake
  1.60  the flash, the crown appears: a crystal "shing" and a soft thump,
        a small whoosh with the first ring
  1.6+  the crown forms: a shimmer swelling, a breath in before the flare
  FLARE the crowning (flash, shake, rings): a warm low bloom, a wide bright
        chord, two whooshes with the two shock rings, sparkles bursting out
  WORDS the title stamps in (a soft stamp + note), then MYTHIC (a lower one)
  BARS  the bars part: an opening air swoosh; a sparkle tail to the end

Keep the moments here in step with shop_screen.gd (RV_SUMMON, FLARE_FRAME /
FPS of sovereign_frame.gd, the words' 0.22 s steps).

Run from the project root: python3 tools/generate_crown_reveal_sound.py"""
import math, random, struct, wave
from pathlib import Path

RATE = 44100
SUMMON = 1.6
FLARE = SUMMON + 46 / 24.0
WORDS = FLARE + 0.7
TITLE = WORDS + 0.12
MYTHIC = WORDS + 0.22 + 0.12
BARS_OPEN = WORDS + 0.3
DUR = 7.2
N = int(DUR * RATE)
L = [0.0] * N
R = [0.0] * N
rng = random.Random("crown-reveal")
NOISE = [rng.uniform(-1, 1) for _ in range(RATE * 2)]
TAU = 2 * math.pi


def put(i, v, pan):
    """Adds v at sample i; pan -1 left .. 1 right (equal power)."""
    if 0 <= i < N:
        a = (pan + 1) * math.pi / 4
        L[i] += v * math.cos(a)
        R[i] += v * math.sin(a)


def smooth(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


def noise_band(start, dur, f0, f1, amp, shape, pan0=0.0, pan1=0.0, q=0.7, seed=0):
    """Band-passed noise, its centre gliding f0 -> f1; shape(u) the loudness."""
    low = band = 0.0
    n = int(dur * RATE)
    s0 = int(start * RATE)
    for k in range(n):
        u = k / n
        f = f0 * (f1 / f0) ** u
        c = 2 * math.sin(math.pi * min(f, 8000) / RATE)
        x = NOISE[(k + seed) % len(NOISE)]
        high = x - low - q * band
        band += c * high
        low += c * band
        put(s0 + k, band * amp * shape(u), pan0 + (pan1 - pan0) * u)


def sine(start, dur, freq, amp, shape, pan=0.0, vib=0.0):
    ph = 0.0
    n = int(dur * RATE)
    s0 = int(start * RATE)
    for k in range(n):
        u = k / n
        f = freq(u) if callable(freq) else freq
        ph += TAU * f * (1 + vib * math.sin(TAU * 5.0 * k / RATE)) / RATE
        put(s0 + k, math.sin(ph) * amp * shape(u), pan)


def bell(start, f, amp, decay, pan=0.0, attack=0.004):
    """A soft glassy bell: a few partials, the upper ones dying first."""
    n = int(min(decay * 5, DUR - start) * RATE)
    s0 = int(start * RATE)
    for k in range(n):
        t = k / RATE
        e = min(t / attack, 1.0) * math.exp(-t / decay)
        v = (math.sin(TAU * f * t) + 0.3 * math.sin(TAU * f * 2.0 * t) * math.exp(-t / (decay * 0.35))
             + 0.12 * math.sin(TAU * f * 3.01 * t) * math.exp(-t / (decay * 0.18)))
        # A hair of detune between the ears: wide, not a point.
        put(s0 + k, v * e * amp, pan)


def chord_wide(start, freqs, amp, decay):
    for i, f in enumerate(freqs):
        bell(start, f, amp, decay, pan=-0.55 + 1.1 * i / max(len(freqs) - 1, 1))
        bell(start + 0.012, f * 1.003, amp * 0.6, decay, pan=0.55 - 1.1 * i / max(len(freqs) - 1, 1))


def thump(start, f0, f1, dur, amp):
    sine(start, dur, lambda u: f0 + (f1 - f0) * u, amp, lambda u: min(u * 40, 1.0) * (1 - u) ** 2.2)


def sparkle(at, amp, pan):
    f = rng.uniform(3200, 6200)
    sine(at, 0.07, f, amp, lambda u: min(u * 25, 1.0) * (1 - u) ** 3, pan)


# Act 1: the bars close (0.6 s), then the summoning.
noise_band(0.0, 0.62, 300, 1400, 0.10, lambda u: math.sin(math.pi * u) ** 1.5, -0.4, 0.4, seed=11)
noise_band(0.0, 0.62, 320, 1500, 0.10, lambda u: math.sin(math.pi * u) ** 1.5, 0.4, -0.4, seed=77)
thump(0.56, 90, 60, 0.35, 0.10)
# The airy rise, to the flash.
noise_band(0.15, SUMMON - 0.15, 500, 5200, 0.16, lambda u: smooth(u) ** 1.6 * (1 - smooth((u - 0.97) / 0.03)), -0.7, 0.0, seed=300)
noise_band(0.15, SUMMON - 0.15, 520, 5400, 0.16, lambda u: smooth(u) ** 1.6 * (1 - smooth((u - 0.97) / 0.03)), 0.7, 0.0, seed=900)
# A soft pad climbing a fifth (D -> A), two voices apart.
for detune, pan in ((1.0, -0.5), (1.004, 0.5)):
    sine(0.3, SUMMON - 0.3 + 0.05, lambda u, d=detune: 293.66 * d * (1.5 ** smooth(u)), 0.045, lambda u: smooth(u * 1.3) * (1 - smooth((u - 0.9) / 0.1)), pan, vib=0.003)
    sine(0.3, SUMMON - 0.3 + 0.05, lambda u, d=detune: 440.0 * d * (1.5 ** smooth(u)), 0.03, lambda u: smooth(u * 1.3) * (1 - smooth((u - 0.9) / 0.1)), -pan, vib=0.003)
# Sparkles closing in: more and nearer the middle as the flash comes.
t = 0.3
while t < SUMMON - 0.03:
    u = (t - 0.3) / (SUMMON - 0.3)
    side = rng.choice((-1, 1))
    sparkle(t, 0.035 + 0.035 * u, side * (0.85 - 0.75 * u))
    t += 0.11 - 0.08 * u + rng.uniform(0, 0.03)
# The tremble: a low rumble growing with the shake (amp ~ (t / SUMMON)^2).
noise_band(0.0, SUMMON, 55, 70, 0.5, lambda u: u ** 2 * 0.5, seed=4000, q=0.4)

# Act 2: the flash, the crown appears.
thump(SUMMON, 120, 55, 0.5, 0.20)
for f, pan in ((1567.98, -0.35), (2349.32, 0.35), (3135.96, 0.0)):
    bell(SUMMON, f, 0.06, 0.55, pan)
noise_band(SUMMON, 0.6, 3500, 900, 0.09, lambda u: (1 - u) ** 2, 0.0, 0.0, seed=5100)
# The crown forms: a shimmer swelling to the flare, then a breath in.
form = FLARE - SUMMON
noise_band(SUMMON + 0.1, form - 0.1, 2500, 6000, 0.05, lambda u: smooth(u), -0.5, 0.5, seed=6100)
for i, f in enumerate((587.33, 739.99, 880.0, 1174.66)):
    bell(SUMMON + 0.25 + i * (form - 0.5) / 4, f, 0.035, 0.6, pan=(-0.4, 0.4, -0.2, 0.2)[i])
noise_band(FLARE - 0.45, 0.45, 800, 3000, 0.10, lambda u: u ** 2.5, 0.0, 0.0, seed=7100)

# Act 3: the crowning.
thump(FLARE, 95, 42, 1.3, 0.34)
noise_band(FLARE, 1.2, 160, 60, 0.30, lambda u: (1 - u) ** 2.5, seed=8100, q=0.5)
chord_wide(FLARE, (587.33, 880.0, 1174.66, 1479.98, 1760.0), 0.045, 1.1)
# The two shock rings: whooshes spreading out.
noise_band(FLARE, 0.9, 4000, 500, 0.14, lambda u: min(u * 20, 1) * (1 - u) ** 1.6, 0.0, -0.6, seed=9100)
noise_band(FLARE, 0.9, 4100, 520, 0.14, lambda u: min(u * 20, 1) * (1 - u) ** 1.6, 0.0, 0.6, seed=9900)
noise_band(FLARE + 0.14, 0.7, 5000, 900, 0.07, lambda u: min(u * 20, 1) * (1 - u) ** 2, 0.3, -0.3, seed=10100)
# Sparkles bursting out (middle -> sides), thinning.
for k in range(22):
    at = FLARE + 0.05 + k * 0.045 + rng.uniform(0, 0.02)
    sparkle(at, 0.05 * (1 - k / 24), rng.choice((-1, 1)) * min(0.15 + k * 0.04, 0.9))

# The words: a soft stamp and a note for the title, a lower one for MYTHIC.
for at, f, low in ((TITLE, 1174.66, 140), (MYTHIC, 880.0, 110)):
    thump(at - 0.02, low, low * 0.6, 0.18, 0.16)
    noise_band(at - 0.02, 0.05, 1800, 900, 0.10, lambda u: (1 - u) ** 2, seed=int(at * 1000))
    bell(at, f, 0.06, 0.7, pan=0.0)
    bell(at + 0.01, f * 2, 0.02, 0.4, pan=0.0)
# The bars part.
noise_band(BARS_OPEN, 0.95, 1400, 350, 0.08, lambda u: math.sin(math.pi * u) ** 1.5, 0.0, -0.6, seed=12100)
noise_band(BARS_OPEN, 0.95, 1500, 380, 0.08, lambda u: math.sin(math.pi * u) ** 1.5, 0.0, 0.6, seed=12900)
# A light sparkle tail.
t = BARS_OPEN + 0.2
while t < DUR - 0.6:
    sparkle(t, 0.022 * (1 - (t - BARS_OPEN) / (DUR - BARS_OPEN)), rng.uniform(-0.8, 0.8))
    t += rng.uniform(0.12, 0.26)


def room(buf, delays, fb=0.55, mix=0.22):
    """A small soft room: a few feedback combs, damped."""
    out = buf[:]
    for d in delays:
        n = int(d * RATE)
        line = [0.0] * n
        low = 0.0
        for i in range(N):
            j = i % n
            y = line[j]
            low = low * 0.6 + y * 0.4
            line[j] = buf[i] + low * fb
            out[i] += y * mix / len(delays)
    return out


L = room(L, (0.0297, 0.0371, 0.0411, 0.0437))
R = room(R, (0.0313, 0.0359, 0.0423, 0.0451))
peak = max(max(abs(x) for x in L), max(abs(x) for x in R)) or 1.0
# A soft fade over the last half second.
for i in range(N - RATE // 2, N):
    f = (N - i) / (RATE / 2)
    L[i] *= f
    R[i] *= f
VOLUME = 0.72
out = Path(__file__).resolve().parent.parent / "assets" / "audio" / "crown_reveal.wav"
with wave.open(str(out), "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(b"".join(struct.pack("<hh", int(L[i] / peak * VOLUME * 32767), int(R[i] / peak * VOLUME * 32767)) for i in range(N)))
print("wrote", out, "flare at %.3f s" % FLARE)
