"""Break effects v6: magic power. Each skin is its own spell: fairy, fire
spirit, space portal, energy core. Run:  python3 make6.py <folder>"""
from make4 import *

def spell(bus, start, sec, fr, amp, gain, wide=.7, voices=5, spread=.011, bright=lambda t: 1500, res=1.4, drive=1.2):
    """Living energy: a stack of detuned saws spread over the width, through a
    low-pass that opens and closes."""
    rng = random.Random("%s%s" % (start, sec)); n = int(sec * RATE); L = [0.0] * n; R = [0.0] * n
    for v in range(voices):
        d = 1 + spread * (2 * v / (voices - 1) - 1); ph = rng.random(); p = wide * (2 * v / (voices - 1) - 1) * (1 if v % 2 else -1)
        l, r = math.cos((p + 1) * pi / 4), sin((p + 1) * pi / 4)
        for i in range(n):
            if i % 16 == 0: st = fr(i / RATE) * d / RATE
            ph = (ph + st) % 1.0; x = 2 * ph - 1
            if ph < st: q = ph / st; x -= q + q - q * q - 1          # smoothed edge: no digital buzz
            elif ph > 1 - st: q = (ph - 1) / st; x -= q * q + q + q + 1
            L[i] += x * l; R[i] += x * r
    for c, s in ((0, L), (1, R)):
        lo = bp = 0.0; o = int(start * RATE)
        for i, x in enumerate(s):
            if i % 24 == 0: f = 2 * sin(pi * min(bright(i / RATE), 7500) / RATE); a = amp(i / RATE) * gain / voices
            lo += f * bp; bp += f * (x - lo - bp / res)
            if o + i < len(bus[c]): bus[c][o + i] += math.tanh(lo * drive) * a * 1.6

def fm(sec, fr, ratio, index, amp):
    """A voice that changes colour as it moves."""
    a = b = 0.0; out = []
    for i in range(int(sec * RATE)):
        t = i / RATE; f = fr(t); a += TAU * f / RATE; b += TAU * f * ratio / RATE
        out.append(sin(a + index(t) * sin(b)) * amp(t))
    return out

def echo(bus, times, level, cut=2600):
    """Softer and softer copies that cross from side to side."""
    k = 1 - exp(-TAU * cut / RATE); src = [s[:] for s in bus]
    for n, t in enumerate(times):
        o = int(t * RATE); g = level ** (n + 1)
        for c in (0, 1):
            s = src[1 - c if n % 2 == 0 else c]; y = 0.0
            for i in range(len(s) - o): y += k * (s[i] - y); bus[c][i + o] += y * g

# Fairy magic: each link dissolves into a little upward twirl
def butterfly_chain():
    b = new(1.6)
    for i, t in enumerate(LINKS):
        f = 520 * 1.09 ** i; s = .20
        put(b, t, fm(s, lambda q, f=f: f * (1 + .55 * q / s) * (1 + .05 * sin(TAU * 19 * q)), 2, lambda q: 1.1 * (1 - q / s), lambda q: env(q / s, .25)), .42, PANS[i] * .5, PANS[i] * 1.25)
        put(b, t, band(s, "v6a%d" % i, lambda q: sweep(1500, 5200, q / s), 3, lambda q: env(q / s, .5)), .42, PANS[i] * .5, PANS[i] * 1.25)
    dust(b, .12, .9, 110, "v6b", 1900, 4800, .10, .2)
    echo(b, (.11, .22, .33), .42)
    done("butterfly_chain", b, .03, .80, .31, 5600)
def butterfly_lock():
    b = new(2.0)
    spell(b, .02, .40, lambda t: 293.7 * (1 + .5 * (t / .4) ** 2), lambda t: (t / .40) ** 2 * min((.4 - t) / .02, 1), .55, bright=lambda t: 500 + 3000 * (t / .4) ** 2)
    boom(b, .38, 230, 110, .07, .42)
    for i, m in enumerate((1, 1.5, 2)): spell(b, .38, 1.1, lambda t, m=m: 440 * m * (1 + .008 * sin(TAU * 6 * t)), lambda t: min(t / .03, 1) * exp(-t / .20), .40 / (1 + .5 * i), .95, bright=lambda t: 700 + 3300 * exp(-t / .16))
    for k in range(3):                                    # three sprites circle away
        s = .80; tw = lambda q, k=k: 620 * (1 + .18 * k) * (1 + .75 * (q / s) ** 1.3) * (1 + .09 * sin(TAU * (8 + k) * q))
        put(b, .44 + .07 * k, fm(s, tw, 1, lambda q: .8, lambda q: env(q / s, .2) * (.6 + .4 * sin(TAU * 14 * q))), .17, 0, (-1, 1, -.3)[k])
    dust(b, .38, 1.0, 150, "v6c", 2000, 5200, .11, .2); echo(b, (.13, .26, .39), .40)
    done("butterfly_lock", b, .035, .82, .34, 5600, .5)

