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


def new(sec): return [silence(sec), silence(sec)]

def harp(bus, start, freq, gain, pan, seed, fall=.55, dull=.5):
    """A soft string plucked with the fingertip (Karplus-Strong): no ring of metal."""
    rng = random.Random(seed); n = max(int(RATE / freq), 2)
    line = [rng.uniform(-1, 1) for _ in range(n)]
    for _ in range(6): line = [(line[i] + line[i - 1]) * .5 for i in range(n)]
    top = max(map(abs, line)); line = [v / top for v in line]
    keep = math.exp(-n / RATE / fall); raw = []
    for q in range(int(fall * 4.2 * RATE) + 8):
        at = q % n; v = line[at]; raw.append(v)
        line[at] = keep * ((1 - dull * .5) * v + dull * .5 * line[(at + 1) % n])
    # In tune: a string of whole samples is a little off, so it is re-read.
    step = freq / (RATE / (n - dull * .5))
    def s(t):
        x = t * RATE * step; a = int(x)
        if a + 1 >= len(raw): return 0.0
        return (raw[a] + (raw[a + 1] - raw[a]) * (x - a)) * min(t / .006, 1)
    add(bus, start, fall * 4, s, gain, pan)

def strings(bus, start, notes, rise, hold, fall, gain, bright=.5, shape=1.6):
    """A small warm section: five players a note, each a little apart."""
    rng = random.Random("str" + str(notes))
    for j, f in enumerate(notes):
        for p in range(5):
            ff = f * 2 ** (rng.uniform(-7, 7) / 1200); ph = rng.random() * TAU; vib = rng.uniform(4.6, 5.8); late = rng.uniform(0, .04); st = [ph]
            amps = [(n, math.exp(-(n - 1) / (1 + 3 * bright)) / n) for n in range(1, 7) if ff * n < 4200]
            def s(t, ff=ff, vib=vib, st=st, amps=amps):
                e = min(t / rise, 1) ** shape if t < rise + hold else math.exp(-(t - rise - hold) / fall)
                st[0] += TAU * ff * (1 + .0035 * math.sin(TAU * vib * t)) / RATE
                return e * sum(a * math.sin(st[0] * n) for n, a in amps)
            add(bus, start + late, rise + hold + fall * 5, s, gain / 5 / (1 + .2 * j), (p - 2) * .42)

def flute(bus, start, seconds, freq, gain, pan, seed):
    ph = [0.0]; air = filtered_noise(seconds, seed, lambda t: freq(t) * 1.5, .5)
    def s(t):
        e = min(t / .09, 1) ** 1.4 * min((seconds - t) / .2, 1) ** 1.5; f = freq(t) * (1 + .007 * min(t / .25, 1) * math.sin(TAU * 5.2 * t))
        ph[0] += TAU * f / RATE
        return e * (math.sin(ph[0]) + .16 * math.sin(2 * ph[0]) + .07 * math.sin(3 * ph[0]) + .22 * air[int(t * RATE)])
    add(bus, start, seconds - .001, s, gain, pan)

def felt(bus, start, freq, fall, gain, pan=0.0):
    """A big drum under felt: round, with a little body for small speakers."""
    ph = [0.0]
    def s(t):
        ph[0] += TAU * freq * (1 + .9 * math.exp(-t / .03)) / RATE
        return min(t / .012, 1) * math.exp(-t / fall) * (math.sin(ph[0]) + .45 * math.sin(2 * ph[0]) * math.exp(-t / (fall * .6)) + .22 * math.sin(3 * ph[0]) * math.exp(-t / (fall * .4)))
    add(bus, start, fall * 6, s, gain, pan)

def flutter(bus, start, seconds, rate, base, gain, pan, out, seed):
    rng = random.Random(seed); t = start; n = 0
    while t < start + seconds - .08:
        a = (t - start) / seconds
        breath(bus, t, .07, lambda q, a=a: base * (1 + .3 * a), gain * min(a / .1 + .2, 1) * (1 - a) ** 1.3 * (1 if n % 2 == 0 else .6), "%s%d" % (seed, n), pan + (out - pan) * a)
        t += 1 / (2 * rate) * rng.uniform(.92, 1.08); n += 1

