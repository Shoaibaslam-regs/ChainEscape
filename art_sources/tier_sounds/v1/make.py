"""Sounds for the tier shows (TierMoveShow), built from real recordings, all
CC0 (chain_sounds/licences.tsv) and timed to the pictures of the show.
Run:  python3 -I make.py <out folder> <folder with the recordings as wav>"""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "chain_sounds"))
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

B1 = "75-cc0-breaking-falling-hit-sfx__bfh1_"
LEAVES = "20-rustles-dry-leaves__montageAudio-20120408_143301"
SWOSH = "wind-hit-time-morph__qubodup-megaswosh1"
BOOM = "chunky-explosion__Chunky_Explosion"
FAR = "muffled-distant-explosion__NenadSimic_-_Muffled_Distant_Explosion"

def until(bus, end, c, gain, pan=0.0, pan2=None, width=.5):
    """A clip whose last moment is at [end]: for everything that swells up."""
    play(bus, end - len(c[0][0]) / RATE, c, gain, pan, pan2, width, peak=False)

def calm(name, heavy):
    """Silver, Gold: the old badge slips away, the new one sets down softly,
    the light passes over it."""
    b = new(2.9); sp = .88 if heavy else 1.06
    play(b, .42, clip(SW % 8, speed=.62 * sp, lo=180, hi=4200, fout=.1), .42, 0, .7)
    play(b, .74, clip(SWOSH, speed=1.15 * sp, lo=160, hi=5200, fout=.2), .55, -.5, .2)
    play(b, .86, clip(B1 + "wood_hit_02", speed=.62 * sp, lo=70, hi=1900, fout=.12), .75)          # it sets down
    play(b, .87, clip("80-cc0-rpg-sfx__item_stone_02", speed=.80 * sp, lo=180, hi=4200), .40, .05)
    if heavy:
        play(b, .88, clip("moving-boulder__boulder_drop", 0, .4, 1.3, 50, 1500, fout=.25), .50)
        play(b, .98, wing(0, 1.05, 120, 5200), .34, -.4); play(b, 1.02, wing(1, 1.12, 120, 5200), .34, .4)   # Gold has wings
    else:
        for i, t in enumerate((.96, 1.03, 1.11)): play(b, t, clip("80-cc0-rpg-sfx__item_stone_0%d" % (3, 4, 1)[i], speed=1.5 + .1 * i, lo=600, hi=6000), .16, (-.6, .6, 0)[i])
    c = clip(FLARE, .30, 1.35, 1.25 * sp, 900, 7500, fin=.35, fout=.45); play(b, 1.02, c, .42, -.8, .8, peak=False)   # light across it
    done(name, b, .022, .80, .52, 9000, .6)

def amethyst():
    """Violet light climbs, the badge turns, crystals push out in pairs, each
    pair a little higher than the last."""
    b = new(3.8)
    until(b, .80, clip(FLARE, .2, 1.0, 1.2, 250, 5200, back=True, fin=.3, fout=.06), .42, -.2, .1)
    until(b, .82, clip("gravity-inverter__gravity_inverter", speed=1.25, lo=60, hi=2600, fin=.25, fout=.08), .34)
    play(b, .80, clip(SWOSH, speed=1.3, lo=200, hi=5200, fout=.15), .58, -.8, .8)                  # the turn
    play(b, 1.08, clip(B1 + "wood_hit_02", speed=.60, lo=60, hi=1700, fout=.12), .62)
    for i in range(5):
        t = 1.14 + .13 * i; wide = (.45, .9, .75, .4, 0)[i]
        for side in ((-1, 1) if i < 4 else (0,)):
            d = .016 if side > 0 else 0.0; p = side * wide
            play(b, t + d, clip(B1 + "rock_breaking_0%d" % (1 + i % 3), 0, .22, 1.35 + .10 * i, 350, 6500, fout=.12), .34, p)   # stone gives way
            play(b, t + .05 + d, clip(B1 + "glass_hit_0%d" % (1 + i % 2), 0, .16, .95 + .10 * i, 700, 6000, fout=.12), .22 + .02 * i, p)
            play(b, t + .02 + d, clip(SW % (2 + i), speed=.85 + .08 * i, lo=300, hi=5000, fout=.05), .20, p * .3, p * 1.1)
    play(b, 2.06, clip(SWOSH, speed=.78, lo=120, hi=4200, fin=.12, fout=.4), .42, .5, -.5)
    play(b, 2.04, clip("80-cc0-rpg-sfx__item_stone_01", speed=.60, lo=70, hi=2600, fout=.2), .46)
    play(b, 2.00, clip(LEAVES, 2.0, 3.6, 1.7, 2200, 9000, fin=.25, fout=.6), .10, peak=False, width=1)
    done("amethyst", b, .032, .83, .62, 9500, .7)

