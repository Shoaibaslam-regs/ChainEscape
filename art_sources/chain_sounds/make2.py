"""Samples of the four premium chains' break sounds. Original, made here."""
import sys, math, random, wave, array
sys.path.insert(0, "/home/amir/MySelf/game/chainescape/tools")
from generate_ember_sounds import *
OUT = sys.argv[1]

def puff(bus, start, seconds, freq, gain, seed, pan, sharp=1.0, res=0.35):
    """One soft push of air (a wing beat): quick in, slower out."""
    air = filtered_noise(seconds, seed, lambda t: freq * (1.25 - 0.6 * t / seconds), res)
    low = [0.0]
    def s(t):
        v = air[int(t * RATE)]
        low[0] += 0.03 * (v - low[0])
        x = t / seconds
        return (v - low[0]) * min(x / 0.22, 1.0) ** sharp * (1 - x) ** 1.6
    add(bus, start, seconds - 0.001, s, gain, pan)

def glide(bus, start, seconds, freq, level, gain, pan=0.0, harm=((1, 1.0),), drive=0.0):
    """A tone whose pitch and loudness move."""
    ph = [0.0]
    def s(t):
        ph[0] += TAU * freq(t) / RATE
        v = sum(a * math.sin(ph[0] * n) for n, a in harm)
        if drive: v = math.tanh(drive * v)
        return v * level(t)
    add(bus, start, seconds, s, gain, pan)


def soften(bus, cut, ease=.03):
    """Takes the edge off: two gentle low-passes and a slow first moment."""
    k = 1 - math.exp(-TAU * cut / RATE); out = []
    for side in bus:
        a = b = 0.0; new = []
        for i, v in enumerate(side):
            a += k * (v - a); b += k * (a - b)
            new.append(b * min(i / (ease * RATE), 1.0))
        out.append(new)
    return out

def breath(bus, start, seconds, freq, gain, seed, pan, res=.6):
    """Round, slow-edged air: no attack to hear."""
    air = filtered_noise(seconds, seed, freq, res)
    add(bus, start, seconds - .001, lambda t: air[int(t * RATE)] * math.sin(math.pi * t / seconds) ** 1.5, gain, pan)

def butterfly():
    bus = [silence(1.6), silence(1.6)]
    rng = random.Random("softwings")
    for i in range(5):
        born = .05 + .07 * i; t = born; pan = (-.3, .4, -.7, .75, 0)[i]; base = rng.uniform(750, 1150); rate = rng.uniform(11, 14); n = 0
        while t < born + 1.0:
            age = t - born; fade = min(age / .12, 1) * (1 - age / 1.05) ** 1.4
            breath(bus, t, .075, lambda q, b=base, a=age: b * (1 + .25 * a), .6 * fade * (1 if n % 2 == 0 else .6), "s%d_%d" % (i, n), pan * min(.3 + age, 1))
            t += 1 / (2 * rate) * rng.uniform(.92, 1.08); n += 1
    breath(bus, .03, 1.35, lambda t: 400 + 900 * min(t, 1), .16, "lift", 0)
    chord(bus, .08, [440, 554.4, 659.3], .45, .05, .16, .045, .08)
    master(OUT + "/butterfly.wav", hall(soften(bus, 2400), .03, .76), .25, .5)

def phoenix():
    bus = [silence(1.9), silence(1.9)]
    breath(bus, .03, .75, lambda t: 300 + 900 * math.sin(math.pi * t / .75), .8, "catch", -.25)
    breath(bus, .25, 1.3, lambda t: 420 + 420 * math.sin(math.pi * t / 1.3), .55, "warm", .25)
    for i, t in enumerate((.44, .74, 1.02)):      # slow, feathery wing beats
        breath(bus, t, .27, lambda q, i=i: 520 - 60 * i - 500 * q, 1.05 - .25 * i, "wing%d" % i, (-.2, .2, 0)[i], .7)
    call = lambda t: (880 + 300 * math.sin(math.pi * min(t / .42, 1)) ** .8) * (1 + .006 * math.sin(TAU * 6 * t))
    glide(bus, .66, .55, call, lambda t: math.sin(math.pi * t / .55) ** 2, .11, .1, ((1, 1), (2, .12)))
    embers(bus, .2, 1.0, 14, "soft", .10)
    master(OUT + "/phoenix.wav", hall(soften(bus, 2200), .045, .81), .26, .5)

