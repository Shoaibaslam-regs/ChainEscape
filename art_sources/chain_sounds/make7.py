"""Break effects v7: built from real recordings (all CC0, see licences.tsv).
Run:  python3 -I make7.py <out folder> <folder with the converted wavs>"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make4 import *
SRC = sys.argv[2]; _raw = {}; _cut = {}

def raw(name):
    if name not in _raw:
        w = wave.open("%s/%s.wav" % (SRC, name)); d = array.array("h", w.readframes(w.getnframes()))
        _raw[name] = ([v / 32768 for v in d[0::2]], [v / 32768 for v in d[1::2]])
    return _raw[name]

def clip(name, a=0.0, b=99.0, speed=1.0, lo=0, hi=0, back=False, fin=.004, fout=.05):
    """A piece of a recording: cut, re-pitched, filtered, levelled."""
    key = (name, a, b, speed, lo, hi, back, fin, fout)
    if key in _cut: return _cut[key]
    out = []
    for s in raw(name):
        s = s[int(a * RATE):int(b * RATE)]
        if back: s = s[::-1]
        n = int((len(s) - 2) / speed); r = []
        for i in range(n):
            x = i * speed; j = int(x); r.append(s[j] + (s[j + 1] - s[j]) * (x - j))
        if hi:
            k = 1 - exp(-TAU * hi / RATE); p = q = 0.0
            for i, v in enumerate(r): p += k * (v - p); q += k * (p - q); r[i] = q
        if lo:
            k = 1 - exp(-TAU * lo / RATE); p = q = 0.0
            for i, v in enumerate(r): p += k * (v - p); v -= p; q += k * (v - q); r[i] = v - q
        for i in range(min(n, int(fin * RATE))): r[i] *= i / (fin * RATE)
        m = min(n, int(fout * RATE))
        for i in range(m): r[n - 1 - i] *= (i / m) ** 1.3
        out.append(r)
    st = 441; e = [sum(v * v for v in out[0][i:i + st]) + sum(v * v for v in out[1][i:i + st]) for i in range(0, max(len(out[0]) - st, 1), st // 2)]
    top = max(e); g = .30 / max(math.sqrt(top / (2 * st)), 1e-6); at = (e.index(top) * (st // 2) + st // 2) / RATE
    _cut[key] = ([[v * g for v in s] for s in out], at)
    return _cut[key]

def play(bus, t, c, gain, pan=0.0, pan2=None, width=.5, peak=True, shape=None):
    """Plays a clip with its loudest moment at [t] (or its start, peak=False)."""
    (L, R), at = c; start = t - at if peak else t; first = int(start * RATE); n = len(L)
    for i in range(max(0, -first), min(n, len(bus[0]) - first)):
        if i % 64 == 0 or i == max(0, -first):
            p = pan if pan2 is None else pan + (pan2 - pan) * i / n; l, r = math.cos((p + 1) * pi / 4), sin((p + 1) * pi / 4); h = gain * (shape(i / RATE) if shape else 1)
        m = (L[i] + R[i]) * .5; d = (L[i] - R[i]) * .5 * width
        bus[0][first + i] += (m * l * 1.41 + d) * h; bus[1][first + i] += (m * r * 1.41 - d) * h

FLIP = "10-book-page-flips__book_flip.%d"; SW = "swishes-sound-pack__swish-%d"; WF = "large-wings-flap__wings_flap_large"; DF = "dragon-flap-0__dragonflap"
FLAME = "catching-fire__flame"; BALL = "fireball-1__105016__julien-matthey__jm-fx-fireball-01"; CRK = "fire-crackling__fire-1"; FLARE = "flare-ignition__ignition"
ROCK = "breaking-rock__rock_break"; CAVE = "cave-in__cave_in_-_starninjas"; BUB = "40-cc0-water-splash-slime-sfx__bubble_0%d"; DRAIN = "energy-drain__qubodup-PowerDrain"
flaps = [(0, .62), (.95, 1.55), (2.0, 2.6)]
def wing(k, speed, lo=0, hi=0): a, b = flaps[k % 3]; return clip(WF, a, b, speed, lo, hi, fout=.12)

def flits(bus, t, sec, rate, speed, gain, p0, p1, seed):
    """A small wing beating: a real wing flap, sped up, beat after beat."""
    rng = random.Random(seed); x = 0.0; n = 0
    while x < sec:
        u = x / sec
        play(bus, t + x, wing(n, round(speed * rng.choice((.94, 1, 1.06)), 2), 500, 7000), gain * min(u / .1 + .4, 1) * (1 - u) ** 1.2 * (1 if n % 2 == 0 else .6), p0 + (p1 - p0) * u)
        x += 1 / rate * rng.uniform(.9, 1.1) * (1 + .3 * u); n += 1

def butterfly_chain():
    b = new(1.6)
    for i, t in enumerate(LINKS):
        play(b, t + .02, clip(FLIP % (5, 3, 6, 9, 4, 7)[i], speed=1.45 + .08 * i, lo=350, hi=8000), .80, PANS[i])
        flits(b, t + .09, .80, 13 + .7 * i, 2.5 + .12 * i, .34, PANS[i] * .4, math.copysign(.95, PANS[i]), "c%d" % i)
    play(b, .20, clip("20-rustles-dry-leaves__montageAudio-20120408_143301", 0, 1.4, 1.2, 900, 8000, fin=.15, fout=.7), .18)
    done("butterfly_chain", b, .012, .72, .34, 11000)
def butterfly_lock():
    b = new(1.9)
    play(b, .25, clip("80-cc0-rpg-sfx__lock_02", speed=1.15, lo=250, hi=6000), .50, -.05)
    play(b, .37, clip("bubbles-pop__pop", speed=.75, hi=5000), .55)
    play(b, .42, clip("wind-hit-time-morph__qubodup-megaswosh1", speed=.95, lo=160, hi=6000, fout=.2), .70, -.4, .4)
    for i in range(3): play(b, .44 + .035 * i, clip(FLIP % (2, 8, 10)[i], speed=1.1 + .1 * i, lo=300, hi=8000), .65, (-.6, .6, 0)[i])
    for i in range(3): flits(b, .50 + .05 * i, 1.05, 9.5 + i, 1.75 + .2 * i, .62, 0, (-.95, .95, .2)[i], "l%d" % i)
    done("butterfly_lock", b, .018, .76, .37, 11000, .5)

def phoenix_chain():
    b = new(1.7)
    for i, t in enumerate(LINKS):
        play(b, t + .07, clip(FLAME, speed=1.7 + .09 * i, lo=110, hi=8000, fout=.12), .75, PANS[i])
        play(b, t + .04, clip(FLARE, .35, 1.1, 1.5 + .1 * i, 500, 7500, fout=.2), .28, -PANS[i])
    play(b, .40, clip("80-cc0-rpg-sfx__spell_fire_05", speed=.95, lo=120, hi=8000, fin=.1, fout=.4), .80, -.5, .5)
    play(b, .10, clip(CRK, .1, 1.6, 1.0, 400, 9000, fin=.1, fout=.8), .45, peak=False, width=1)
    done("phoenix_chain", b, .015, .74, .35, 10000)
def phoenix_lock():
    b = new(2.2)
    play(b, .36, clip(FLARE, speed=1.0, lo=300, hi=7000), .40)
    play(b, .50, clip(BALL, 0, 1.5, 1.12, 60, 8000, fout=.6), 1.15, -.15, .15)
    play(b, .44, clip(FLAME, speed=.9, lo=70, hi=6000, fout=.2), .55)
    for i, t in enumerate((.64, .92, 1.18, 1.42)):           # the firebird climbs on real wings
        g = (1.15, .92, .65, .38)[i]
        play(b, t, wing(i, .74 + .05 * i, 80, 6500), g, (-.4, .4, -.25, .15)[i])
        play(b, t + .01, clip(SW % (9, 7, 3, 8)[i], speed=.42 + .03 * i, lo=70, hi=4000, fout=.1), .55 * g, (.4, -.4, .25, -.1)[i])
    play(b, .48, clip(CRK, 1.2, 3.0, 1.1, 400, 9000, fin=.05, fout=1.1), .45, peak=False, width=1)
    done("phoenix_lock", b, .028, .80, .40, 10000, .5)

def eclipse_chain():
    b = new(1.5)
    for i, t in enumerate(LINKS):
        play(b, t, clip("80-cc0-rpg-sfx__item_stone_0%d" % (2, 4, 3, 2, 4, 3)[i], speed=.62 + .03 * i, lo=120, hi=4500), .42, PANS[i])
        play(b, t + .09, clip(SW % (7, 9, 3, 8, 4, 6)[i], speed=.50 - .02 * i, lo=70, hi=3500, fout=.08), .60, PANS[i] * .3, PANS[i] * 1.3)
    play(b, .42, clip("gravity-inverter__gravity_inverter", speed=1.0, lo=50, hi=3500, fout=.4), .55)
    done("eclipse_chain", b, .035, .84, .34, 7500)
def eclipse_lock():
    SHUT = 1.26; b = new(2.1); pull = lambda o: (lambda t: min((t + o) / SHUT, 1) ** 1.1)
    c = clip(DRAIN, 0, 1.35, 1.12, 50, 6000, back=True, fin=.3, fout=.01); play(b, SHUT - len(c[0][0]) / RATE, c, .95, -.6, 0, peak=False)          # power drain, backwards: it fills
    c = clip(BALL, .38, 1.6, 1.0, 120, 4500, back=True, fin=.2, fout=.01); play(b, SHUT - len(c[0][0]) / RATE, c, .70, .7, 0, peak=False)             # a blast, backwards: it is inhaled
    c = clip("portal-sound__porta", 0, .56, .50, 50, 5000, fin=.1, fout=.02); play(b, SHUT - len(c[0][0]) / RATE, c, .65, peak=False)
    for i in range(7):                                        # each link gulped
        play(b, .52 + .095 * i, clip(BUB % (1 + i % 3), 0, .30, .80 - .045 * i, 90, 3200, fout=.06), .48 + .03 * i, (-.7, .7, -.5, .5, -.3, .3, 0)[i], 0)
        play(b, .50 + .095 * i, clip(SW % (2 + i), speed=.85 - .05 * i, lo=150, hi=4500, back=True, fout=.02), .30, (.9, -.9, .7, -.7, .5, -.5, 0)[i], 0)
    gate(b, SHUT, .06)
    play(b, SHUT + .02, clip("muffled-distant-explosion__NenadSimic_-_Muffled_Distant_Explosion", 0, 1.0, 1.35, 45, 3000, fout=.6), 1.25)
    play(b, SHUT + .01, clip("75-cc0-breaking-falling-hit-sfx__bfh1_wood_hit_02", speed=.55, lo=60, hi=1800, fout=.1), .65)
    done("eclipse_lock", b, .02, .83, .44, 8000, .5)

def inferno_chain():
    b = new(1.6)
    play(b, .34, clip(FLARE, speed=1.35, lo=400, hi=7500), .42, -.6, .6)
    for i, t in enumerate(LINKS):
        t += .15
        play(b, t, clip(ROCK, 0, .22, 1.12 - .06 * i, 60, 7000, fout=.12), .85, PANS[i])
        play(b, t + .01, clip("75-cc0-breaking-falling-hit-sfx__bfh1_rock_breaking_0%d" % (1 + i % 3), speed=.80, lo=200, hi=8000), .40, -PANS[i])
        play(b, t + .05, clip("80-cc0-rpg-sfx__spell_fire_06", 0, .6, 1.9, 300, 8000, fout=.15), .34, PANS[i])
    play(b, .25, clip(CRK, .5, 1.9, 1.15, 400, 9000, fin=.05, fout=.8), .42, peak=False, width=1)
    done("inferno_chain", b, .014, .74, .38, 10000)
def inferno_lock():
    BLOW = .54; b = new(2.2)
    c = clip("moving-boulder__move_boulder", .15, .68, 1.12, 55, 4500, fin=.2, fout=.02); play(b, BLOW - .03 - len(c[0][0]) / RATE, c, .75, peak=False)
    play(b, .50, clip(FLARE, 0, .85, 1.25, 350, 7500, fout=.03), .45)
    gate(b, BLOW, .03)
    play(b, BLOW + .03, clip("chunky-explosion__Chunky_Explosion", 0, 2.4, 1.45, 45, 7500, fout=.9), 1.35, shape=lambda t: exp(-max(t - .25, 0) / .35))
    play(b, BLOW, clip("moving-boulder__boulder_drop", 0, .5, 1.1, 55, 6000, fout=.3), .80)
    play(b, BLOW + .07, clip(BALL, .2, 1.5, 1.3, 120, 8000, fout=.6), .60, .4, -.4)
    play(b, BLOW + .45, clip(CAVE, 1.6, 3.2, 1.25, 180, 7500, fin=.1, fout=.9), .40, width=1)
    for i in range(6): play(b, BLOW + .42 + .16 * i, clip(BUB % (1 + i % 3), 0, .45, .48 + .05 * (i % 3), 70, 2600, fout=.1), .62 * (1 - i / 8), (-.5, .5, -.2, .4, -.4, 0)[i])   # lava glugs
    play(b, BLOW + .1, clip(CRK, 0, 1.9, 1.1, 400, 9000, fin=.05, fout=1.2), .40, peak=False, width=1)
    done("inferno_lock", b, .02, .80, .44, 10000, .5)

for n in ("butterfly", "phoenix", "eclipse", "inferno"):
    for part in ("chain", "lock"):
        globals()[n + "_" + part]()
        w = wave.open("%s/%s_%s.wav" % (OUT, n, part)); d = array.array("h", w.readframes(w.getnframes())); w.close(); L = d[0::2]; st = 4410
        print(n, part, [round(math.sqrt(sum(v * v for v in L[i:i + st]) / st) / 327.68) for i in range(0, len(L) - st, st)], "z", [round(sum((L[j] < 0) != (L[j + 1] < 0) for j in range(i, i + st - 1)) / .2) for i in range(0, len(L) - st, st)][:14])
