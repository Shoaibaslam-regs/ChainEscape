"""More sound demos (2026-12-29), same soft style as make.py.
python3 make_more.py OUT_DIR

  crown_earned.wav     the Daily 100-day Crown page: a slow warm swell, soft
                       rising glints and a gentle shimmer settling (no bell)
  streak_saved.wav     a Streak Freeze used: a frosty crystal shimmer, a soft
                       ice settle, and a small warm breath (the flame kept)
  twist_new.wav        a new twist introduced: two light rising plucks and a
                       sparkle ("something new")
  equip.wav            put on in Customize: a soft latch and a quick glint
Demos 3 and 5 reuse notice.wav (the approved soft knock).
"""
import math, random, sys
from pathlib import Path
from make import (RATE, bus, put, put_stereo, noise, partials, add, twinkle,
                  normalize, fade_tail, write, notice)


def swell(sec, freqs, seed):
    # A warm pad: a few soft sines, slow rise and fall, slight stereo drift.
    rnd = random.Random(seed)
    left, right = [], []
    phases = [rnd.random() * math.tau for _ in freqs]
    for i in range(int(sec * RATE)):
        t = i / RATE
        env = math.sin(math.pi * min(t / sec, 1.0)) ** 2
        l = r = 0.0
        for k, f in enumerate(freqs):
            w = 0.5 / (k + 1) ** 0.6
            l += w * math.sin(math.tau * f * t + phases[k])
            r += w * math.sin(math.tau * f * 1.003 * t + phases[k])
        left.append(l * env)
        right.append(r * env)
    return left, right


def pluck(freq, sec=0.5):
    # A soft kalimba-like pluck (like the game's click), a little longer.
    return partials(sec, [(freq, 0.6, 0.18), (freq * 2.0, 0.18, 0.08), (freq * 5.4, 0.06, 0.02)], attack=0.003)


def crown_earned():
    b = bus(3.0)
    # The swell under it all (a warm major chord, low and soft).
    put_stereo(b, 0.0, swell(2.6, [262, 330, 392, 523], 1), 0.55)
    # Rising glints: soft high tones stepping up, left to right.
    for k, f in enumerate([1047, 1319, 1568, 2093]):
        put(b, 0.35 + k * 0.18, partials(0.9, [(f, 0.35, 0.35), (f * 2.01, 0.08, 0.15)], attack=0.01), 0.7, -0.5 + k * 0.33)
    # A gentle shimmer settling (airy, no bell strike).
    put_stereo(b, 1.1, twinkle(0.8, 5), 0.5)
    put_stereo(b, 1.35, twinkle(1.0, 6), 0.4)
    air = noise(1.4, 7, 4000, 11000, 0.5, attack=0.25)
    put(b, 1.0, air, 0.25, -0.3)
    put(b, 1.05, air, 0.25, 0.3)
    return b


def streak_saved():
    b = bus(1.8)
    # Frost: quick crystal glints falling, spread across.
    rnd = random.Random(20)
    for k in range(9):
        f = 5200 - k * 330 + rnd.uniform(-80, 80)
        put(b, 0.02 + k * 0.045, partials(0.35, [(f, 0.3, 0.09), (f * 1.5, 0.1, 0.05)], attack=0.002), 0.6, rnd.uniform(-0.7, 0.7))
    # The ice settling: a soft crisp band of noise, short.
    put(b, 0.05, noise(0.5, 21, 2500, 9000, 0.12, attack=0.02), 0.35, 0.0)
    # The flame kept: a small warm breath and a low soft tone.
    put(b, 0.45, noise(0.7, 22, 200, 1400, 0.25, attack=0.12), 0.45, -0.2)
    put(b, 0.5, partials(0.9, [(196, 0.5, 0.35), (294, 0.25, 0.3)], attack=0.08), 0.6, 0.15)
    return b


def twist_new():
    b = bus(1.1)
    put(b, 0.0, pluck(784), 0.8, -0.25)
    put(b, 0.11, pluck(1175), 0.8, 0.25)
    put_stereo(b, 0.24, twinkle(1.1, 30), 0.35)
    return b


def equip():
    b = bus(0.6)
    # A soft latch: a muffled low click, then a quick bright glint.
    latch = add(partials(0.08, [(420, 0.6, 0.015), (980, 0.2, 0.008)], attack=0.001), noise(0.03, 40, 300, 2500, 0.005), 0.5)
    put(b, 0.0, latch, 0.9, 0.0)
    put(b, 0.05, partials(0.35, [(2637, 0.35, 0.09), (3951, 0.15, 0.06)], attack=0.002), 0.6, 0.2)
    return b


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    made = {
        "crown_earned": (crown_earned(), -24),
        "streak_saved": (streak_saved(), -25),
        "twist_new": (twist_new(), -26),
        "equip": (equip(), -26),
    }
    for name, (b, db) in made.items():
        write(out / f"{name}.wav", fade_tail(normalize(b, db)))
    knock = fade_tail(normalize(notice(), -27))
    write(out / "more_1_crown_earned.wav", fade_tail(normalize(crown_earned(), -24)))
    write(out / "more_2_streak_saved.wav", fade_tail(normalize(streak_saved(), -25)))
    write(out / "more_3_streak_question.wav", knock)
    write(out / "more_4_twist_new.wav", fade_tail(normalize(twist_new(), -26)))
    write(out / "more_5_out_of_hints.wav", knock)
    write(out / "more_6_equip.wav", fade_tail(normalize(equip(), -26)))
    print("wrote", sorted(p.name for p in out.glob("*.wav")))