def eclipse():
    L, SHUT = 1.7, 1.16
    bus = [silence(L), silence(L)]
    pull = lambda t: min(t / SHUT, 1.0)
    swell = lambda t: pull(t) ** 1.2 * (1 - max(0, (t - SHUT + .16) / .16)) if t < SHUT else 0.0
    wind = filtered_noise(L, "softvoid", lambda t: 1500 - 1150 * pull(t), .6)
    moving(bus, wind, swell, lambda t: .7 * math.sin(TAU * (.9 * t + .8 * t * t)) * (1 - pull(t)), .7)
    for d in (-1, 1):
        glide(bus, .03, SHUT, lambda t, d=d: (300 * (1 - pull(t)) + 92) * (1 + d * .004), lambda t: min(t / .2, 1) * swell(t + .03) ** .7, .26, d * .5, ((1, 1), (2, .22)))
    glide(bus, SHUT - .06, .34, lambda t: 150 - 150 * t, lambda t: math.sin(math.pi * min(t / .34, 1) ** .5) ** 1.5, .42, 0, ((1, 1), (2, .3)))
    breath(bus, SHUT - .05, .24, lambda t: 420, .4, "softshut", 0)
    master(OUT + "/eclipse.wav", hall(soften(bus, 1900), .03, .78), .27, .4)

def inferno():
    bus = [silence(1.7), silence(1.7)]
    breath(bus, .03, .72, lambda t: 500 + 1300 * t, .45, "glow", -.2)
    for i in range(5):                            # muffled pops, like wood in a fire
        p = (-.5, -.2, .1, .35, .5)[i]
        breath(bus, .20 + .06 * i, .07, lambda t, i=i: 560 - 50 * i, .6, "pop%d" % i, p, .4)
        glide(bus, .20 + .06 * i, .07, lambda t, i=i: 230 - 14 * i - 700 * t, lambda t: math.sin(math.pi * (t / .07) ** .6) ** 1.4, .22, p)
    glide(bus, .50, .42, lambda t: 78 + 95 * math.exp(-t / .07), lambda t: math.sin(math.pi * (t / .42) ** .45) ** 1.3, .62, 0, ((1, 1), (2, .4), (3, .12)))
    breath(bus, .48, .62, lambda t: 900 - 900 * t, .75, "whoomp", 0)
    rng = random.Random("softlava")
    for i in range(6):
        f = rng.uniform(150, 230)
        glide(bus, .78 + .11 * i, .10, lambda q, f=f: f * (1 + 5 * q), lambda q: math.sin(math.pi * q / .10) ** 2, .2 * (1 - i / 8), rng.uniform(-.5, .5), ((1, 1), (2, .2)))
    embers(bus, .3, 1.0, 18, "ember2", .12)
    master(OUT + "/inferno.wav", hall(soften(bus, 2000), .03, .78), .27, .45)

for f in (butterfly, phoenix, eclipse, inferno): f()
# listening files: twice slowly, then three quick breaks as in a fast level
for n, name in enumerate(("butterfly", "phoenix", "eclipse", "inferno"), 1):
    w = wave.open(f"{OUT}/{name}.wav"); d = array.array("h", w.readframes(w.getnframes())); w.close()
    at = [0.15, 2.65, 5.2, 5.75, 6.3]; tot = int((6.3 + len(d) / 2 / RATE + .3) * RATE) * 2
    mix = [0] * tot
    for a in at:
        o = int(a * RATE) * 2
        for i, v in enumerate(d): mix[o + i] += v
    b = array.array("h", (max(-32767, min(32767, v)) for v in mix))
    with wave.open(f"{OUT}/Chain_{n}_{name}_v2_soft.wav", "wb") as o:
        o.setnchannels(2); o.setsampwidth(2); o.setframerate(RATE); o.writeframes(b.tobytes())
    print(name, "len", round(len(d) / 2 / RATE, 2), "clip", sum(abs(v) > 32767 for v in mix))
    step = int(.1 * RATE)
    L = d[0::2]; print("  rms ", [round(100 * math.sqrt(sum(v * v for v in L[i:i + step]) / step) / 32768) for i in range(0, len(L) - step, step)])
    print("  zcr ", [round(sum((L[j] < 0) != (L[j + 1] < 0) for j in range(i, i + step - 1)) / .2) for i in range(0, len(L) - step, step)])
