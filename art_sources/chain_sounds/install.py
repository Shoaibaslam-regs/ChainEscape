#!/usr/bin/env python3
"""Puts the approved set (v7) into the game: trims the silent end and levels
every sound so it stays light, below the plain chain break (-18 dB).
Run from the project root:  python3 art_sources/chain_sounds/install.py"""
import array, math, wave
LEVEL = {"chain": -24.0, "lock": -21.0}  # loudest 50 ms, in dB
for skin in ("butterfly", "phoenix", "eclipse", "inferno"):
    for part, level in LEVEL.items():
        with wave.open("art_sources/chain_sounds/v7/%s_%s.wav" % (skin, part)) as w:
            rate, d = w.getframerate(), array.array("h", w.readframes(w.getnframes()))
        k = int(rate * 0.05) * 2
        loud = max(math.sqrt(sum(v * v for v in d[i:i + k]) / k) for i in range(0, len(d) - k, k)) / 32768
        gain = 10 ** (level / 20) / loud
        end = max(i for i, v in enumerate(d) if abs(v) * gain > 25) // 2 * 2 + 2
        fade = int(rate * 0.06) * 2
        out = array.array("h", (int(v * gain * min(1.0, (end - i) / fade)) for i, v in enumerate(d[:end])))
        path = "assets/audio/break_%s_%s.wav" % (skin, part)
        with wave.open(path, "wb") as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(rate); w.writeframes(out.tobytes())
        print(path, "%.2f s" % (end / 2 / rate), "gain %.1f dB" % (20 * math.log10(gain)))
