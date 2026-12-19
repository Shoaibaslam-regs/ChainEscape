"""Premium break effects for the four premium chains (v4): sound design, not
music. Two files per skin, both starting with the animation: the chain (its
links break 0.06 + 0.052 s apart) and the lock. Original, made here.
Run from anywhere:  python3 make4.py <folder>"""
import sys, math, random, wave, array
sys.path.insert(0, "/home/amir/MySelf/game/chainescape/tools")
from generate_ember_sounds import RATE, TAU, silence, hall
OUT = sys.argv[1]
LINKS = [0.06 + 0.052 * i for i in range(6)]
PANS = [-.55, .5, -.25, .7, -.75, .1]
sin, pi, exp = math.sin, math.pi, math.exp
hann = lambda x: sin(pi * min(max(x, 0), 1)) ** 2
def env(x, up): return (x / up) ** 1.5 if x < up else ((1 - x) / (1 - up)) ** 1.8 if x < 1 else 0.0
def sweep(a, b, x): return a * (b / a) ** min(max(x, 0), 1)

def put(bus, start, sig, gain=1.0, pan=0.0, pan2=None):
    n0 = int(start * RATE); n = len(sig)
    for i in range(0, min(n, len(bus[0]) - n0)):
        if i % 64 == 0:
            p = pan if pan2 is None else pan + (pan2 - pan) * i / n
            l, r = gain * math.cos((p + 1) * pi / 4), gain * sin((p + 1) * pi / 4)
        bus[0][n0 + i] += sig[i] * l; bus[1][n0 + i] += sig[i] * r

def band(sec, seed, fc, q, amp):
    """Noise through a moving band-pass: the voice of air, silk and fire."""
    rng = random.Random(seed); lo = bp = 0.0; out = []
    for i in range(int(sec * RATE)):
        t = i / RATE
        if i % 24 == 0: f = 2 * sin(pi * min(fc(t), 9000) / RATE); d = 1 / q; a = amp(t); 
        x = rng.uniform(-1, 1); lo += f * bp; bp += f * (x - lo - d * bp)
        out.append(bp * a * 1.5 * d ** .5)
    return out

def tone(sec, fr, amp, harm=((1, 1.0),), drive=0.0, ring=0.0):
    ph = 0.0; out = []
    for i in range(int(sec * RATE)):
        t = i / RATE; ph += TAU * fr(t) / RATE
        v = sum(a * sin(n * ph) for n, a in harm)
        if ring: v *= .6 + .4 * sin(TAU * ring * t)
        if drive: v = math.tanh(v * drive) / math.tanh(drive)
        out.append(v * amp(t))
    return out

def gust(sec, seed, speed, depth):
    """A slow random wobble, as fire and wind have."""
    rng = random.Random(seed); pts = [rng.uniform(1 - depth, 1) for _ in range(int(sec * speed) + 3)]
    def g(t):
        x = min(t * speed, len(pts) - 2); a = int(x); k = x - a; k = k * k * (3 - 2 * k)
        return pts[a] + (pts[a + 1] - pts[a]) * k
    return g

def dust(bus, start, span, count, seed, lo, hi, gain, fall=1.0):
    """Stardust: tiny rounded grains, far too short to ring."""
    rng = random.Random(seed)
    for _ in range(count):
        x = rng.random() ** 1.4; s = rng.uniform(.010, .024); f = rng.uniform(lo, hi) * (1 - .35 * x * fall)
        put(bus, start + x * span, tone(s, lambda t, f=f, s=s: f * (1 - .25 * t / s), lambda t, s=s: hann(t / s)), gain * rng.uniform(.3, 1) * (1 - x) ** .8, rng.uniform(-.95, .95))

def crackle(bus, start, span, count, seed, gain, lo=900, hi=2600):
    rng = random.Random(seed)
    for k in range(count):
        x = rng.random() ** 1.5; f = rng.uniform(lo, hi); s = rng.uniform(.006, .016)
        put(bus, start + x * span, band(s, "%s%d" % (seed, k), lambda t, f=f: f, 3, lambda t, s=s: env(t / s, .12)), gain * rng.uniform(.3, 1), rng.uniform(-.9, .9))

def stone(bus, start, pitch, gain, pan, seed, fall=.035):
    """Two heavy pieces parting: a dull knock, no ring."""
    rng = random.Random(seed)
    for m, a in ((1, 1), (1.73, .7), (2.61, .5), (4.02, .28)):
        f = pitch * m * rng.uniform(.96, 1.04); d = fall / m ** .5
        put(bus, start, tone(d * 7, lambda t, f=f: f * (1 - .12 * min(t / .05, 1)), lambda t, d=d: min(t / .0025, 1) * exp(-t / d)), gain * a * .5, pan)
    put(bus, start, band(.03, seed, lambda t: 1500, 1.2, lambda t: env(t / .03, .08)), gain * .8, pan)

