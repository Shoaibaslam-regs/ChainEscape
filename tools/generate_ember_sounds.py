#!/usr/bin/env python3
"""Ember Forge's level start and twist arrival: stereo, in a forge-hall echo.
The start is light (flames catching, a sizzle), the twist heavy (furnace roar,
hammer blow), so they never sound alike. Original, made here.
Run from the project root:  python3 tools/generate_ember_sounds.py
Timed to BoardView: arrows land about 0.75 s into the level start; a twist
arrow lands 0.55 s after it sets off.
"""
import array
import math
import random
import wave

RATE = 44100
LAND = 0.74
TWIST_LAND = 0.55
TAU = math.tau


def silence(seconds):
    return [0.0] * int(seconds * RATE)


def filtered_noise(seconds, seed, cutoff, resonance=0.5):
    """Noise through a low-pass that moves: cutoff(t) in Hz."""
    rng = random.Random(seed)
    low = band = low2 = 0.0
    out = []
    f = 0.0
    for i in range(int(seconds * RATE)):
        if i % 32 == 0:
            f = 2 * math.sin(math.pi * min(cutoff(i / RATE), 7000.0) / RATE)
        low += f * band
        band += f * (rng.uniform(-1, 1) - low - resonance * band)
        low2 += min(f, 1.0) * (low - low2)
        out.append(low2)
    top = max(abs(v) for v in out)
    return [v / top for v in out]


def add(bus, start, seconds, sample, gain=1.0, pan=0.0):
    """Adds sample(t) to a stereo bus from [start]; pan -1 (left) to 1."""
    left = gain * math.cos((pan + 1) * math.pi / 4)
    right = gain * math.sin((pan + 1) * math.pi / 4)
    first = int(start * RATE)
    for i in range(min(int(seconds * RATE), len(bus[0]) - first)):
        v = sample(i / RATE)
        bus[0][first + i] += v * left
        bus[1][first + i] += v * right


def struck_metal(bus, start, pitch, ring, gain, seed, pan=0.0):
    """Iron under a hammer: uneven modes, each split in two that beat slowly
    against each other, so the ring lives instead of beeping."""
    rng = random.Random(seed)
    modes = [(0.5, 0.35, 1.3), (1.0, 1.0, 1.0), (1.58, 0.62, 0.85), (2.24, 0.5, 0.66), (2.92, 0.34, 0.5), (4.18, 0.22, 0.34), (5.43, 0.14, 0.22), (6.79, 0.08, 0.15)]
    for ratio, level, fall in modes:
        for side in (-1, 1):
            freq = pitch * ratio * (1 + side * rng.uniform(0.0008, 0.0024))
            phase = rng.uniform(0, TAU)
            decay = ring * fall
            add(bus, start, min(decay * 7, 3.0),
                lambda t, f=freq, p=phase, d=decay: math.sin(TAU * f * t + p) * min(t / 0.0012, 1.0) * math.exp(-t / d),
                gain * level * 0.5, pan + side * 0.45)


def boom(bus, start, high, low, fall, gain):
    """A falling thump; driven a little, so small phone speakers carry it."""
    state = [0.0]

    def sample(t):
        freq = low + (high - low) * math.exp(-t / 0.045)
        state[0] += TAU * freq / RATE
        return math.tanh(2.6 * math.sin(state[0]) * math.exp(-t / fall)) * min(t / 0.002, 1.0)
    add(bus, start, fall * 6, sample, gain)


def strike(bus, start, gain):
    """The hammer's first touch: a very short, bright knock."""
    rng = random.Random("strike")
    noise = [rng.uniform(-1, 1) for _ in range(int(0.04 * RATE))]
    soft = [(noise[i] + noise[i - 1] + noise[i - 2]) / 3 for i in range(len(noise))]
    add(bus, start, 0.039, lambda t: (soft[int(t * RATE)] + 0.8 * math.sin(TAU * 940 * t)) * math.exp(-t / 0.0065), gain)


def embers(bus, start, span, count, seed, gain):
    """Pops across the whole width."""
    rng = random.Random(seed)
    for _ in range(count):
        when = start + span * rng.random() ** 1.5
        level = gain * rng.uniform(0.25, 1.0)
        pan = rng.uniform(-0.95, 0.95)
        noise = [rng.uniform(-1, 1) for _ in range(int(0.018 * RATE))]
        smooth = [0.5 * (noise[i] + noise[i - 1]) for i in range(len(noise))]
        speed = rng.uniform(0.0012, 0.004)
        add(bus, when, 0.017, lambda t, n=smooth, s=speed: n[int(t * RATE)] * math.exp(-t / s), level, pan)


def chord(bus, start, notes, attack, hold, fall, gain, bright):
    """A warm brass-like bed: soft harmonics that open up and close again."""
    for index, freq in enumerate(notes):
        for side in (-1, 1):
            f = freq * (1 + side * 0.0016)
            level = gain / (1 + 0.25 * index)

            def sample(t, f=f):
                shape = min(t / attack, 1.0) ** 1.5 * (1.0 if t < attack + hold else math.exp(-(t - attack - hold) / fall))
                open_ = bright * shape
                return shape * sum(math.sin(TAU * f * n * t) / n * math.exp(-(n - 1) / (0.6 + 3.2 * open_)) for n in range(1, 8))
            add(bus, start, attack + hold + fall * 5, sample, level, side * 0.6)


def moving(bus, noise, shape, pan_at, gain):
    """Adds a noise bed whose place in the stereo field moves."""
    for i in range(min(len(noise), len(bus[0]))):
        t = i / RATE
        v = noise[i] * shape(t) * gain
        pan = (pan_at(t) + 1) * math.pi / 4
        bus[0][i] += v * math.cos(pan)
        bus[1][i] += v * math.sin(pan)


