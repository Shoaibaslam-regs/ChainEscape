#!/usr/bin/env python3
"""Puts the approved tier sounds (out/, already at the level of the game) into
assets/audio, without their silent end.
Run from the project root:  python3 art_sources/tier_sounds/install.py"""
import array, wave
for tier in ("silver", "gold", "amethyst", "diamond", "legend"):
    with wave.open("art_sources/tier_sounds/out/%s.wav" % tier) as w:
        rate, d = w.getframerate(), array.array("h", w.readframes(w.getnframes()))
    end = max(i for i, v in enumerate(d) if abs(v) > 20) // 2 * 2 + 2
    fade = int(rate * 0.1) * 2
    out = array.array("h", (int(v * min(1.0, (end - i) / fade)) for i, v in enumerate(d[:end])))
    with wave.open("assets/audio/tier_%s.wav" % tier, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(rate); w.writeframes(out.tobytes())
    print(tier, "%.2f s" % (end / 2 / rate))