# Fire spirit: a comet of flame that streaks past and soars
def comet(b, t0, sec, seed, f0, f1, gain, p0, p1):
    sh = lambda t: env(t / sec, .45)
    put(b, t0, band(sec, seed, lambda t: sweep(f0, f1, t / sec) * 3.2, 1.1, sh), gain, p0, p1)
    put(b, t0, band(sec, seed + "g", lambda t: sweep(f0, f1, t / sec), 5, lambda t: sh(t) * (.7 + .3 * sin(TAU * 23 * t))), gain * .8, p0, p1)
def phoenix_chain():
    b = new(1.5)
    for i, t in enumerate(LINKS): comet(b, t, .24, "v6d%d" % i, 260 * 1.1 ** i, 520 * 1.1 ** i, .75, PANS[i], -PANS[i])
    spell(b, .05, .75, lambda t: 110 * 2 ** (t / .75), lambda t: hann(t / .75) ** .8, .55, bright=lambda t: 300 + 1700 * hann(t / .75), drive=2)
    crackle(b, .12, .8, 26, "v6e", .35); echo(b, (.14, .28), .30)
    done("phoenix_chain", b, .02, .76, .33, 5200)
def phoenix_lock():
    b = new(2.2)
    spell(b, .04, .38, lambda t: 98 * (1 + (t / .38) ** 2), lambda t: (t / .38) ** 1.6, .55, bright=lambda t: 250 + 2200 * (t / .38) ** 2, drive=2)
    boom(b, .42, 170, 55, .13, .95); comet(b, .41, 1.15, "v6f", 230, 1050, 1.5, -.8, .8); comet(b, .52, 1.05, "v6g", 330, 1500, .8, .8, -.5)
    for i, m in enumerate((1, 1.5, 2.0)):                 # it rises: a swelling power chord that soars an octave
        spell(b, .44, 1.2, lambda t, m=m: 146.8 * m * 2 ** min(t / .55, 1) ** 1.6, lambda t: min(t / .18, 1) * exp(-max(t - .35, 0) / .22), .50 / (1 + .3 * i), .9, bright=lambda t: 350 + 2900 * hann(min(t / .9, 1)), drive=1.8)
    crackle(b, .44, 1.2, 40, "v6h", .32); echo(b, (.16, .32), .30)
    done("phoenix_lock", b, .03, .81, .38, 5200, .5)

# Space portal: science fiction, time itself slows down
def eclipse_chain():
    b = new(1.5)
    for i, t in enumerate(LINKS):                         # phase out: zap, bent downward
        s = .26; put(b, t, fm(s, lambda q, i=i: (1250 - 110 * i) * exp(-q / .07) + 120, .5, lambda q: 2.4 * exp(-q / .09), lambda q: min(q / .006, 1) * (1 - q / s) ** 1.6), .50, PANS[i], -PANS[i])
    spell(b, .05, .8, lambda t: 92 - 20 * t, lambda t: hann(t / .8), .5, bright=lambda t: 900 - 700 * t, res=3)
    echo(b, (.12, .24, .36), .45, 1800)
    done("eclipse_chain", b, .035, .84, .33, 4800)
