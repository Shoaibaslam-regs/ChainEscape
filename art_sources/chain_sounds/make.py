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

def butterfly():
    bus = [silence(1.7), silence(1.7)]
    rng = random.Random("wings")
    # the clasp lets go: a tiny dry tick
    strike(bus, 0.05, 0.16)
    for i in range(7):                       # each link wakes and flies off
        t = 0.06 + 0.05 * i; pan = (-.2, .3, -.5, .6, -.8, .85, 0)[i]
        rate = rng.uniform(15, 20); base = rng.uniform(1300, 2300); n = 0
        while t < 0.06 + 0.05 * i + 1.1:
            age = t - 0.06 - 0.05 * i
            fade = min(age / 0.05 + .5, 1) * (1 - age / 1.15) ** 1.3
            puff(bus, t, 0.042, base * (1 + .35 * age), 0.55 * fade * (1 if n % 2 == 0 else .55), "w%d_%d" % (i, n), pan * (.3 + .7 * min(age, 1)))
            t += 1 / (2 * rate) * rng.uniform(.88, 1.12); n += 1
    # a breath lifting them, and a warm hum opening underneath
    lift = filtered_noise(1.5, "lift", lambda t: 500 + 2600 * min(t / .9, 1), .5)
    moving(bus, lift, lambda t: math.sin(math.pi * min(t / 1.4, 1)) ** 1.5, lambda t: .5 * math.sin(4 * t), 0.14)
    chord(bus, 0.10, [587.3, 740, 880, 1108.7], 0.35, 0.05, 0.16, 0.030, 0.25)
    master(OUT + "/butterfly.wav", hall(bus, .022, .74), .42, .4)

def phoenix():
    bus = [silence(2.0), silence(2.0)]
    # feathers catch fire along the chain
    for i in range(6):
        flame_catch(bus, .05 + .05 * i, 520 * 1.15 ** i, .22, .5, "ph%d" % i, (-.7, .5, -.3, .7, -.5, .2)[i])
    fire = filtered_noise(1.8, "blaze", lambda t: 300 + 2300 * min(t / .5, 1) * math.exp(-max(t - .5, 0) / .6), .4)
    moving(bus, fire, lambda t: min(t / .45, 1) ** 1.6 * math.exp(-max(t - .5, 0) / .32), lambda t: .4 * math.sin(5 * t), .75)
    embers(bus, .08, 1.3, 45, "phx", .22)
    # the firebird: three strong wing beats, then its call, far and warm
    for i, t in enumerate((.46, .72, .97)):
        puff(bus, t, .21, 620 - 40 * i, 1.5 - .3 * i, "beat%d" % i, (-.15, .15, 0)[i], .8, .5)
        boom(bus, t + .035, 120, 62, .045, .30 - .06 * i)
    def cry(t):
        x = t / .46
        return (1500 + 1150 * math.sin(math.pi * min(x * 1.05, 1)) ** .7 - 250 * x) * (1 + .012 * math.sin(TAU * 27 * t))
    glide(bus, .60, .46, cry, lambda t: math.sin(math.pi * t / .46) ** .8, .17, .1, ((1, 1), (2, .38), (3, .16)))
    rasp = filtered_noise(.46, "rasp", lambda t: cry(t), .10)
    add(bus, .60, .455, lambda t: rasp[int(t * RATE)] * math.sin(math.pi * t / .46), .22, -.1)
    master(OUT + "/phoenix.wav", hall(bus, .034, .80), .44, .5)

