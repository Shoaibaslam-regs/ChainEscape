"""Button clicks, set 3 (2026-12-26): the user wanted other options than the
v2 pop/wood/pillow/droplet. Short soft musical notes and textures, all warm,
gentle attack, no ringing tail, in-game level (loudest 50 ms about -28 dB).
  python3 make_v3.py OUT_DIR      (needs numpy; reuses make_v2's helpers)
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_v2 as v2

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
v2.OUT = OUT
t_axis, env, mix, lowpass = v2.t_axis, v2.env, v2.mix, v2.lowpass


def partial(sec, f, attack, decay, amp):
    t = t_axis(sec)
    return amp * env(t, attack, decay) * np.sin(2 * np.pi * f * t)


def band_noise(sec, low, high, attack, decay, amp, seed):
    rnd = np.random.default_rng(seed)
    x = rnd.uniform(-1, 1, int(sec * v2.RATE))
    y = lowpass(x, high) - lowpass(x, low)
    y /= np.abs(y).max() + 1e-9
    return amp * env(t_axis(sec), attack, decay) * y


SOUNDS = {
    # E: a soft marimba note (G5): round mallet, quick warm fade.
    "click_e_marimba": lambda: mix(partial(0.12, 784, 0.0025, 0.035, 1.0), partial(0.06, 784 * 3.93, 0.0015, 0.008, 0.18),
                                   band_noise(0.02, 300, 2200, 0.001, 0.003, 0.06, 4)),
    # F: a kalimba pluck (C6): a soft metal tine, very short.
    "click_f_kalimba": lambda: mix(partial(0.12, 1046, 0.002, 0.03, 1.0), partial(0.05, 1046 * 5.4, 0.001, 0.005, 0.07),
                                   partial(0.1, 523, 0.004, 0.02, 0.25)),
    # G: one felt-piano key (E5): muffled and mellow.
    "click_g_felt_key": lambda: lowpass(mix(partial(0.13, 659, 0.004, 0.04, 1.0), partial(0.1, 1318, 0.004, 0.022, 0.35),
                                            partial(0.08, 1977, 0.004, 0.012, 0.12), band_noise(0.03, 200, 1200, 0.002, 0.006, 0.08, 5)), 2600),
    # H: a quiet tactile click (a soft key press), treble rolled off.
    "click_h_soft_key": lambda: lowpass(lowpass(mix(band_noise(0.025, 600, 2600, 0.0008, 0.0035, 1.0, 6),
                                    np.concatenate([np.zeros(int(0.009 * v2.RATE)), band_noise(0.02, 400, 1800, 0.0008, 0.003, 0.45, 7)]),
                                    partial(0.03, 420, 0.001, 0.008, 0.35)), 2200), 2200),
    # I: a light paper/card flick.
    "click_i_paper": lambda: lowpass(lowpass(band_noise(0.05, 500, 2400, 0.003, 0.012, 1.0, 8), 2000), 2000),
}

if __name__ == "__main__":
    for name, make in SOUNDS.items():
        v2.write(name, v2.stereo(v2.level(v2.fade_tail(make()))))
    print("ok")
