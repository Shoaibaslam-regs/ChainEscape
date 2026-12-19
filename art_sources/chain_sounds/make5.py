"""Break effects v5: close, soft and short. One tactile sound per link, one
signature moment per lock. Run:  python3 make5.py <folder>"""
from make4 import *

def drop(bus, t, f, sec, gain, pan, rise=1.1, soft=.3):
    """A round liquid 'blup': the pitch bends, no edge, no ring."""
    put(bus, t, tone(sec, lambda q: f * exp(rise * (q / sec) ** 1.5), lambda q: env(q / sec, soft), ((1, 1), (2, .28), (3, .08))), gain, pan)
def whoof(bus, t, sec, seed, lo, hi, up, gain, pan=0.0, pan2=None, q=.9):
    """A soft body of air that opens and closes."""
    put(bus, t, band(sec, seed, lambda s: lo + (hi - lo) * env(s / sec, up), q, lambda s: env(s / sec, up)), gain, pan, pan2)

def butterfly_chain():                       # petals flicked open, climbing
    b = new(1.2)
    for i, t in enumerate(LINKS):
        drop(b, t, 420 * 1.11 ** i, .055, .50, PANS[i], .5)
        whoof(b, t + .01, .16, "p%d" % i, 900, 2600 + 260 * i, .25, .75, PANS[i] * .4, PANS[i] * 1.2)
        wings(b, t + .08, .62, 12 + .4 * i, 1100 + 70 * i, .36, PANS[i] * .5, math.copysign(.9, PANS[i]), "v5w%d" % i, .5)
    done("butterfly_chain", b, .014, .72, .32, 5200, .35)
def butterfly_lock():                        # a cocoon opens, one long glide away
    b = new(1.6)
    drop(b, .33, 300, .10, .95, 0, 1.0); drop(b, .40, 450, .08, .5, .2, .9)
    whoof(b, .36, .75, "open", 420, 2300, .28, 1.0, -.6, .6)
    for i in range(2): wings(b, .44 + .05 * i, .95, 9.5 + 1.5 * i, 760 + 160 * i, .85, 0, (-.95, .95)[i], "v5g%d" % i, .8)
    dust(b, .42, .9, 40, "v5d", 2000, 3800, .06)
    done("butterfly_lock", b, .02, .76, .34, 5200, .4)

def phoenix_chain():                         # one warm wave of fire runs along it
    b = new(1.3)
    whoof(b, .03, .80, "wave", 200, 1500, .42, 1.5, .75, -.75, .7)
    for i, t in enumerate(LINKS):
        whoof(b, t, .13, "f%d" % i, 260, 1150, .3, .7, PANS[i]); drop(b, t, 150 - 6 * i, .10, .42, PANS[i] * .4, -.5)
    crackle(b, .16, .75, 16, "v5c", .30, 700, 1700)
    done("phoenix_chain", b, .016, .74, .33, 4600, .35)
def phoenix_lock():                          # a great bird takes off: wings only
    b = new(1.9)
    whoof(b, .18, .55, "rise", 200, 1500, .52, 1.1); boom(b, .42, 125, 60, .10, .55)
    for i, (t, s) in enumerate(((.50, .30), (.82, .27), (1.10, .24), (1.35, .21))):
        g = (1, .78, .52, .30)[i]
        put(b, t, band(s, "v5b%d" % i, lambda q, s=s: sweep(900, 260, q / s), 1.1, lambda q, s=s: env(q / s, .38)), 1.7 * g, (-.3, .3, -.2, .1)[i])
        put(b, t + .03, tone(.17, lambda q: 128 - 300 * q, lambda q: hann(q / .17), ((1, 1), (2, .35))), .75 * g)
        whoof(b, t + .10, .22, "v5f%d" % i, 900, 2300, .3, .35 * g, (.5, -.5, .4, -.2)[i])
    crackle(b, .46, .9, 14, "v5e", .25, 700, 1700)
    done("phoenix_lock", b, .028, .80, .37, 4600, .45)

