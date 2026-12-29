"""Coin and diamond sounds (2026-12-29 demos). Soft and light, stereo.
Pure Python: python3 make.py OUT_DIR

Sounds (the game plays them; pitch rises coin by coin):
  coin_land.wav    a coin lands in the counter: a small bright clink
  gem_land.wav     a diamond lands: a glassy twinkle
  coin_tick.wav    the level card's coins counting up: a tiny tick
  coin_spend.wav   coins spent (one more move): three clinks stepping down
                   and a soft slide away
  collect.wav      the daily gift collected: an airy lift before the coins
  notice.wav       not enough coins / a short message: a soft muted knock
Demos (demo_*.wav) put them in their moments, timed like the game.
"""
import math, random, struct, sys, wave
from pathlib import Path

RATE = 48000


def silence(sec):
    return [0.0] * int(sec * RATE)


def bus(sec):
    return silence(sec), silence(sec)


def put(b, start, sig, gain=1.0, pan=0.0):
    left, right = b
    s = int(start * RATE)
    gl = gain * math.cos((pan + 1) * math.pi / 4)
    gr = gain * math.sin((pan + 1) * math.pi / 4)
    for i, v in enumerate(sig):
        if 0 <= s + i < len(left):
            left[s + i] += v * gl
            right[s + i] += v * gr


def put_stereo(b, start, st, gain=1.0):
    left, right = b
    s = int(start * RATE)
    for i in range(len(st[0])):
        if 0 <= s + i < len(left):
            left[s + i] += st[0][i] * gain
            right[s + i] += st[1][i] * gain


def noise(sec, seed, low, high, decay, attack=0.001):
    rnd = random.Random(seed)
    a1 = 1 - math.exp(-2 * math.pi * high / RATE)
    a2 = 1 - math.exp(-2 * math.pi * low / RATE)
    l1 = l2 = 0.0
    out = []
    for i in range(int(sec * RATE)):
        t = i / RATE
        x = rnd.uniform(-1, 1)
        l1 += a1 * (x - l1)
        l2 += a2 * (x - l2)
        out.append((l1 - l2) * min(t / attack, 1.0) * math.exp(-t / decay))
    return out


def partials(sec, parts, attack=0.0015, pitch=1.0):
    """[(freq, amp, decay)] summed, a soft attack."""
    out = []
    for i in range(int(sec * RATE)):
        t = i / RATE
        v = 0.0
        for f, a, d in parts:
            v += a * math.sin(2 * math.pi * f * pitch * t) * math.exp(-t / d)
        out.append(v * min(t / attack, 1.0))
    return out


def add(a, b, gb=1.0):
    n = max(len(a), len(b))
    return [(a[i] if i < len(a) else 0) + gb * (b[i] if i < len(b) else 0) for i in range(n)]


def clink(pitch=1.0, seed=1):
    # A small coin: inharmonic bright partials, short, plus a tiny tick.
    body = partials(0.22, [(2350, 0.55, 0.045), (3720, 0.35, 0.03), (5480, 0.18, 0.02), (1280, 0.18, 0.06)], pitch=pitch)
    return add(body, noise(0.03, seed, 2500, 9000, 0.004), 0.35)


def twinkle(pitch=1.0, seed=2):
    # A diamond: high glassy partials ringing a little longer, slightly
    # detuned between the ears (a soft shimmer).
    l = partials(0.45, [(3100, 0.4, 0.09), (4650, 0.3, 0.07), (6950, 0.16, 0.05), (2070, 0.12, 0.12)], attack=0.003, pitch=pitch)
    r = partials(0.45, [(3112, 0.4, 0.09), (4668, 0.3, 0.07), (6975, 0.16, 0.05), (2078, 0.12, 0.12)], attack=0.003, pitch=pitch)
    n = noise(0.05, seed, 5000, 12000, 0.008)
    return add(l, n, 0.2), add(r, n, 0.2)


def tick(pitch=1.0, seed=3):
    return add(partials(0.06, [(2900, 0.5, 0.012), (4400, 0.25, 0.008)], attack=0.001, pitch=pitch), noise(0.02, seed, 3000, 9000, 0.003), 0.25)


