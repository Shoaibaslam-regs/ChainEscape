#!/usr/bin/env python3
"""Original sounds for the premium arrow themes: Ruby (embers and crystal),
Black (rocket) and Snowflake (ice and thunder; Ember Forge: see generate_ember_sounds.py). Two each: the level start and a
twist arrow arriving.
Run from the project root:  python3 tools/generate_theme_sounds.py
Timed to BoardView: arrows land about 0.75 s into the level start; a twist
arrow lands 0.55 s after it sets off (Snowflake's lightning strikes at once).
"""
import math
import random
import sys

sys.dont_write_bytecode = True
from generate_sounds import RATE, band_noise, envelope, render, save, tone

LAND = 0.74
TWIST_LAND = 0.55


def at(samples, t):
    index = int(t * RATE)
    return samples[index] if 0 <= index < len(samples) else 0.0


def deep(samples, cutoff):
    """Takes the hiss off noise, leaving the roar (kept at the same level)."""
    before = max(abs(v) for v in samples)
    keep = 1 - math.exp(-2 * math.pi * cutoff / RATE)
    for _ in range(3):
        value = 0.0
        out = []
        for sample in samples:
            value += keep * (sample - value)
            out.append(value)
        samples = out
    after = max(abs(v) for v in samples)
    return [v * before / after for v in samples]


def sweep(start, end, seconds, t):
    """A tone gliding from [start] to [end] Hz."""
    rate = math.log(end / start) / seconds
    return math.sin(2 * math.pi * start * (math.exp(rate * t) - 1) / rate)


def bells(notes, t):
    """[notes]: (start, frequency, decay, gain), each a small glassy ring."""
    total = 0.0
    for start, freq, decay, gain in notes:
        if t >= start:
            local = t - start
            total += (tone(freq, local) + 0.3 * tone(freq * 2.76, local) * math.exp(-local / 0.03)) * envelope(local, 0.002, decay) * gain
    return total


def crackle(count, until, seed):
    """Ember pops: tiny bursts of noise at random moments."""
    rng = random.Random(seed)
    out = [0.0] * int((until + 0.1) * RATE)
    for _ in range(count):
        start = int(rng.uniform(0.0, until) * RATE)
        gain = rng.uniform(0.3, 1.0)
        last = 0.0
        for i in range(int(0.02 * RATE)):
            if start + i < len(out):
                noise = rng.uniform(-1, 1)
                out[start + i] += (noise - 0.6 * last) * gain * math.exp(-i / (0.0025 * RATE))
                last = noise
    return out


def finish(name, seconds, sample, peak):
    """Every sound is levelled to [peak]."""
    raw = [sample(i / RATE) for i in range(int(seconds * RATE))]
    top = max(abs(v) for v in raw)
    save(name, render(seconds, lambda t: at(raw, t) / top), peak)


def make_ruby():
    # Crystals growing across the board, then one warm chord as they set.
    scale = [587.3, 698.5, 880.0, 1046.5, 1174.7, 1396.9, 1760.0, 2093.0, 2349.3]
    grow = [(0.04 + 0.076 * i, f, 0.06, 0.3 + 0.03 * i) for i, f in enumerate(scale)]
    chord = [(LAND, 1174.7, 0.28, 0.5), (LAND + 0.02, 1480.0, 0.26, 0.35), (LAND + 0.04, 1760.0, 0.26, 0.35)]
    ember = crackle(26, 0.75, "ruby-start")
    finish("ruby_start", 1.35, lambda t: bells(grow + chord, t) + at(ember, t) * 0.18, 0.45)

    air = band_noise(0.7, 500, 2600, random.Random("ruby-twist"))
    sparks = crackle(22, 0.55, "ruby-twist-pops")
    hit = [(TWIST_LAND, 1568.0, 0.2, 0.6), (TWIST_LAND, 2217.5, 0.16, 0.4), (TWIST_LAND + 0.04, 2960.0, 0.14, 0.3)]

    def twist(t):
        rise = (t / TWIST_LAND) ** 2 if t < TWIST_LAND else math.exp(-(t - TWIST_LAND) / 0.03)
        return at(air, t) * rise * 0.5 + at(sparks, t) * 0.3 * min(rise, 1.0) + bells(hit, t)
    finish("ruby_twist", 1.1, twist, 0.45)


