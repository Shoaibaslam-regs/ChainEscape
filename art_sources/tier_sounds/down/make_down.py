"""Falling back a tier: a soft, kind sound (not a punishment). A gentle
downward breath of air, then two warm low notes stepping down (G4 -> D4),
wide stereo, cushioned attack, no bell ring at the end.
Run: python3 -I make_down.py <out.wav>"""
import sys, math, random, wave, array
RATE = 44100; LEN = 1.9; N = int(RATE * LEN)
L = [0.0] * N; R = [0.0] * N
rnd = random.Random(3)

def note(t0, freq, gain, pan, length=1.0):
    """A warm, round tone: soft attack, gentle decay, only low harmonics."""
    start = int(t0 * RATE)
    for i in range(int(length * RATE)):
        k = start + i
        if k >= N: break
        t = i / RATE
        env = min(t / 0.035, 1.0) ** 2 * math.exp(-t * 3.2)
        tail = min((length - t) / 0.25, 1.0)
        env *= max(tail, 0.0)
        ph = 2 * math.pi * freq * t
        # warm body + a quiet octave + a soft fifth above; slight detune per side
        base_l = math.sin(ph * 0.9985) + 0.28 * math.sin(2 * ph) * math.exp(-t * 6) + 0.10 * math.sin(3 * ph) * math.exp(-t * 9)
        base_r = math.sin(ph * 1.0015) + 0.28 * math.sin(2 * ph) * math.exp(-t * 6) + 0.10 * math.sin(3 * ph) * math.exp(-t * 9)
        l = math.cos((pan + 1) * math.pi / 4) * 1.41; r = math.sin((pan + 1) * math.pi / 4) * 1.41
        L[k] += base_l * env * gain * l; R[k] += base_r * env * gain * r

def breath(t0, t1, gain):
    """Filtered air sliding down in brightness and across from right to left."""
    a, b = int(t0 * RATE), int(t1 * RATE); pl = pr = ql = qr = 0.0
    for k in range(a, b):
        x = (k - a) / (b - a)
        cut = 2400 * (1 - x) + 350 * x
        c = 1 - math.exp(-2 * math.pi * cut / RATE)
        env = math.sin(math.pi * x) ** 1.5
        nl, nr = rnd.uniform(-1, 1), rnd.uniform(-1, 1)
        pl += c * (nl - pl); ql += c * (pl - ql); pr += c * (nr - pr); qr += c * (pr - qr)
        pan = 0.5 - x
        L[k] += ql * env * gain * (1 - pan * 0.6); R[k] += qr * env * gain * (1 + pan * 0.6)

breath(0.18, 0.75, 0.55)
note(0.34, 392.00, 0.16, 0.25, 0.9)   # G4
note(0.74, 293.66, 0.20, -0.2, 1.15)  # D4, where the new badge settles
note(0.74, 146.83, 0.07, 0.0, 1.0)    # a soft low D under it

# Little room: two short soft echoes, wider each side.
for d, g in ((0.11, 0.22), (0.19, 0.12)):
    s = int(d * RATE)
    for k in range(N - 1, s - 1, -1):
        L[k] += R[k - s] * g; R[k] += L[k - s] * g

fade = int(0.3 * RATE)
for i in range(fade):
    L[N - 1 - i] *= i / fade; R[N - 1 - i] *= i / fade
top = max(max(abs(v) for v in L), max(abs(v) for v in R))
scale = 0.42 / top
out = array.array('h')
for l, r in zip(L, R):
    out.append(int(l * scale * 32767)); out.append(int(r * scale * 32767))
w = wave.open(sys.argv[1], 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(out.tobytes()); w.close()
