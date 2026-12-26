"""Tier sounds v3: Amethyst, Diamond and Legend rebuilt to match what is seen.
Diamond and Legend shatter like glass, Amethyst grows crystals, so these use
real glass and ice recordings, kept bright (the v2 ones were rounded off at
about 5 kHz, which took the glass out of them). Every hit is timed to
TierMoveShow: Amethyst crystals grow at 1.08 + 0.13 i, Diamond breaks at 1.50
and lands at slam 2.75 + 0.2, Legend breaks at 1.65 and lands at 3.05 + 0.2.
New recordings (all CC0, see chain_sounds/licences.tsv): glass-break
(Till Behrend), ice-breakingshattering (IgnasD), 100-cc0-sfx and
100-cc0-sfx-2 (rubberduck).
Run:  python3 -I make_v3.py <out folder> <folder with the recordings as wav>"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make import *

GLASS = "glass-break__glass_breaking"
ICE = "ice-breakingshattering__LedasLuzta%s"          # "", "2", "33", "4", "5"
G1 = "100-cc0-sfx__glass_0%d"                         # 1..5
G2 = "100-cc0-sfx-2__sfx100v2_glass_0%d"              # 1..6
BRIGHT = 11500
GROW_FROM, GROW_STEP = 1.08, .13          # TierMoveShow: when each crystal starts


def tinkles(bus, t0, sec, count, gain, seed, hi_speed=1.9, lo_speed=1.25, spread=.95):
    """Small shards landing: short glass pieces, higher and quieter as they go."""
    rng = random.Random(seed)
    for n in range(count):
        u = n / max(count - 1, 1)
        t = t0 + sec * (u ** 1.6) + rng.uniform(-.02, .02)
        name = (G1 % rng.choice((1, 3))) if n % 2 else (G2 % rng.choice((4, 6, 1)))
        sp = round(lo_speed + (hi_speed - lo_speed) * rng.random(), 2)
        play(bus, t, clip(name, 0, .16, sp, 900, BRIGHT, fin=.003, fout=.08), gain * (1 - .7 * u), rng.uniform(-spread, spread))


def crackle(bus, t0, t1, gain0, gain1, seed, speed=(1.4, 2.2), spread=.8, step=(.06, .16)):
    """Ice creaking: tiny grains of a real ice crack, quicker and louder."""
    rng = random.Random(seed); t = t0; n = 0
    while t < t1:
        u = (t - t0) / (t1 - t0)
        ice = ICE % rng.choice(("", "2", "4", "5"))
        start = rng.uniform(0, .25)
        play(bus, t, clip(ice, start, start + .05, round(rng.uniform(*speed), 2), 1200, BRIGHT, fin=.002, fout=.03), gain0 + (gain1 - gain0) * u * u, rng.uniform(-spread, spread))
        t += lerp(step[1], step[0], u) * rng.uniform(.75, 1.25); n += 1


def lerp(a, b, u): return a + (b - a) * u


def shimmer(bus, t, sec, gain, seed, p0=-.8, p1=.8):
    """The light passing over: a fine sparkle that runs across."""
    rng = random.Random(seed)
    for n in range(14):
        u = n / 13
        play(bus, t + sec * u, clip(G2 % rng.choice((4, 6)), 0, .09, round(rng.uniform(2.1, 2.7), 2), 2500, BRIGHT + 2000, fin=.002, fout=.05), gain * sin(pi * min(u * 1.1, 1)), lerp(p0, p1, u))
    play(bus, t, clip(LEAVES, 2.0, 3.6, 1.6, 3000, 12000, fin=.3, fout=.5), gain * 1.2, p0, p1, peak=False, width=1)


def amethyst():
    """Violet light climbs (a rising crystal ring), the badge turns, and each
    crystal pair grows with a crisp crystalline crack, a little higher each
    time; a glint on every point; the shine runs over it."""
    b = new(3.9)
    until(b, .56, clip(G1 % 5, 0, 1.0, 1.35, 700, BRIGHT, back=True, fin=.35, fout=.02), .20, -.3, .1, 1)   # the light climbs
    until(b, .56, clip(G2 % 2, 0, .6, 1.15, 700, BRIGHT, back=True, fin=.3, fout=.02), .12, .3, -.1, 1)
    play(b, .70, clip(SW % 4, speed=1.25, lo=400, hi=6500, fin=.02, fout=.06), .20, -.6, .6)            # the coin turn
    play(b, .98, clip(SW % 6, speed=1.05, lo=350, hi=6000, fin=.03, fout=.08), .16, .5, -.2)            # it faces front
    for i in range(5):
        t = GROW_FROM + GROW_STEP * i
        wide = (.55, .95, .8, .45, 0)[i]
        for side in ((-1, 1) if i < 4 else (0,)):
            d = .012 if side > 0 else 0.0; p = side * wide
            # the crystal pushing out: a crisp ice crack, then the crystal ringing
            play(b, t + .015 + d, clip(ICE % ("2", "4", "5", "", "2")[i], 0, .09, 1.35 + .1 * i, 900, BRIGHT, fin=.002, fout=.04), .16, p)
            play(b, t + .05 + d, clip(G2 % (1, 3, 5, 2, 6)[i], 0, .35, 1.12 + .09 * i, 800, BRIGHT, fin=.003, fout=.18), .15, p)
            # the star on its point
            play(b, t + .30 + d, clip(G2 % 4, 0, .12, 2.2 + .08 * i, 2500, BRIGHT + 2000, fin=.002, fout=.06), .085, p * 1.1)
    shimmer(b, 2.08, .75, .085, "am")
    finish("amethyst", b, -15.0, .06, .85, hi=BRIGHT, lo=180, fade=.9)


def diamond():
    """Frost creaks over the badge, faster and faster; it shatters like
    glass; the shards scatter and ring; they are drawn back in; the new badge
    lands with a clear crystal hit; ice cracks in from the four edges; the
    shine runs over it."""
    B, HIT = 1.50, 2.95; b = new(6.4)
    play(b, .05, clip(LEAVES, 0, 1.7, 1.3, 1800, 9000, fin=.6, fout=.2), .22, peak=False, width=1)    # cold air
    crackle(b, .45, B - .04, .035, .17, "frost")
    # the shatter
    play(b, B, clip(GLASS, speed=1.0, lo=180, hi=BRIGHT + 2000, fin=.002, fout=.4), .62, -.15, width=1)
    play(b, B + .015, clip(ICE % "33", speed=1.0, lo=250, hi=BRIGHT + 2000, fin=.002, fout=.4), .40, .3, width=1)
    play(b, B + .01, clip(FAR, 0, .8, 1.7, 70, 900, fin=.005, fout=.4), .32)                          # a little weight under it
    tinkles(b, B + .12, .75, 16, .17, "fall")
    # the shards gather back (the same glass, backwards, rising)
    until(b, HIT - .03, clip(GLASS, speed=1.12, lo=400, hi=BRIGHT, back=True, fin=.45, fout=.01), .30, .7, 0, 1)
    until(b, HIT - .03, clip(ICE % "4", speed=1.2, lo=400, hi=BRIGHT, back=True, fin=.4, fout=.01), .22, -.7, 0, 1)
    gate(b, HIT - .02, .05)
    # the landing
    puff(b, HIT, .55, .60, 1800)
    play(b, HIT + .01, clip(G1 % 4, 0, .9, .82, 300, BRIGHT, fin=.002, fout=.5), .40, 0, width=1)
    play(b, HIT + .02, clip(G2 % 3, 0, .6, .95, 500, BRIGHT, fin=.002, fout=.35), .22, .25)
    play(b, HIT + .03, clip(FAR, 0, 1.0, 1.4, 80, 1000, fin=.02, fout=.6), .40)
    # ice cracks in from the edges (the ice crystals grow 0.2 s after the slam)
    for i in range(10):
        t = 2.75 + .22 + .034 * i + .01 * (i % 3); p = (-.95, .95, -.6, .7, -.85, .4)[i % 6]
        play(b, t, clip(ICE % ("2", "5", "4")[i % 3], 0, .22, 1.25 + .06 * (i % 4), 700, BRIGHT, fin=.002, fout=.12), .13 * (1 - i / 14), p)
    shimmer(b, 3.55, .8, .07, "di")
    play(b, 3.4, clip(LEAVES, 3.0, 5.6, 1.1, 2000, 10000, fin=.5, fout=1.5), .16, peak=False, width=1)  # frost settling
    finish("diamond", b, -13.5, .08, .9, hi=BRIGHT + 1000, lo=110, fade=1.2)


def legend():
    """It glows hot and creaks; it bursts like glass in a flash of fire; the
    burning pieces scatter; the fire winds round; one quiet beat; it lands,
    flames roar up and wings of fire open with slow beats."""
    B, HIT = 1.65, 3.25; b = new(7.2)
    play(b, .15, clip(CRK, 0, 1.9, 1.1, 400, 8000, fin=.6, fout=.3), .22, peak=False, width=1)       # it heats
    crackle(b, .55, B - .05, .03, .13, "heat", speed=(1.1, 1.6))
    until(b, B + .02, clip(BALL, .30, 1.7, 1.0, 130, 4500, back=True, fin=.6, fout=.08), .30)
    # the burst: glass breaking inside a flash of fire
    play(b, B, clip(GLASS, speed=.9, lo=160, hi=BRIGHT, fin=.002, fout=.4), .52, -.2, width=1)
    play(b, B + .02, clip(ICE % "33", speed=.85, lo=220, hi=BRIGHT, fin=.002, fout=.4), .26, .3, width=1)
    play(b, B + .04, clip(BALL, 0, 1.5, .95, 120, 5000, fin=.03, fout=.6), .48, .3, -.3)
    play(b, B + .03, clip(FLAME, speed=.85, lo=120, hi=5000, fin=.02, fout=.2), .28)
    tinkles(b, B + .14, .7, 12, .12, "embers", hi_speed=1.6, lo_speed=1.1)
    t = 1.95; k = 0
    while t < 2.80:                                                                              # the fire winds round
        u = (t - 1.95) / .85; p = .9 if k % 2 else -.9
        play(b, t, clip(SW % (9, 7, 3)[k % 3], speed=round(.40 + .16 * u, 2), lo=120, hi=3600, fin=.03, fout=.1), .22 + .12 * u, p, -p)
        t += .21 - .08 * u; k += 1
    until(b, HIT - .2, clip(FLAME, speed=.55, lo=130, hi=4000, back=True, fin=.3, fout=.05), .26)
    until(b, HIT - .03, clip(GLASS, speed=1.05, lo=400, hi=BRIGHT, back=True, fin=.4, fout=.01), .16, 0, 0, 1)
    gate(b, HIT - .02, .16)                                                                      # the quiet beat
    # the landing
    puff(b, HIT, .80, .52, 1500)
    play(b, HIT + .02, clip(FAR, 0, 1.0, 1.25, 85, 1100, fin=.02, fout=.7), .60)
    play(b, HIT + .01, clip(G1 % 4, 0, .9, .72, 300, BRIGHT, fin=.002, fout=.5), .26, 0, width=1)
    play(b, HIT + .18, clip(BALL, 0, 1.6, .80, 110, 4500, fin=.08, fout=.8), .52, -.3, .3)
    for i, (t, g) in enumerate(((.38, .72), (1.15, .48), (1.95, .30))):                          # the wings
        for p in (-.7, .7): play(b, HIT + t + (.014 if p > 0 else 0), wing(i, .58 + .04 * i, 110, 3600), g, p)
        play(b, HIT + t + .05, clip(SWOSH, speed=.58 + .04 * i, lo=120, hi=3600, fin=.08, fout=.4), .48 * g)
    play(b, HIT + .25, clip(CRK, 0, 3.4, .95, 400, 8000, fin=.4, fout=2.4), .22, peak=False, width=1)
    finish("legend", b, -12.5, .07, .95, hi=BRIGHT, lo=100, fade=1.4)


if __name__ == "__main__":
    amethyst(); diamond(); legend()
    for n in ("amethyst", "diamond", "legend"):
        w = wave.open("%s/%s.wav" % (OUT, n)); d = array.array("h", w.readframes(w.getnframes())); L = d[0::2]; st = 4410
        print(n, round(len(L) / RATE, 2), "s  rms/100ms:", [int(math.sqrt(sum(v * v for v in L[i:i + st]) / st)) for i in range(0, len(L) - st, st)])
