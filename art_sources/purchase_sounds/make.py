"""Shop purchase sounds (bought items, not coin/diamond packs): two soft
paper poppers left then right, the cut paper rustling down, and a soft air
shimmer (A) or a warm swell (B). Soft and light, stereo, no bell ending.
Pure Python. python3 make.py OUT_DIR
"""
import math, random, struct, sys, wave

RATE = 48000
SECONDS = 2.6


def bus():
    n = int(SECONDS * RATE)
    return [0.0] * n, [0.0] * n


def put(b, start, sig, gain=1.0, pan=0.0):
    left, right = b
    s = int(start * RATE)
    gl = gain * math.cos((pan + 1) * math.pi / 4)
    gr = gain * math.sin((pan + 1) * math.pi / 4)
    for i, v in enumerate(sig):
        if s + i < len(left):
            left[s + i] += v * gl
            right[s + i] += v * gr


def band_noise(sec, seed, low, high, decay, attack=0.001):
    rnd = random.Random(seed)
    a1 = 1 - math.exp(-2 * math.pi * high / RATE)
    a2 = 1 - math.exp(-2 * math.pi * low / RATE)
    l1 = l2 = 0.0
    out = []
    for i in range(int(sec * RATE)):
        t = i / RATE
        x = rnd.uniform(-1, 1)
        l1 += a1 * (x - l1)
        l2 += a2 * (x - l2)
        out.append((l1 - l2) * min(t / attack, 1.0) * math.exp(-t / decay))
    return out


def popper(seed):
    # A soft paper popper: a round low puff and a muffled snap (no crack).
    out = []
    ph = 0.0
    for i in range(int(0.12 * RATE)):
        t = i / RATE
        f = 70 + 110 * math.exp(-t / 0.012)
        ph += 2 * math.pi * f / RATE
        out.append(0.9 * math.sin(ph) * min(t / 0.002, 1) * math.exp(-t / 0.03))
    snap = band_noise(0.08, seed, 500, 2600, 0.012)
    puff = band_noise(0.25, seed + 1, 150, 900, 0.06, attack=0.004)
    return [out[i] + (snap[i] * 1.4 if i < len(snap) else 0) + (puff[i] * 0.9 if i < len(puff) else 0) for i in range(len(out))] + puff[len(out):]


def rustle(b, start, seed, count, span):
    # Cut paper falling: tiny soft crinkles, many at first, fewer later.
    rnd = random.Random(seed)
    for k in range(count):
        t = start + span * (rnd.random() ** 1.8)
        lo = rnd.uniform(1800, 3400)
        grain = band_noise(rnd.uniform(0.004, 0.012), seed * 1000 + k, lo, lo * 1.9, rnd.uniform(0.002, 0.005), attack=0.0008)
        fall = 1.0 - (t - start) / (span * 1.15)
        put(b, t, grain, rnd.uniform(0.12, 0.3) * fall, rnd.uniform(-0.85, 0.85))


def air(b, start, seed):
    # A soft airy shimmer: high breath that swells and fades, slowly moving
    # between the ears. Noise, so it never rings like a bell.
    sec = 1.9
    for side, pan in ((0, -0.7), (1, 0.7)):
        sig = band_noise(sec, seed + side, 5000, 9500, 10.0, attack=0.01)
        for i in range(len(sig)):
            t = i / RATE
            env = min(t / 0.35, 1.0) * max(0.0, 1 - (t - 0.35) / (sec - 0.35)) ** 1.6 if t > 0.35 else min(t / 0.35, 1.0)
            wob = 0.75 + 0.25 * math.sin(2 * math.pi * 2.2 * t + side * math.pi)
            sig[i] *= env * wob
        put(b, start, sig, 0.45, pan)


def swell(b, start):
    # A warm, soft major chord that breathes in and out (slow attack, no
    # strike, so no bell).
    sec = 1.7
    notes = (523.25, 659.25, 783.99, 1046.5)
    for side, pan, det in ((0, -0.6, -0.003), (1, 0.6, 0.003)):
        sig = []
        for i in range(int(sec * RATE)):
            t = i / RATE
            env = (min(t / 0.28, 1.0) ** 2) * (max(0.0, 1 - max(t - 0.28, 0) / (sec - 0.28)) ** 2.2)
            v = 0.0
            for n, f in enumerate(notes):
                v += math.sin(2 * math.pi * f * (1 + det) * t + n) * (0.32 if n < 3 else 0.12)
            sig.append(v * env)
        put(b, start, sig, 0.38, pan)


def finish(b, peak_db):
    left, right = b
    peak = max(max(abs(v) for v in left), max(abs(v) for v in right))
    g = 10 ** (peak_db / 20) / peak
    n = len(left)
    f = int(0.25 * RATE)
    for i in range(f):
        k = (f - i) / f
        left[n - f + i] *= k
        right[n - f + i] *= k
    return [v * g for v in left], [v * g for v in right]


def write(path, b):
    left, right = b
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<hh", int(max(-1, min(1, x)) * 32767), int(max(-1, min(1, y)) * 32767)) for x, y in zip(left, right)))


def sound_a():
    b = bus()
    put(b, 0.02, popper(3), 0.9, -0.6)
    put(b, 0.12, popper(9), 0.85, 0.6)
    rustle(b, 0.08, 5, 260, 2.0)
    air(b, 0.1, 21)
    return finish(b, -9.0)


def sound_b():
    b = bus()
    put(b, 0.02, popper(4), 0.8, -0.6)
    put(b, 0.12, popper(10), 0.75, 0.6)
    rustle(b, 0.08, 6, 220, 2.0)
    swell(b, 0.1)
    air(b, 0.15, 31)
    return finish(b, -9.0)


if __name__ == "__main__":
    out = sys.argv[1]
    write(out + "/purchase_a_popper_shimmer.wav", sound_a())
    write(out + "/purchase_b_popper_warm_swell.wav", sound_b())
    print("ok")