def wings(bus, start, sec, rate, base, gain, pan, out, seed, body=.35):
    """A wing pair that passes by: each beat a downward 'frr' with a little
    body; it drifts outward and its pitch drops as it leaves."""
    rng = random.Random(seed); t = 0.0; n = 0
    while t < sec - .07:
        x = t / sec; lev = gain * min(x / .08 + .35, 1) * (1 - x) ** 1.25 * (1 if n % 2 == 0 else .62); b = base * (1.12 - .25 * x) * rng.uniform(.95, 1.05); s = .062
        p = pan + (out - pan) * x
        put(bus, start + t, band(s, "%s%d" % (seed, n), lambda q, b=b: sweep(b * 1.7, b * .7, q / s), 1.6, lambda q: env(q / s, .3)), lev, p)
        put(bus, start + t, tone(s, lambda q: 210 - 900 * q, lambda q: hann(q / s)), lev * body * .5, p)
        t += 1 / (2 * rate) * rng.uniform(.93, 1.07) * (1 + .25 * x); n += 1

def boom(bus, start, hi, lo, fall, gain, drop=.05):
    put(bus, start, tone(fall * 6, lambda t: lo + (hi - lo) * exp(-t / drop), lambda t: min(t / .007, 1) * exp(-t / fall), ((1, 1), (2, .32), (3, .16)), 1.8), gain)

def gate(bus, at, gap, back=True):
    """A moment of nothing: the ear leans in just before the big event."""
    a, b = int((at - gap) * RATE), int(at * RATE)
    for s in bus:
        for i in range(a - 220, b):
            if 0 <= i < len(s): s[i] *= max(0.0, (a - i) / 220) if i < a else 0.0