def done(name, bus, cut, wet, size, peak, fade=.5):
    master(OUT + "/" + name + ".wav", hall(soften(bus, cut, .008), wet, size), peak, fade)

# --- Butterfly Court (D major, rising: light and free)
def butterfly_chain():
    b = new(1.9)
    for i, f in enumerate((587.3, 659.3, 740, 880, 987.8, 1174.7)):
        harp(b, .06 + .052 * i, f, .5 - .03 * i, (-.5, .4, -.2, .6, -.6, .2)[i], "h%d" % i, .38)
        flutter(b, .10 + .052 * i, .95, 12 + i * .5, 800 + 60 * i, .26, (-.2, .2)[i % 2], (-.9, .9)[i % 2], "bf%d" % i)
    strings(b, .05, (293.7, 440), .35, .05, .22, .10, .2)
    done("butterfly_chain", b, 3400, .035, .80, .32)
def butterfly_lock():
    b = new(2.0)
    strings(b, .02, (293.7, 370, 440, 587.3), .34, .12, .30, .30, .35)
    for i, f in enumerate((740, 880, 1174.7)): harp(b, .36 + .035 * i, f, .42, (-.4, .4, 0)[i], "bl%d" % i, .45)
    breath(b, .28, .7, lambda t: 900 + 900 * t, .22, "bloom", 0)
    for i in range(3): flutter(b, .42, 1.1, 10.5 + i, 720 + 90 * i, .34, 0, (-.9, .9, .1)[i], "bg%d" % i)
    done("butterfly_lock", b, 3200, .045, .83, .34)

# --- Phoenix Flight (D minor to F: warm fire, then it rises)
def phoenix_chain():
    b = new(1.9)
    breath(b, .03, .95, lambda t: 350 + 900 * math.sin(math.pi * t / .95), .55, "pf", -.2)
    strings(b, .04, (146.8, 220, 293.7), .42, .05, .28, .34, .5)
    for i, f in enumerate((293.7, 349.2, 440, 523.3, 587.3)): harp(b, .10 + .055 * i, f, .34, (-.5, .3, -.1, .5, 0)[i], "pc%d" % i, .30, .7)
    embers(b, .15, 1.0, 12, "pe", .07)
    done("phoenix_chain", b, 2800, .035, .80, .32)
def phoenix_lock():
    b = new(2.3)
    strings(b, .02, (174.6, 261.6, 349.2, 440), .55, .22, .34, .32, .55)
    for i, t in enumerate((.42, .72, 1.0)):
        breath(b, t, .28, lambda q, i=i: 540 - 50 * i - 500 * q, .75 - .16 * i, "pw%d" % i, (-.3, .3, 0)[i], .7); felt(b, t + .05, 92 - 4 * i, .07, .22 - .05 * i)
    flute(b, .62, .30, lambda t: 698.5, .20, -.15, "call1")
    flute(b, .86, .78, lambda t: 1046.5 - 168 * min(max(t - .42, 0) / .2, 1) * 0, .20, .15, "call2")
    done("phoenix_lock", b, 3000, .05, .85, .34)

# --- Total Eclipse (weightless; everything bends down into the dark)
def eclipse_chain():
    b = new(1.7)
    for i, f in enumerate((440, 392, 329.6, 293.7, 246.9)):
        glide(b, .07 + .055 * i, .85, lambda t, f=f: f * (1 - .14 * min(t / .8, 1) ** 1.5), lambda t: min(t / .05, 1) * math.exp(-t / .2), .20, (-.7, .7, -.4, .4, 0)[i], ((1, 1), (2, .18)))
    strings(b, .03, (146.8, 246.9), .3, .05, .25, .16, .15)
    breath(b, .05, .9, lambda t: 1100 - 700 * t, .20, "split", 0)
    done("eclipse_chain", b, 2400, .05, .85, .30)
