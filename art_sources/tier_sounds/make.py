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

def finish(name, bus, level, wet=.05, size=.85, hi=5200, lo=110, fade=.8):
    """Soft: no drive, little bass, rounded top, and levelled by its loudest
    50 ms (the chains in the game are at -24 and -21 dB)."""
    k = 1 - exp(-TAU * hi / RATE); kl = 1 - exp(-TAU * lo / RATE); res = []
    for side in hall(bus, wet, size):
        a = b = l = m = 0.0; o = []
        for v in side:
            a += k * (v - a); b += k * (a - b); l += kl * (b - l); h = b - l; m += kl * (h - m); o.append(h - m)
        res.append(o)
    st = 2205; n = len(res[0])
    top = max(math.sqrt(sum(v * v for s in res for v in s[i:i + st]) / (2 * st)) for i in range(0, n - st, st // 2))
    g = 10 ** (level / 20) / top; d = array.array("h")
    for i in range(n):
        e = min(1, i / 400) * min(1, (n - i) / (fade * RATE)) ** 1.5 * g * 32767
        for s in res: d.append(int(max(-32000, min(32000, s[i] * e))))
    with wave.open("%s/%s.wav" % (OUT, name), "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(d.tobytes())

def puff(bus, t, gain, speed=.7, hi=1500, pan=0.0):
    """The landing: a muffled, cushioned touch instead of a blow."""
    play(bus, t, clip(B1 + "wood_hit_02", speed=speed, lo=90, hi=hi, fin=.012, fout=.14), gain, pan)
    play(bus, t + .03, clip(SWOSH, speed=1.05, lo=200, hi=3200, fin=.05, fout=.3), gain * .55, -pan)

def calm(name, heavy):
    """Silver, Gold: the old badge slips away, the new one sets down softly,
    the light passes over it."""
    b = new(2.9); sp = .90 if heavy else 1.06
    play(b, .42, clip(SW % 8, speed=.60 * sp, lo=220, hi=3200, fin=.03, fout=.12), .26, 0, .6)
    play(b, .74, clip(SWOSH, speed=1.05 * sp, lo=200, hi=3800, fin=.06, fout=.25), .46, -.5, .3)
    puff(b, .88, .40, .72 * sp)
    if heavy:
        play(b, 1.00, wing(0, 1.10, 200, 3800), .22, -.5); play(b, 1.05, wing(1, 1.16, 200, 3800), .22, .5)   # Gold has wings
    c = clip(LEAVES, 2.0, 3.6, 1.5 * sp, 1800, 8000, fin=.4, fout=.5); play(b, .98, c, .34, -.7, .7, peak=False, width=1)   # light across it
    finish(name, b, -26 if heavy else -27)

def amethyst():
    """Violet light climbs, the badge turns, crystals push out in pairs, each
    pair a little higher than the last."""
    b = new(3.8)
    until(b, .80, clip(FLARE, .2, 1.0, 1.1, 350, 3600, back=True, fin=.45, fout=.1), .24, -.2, .1)
    play(b, .80, clip(SWOSH, speed=1.2, lo=220, hi=3800, fin=.06, fout=.2), .46, -.8, .8)         # the turn
    puff(b, 1.09, .26)
    for i in range(5):
        t = 1.16 + .13 * i; wide = (.45, .9, .75, .4, 0)[i]
        for side in ((-1, 1) if i < 4 else (0,)):
            d = .018 if side > 0 else 0.0; p = side * wide
            play(b, t + d, clip("80-cc0-rpg-sfx__item_stone_0%d" % (2, 4, 3, 2, 4)[i], speed=1.25 + .13 * i, lo=350, hi=4200, fin=.006, fout=.08), .17, p)
            play(b, t + .05 + d, clip(B1 + "glass_hit_0%d" % (1 + i % 2), 0, .12, .95 + .09 * i, 700, 4200, fin=.008, fout=.09), .10, p)
            play(b, t + .02 + d, clip(SW % (2 + i), speed=.75 + .07 * i, lo=350, hi=4000, fin=.02, fout=.08), .16, p * .3, p * 1.1)
    play(b, 2.06, clip(SWOSH, speed=.72, lo=160, hi=3200, fin=.2, fout=.5), .36, .5, -.5)
    play(b, 1.95, clip(LEAVES, 2.0, 3.6, 1.5, 1800, 8000, fin=.4, fout=.7), .24, peak=False, width=1)
    finish("amethyst", b, -25.5)

def diamond():
    """Frost creeps; the badge comes apart like thin ice; a held breath; it is
    gathered up and set down, and frost runs in from all sides."""
    BREAK, HIT = 1.50, 2.90; b = new(6.6)
    play(b, .25, clip(LEAVES, 0, 1.7, 1.25, 1400, 7500, fin=.7, fout=.15), .36, peak=False, width=1)
    rng = random.Random("frost"); t = .50; n = 0
    while t < BREAK - .08:                                                                       # small cracks, quicker and quicker
        play(b, t, clip(B1 + "rock_breaking_0%d" % (1 + n % 3), 0, .08, 1.9 + .1 * (n % 4), 800, 5500, fin=.006, fout=.06), .07 + .10 * ((t - .4) / 1.1), rng.uniform(-.7, .7))
        t += .19 * (1 - .55 * (t - .5)) * rng.uniform(.8, 1.2); n += 1
    play(b, BREAK + .01, clip(B1 + "glass_breaking_02", speed=.78, lo=350, hi=4600, fin=.008, fout=.35), .34, -.3, width=1)
    play(b, BREAK + .04, clip(B1 + "glass_breaking_05", speed=.70, lo=350, hi=4200, fin=.01, fout=.35), .24, .35, width=1)
    play(b, BREAK + .10, clip(SWOSH, speed=.8, lo=160, hi=3600, fin=.06, fout=.4), .48, .6, -.6)
    until(b, HIT - .04, clip(BALL, .30, 1.3, .9, 160, 2800, back=True, fin=.5, fout=.06), .30, -.6, 0)   # gathered up
    until(b, HIT - .04, clip(B1 + "glass_breaking_03", speed=.72, lo=500, hi=4200, back=True, fin=.4, fout=.06), .15, .6, 0, 1)
    puff(b, HIT + .04, .72, .58, 1300)
    play(b, HIT + .05, clip(FAR, 0, 1.0, 1.5, 90, 1100, fin=.02, fout=.6), .50)
    play(b, HIT + .16, clip(SWOSH, speed=.60, lo=120, hi=3400, fin=.1, fout=.5), .50, -.5, .5)
    for i in range(12):                                                                          # frost from the four edges
        t = HIT + .18 + .042 * i + .012 * (i % 3); p = (-.95, .9, -.5, .6, -.8, .3)[i % 6]; g = 1 - i / 15
        play(b, t, clip(B1 + "rock_breaking_0%d" % (1 + i % 3), 0, .14, 1.35 + .08 * (i % 5), 500, 5000, fin=.006, fout=.1), .15 * g, p)
        if i % 3 == 0: play(b, t + .02, clip(B1 + "glass_hit_0%d" % (1 + i // 3 % 2), 0, .12, .80 + .06 * (i % 4), 600, 3800, fin=.008, fout=.1), .09 * g, -p)
    play(b, HIT + .50, clip(LEAVES, 3.0, 5.6, .95, 1300, 7000, fin=.5, fout=1.7), .26, peak=False, width=1)   # frost settling
    finish("diamond", b, -23, .07, .9, fade=1.2)

def legend():
    """It warms and melts; a soft burst of flame; the fire winds round; one
    quiet beat; it sets down, and wings of flame open with slow beats."""
    BREAK, HIT = 1.65, 3.21; b = new(7.2)
    play(b, .15, clip(CRK, 0, 1.9, 1.1, 400, 6500, fin=.6, fout=.3), .24, peak=False, width=1)
    until(b, BREAK + .02, clip(BALL, .30, 1.7, 1.0, 130, 3200, back=True, fin=.6, fout=.08), .34)
    play(b, BREAK + .06, clip(BALL, 0, 1.5, .95, 120, 3600, fin=.05, fout=.6), .52, .3, -.3)
    play(b, BREAK + .04, clip(FLAME, speed=.85, lo=120, hi=3600, fin=.02, fout=.2), .30)
    t = 1.95; k = 0
    while t < 2.72:                                                                              # round and round, a little quicker
        u = (t - 1.95) / .8; p = .9 if k % 2 else -.9
        play(b, t, clip(SW % (9, 7, 3)[k % 3], speed=round(.40 + .16 * u, 2), lo=120, hi=3000, fin=.03, fout=.1), .24 + .12 * u, p, -p)
        t += .21 - .08 * u; k += 1
    until(b, 2.90, clip(FLAME, speed=.55, lo=130, hi=3400, back=True, fin=.3, fout=.05), .28)
    gate(b, HIT - .02, .26)                                                                      # the quiet beat
    puff(b, HIT + .04, .85, .52, 1200)
    play(b, HIT + .06, clip(FAR, 0, 1.0, 1.25, 85, 1000, fin=.02, fout=.7), .62)
    play(b, HIT + .20, clip(BALL, 0, 1.6, .80, 110, 3600, fin=.08, fout=.8), .56, -.3, .3)
    for i, (t, g) in enumerate(((.38, .74), (1.15, .50), (1.95, .30))):                          # the wings
        for p in (-.7, .7): play(b, HIT + t + (.014 if p > 0 else 0), wing(i, .58 + .04 * i, 110, 3200), g, p)
        play(b, HIT + t + .05, clip(SWOSH, speed=.58 + .04 * i, lo=120, hi=3200, fin=.08, fout=.4), .50 * g)
    play(b, HIT + .25, clip(CRK, 0, 3.4, .95, 400, 6500, fin=.4, fout=2.4), .24, peak=False, width=1)
    finish("legend", b, -22, .07, .95, fade=1.4)

if __name__ == "__main__":
    calm("silver", False); calm("gold", True); amethyst(); diamond(); legend()
    for n in ("silver", "gold", "amethyst", "diamond", "legend"):
        w = wave.open("%s/%s.wav" % (OUT, n)); d = array.array("h", w.readframes(w.getnframes())); L = d[0::2]; st = 8820
        print(n, round(len(L) / RATE, 2), "s  dB:", [round(20 * math.log10(max(math.sqrt(sum(v * v for v in L[i:i + st]) / st) / 32768, 1e-5))) for i in range(0, len(L) - st, st)])