def eclipse():
    L, SHUT = 1.75, 1.20
    bus = [silence(L), silence(L)]
    # everything is drawn inward: louder, faster and darker until it shuts
    pull = lambda t: min(t / SHUT, 1.0)
    wind = filtered_noise(L, "void", lambda t: 2600 - 2250 * pull(t) ** 1.6, .22)
    moving(bus, wind, lambda t: pull(t) ** .95 if t < SHUT else 0.0, lambda t: math.sin(TAU * (1.2 * t + 1.6 * t * t)) * (1 - .9 * pull(t)), .95)
    for d in (-1, 1):                        # a falling spiral, slightly detuned
        glide(bus, .06, SHUT - .06, lambda t, d=d: (430 * (1 - pull(t)) ** 1.15 + 62) * (1 + d * .006 + .02 * math.sin(TAU * (4 * t + 7 * t * t))), lambda t: pull(t + .06) ** .8 * min(t / .08, 1), .20, d * .6, ((1, 1), (2, .4), (3, .22)), 1.3)
    for i in range(8):                       # each link is gulped, deeper and deeper
        glide(bus, .55 + .075 * i, .085, lambda t, i=i: (520 - 42 * i) * (1 - 6.5 * t), lambda t: math.sin(math.pi * t / .085), .26 + .02 * i, (-.6, .5, -.4, .4, -.25, .2, -.1, 0)[i], ((1, 1), (2, .25)))
    # it closes: one deep soft thud, then almost nothing
    boom(bus, SHUT, 210, 68, .085, .60)
    puff(bus, SHUT - .01, .10, 420, .5, "shut", 0, .6, .5)
    master(OUT + "/eclipse.wav", hall(bus, .012, .76), .44, .35)

def inferno():
    bus = [silence(1.8), silence(1.8)]
    heat = filtered_noise(1.7, "heat", lambda t: 900 + 3600 * min(t / .5, 1) * math.exp(-max(t - .54, 0) / .5), .35)
    moving(bus, heat, lambda t: (.15 + .85 * min(t / .5, 1) ** 1.6) * min(t / .05, 1) if t < .54 else math.exp(-(t - .54) / .22), lambda t: -.7 + 1.4 * min(t / .54, 1), .62)
    for i in range(6):                       # the iron links burst one by one
        t = .21 + .05 * i; p = (-.7, -.4, -.1, .2, .5, .7)[i]
        struck_metal(bus, t, 300 - 16 * i, .022, .42, "iron%d" % i, p)
        strike(bus, t, .42)
        embers(bus, t, .25, 7, "sp%d" % i, .3)
    boom(bus, .54, 210, 52, .12, 1.0)        # the lock erupts
    strike(bus, .54, .7)
    rng = random.Random("lava")              # lava spits and bubbles
    for i in range(9):
        t = .66 + .085 * i + rng.uniform(-.02, .02); f = rng.uniform(130, 230)
        glide(bus, t, .075, lambda q, f=f: f * (1 + 9 * q), lambda q: math.sin(math.pi * q / .075) ** 1.3, .34 * (1 - i / 11), rng.uniform(-.6, .6), ((1, 1), (2, .5), (3, .2)), 1.4)
    hiss = filtered_noise(1.2, "cool", lambda t: 5200 - 2500 * t, .6)
    add(bus, .56, 1.15, lambda t: hiss[int(t * RATE)] * min(t / .1, 1) * math.exp(-t / .3), .20)
    embers(bus, .55, .9, 50, "rain2", .26)
    master(OUT + "/inferno.wav", hall(bus, .022, .78), .44, .4)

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
    with wave.open(f"{OUT}/Chain_{n}_{name}_v1.wav", "wb") as o:
        o.setnchannels(2); o.setsampwidth(2); o.setframerate(RATE); o.writeframes(b.tobytes())
    print(name, "len", round(len(d) / 2 / RATE, 2), "clip", sum(abs(v) > 32767 for v in mix))
    step = int(.1 * RATE)
    L = d[0::2]; print("  rms ", [round(100 * math.sqrt(sum(v * v for v in L[i:i + step]) / step) / 32768) for i in range(0, len(L) - step, step)])
    print("  zcr ", [round(sum((L[j] < 0) != (L[j + 1] < 0) for j in range(i, i + step - 1)) / .2) for i in range(0, len(L) - step, step)])