def spend():
    b = bus(0.8)
    for k, (p, pan) in enumerate([(1.12, -0.25), (1.0, 0.0), (0.89, 0.25)]):
        put(b, 0.0 + k * 0.075, clink(p, 10 + k), 0.8, pan)
    # A soft slide away: filtered air falling.
    slide = noise(0.45, 20, 600, 3200, 0.16, attack=0.05)
    put(b, 0.16, slide, 0.35, 0.4)
    return b


def collect():
    # An airy lift: rising band of air and a soft high glint at the top.
    rnd = random.Random(30)
    out = []
    lp = bp = 0.0
    for i in range(int(0.5 * RATE)):
        t = i / RATE
        hi = 800 + 4200 * (t / 0.5)
        a1 = 1 - math.exp(-2 * math.pi * hi / RATE)
        a2 = 1 - math.exp(-2 * math.pi * (hi * 0.35) / RATE)
        x = rnd.uniform(-1, 1)
        lp += a1 * (x - lp)
        bp += a2 * (x - bp)
        env = math.sin(math.pi * min(t / 0.5, 1.0)) ** 1.5
        out.append((lp - bp) * env)
    b = bus(0.75)
    put(b, 0.0, out, 0.55, -0.3)
    put(b, 0.04, out, 0.45, 0.3)
    put_stereo(b, 0.38, twinkle(1.2, 31), 0.35)
    return b


def notice():
    # A soft muted knock, two light taps going down (not a buzzer).
    b = bus(0.35)
    for k, (f, start) in enumerate([(620, 0.0), (470, 0.09)]):
        knock = partials(0.18, [(f, 0.6, 0.035), (f * 2.7, 0.15, 0.015)], attack=0.002)
        put(b, start, add(knock, noise(0.03, 40 + k, 300, 1800, 0.006), 0.4), 0.8, -0.1 + 0.2 * k)
    return b


def spill():
    # Coins popping out where they are won: a quick soft scatter of tiny
    # clinks spreading out, and a little air.
    b = bus(0.45)
    rnd = random.Random(90)
    for k in range(6):
        at = k * 0.022 + rnd.uniform(0, 0.008)
        put(b, at, clink(rnd.uniform(1.15, 1.45), 91 + k), 0.55 - k * 0.05, rnd.uniform(-0.6, 0.6))
    put(b, 0.0, noise(0.2, 99, 1500, 7000, 0.05, attack=0.01), 0.25, 0.0)
    return b


def sparkle_spill():
    # Diamonds popping out: a few quick high twinkles scattering.
    b = bus(0.6)
    rnd = random.Random(95)
    for k in range(4):
        put_stereo(b, k * 0.035 + rnd.uniform(0, 0.01), twinkle(rnd.uniform(1.1, 1.35), 96 + k), 0.55 - k * 0.07)
    return b


def mono(sig):
    return sig, list(sig)