def eclipse_chain():                         # weightless blips floating apart
    b = new(1.2)
    for i, t in enumerate(LINKS):
        for side in (-1, 1): drop(b, t + (.022 if side > 0 else 0), (330 - 26 * i) * (1 + .03 * side), .20, .50, PANS[i] * .3 + side * .6, -.7, .12)
    whoof(b, .05, .8, "v5s", 250, 900, .35, .4, -.7, .7)
    done("eclipse_chain", b, .035, .82, .32, 4200, .35)
def eclipse_lock():                          # a drain in space: slow pull, gulps, 'thup'
    SHUT = 1.26; b = new(1.8); x = lambda t: min(t / SHUT, 1)
    put(b, .05, tone(SHUT - .06, lambda t: 74 + 60 * x(t) ** 2.2, lambda t: min(t / .3, 1) * (.3 + .7 * x(t)) * (.8 + .2 * sin(TAU * (3 * t + 5 * t * t))), ((1, 1), (2, .45), (3, .18))), .55)
    put(b, .05, band(SHUT - .05, "v5v", lambda t: sweep(280, 1300, x(t) ** 2) * (1 + .25 * sin(TAU * (2 * t + 3 * t * t))), 1.8, lambda t: x(t) ** 1.5), .9, -.8, 0)
    for i in range(7): drop(b, .50 + .098 * i, 360 * .90 ** i, .095, .50 + .03 * i, (-.7, .6, -.5, .4, -.3, .2, 0)[i], -.95, .45)
    gate(b, SHUT, .07)
    drop(b, SHUT, 260, .07, .9, 0, -1.2, .12); boom(b, SHUT + .005, 140, 56, .10, .95)
    whoof(b, SHUT, .30, "v5a", 160, 620, .12, .6)
    done("eclipse_lock", b, .014, .80, .40, 4200, .35)

def inferno_chain():                         # glowing coals pop, each one deeper
    b = new(1.3)
    whoof(b, .03, .75, "v5h", 350, 1700, .55, .55, .6, -.6)
    for i, t in enumerate(LINKS):
        t += .15; drop(b, t, 250 * .91 ** i, .085, .90, PANS[i] * .8, -.9, .10)
        put(b, t, band(.05, "v5k%d" % i, lambda q: 1100 - 60 * i, 1.3, lambda q: env(q / .05, .10)), .60, PANS[i])
        whoof(b, t + .02, .20, "v5z%d" % i, 1200, 2700, .12, .25, PANS[i])
    crackle(b, .30, .7, 16, "v5i", .32, 700, 1600)
    done("inferno_chain", b, .016, .74, .35, 4600, .35)
def inferno_lock():                          # it swells, bursts softly, and sizzles out
    BLOW = .54; b = new(1.8)
    put(b, .08, tone(.45, lambda t: 70 + 70 * (t / .45) ** 2, lambda t: (t / .45) ** 1.8, ((1, 1), (2, .45), (3, .2))), .6)
    whoof(b, .08, .46, "v5p", 300, 1700, .92, .8)
    gate(b, BLOW, .035); boom(b, BLOW, 170, 52, .16, 1.25)
    whoof(b, BLOW, .60, "v5w", 220, 1700, .07, 1.5)
    put(b, BLOW + .06, band(1.0, "v5q", lambda t: sweep(3000, 1700, t), 1.1, lambda t: min(t / .05, 1) * exp(-t / .27) * (.8 + .2 * sin(TAU * 11 * t))), .42, -.4, .4)
    for i in range(4): drop(b, BLOW + .30 + .17 * i, (120, 142, 108, 130)[i], .12, .62 - .12 * i, (-.4, .4, -.2, .2)[i], 1.0, .6)
    done("inferno_lock", b, .02, .78, .40, 4600, .4)

for n in ("butterfly", "phoenix", "eclipse", "inferno"):
    for part in ("chain", "lock"):
        globals()[n + "_" + part]()
        w = wave.open("%s/%s_%s.wav" % (OUT, n, part)); d = array.array("h", w.readframes(w.getnframes())); w.close(); L = d[0::2]; st = 4410
        print(n, part, [round(math.sqrt(sum(v * v for v in L[i:i + st]) / st) / 327.68) for i in range(0, len(L) - st, st)])