def hall(bus, amount, size=0.8, damp=0.45):
    """A stone hall round it (Schroeder combs and all-passes, per side)."""
    out = []
    for side, dry in enumerate(bus):
        wet = [0.0] * len(dry)
        for delay in (1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617):
            length = delay + side * 23
            line = [0.0] * length
            at, last = 0, 0.0
            for i, v in enumerate(dry):
                y = line[at]
                last = y * (1 - damp) + last * damp
                line[at] = v + last * size
                at = at + 1 if at + 1 < length else 0
                wet[i] += y
        for delay in (556, 441, 341, 225):
            length = delay + side * 23
            line = [0.0] * length
            at = 0
            for i, v in enumerate(wet):
                y = line[at]
                line[at] = v + y * 0.5
                wet[i] = y - v
                at = at + 1 if at + 1 < length else 0
        out.append(wet)
    return [[d + w * amount for d, w in zip(dry, wet)] for dry, wet in zip(bus, out)]


def master(path, bus, peak, fade):
    """Removes rumble no speaker plays, glues it together, levels and fades."""
    done = []
    for side in bus:
        low, out = 0.0, []
        for v in side:
            low += 0.0045 * (v - low)
            out.append(v - low)
        done.append(out)
    top = max(max(abs(v) for v in side) for side in done)
    done = [[math.tanh(1.15 * v / top) for v in side] for side in done]
    top = max(max(abs(v) for v in side) for side in done)
    count = len(done[0])
    data = array.array("h")
    for i in range(count):
        out = min(1.0, (count - i) / (fade * RATE)) ** 1.5 * min(1.0, i / 90)
        for side in done:
            data.append(int(side[i] / top * peak * out * 32767))
    with wave.open(path, "wb") as file:
        file.setnchannels(2)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(data.tobytes())
    print("wrote", path)


D = 146.83


def flame_catch(bus, start, pitch, seconds, gain, seed, pan):
    """One arrow lights: a quick breath of flame whose tone flicks upward."""
    air = filtered_noise(seconds, seed, lambda t: pitch * (1 + 1.6 * t / seconds), 0.22)
    add(bus, start, seconds - 0.001, lambda t: air[int(t * RATE)] * math.sin(math.pi * min(t / seconds, 1.0) ** 0.45) ** 1.5, gain, pan)


def make_start(folder):
    """Light and quick: flames run from arrow to arrow, then a soft flare and
    the hot metal sizzling as it cools. No hammer: that is the twist's."""
    length = 2.0
    bus = [silence(length), silence(length)]
    for number in range(8):
        flame_catch(bus, 0.01 + 0.085 * number, 620 * 1.17 ** number, 0.17, 0.5 + 0.05 * number, "catch%d" % number, (-0.8, 0.5, -0.3, 0.8, -0.6, 0.2, 0.7, 0.0)[number])
    # The flare as the last arrows settle: air, no thump.
    flame_catch(bus, LAND - 0.1, 1150, 0.5, 0.95, "flare", 0.0)
    # Cooling: a fine sizzle, thinning out.
    rng = random.Random("sizzle")
    for side in (-1, 1):
        last = [0.0, 0.0]
        shimmer = [1.0]

        def sizzle(t):
            noise = rng.uniform(-1, 1)
            last[1] += 0.55 * (noise - last[0] - last[1])
            last[0] = noise * 0.5
            if rng.random() < 0.002:
                shimmer[0] = rng.uniform(0.3, 1.0)
            return last[1] * shimmer[0] * min(t / 0.08, 1.0) * math.exp(-t / 0.28)
        add(bus, LAND, 1.2, sizzle, 0.12, side * 0.8)
    embers(bus, 0.05, 1.4, 60, "start", 0.3)
    chord(bus, 0.06, [D * 2, D * 2.52, D * 3, D * 4], 0.68, 0.05, 0.28, 0.1, 0.7)
    master(folder + "/ember_start.wav", hall(bus, 0.02, 0.74), 0.4, 0.6)


def make_twist(folder):
    length = 3.0
    bus = [silence(length), silence(length)]
    # The furnace draws breath and roars up to the strike.
    roar = filtered_noise(1.6, "roar", lambda t: 160 + 2600 * min(t / TWIST_LAND, 1.0) ** 2.4 * (1.0 if t < TWIST_LAND else math.exp(-(t - TWIST_LAND) / 0.16)), 0.4)
    moving(bus, roar, lambda t: min(t / TWIST_LAND, 1.0) ** 2.2 if t < TWIST_LAND else math.exp(-(t - TWIST_LAND) / 0.22), lambda t: 0.7 * math.sin(TAU * 1.4 * t), 0.8)
    add(bus, 0.0, TWIST_LAND, lambda t: math.tanh(2 * math.sin(TAU * (55 * t + 75 * t * t))) * (t / TWIST_LAND) ** 2, 0.28)
    chord(bus, 0.02, [D / 2, D * 0.75, D], TWIST_LAND - 0.02, 0.0, 0.05, 0.1, 1.2)
    chord(bus, TWIST_LAND, [D / 2, D * 0.75, D, D * 1.5], 0.03, 0.06, 0.45, 0.085, 1.3)
    # A heavy blow (dull, no bell-like ring) and a rain of sparks.
    boom(bus, TWIST_LAND, 260, 55, 0.15, 1.15)
    struck_metal(bus, TWIST_LAND, 220.2, 0.06, 0.75, "blow")
    strike(bus, TWIST_LAND, 1.2)
    embers(bus, TWIST_LAND, 1.1, 80, "rain", 0.3)
    master(folder + "/ember_twist.wav", hall(bus, 0.032, 0.82), 0.44, 0.9)


if __name__ == "__main__":
    make_start("assets/audio")
    make_twist("assets/audio")