def make_onyx():
    # Engines pass one after another, then everything docks with a clamp.
    engine = deep(band_noise(1.3, 220, 1900, random.Random("onyx-start")), 1100)

    def start(t):
        total = 0.0
        for number, begin in enumerate((0.0, 0.13, 0.26, 0.39)):
            if t >= begin:
                local = t - begin
                total += at(engine, t) * envelope(local, 0.06, 0.08) * 0.5
                total += sweep(420 + 40 * number, 210, 0.35, min(local, 0.5)) * envelope(local, 0.05, 0.07) * 0.14
        if t >= LAND:
            local = t - LAND
            total += (tone(622, local) + 0.7 * tone(1187, local) + 0.4 * tone(1905, local)) * envelope(local, 0.001, 0.11) * 0.45
            total += sweep(300, 140, 0.2, min(local, 0.4)) * envelope(local, 0.002, 0.06) * 0.6
        return total
    finish("onyx_start", 1.25, start, 0.45)

    thrust = deep(band_noise(1.0, 200, 1500, random.Random("onyx-twist")), 900)

    def twist(t):
        if t < TWIST_LAND:
            rise = (t / TWIST_LAND) ** 1.6
            return at(thrust, t) * rise * 0.6 + sweep(160, 420, TWIST_LAND, t) * rise * 0.18
        local = t - TWIST_LAND
        thud = math.tanh(2.2 * sweep(280, 110, 0.25, min(local, 0.5))) * envelope(local, 0.002, 0.1)
        clank = (tone(740, local) + 0.6 * tone(1410, local) + 0.35 * tone(2260, local)) * envelope(local, 0.001, 0.13) * 0.35
        return thud * 0.8 + clank + at(thrust, t) * math.exp(-local / 0.05) * 0.5
    finish("onyx_twist", 1.0, twist, 0.45)


def make_snow():
    # Wind, snow bells falling, and a quiet chime as the board freezes.
    wind = band_noise(1.5, 500, 2600, random.Random("snow-start"))
    falling = [3136.0, 2793.8, 2349.3, 2093.0, 1864.7, 1568.0, 1396.9]
    notes = [(0.08 + 0.09 * i, f, 0.12, 0.28) for i, f in enumerate(falling)]
    notes += [(LAND + 0.04, 1568.0, 0.32, 0.45), (LAND + 0.08, 2349.3, 0.3, 0.3)]
    finish("snowflake_start", 1.45, lambda t: at(wind, t) * 0.3 * math.sin(math.pi * min(t / 1.1, 1.0)) ** 1.5 + bells(notes, t), 0.45)

    # Sky lightning: a tearing crack as the bolt strikes, the boom right
    # behind it, then thunder rolling away in uneven waves.
    rng = random.Random("sky-thunder")
    length = 2.6
    hiss = band_noise(length, 900, 9000, random.Random("sky-crack"))
    boom = deep(band_noise(length, 200, 1600, random.Random("sky-boom")), 1100)
    far = deep(band_noise(length, 150, 800, random.Random("sky-far")), 520)
    tears = [(0.0, 1.0)] + [(rng.uniform(0.01, 0.2), rng.uniform(0.25, 0.7)) for _ in range(12)]
    rolls = [(0.05, 1.0, 0.16), (0.32, 0.75, 0.2), (0.62, 0.55, 0.24), (1.0, 0.45, 0.3), (1.45, 0.26, 0.34)]

    def twist(t):
        crack = sum(gain * envelope(t - start, 0.0006, 0.011) for start, gain in tears if t >= start)
        rumble = sum(gain * envelope(t - start, 0.07, fall) for start, gain, fall in rolls if t >= start)
        total = at(hiss, t) * crack * 0.55 + at(boom, t) * envelope(t, 0.006, 0.2) * 1.5 + at(far, t) * rumble * 1.5
        return math.tanh(1.6 * total) * min(1.0, (length - t) / 0.7)
    finish("snowflake_twist", length, twist, 0.25)


if __name__ == "__main__":
    make_ruby()
    make_onyx()
    make_snow()