def eclipse_lock():
    SHUT = 1.18; b = new(2.0); r = new(SHUT)
    # a chord and a harp run played backwards: the sound itself is pulled in
    strings(r, .0, (146.8, 220, 277.2, 440), .015, .02, .34, .40, .5)
    for i, f in enumerate((293.7, 440, 554.4, 659.3, 880, 1108.7)): harp(r, .05 + .085 * i, f, .34, (-.2, .3, -.5, .6, -.8, .8)[i], "er%d" % i, .30, .4)
    for c in (0, 1):
        for i, v in enumerate(reversed(r[c])): b[c][i] += v
    pull = lambda t: min(t / SHUT, 1)
    wind = filtered_noise(1.3, "v3void", lambda t: 1300 - 950 * pull(t), .6)
    moving(b, wind, lambda t: pull(t) ** 1.5 * min((SHUT - t) / .05, 1) if t < SHUT else 0, lambda t: .8 * math.sin(TAU * (t + .8 * t * t)) * (1 - pull(t)), .38)
    felt(b, SHUT - .01, 78, .13, .75)
    glide(b, SHUT, .55, lambda t: 220 * math.exp(-t / .35), lambda t: min(t / .03, 1) * math.exp(-t / .12), .26, 0, ((1, 1), (2, .2)))
    done("eclipse_lock", b, 2600, .035, .84, .36)

# --- Inferno Energy (deep felt drums, glowing low strings)
def inferno_chain():
    b = new(1.7)
    for i in range(5): felt(b, .20 + .058 * i, (138, 130, 122, 110, 98)[i], .075, .42 + .03 * i, (-.5, .4, -.25, .25, 0)[i])
    strings(b, .02, (110, 164.8, 220), .42, .05, .22, .26, .6)
    breath(b, .03, .95, lambda t: 420 + 900 * min(t / .5, 1), .42, "ig", 0)
    embers(b, .2, .9, 16, "ic", .08)
    done("inferno_chain", b, 2600, .03, .78, .33)
def inferno_lock():
    b = new(2.1)
    strings(b, .02, (110, 164.8, 220, 277.2), .52, .10, .34, .40, .8, 2.2)
    felt(b, .54, 82, .20, 1.0); felt(b, .56, 164, .08, .25)
    breath(b, .48, .85, lambda t: 1000 - 800 * t, .62, "iw", 0)
    rng = random.Random("il")
    for i in range(5):
        f = rng.uniform(165, 245)
        glide(b, .90 + .13 * i, .11, lambda q, f=f: f * (1 + 4 * q), lambda q: math.sin(math.pi * q / .11) ** 2, .20 * (1 - i / 7), rng.uniform(-.6, .6), ((1, 1), (2, .2)))
    embers(b, .55, 1.1, 16, "il2", .08)
    done("inferno_lock", b, 2600, .035, .82, .37)

def read(n):
    w = wave.open(f"{OUT}/{n}.wav"); d = array.array("h", w.readframes(w.getnframes())); w.close(); return d
for n, k in enumerate(("butterfly", "phoenix", "eclipse", "inferno"), 1):
    globals()[k + "_chain"](); globals()[k + "_lock"](); c, l = read(k + "_chain"), read(k + "_lock")
    both = [(l, 0)] if k == "eclipse" else [(c, 0), (l, 0)]
    plan = [(c, .2), (l, 2.6)] + [(d, a) for a in (5.4, 8.0) for d, _ in both]
    tot = int(10.6 * RATE) * 2; mix = [0] * tot
    for d, a in plan:
        o = int(a * RATE) * 2
        for i, v in enumerate(d): mix[o + i] += v
    peak = max(map(abs, mix)); g = min(1, 30000 / peak)
    with wave.open(f"{OUT}/Chain_{n}_{k}_v3_premium.wav", "wb") as f:
        f.setnchannels(2); f.setsampwidth(2); f.setframerate(RATE); f.writeframes(array.array("h", (int(v * g) for v in mix)).tobytes())
    for nm, d in (("chain", c), ("lock", l)):
        L = d[0::2]; st = int(.1 * RATE); e = [math.sqrt(sum(v * v for v in L[i:i + st]) / st) / 327.68 for i in range(0, len(L) - st, st)]
        q = 220; f = [math.sqrt(sum(x * x for x in L[i:i + q]) / q) / 32768 for i in range(0, len(L) - q, q)]
        print(k, nm, "jump", round(max(y - x for x, y in zip(f, f[1:])), 3), "rms", [round(v) for v in e], "end", max(map(abs, L[-200:])))
    print("  together peak", round(peak / 32768, 2))