def eclipse_lock():
    SHUT = 1.26; b = new(2.1); x = lambda t: min(t / SHUT, 1)
    boom(b, .10, 60, 130, .07, .35)                       # the portal opens
    for m, g in ((1, .75), (1.498, .42)):                 # its engine: the wobble speeds up as it feeds
        wob = lambda t: .5 + .5 * sin(TAU * (2.5 * t + 5.2 * t * t))
        spell(b, .08, SHUT - .08, lambda t, m=m: 55 * m * (1 + .9 * x(t) ** 2), lambda t: min(t / .2, 1) * (.35 + .65 * x(t)), g, .9, bright=lambda t: 180 + (500 + 2600 * x(t)) * wob(t), res=3.2, drive=2.2)
    for i in range(7):                                    # every link: a zip into the hole
        s = .17; put(b, .46 + .092 * i, fm(s, lambda q, i=i: sweep(1500 - 90 * i, 150, (q / s) ** .7), 1, lambda q: 1.6 * q / s, lambda q: env(q / s, .5)), .34, (-.9, .9, -.7, .7, -.5, .4, -.2)[i], 0)
    gate(b, SHUT, .08)
    boom(b, SHUT, 260, 45, .17, 1.35, .04)
    spell(b, SHUT, .62, lambda t: 165 * exp(-t / .28) + 30, lambda t: min(t / .01, 1) * exp(-t / .14), .9, .9, bright=lambda t: 2600 * exp(-t / .10) + 150, drive=2)  # power down
    done("eclipse_lock", b, .022, .84, .42, 4800, .45)

# Energy core: it charges, overloads and blasts
def inferno_chain():
    b = new(1.5)
    spell(b, .03, .52, lambda t: 82 * (1 + 1.3 * t / .52), lambda t: env(t / .52, .8), .55, bright=lambda t: 300 + 2400 * (t / .52), drive=2.4)
    for i, t in enumerate(LINKS):                         # fuses blow, one after another
        t += .15; s = .16; put(b, t, fm(s, lambda q, i=i: (420 - 34 * i) * exp(-q / .05) + 62, .5, lambda q: 3.2 * exp(-q / .03), lambda q: min(q / .003, 1) * exp(-q / .042)), .95, PANS[i] * .9)
        put(b, t, band(.09, "v6i%d" % i, lambda q: sweep(3800, 900, q / .09), 1.3, lambda q: env(q / .09, .06)), .6, PANS[i])
    crackle(b, .25, .7, 34, "v6j", .40, 1100, 3000); echo(b, (.10, .20), .25)
    done("inferno_chain", b, .014, .74, .36, 5400)
def inferno_lock():
    BLOW = .54; b = new(2.1)
    for m, g in ((1, .7), (2, .4)): spell(b, .06, .45, lambda t, m=m: 73 * m * 2 ** (1.6 * (t / .45) ** 1.5), lambda t: (t / .45) ** 1.5 * (.75 + .25 * sin(TAU * (12 * t + 30 * t * t))), g, .8, bright=lambda t: 250 + 4200 * (t / .45) ** 2, res=2.4, drive=2.2)
    gate(b, BLOW, .05)
    boom(b, BLOW, 300, 46, .19, 1.5, .04)
    spell(b, BLOW, .8, lambda t: 73 * (1 + 1.2 * exp(-t / .06)), lambda t: min(t / .005, 1) * exp(-t / .17), 1.1, .95, bright=lambda t: 200 + 4200 * exp(-t / .12), drive=2.6)
    put(b, BLOW, band(.9, "v6k", lambda t: 350 + 3800 * exp(-t / .10), .8, lambda t: min(t / .006, 1) * exp(-t / .16)), 1.2)
    put(b, BLOW + .05, band(.9, "v6l", lambda t: sweep(900, 3200, t / .9), 2.0, lambda t: env(t / .9, .2) * (.6 + .4 * sin(TAU * 17 * t))), .45, -.9, .9)   # the shock wave leaves
    crackle(b, BLOW + .04, 1.1, 50, "v6m", .38, 900, 2800); echo(b, (.17, .34), .28, 1800)
    done("inferno_lock", b, .024, .80, .42, 5400, .5)

for n in ("butterfly", "phoenix", "eclipse", "inferno"):
    for part in ("chain", "lock"):
        globals()[n + "_" + part]()
        w = wave.open("%s/%s_%s.wav" % (OUT, n, part)); d = array.array("h", w.readframes(w.getnframes())); w.close(); L = d[0::2]; st = 4410
        print(n, part, [round(math.sqrt(sum(v * v for v in L[i:i + st]) / st) / 327.68) for i in range(0, len(L) - st, st)], "zcr", [round(sum((L[j] < 0) != (L[j + 1] < 0) for j in range(i, i + st - 1)) / .2) for i in range(0, len(L) - st, st)][:14])