def diamond():
    """Frost creeps and cracks; the badge bursts; a held breath; everything is
    pulled together; it lands, and ice shoots in from all sides."""
    BREAK, HIT = 1.50, 2.90; b = new(6.6)
    play(b, .30, clip(LEAVES, 0, 1.6, 1.35, 1500, 9000, fin=.6, fout=.1), .20, peak=False, width=1)
    until(b, BREAK - .02, clip(DRAIN, 0, 1.35, 1.15, 60, 5000, back=True, fin=.4, fout=.02), .50)
    rng = random.Random("frost"); t = .42; n = 0
    while t < BREAK - .08:                                                                       # cracks, faster and faster
        play(b, t, clip(B1 + "rock_breaking_0%d" % (1 + n % 3), 0, .10, 1.9 + .1 * (n % 4), 700, 8500, fout=.07), .16 + .34 * ((t - .4) / 1.1) ** 1.5, rng.uniform(-.7, .7))
        t += .17 * (1 - .68 * (t - .42) / 1.0) * rng.uniform(.8, 1.2); n += 1
    gate(b, BREAK, .035)
    play(b, BREAK + .01, clip(B1 + "glass_breaking_02", speed=.80, lo=180, hi=8500, fout=.4), .85, -.25, width=1)
    play(b, BREAK + .03, clip(B1 + "glass_breaking_05", speed=.66, lo=180, hi=7500, fout=.4), .60, .35, width=1)
    play(b, BREAK + .02, clip(FAR, 0, 1.0, 1.5, 45, 2600, fout=.6), .95)
    play(b, BREAK + .06, clip(SWOSH, speed=.9, lo=150, hi=5000, fout=.3), .55, .6, -.6)
    # it hangs in the air, then runs backwards into one point
    until(b, HIT - .05, clip(B1 + "glass_breaking_03", speed=.72, lo=250, hi=7000, back=True, fin=.3, fout=.02), .50, .7, 0, 1)
    until(b, HIT - .05, clip(BALL, .30, 1.3, 1.0, 100, 4200, back=True, fin=.3, fout=.02), .62, -.7, 0)
    until(b, HIT - .05, clip("portal-sound__porta", 0, .56, .62, 50, 5000, fin=.2, fout=.02), .42)
    gate(b, HIT, .06)
    play(b, HIT + .03, clip(BOOM, 0, 2.4, 1.15, 38, 5200, fout=1.2), 1.25, shape=lambda t: exp(-max(t - .3, 0) / .55))
    play(b, HIT + .01, clip("moving-boulder__boulder_drop", 0, .5, .85, 40, 4500, fout=.3), .95)
    play(b, HIT + .02, clip(B1 + "glass_breaking_04", speed=.62, lo=250, hi=7000, fout=.4), .46, width=1)
    play(b, HIT + .10, clip(SWOSH, speed=.62, lo=80, hi=4200, fout=.4), .62, -.5, .5)
    for i in range(16):                                                                          # crystals from the four edges
        t = HIT + .16 + .030 * i + .012 * (i % 3); p = (-.95, .9, -.5, .6, -.8, .3)[i % 6]; g = (1 - i / 22)
        play(b, t, clip(B1 + "rock_breaking_0%d" % (1 + i % 3), 0, .20, 1.05 + .07 * (i % 5), 220, 7500, fout=.12), .40 * g, p)
        if i % 2 == 0: play(b, t + .02, clip(B1 + "glass_hit_0%d" % (1 + i // 2 % 2), 0, .14, .75 + .06 * (i % 4), 500, 5500, fout=.11), .24 * g, -p)
    play(b, HIT + .55, clip(LEAVES, 3.0, 5.6, .95, 1300, 8000, fin=.3, fout=1.5), .13, peak=False, width=1)   # frost settling
    play(b, HIT + 1.1, clip(SWOSH, speed=.5, lo=90, hi=2600, fin=.2, fout=.6), .26, .6, -.4)
    done("diamond", b, .045, .86, .90, 10000, 1.0)

def legend():
    """It melts and roars; blows apart; a storm of fire winds itself up; one
    black beat of nothing; it lands, and wings of flame open and beat."""
    BREAK, HIT = 1.65, 3.21; b = new(7.2)
    play(b, .25, clip(FLARE, speed=.80, lo=150, hi=6500, fin=.1, fout=.3), .42, -.3, .3, peak=False)
    play(b, .15, clip(CRK, 0, 1.9, 1.15, 250, 9000, fin=.5, fout=.2), .40, peak=False, width=1)
    until(b, BREAK - .02, clip("moving-boulder__move_boulder", 0, .68, .58, 40, 2600, fin=.5, fout=.02), .62)
    until(b, BREAK - .01, clip(BALL, .30, 1.7, 1.05, 80, 5500, back=True, fin=.5, fout=.02), .62)
    gate(b, BREAK, .035)
    play(b, BREAK + .03, clip(BOOM, 0, 2.2, 1.45, 45, 7500, fout=.9), 1.05, shape=lambda t: exp(-max(t - .25, 0) / .35))
    play(b, BREAK + .02, clip(ROCK, 0, .5, .80, 60, 6500, fout=.25), .72)
    play(b, BREAK + .08, clip(BALL, 0, 1.5, 1.0, 70, 7500, fout=.5), .72, .4, -.4)
    c = clip("80-cc0-rpg-sfx__spell_fire_05", speed=.80, lo=90, hi=7000, fin=.2, fout=.3); play(b, 1.95, c, .50, .8, -.8, peak=False)
    t = 1.95; k = 0
    while t < 2.80:                                                                              # round and round, always quicker
        u = (t - 1.95) / .85; p = .95 if k % 2 else -.95
        play(b, t, clip(SW % (9, 7, 3)[k % 3], speed=round(.40 + .30 * u, 2), lo=70, hi=4500, fout=.08), .42 + .35 * u, p, -p)
        t += .20 - .11 * u; k += 1
    until(b, 2.86, clip(DRAIN, 0, 1.35, 1.35, 60, 6000, back=True, fin=.4, fout=.01), .62)
    until(b, 2.86, clip(FLAME, speed=.60, lo=80, hi=6000, back=True, fin=.2, fout=.01), .55)
    gate(b, HIT, .34)                                                                            # black
    play(b, HIT + .04, clip(BOOM, 0, 2.8, 1.0, 34, 6500, fout=1.4), 1.50, shape=lambda t: exp(-max(t - .35, 0) / .7))
    play(b, HIT + .01, clip("moving-boulder__boulder_drop", 0, .5, .72, 36, 4500, fout=.3), 1.05)
    play(b, HIT + .03, clip(CAVE, 0, 1.6, 1.0, 60, 5000, fout=.8), .46, width=1)
    play(b, HIT + .16, clip(BALL, 0, 1.6, .80, 60, 7500, fout=.6), .95, -.3, .3)
    play(b, HIT + .30, clip(FLAME, speed=.55, lo=60, hi=6500, fout=.3), .62)
    for i, (t, g) in enumerate(((.36, 1.15), (1.15, .80), (1.95, .50))):                         # the wings
        for p in (-.7, .7): play(b, HIT + t + (.012 if p > 0 else 0), wing(i, .52 + .04 * i, 45, 5500), g, p)
        play(b, HIT + t + .03, clip(SWOSH, speed=.60 + .04 * i, lo=70, hi=4500, fout=.35), .52 * g)
        play(b, HIT + t + .08, clip(FLAME, speed=.95, lo=120, hi=6500, fout=.2), .34 * g, (-.5, .5, 0)[i])
    play(b, HIT + .25, clip(CRK, 0, 3.4, .95, 250, 8500, fin=.15, fout=2.2), .40, peak=False, width=1)
    done("legend", b, .045, .86, .95, 10000, 1.2)

if __name__ == "__main__":
    calm("silver", False); calm("gold", True); amethyst(); diamond(); legend()
    for n in ("silver", "gold", "amethyst", "diamond", "legend"):
        w = wave.open("%s/%s.wav" % (OUT, n)); d = array.array("h", w.readframes(w.getnframes())); L = d[0::2]; st = 8820
        print(n, round(len(L) / RATE, 2), "s  dB:", [round(20 * math.log10(max(math.sqrt(sum(v * v for v in L[i:i + st]) / st) / 32768, 1e-5))) for i in range(0, len(L) - st, st)])
