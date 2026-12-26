"""Softer button clicks (v2, 2026-12-26): the old button.wav was a bright,
sharp 111 ms snap (peak -13 dB, brightness ~3.3 kHz) that players found
irritating. These are warm and round: a gentle attack (no hard transient),
little treble, short, quiet (loudest 50 ms about -28 dB), slightly wide
stereo, no ringing tail.
  python3 make_v2.py OUT_DIR      (needs numpy)
"""
import sys, wave
import numpy as np

RATE = 48000
OUT = sys.argv[1] if len(sys.argv) > 1 else "."


def t_axis(sec):
    return np.arange(int(sec * RATE)) / RATE


def env(t, attack, decay):
    """A smooth rise (raised cosine over `attack`) then an exponential fall."""
    rise = np.where(t < attack, 0.5 - 0.5 * np.cos(np.pi * np.clip(t / attack, 0, 1)), 1.0)
    return rise * np.exp(-np.maximum(t - attack, 0) / decay)


def tone(sec, f0, f1, attack, decay, amp):
    t = t_axis(sec)
    f = f0 + (f1 - f0) * np.clip(t / sec, 0, 1) ** 0.6
    phase = 2 * np.pi * np.cumsum(f) / RATE
    return amp * env(t, attack, decay) * np.sin(phase)


def breath(sec, cutoff, attack, decay, amp, seed):
    """Soft low-passed noise (a felt-like touch)."""
    rnd = np.random.default_rng(seed)
    x = rnd.uniform(-1, 1, int(sec * RATE))
    a = np.exp(-2 * np.pi * cutoff / RATE)
    y = np.zeros_like(x)
    for _ in range(2):
        acc = 0.0
        for i in range(len(x)):
            acc = (1 - a) * x[i] + a * acc
            y[i] = acc
        x = y.copy()
    y /= np.abs(y).max() + 1e-9
    return amp * env(t_axis(sec), attack, decay) * y


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / RATE)
    y = np.zeros_like(x); acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def fade_tail(x, ms=12):
    n = int(ms / 1000 * RATE)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def level(x, target_db=-28.0):
    """Scales so the loudest 50 ms sits at target_db (in-game level)."""
    win = int(0.05 * RATE)
    loud = max(np.sqrt(np.mean(x[i:i + win] ** 2)) for i in range(0, max(1, len(x) - win), win // 4)) if len(x) > win else np.sqrt(np.mean(x ** 2))
    return x * (10 ** (target_db / 20) / (loud + 1e-12))


def stereo(x, width=0.0007):
    """A hair of width: the right side a fraction of a millisecond later."""
    d = int(width * RATE)
    r = np.concatenate([np.zeros(d), x])[:len(x)]
    return np.stack([x, 0.85 * x + 0.15 * r], axis=1)


def write(name, x):
    x = np.clip(x, -1, 1)
    data = (x * 32767).astype(np.int16)
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(data.tobytes())


SOUNDS = {
    # A: a soft rounded pop, like a small bubble.
    "click_a_soft_pop": lambda: mix(tone(0.07, 620, 430, 0.0035, 0.016, 1.0), breath(0.03, 1800, 0.002, 0.006, 0.12, 1)),
    # B: a muted wooden tap (two quick partials, treble rolled off).
    "click_b_wood_tap": lambda: lowpass(mix(tone(0.05, 900, 860, 0.002, 0.010, 1.0), tone(0.04, 2050, 2000, 0.002, 0.005, 0.28), breath(0.025, 2500, 0.001, 0.004, 0.10, 2)), 3200),
    # C: a pillow-soft thud, almost only felt.
    "click_c_pillow": lambda: mix(tone(0.08, 330, 260, 0.004, 0.020, 1.0), breath(0.05, 900, 0.003, 0.012, 0.35, 3)),
    # D: a small water drop: a gentle upward blip.
    "click_d_droplet": lambda: mix(tone(0.07, 700, 1150, 0.004, 0.018, 1.0), tone(0.07, 1400, 2300, 0.004, 0.010, 0.08)),
}

if __name__ == "__main__":
    for name, make in SOUNDS.items():
        write(name, stereo(level(fade_tail(make()))))
    print("ok")