def normalize(b, peak_db):
    # Scale so the loudest 50 ms (RMS) sits at peak_db (in-game level).
    left, right = b
    win = int(0.05 * RATE)
    best = 0.0
    for s in range(0, max(1, len(left) - win), win // 2):
        e = sum(left[i] ** 2 + right[i] ** 2 for i in range(s, min(s + win, len(left)))) / (2 * win)
        best = max(best, math.sqrt(e))
    g = (10 ** (peak_db / 20)) / best if best > 0 else 1.0
    return [v * g for v in left], [v * g for v in right]


def fade_tail(b, sec=0.03):
    n = int(sec * RATE)
    for ch in b:
        for i in range(n):
            ch[len(ch) - n + i] *= 1 - i / n
    return b


def write(path, b):
    left, right = b
    with wave.open(str(path), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        frames = bytearray()
        for l, r in zip(left, right):
            frames += struct.pack("<hh", int(max(-1, min(1, l)) * 32767), int(max(-1, min(1, r)) * 32767))
        w.writeframes(bytes(frames))


def read(path):
    with wave.open(str(path)) as w:
        n = w.getnframes()
        ch = w.getnchannels()
        data = struct.unpack("<%dh" % (n * ch), w.readframes(n))
    if ch == 1:
        m = [v / 32767 for v in data]
        return m, list(m)
    return [v / 32767 for v in data[0::2]], [v / 32767 for v in data[1::2]]


# Pitch for the k-th of n coins: a gentle rise (about a fifth over 8).
def rise(k, n):
    return 2 ** ((7 * k / max(n - 1, 1)) / 12)


LAND = 0.32 + 0.12 + 0.62   # CoinBurst: pop, hang, flight
GAP = 0.07


def landings(b, start, n, gem=False, gain=1.0):
    for k in range(n):
        at = start + LAND + k * GAP
        pan = -0.15 + 0.3 * k / max(n - 1, 1)
        if gem:
            put_stereo(b, at, twinkle(rise(k, n), 50 + k), gain)
        else:
            put(b, at, clink(rise(k, n), 60 + k), gain, pan)


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    game = Path(__file__).resolve().parents[2] / "assets/audio"
    sounds = {
        "coin_land": (mono(clink()), -24),
        "gem_land": (twinkle(), -25),
        "coin_tick": (mono(tick()), -28),
        "coin_spend": (spend(), -24),
        "collect": (collect(), -26),
        "notice": (notice(), -27),
        "coin_pop": (spill(), -25),
        "gem_pop": (sparkle_spill(), -26),
    }
    levels = {}
    for name, (b, db) in sounds.items():
        b = fade_tail(normalize(b, db))
        levels[name] = b
        write(out / f"{name}.wav", b)
    purchase = read(game / "purchase.wav")
    clink_l = levels["coin_land"]

    def single(name, gain=1.0):
        return levels[name]

    # 1. Coin pack: the purchase sound, then 8 coins land (rising).
    b = bus(2.6)
    put_stereo(b, 0.18, purchase, 1.0)
    for k in range(8):
        sig = clink(rise(k, 8), 60 + k)
        put(b, 0.9 + LAND - 0.6 + k * GAP, sig, 1.0, -0.15 + 0.3 * k / 7)
    write(out / "demo_1_coin_pack.wav", fade_tail(normalize(b, -21)))
    # 2. Diamond pack: the purchase sound, then 5 diamonds.
    b = bus(2.6)
    put_stereo(b, 0.18, purchase, 1.0)
    for k in range(5):
        put_stereo(b, 0.9 + LAND - 0.6 + k * GAP * 1.4, twinkle(rise(k, 5), 50 + k), 1.0)
    write(out / "demo_2_diamond_pack.wav", fade_tail(normalize(b, -21)))
    # 3. Flights alone: 8 coins, then 4 diamonds.
    b = bus(3.2)
    landings(b, 0.0, 8)
    for k in range(4):
        put_stereo(b, 1.7 + LAND - 0.8 + k * GAP * 1.4, twinkle(rise(k, 4), 70 + k), 1.0)
    write(out / "demo_3_flights.wav", fade_tail(normalize(b, -23)))
    # 4. Daily gift collected: the lift, then the coins fly in.
    b = bus(2.4)
    put_stereo(b, 0.0, collect(), 1.0)
    landings(b, 0.15, 6)
    write(out / "demo_4_checkin.wav", fade_tail(normalize(b, -23)))
    # 5. Level card coins counting up (+0 to +15 over 0.6 s).
    b = bus(1.2)
    steps = 10
    for k in range(steps):
        put(b, 0.1 + 0.6 * k / steps, tick(rise(k, steps), 80 + k), 0.9, 0.0)
    put(b, 0.1 + 0.6 + 0.02, clink(1.5, 90), 0.8, 0.0)
    write(out / "demo_5_level_coins.wav", fade_tail(normalize(b, -25)))
    # 6. Coins spent for one more move.
    write(out / "demo_6_coin_spend.wav", fade_tail(normalize(spend(), -24)))
    # 7. Not enough coins / a short message.
    write(out / "demo_7_notice.wav", fade_tail(normalize(notice(), -27)))
    print("wrote", sorted(p.name for p in out.glob("*.wav")))
