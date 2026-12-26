"""Button click sounds for Chain Escape: soft, light, short, stereo, no bell
ending. Pure Python (no numpy). Writes 48 kHz 16-bit stereo wavs to OUT.
  python3 make.py OUT_DIR
"""
import math, random, struct, sys, wave

RATE = 48000


def silence(sec):
    return [0.0] * int(sec * RATE)


def damped(sec, freq, decay, amp, attack=0.0015, drop=0.0, detune=0.0):
    """A sine that dies away (decay: seconds to fall to 1/e), freq gliding by
    `drop` (fraction) over the sound."""
    out = []
    phase = 0.0
    n = int(sec * RATE)
    for i in range(n):
        t = i / RATE
        f = freq * (1.0 + detune) * (1.0 - drop * min(t / sec, 1.0))
        phase += 2 * math.pi * f / RATE
        a = min(t / attack, 1.0) if attack > 0 else 1.0
        out.append(amp * a * math.exp(-t / decay) * math.sin(phase))
    return out


def noise(sec, decay, amp, seed, low=0.0, high=1.0):
    """A short soft breath of noise: a one-pole low pass (`high`, 0..1) minus
    a low pass (`low`) gives a band."""
    rnd = random.Random(seed)
    out = []
    lp1 = lp2 = 0.0
    for i in range(int(sec * RATE)):
        t = i / RATE
        x = rnd.uniform(-1, 1)
        lp1 += high * (x - lp1)
        lp2 += low * (x - lp2)
        a = min(t / 0.0006, 1.0)
        out.append(amp * a * math.exp(-t / decay) * (lp1 - lp2))
    return out


def mix(*parts):
    n = max(len(p) for p in parts)
    out = [0.0] * n
    for p in parts:
        for i, v in enumerate(p):
            out[i] += v
    return out


def stereo(mono_l, mono_r, room=0.12):
    """Two slightly different sides plus a tiny dry room (two early echoes),
    so it sounds wide and soft, not a dry beep."""
    n = max(len(mono_l), len(mono_r)) + int(0.03 * RATE)
    left = [0.0] * n
    right = [0.0] * n
    for i, v in enumerate(mono_l):
        left[i] += v
    for i, v in enumerate(mono_r):
        right[i] += v
    for delay, gain, side in ((0.011, room, 0), (0.017, room * 0.7, 1)):
        d = int(delay * RATE)
        src = mono_r if side else mono_l
        dst = left if side else right
        for i, v in enumerate(src):
            dst[i + d] += v * gain
    return left, right


def finish(left, right, peak_db, fade=0.006):
    peak = max(max(abs(v) for v in left), max(abs(v) for v in right)) or 1.0
    gain = 10 ** (peak_db / 20) / peak
    # Trim the silent tail, then fade the very end (never a click at the end).
    end = len(left)
    while end > 0 and abs(left[end - 1]) * gain < 1e-4 and abs(right[end - 1]) * gain < 1e-4:
        end -= 1
    end = min(len(left), end + int(0.004 * RATE))
    left, right = left[:end], right[:end]
    f = int(fade * RATE)
    for i in range(f):
        k = (f - i) / f
        left[end - f + i] *= k
        right[end - f + i] *= k
    return [v * gain for v in left], [v * gain for v in right]


def write(path, left, right):
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        frames = bytearray()
        for a, b in zip(left, right):
            frames += struct.pack("<hh", int(max(-1, min(1, a)) * 32767), int(max(-1, min(1, b)) * 32767))
        w.writeframes(bytes(frames))


def soft_pop(side):
    # A round pop: a falling mid tone, a little body, a soft breath on top.
    d = 0.004 * side
    return mix(damped(0.09, 1350, 0.022, 0.8, drop=0.18, detune=d),
               damped(0.06, 230, 0.016, 0.45),
               noise(0.02, 0.003, 0.35, 11 + side, low=0.25, high=0.75))


def glass_tap(side):
    # A tiny glass tap: a clear high partial and two quiet overtones, short.
    d = 0.005 * side
    return mix(damped(0.1, 2350, 0.028, 0.7, attack=0.0008, detune=d),
               damped(0.06, 5480, 0.011, 0.22, attack=0.0008, detune=-d),
               damped(0.04, 8300, 0.006, 0.08, attack=0.0008),
               noise(0.015, 0.002, 0.2, 21 + side, low=0.4, high=0.95))


def wood_knock(side):
    # A soft wooden knock: low-mid body, a hollow second partial, felt attack.
    d = 0.006 * side
    return mix(damped(0.08, 720, 0.02, 0.75, attack=0.001, detune=d),
               damped(0.06, 1680, 0.011, 0.32, attack=0.001, detune=-d),
               noise(0.03, 0.005, 0.45, 31 + side, low=0.08, high=0.35))


def bubble(side):
    # A soft upward bubble: the tone rises a little as it fades.
    d = 0.004 * side
    return mix(damped(0.09, 900, 0.025, 0.8, attack=0.002, drop=-0.45, detune=d),
               damped(0.05, 260, 0.012, 0.3),
               noise(0.012, 0.002, 0.15, 41 + side, low=0.3, high=0.8))


def tick(side):
    # The quiet tick for switches, tabs and small picks: high and very short.
    d = 0.006 * side
    return mix(damped(0.04, 3300, 0.008, 0.7, attack=0.0006, detune=d),
               damped(0.03, 6500, 0.004, 0.2, attack=0.0006),
               noise(0.01, 0.0015, 0.25, 51 + side, low=0.5, high=0.98))


SOUNDS = {
    "click_a_soft_pop": (soft_pop, -13.0),
    "click_b_glass_tap": (glass_tap, -14.0),
    "click_c_wood_knock": (wood_knock, -13.0),
    "click_d_bubble": (bubble, -13.5),
    "click_tick": (tick, -17.0),
}

if __name__ == "__main__":
    out = sys.argv[1]
    for name, (make, peak) in SOUNDS.items():
        left, right = stereo(make(-1), make(1))
        left, right = finish(left, right, peak)
        write("%s/%s.wav" % (out, name), left, right)
        print(name, "%.0f ms" % (len(left) / RATE * 1000))