def done(name, bus, wet, size, peak, cut=6500, fade=.4):
    k = 1 - exp(-TAU * cut / RATE); kl = 1 - exp(-TAU * 70 / RATE); res = []
    for side in hall(bus, wet, size):
        a = b = l = 0.0; o = []
        for v in side:
            a += k * (v - a); b += k * (a - b); l += kl * (b - l); o.append(b - l)
        res.append(o)
    top = max(max(map(abs, s)) for s in res); res = [[math.tanh(1.5 * v / top) for v in s] for s in res]
    top = max(max(map(abs, s)) for s in res); n = len(res[0]); d = array.array("h")
    for i in range(n):
        g = min(1, i / 130) * min(1, (n - i) / (fade * RATE)) ** 1.5 * peak / top * 32767
        d.append(int(res[0][i] * g)); d.append(int(res[1][i] * g))
    with wave.open("%s/%s.wav" % (OUT, name), "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(d.tobytes())
def new(s): return [silence(s), silence(s)]

# Butterfly Court: every link unfolds like silk and is gone.
def butterfly_chain():
    b = new(1.6)
    for i, t in enumerate(LINKS):
        put(b, t, band(.085, "silk%d" % i, lambda q: sweep(800, 4200 + 250 * i, q / .085), 2.4, lambda q: env(q / .085, .55)), .85, PANS[i])
        wings(b, t + .05, 1.0, 13.5 - .6 * i, 1250 + 130 * ((i * 2) % 5), .62, PANS[i] * .3, math.copysign(1, PANS[i]) * .95, "wa%d" % i)
    dust(b, .12, 1.1, 60, "da", 2600, 5200, .075)
    done("butterfly_chain", b, .016, .74, .34)
def butterfly_lock():
    b = new(1.8)
    for i in range(7): put(b, .20 + .022 * i, band(.018, "cr%d" % i, lambda q, i=i: 1500 + 260 * i, 5, lambda q: hann(q / .018)), .35 + .05 * i, .1 * (-1) ** i)
    put(b, .355, tone(.06, lambda t: sweep(260, 950, t / .06), lambda t: env(t / .06, .35), ((1, 1), (2, .2))), .85)
    put(b, .36, band(.42, "bl", lambda t: sweep(600, 3600, t / .2) * (1 if t < .2 else (1 - .5 * (t - .2) / .22)), 1.3, lambda t: env(t / .42, .22)), .95, -.5, .5)
    for i in range(3): wings(b, .42 + .03 * i, 1.12, 11 + i, 950 + 170 * i, .95, 0, (-1, 1, .15)[i], "wl%d" % i, .6)
    dust(b, .38, 1.2, 90, "dl", 2400, 5600, .085)
    done("butterfly_lock", b, .022, .78, .36)

# Phoenix Flight: fire that breathes, then something alive leaves it.
def flame(bus, start, sec, seed, peak_at, lo, hi, gain, pan=0.0, pan2=None):
    g = gust(sec, seed, 15, .65); shape = lambda t: env(t / sec, peak_at)
    put(bus, start, band(sec, seed, lambda t: lo + (hi - lo) * shape(t) * g(t), .75, lambda t: shape(t) * g(t)), gain, pan, pan2)
def phoenix_chain():
    b = new(1.7)
    for i, t in enumerate(LINKS):
        put(b, t, band(.13, "ig%d" % i, lambda q: sweep(380, 1900, q / .13), 1.5, lambda q: env(q / .13, .4)), .9, PANS[i])
        put(b, t, tone(.10, lambda q: 170 - 600 * q, lambda q: hann(q / .10)), .34, PANS[i] * .5)
    flame(b, .06, 1.15, "fa", .30, 240, 1250, 1.25, -.5, .5); flame(b, .10, 1.2, "fb", .34, 600, 2600, .55, .6, -.6)
    crackle(b, .15, 1.1, 38, "ca", .5)
    done("phoenix_chain", b, .018, .76, .34)
def phoenix_lock():
    b = new(2.1)
    flame(b, .05, .42, "pre", .85, 300, 1500, .7)
    boom(b, .42, 150, 62, .10, .75)
    flame(b, .40, .95, "ball", .16, 220, 2100, 1.7, -.2, .2)
    for i, (t, s) in enumerate(((.56, .24), (.84, .23), (1.10, .22))):     # great wings, climbing away
        put(b, t, band(s, "gw%d" % i, lambda q, i=i, s=s: sweep(1250, 330, q / s) * (1 + .12 * i), 1.3, lambda q, s=s: env(q / s, .35)), 1.5 - .38 * i, (-.35, .35, -.1)[i])
        put(b, t + .02, tone(.15, lambda q: 135 - 330 * q, lambda q: hann(q / .15)), .6 - .16 * i)
    f0 = lambda t: 760 + 560 * sin(pi * min(t / .44, 1)) ** .8 - 260 * t       # its cry: a throat, not a whistle
    ph = 0.0; cry = []
    for i in range(int(.46 * RATE)):
        t = i / RATE; f = f0(t) * (1 + .015 * sin(TAU * 31 * t)); ph += TAU * f / RATE
        v = sum(sin(n * ph) / n ** .6 * (exp(-((n * f - 1750) / 520) ** 2) + .55 * exp(-((n * f - 3050) / 600) ** 2) + .12) for n in range(1, 6))
        cry.append(v * env(t / .46, .3) * (.75 + .25 * sin(TAU * 62 * t)))
    put(b, .66, cry, .34, -.15, .25)
    put(b, .66, band(.46, "cb", lambda t: 2 * f0(t), 5, lambda t: env(t / .46, .3)), .5, .2, -.2)
    flame(b, 1.0, 1.0, "tail", .1, 260, 800, .5, 0, .6); crackle(b, .45, 1.3, 42, "cl", .45)
    done("phoenix_lock", b, .032, .82, .38)

# Total Eclipse: gravity.
def eclipse_chain():
    b = new(1.5)
    for i, t in enumerate(LINKS):                        # a moon parts and floats off
        put(b, t, band(.016, "ck%d" % i, lambda q: 2100, 2.5, lambda q: env(q / .016, .15)), .75, PANS[i])
        for side in (-1, 1):
            put(b, t + .006, tone(.75, lambda q, i=i, side=side: (190 + 330 * exp(-q / .11)) * (1 - .04 * i) * (1 + .012 * side), lambda q: min(q / .012, 1) * exp(-q / .16), ((1, 1), (2, .25)), 1.2, 9 + 2 * side), .42, PANS[i] * .4, side * .95)
    put(b, .05, band(1.2, "wl", lambda t: 900 - 500 * t, 2.2, lambda t: env(t / 1.2, .3) * (.6 + .4 * sin(TAU * 7 * t))), .55, -.8, .8)
    done("eclipse_chain", b, .035, .84, .34)
def eclipse_lock():
    SHUT = 1.26; b = new(2.0); x = lambda t: min(t / SHUT, 1)
    put(b, .06, tone(SHUT - .06, lambda t: 58 + 52 * x(t) ** 2, lambda t: min(t / .25, 1) * (.35 + .65 * x(t) ** 1.5), ((1, 1), (2, .6), (3, .35), (4, .2)), 1.6, 0), .55)
    for k in (0, 1):                                      # the vortex, turning faster and faster
        turn = lambda t: TAU * (1.6 * t + 2.9 * t ** 3) + k * pi
        raw = band(SHUT, "vx%d" % k, lambda t: sweep(260, 2300, x(t) ** 1.5) * (1 + .22 * sin(turn(t))), 2.6, lambda t: x(t) ** 1.25 * (.55 + .45 * sin(turn(t))))
        for c in range(0, len(raw), 441): put(b, c / RATE, raw[c:c + 441], 1.25, .9 * sin(turn(c / RATE)) * (1 - .8 * x(c / RATE)))
    for i in range(7):                                    # each link is stretched thin and swallowed
        s = .30; t = .44 + .080 * i
        put(b, t, tone(s, lambda q, i=i: (150 + 18 * i) * exp(2.15 * (q / s) ** 2.2), lambda q: (q / s) ** 1.6 * min((s - q) / .006, 1), ((1, 1), (2, .4), (3, .2)), 1.3), .34 + .03 * i, (-1, 1, -.8, .8, -.6, .6, -.3)[i], 0)
    gate(b, SHUT, .065)
    boom(b, SHUT, 190, 52, .13, 1.15, .045)               # it shuts
    put(b, SHUT + .01, band(.40, "af", lambda t: sweep(700, 180, t / .4), 1.0, lambda t: env(t / .4, .06)), .6)
    dust(b, SHUT + .08, .4, 14, "ed", 1800, 3000, .05)
    done("eclipse_lock", b, .012, .80, .42)

# Inferno Energy: pressure, rupture, magma.
def inferno_chain():
    b = new(1.6)
    put(b, .03, band(.62, "ht", lambda t: sweep(700, 3400, t / .5), 2.2, lambda t: env(t / .62, .75) * (.7 + .3 * sin(TAU * 15 * t))), .7, -.7, .7)
    for i, t in enumerate(LINKS):
        t += .15; stone(b, t, 205 - 15 * i, .95, PANS[i], "st%d" % i)
        put(b, t, tone(.12, lambda q: 60 + 85 * exp(-q / .025), lambda q: min(q / .004, 1) * exp(-q / .035)), .7, PANS[i] * .3)
        put(b, t + .02, band(.22, "sp%d" % i, lambda q: 2900 - 5000 * q, 1.4, lambda q: env(q / .22, .12)), .42, PANS[i], PANS[i] * 1.3)
    crackle(b, .28, 1.0, 34, "ic", .5, 700, 2000)
    done("inferno_chain", b, .016, .74, .37)
def inferno_lock():
    BLOW = .54; b = new(2.1)
    put(b, .10, band(.44, "pr", lambda t: sweep(450, 3600, (t / .44) ** 1.4), 4.0, lambda t: (t / .44) ** 2 * (.65 + .35 * sin(TAU * 15.5 * t))), 1.1, -.3, .3)
    put(b, .10, tone(.44, lambda t: 62 + 120 * (t / .44) ** 2, lambda t: (t / .44) ** 2, ((1, 1), (2, .5), (3, .3)), 2.2, 15.5), .6)
    gate(b, BLOW, .03)
    boom(b, BLOW, 210, 48, .17, 1.45, .05); stone(b, BLOW, 150, 1.0, 0, "bl", .05)
    put(b, BLOW, band(1.0, "er", lambda t: 300 + 2900 * exp(-t / .13), .8, lambda t: min(t / .01, 1) * exp(-t / .22)), 1.6, 0)
    rng = random.Random("deb")
    for k in range(16):                                   # stones come down
        u = rng.random(); stone(b, BLOW + .16 + .75 * u, rng.uniform(260, 520), .30 * (1 - .7 * u), rng.uniform(-.9, .9), "d%d" % k, .018)
    for i in range(6):                                    # thick magma, glugging
        f = rng.uniform(95, 140); s = rng.uniform(.09, .13); t = BLOW + .30 + .15 * i + rng.uniform(-.02, .02); p = rng.uniform(-.5, .5)
        put(b, t, tone(s, lambda q, f=f, s=s: f * exp(1.15 * (q / s) ** 1.6), lambda q, s=s: env(q / s, .65), ((1, 1), (2, .55), (3, .3), (4, .12)), 1.5), .62 * (1 - i / 8), p)
        put(b, t + s * .8, band(.03, "gl%d" % i, lambda q: 900, 3, lambda q: env(q / .03, .2)), .3 * (1 - i / 8), p)
    crackle(b, BLOW + .05, 1.2, 40, "il", .4, 700, 2100)
    done("inferno_lock", b, .022, .80, .42)

if __name__ == "__main__":
    for n in ("butterfly", "phoenix", "eclipse", "inferno"):
        for part in ("chain", "lock"):
            globals()[n + "_" + part]()
            w = wave.open("%s/%s_%s.wav" % (OUT, n, part)); d = array.array("h", w.readframes(w.getnframes())); w.close(); L = d[0::2]; st = 2205
            print(n, part, [round(math.sqrt(sum(v * v for v in L[i:i + st]) / st) / 327.68) for i in range(0, len(L) - st, st)], "end", max(map(abs, L[-100:])))
