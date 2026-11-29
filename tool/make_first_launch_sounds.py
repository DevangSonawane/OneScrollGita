# Run: python3 tool/make_first_launch_sounds.py (writes conch.wav, flame.wav), then
# afconvert -f m4af -d aac -b 128000 conch.wav assets/sounds/conch.m4a (same for flame).
"""Synthesise the two first-launch sounds (PRD_v13 D8): an original conch
(shankha-like horn) and a diya flame catching. Pure numpy, no samples."""
import sys, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(108)


def onepole_lp(x, cutoff):
    """Time-varying one-pole low-pass; cutoff in Hz (scalar or array)."""
    cutoff = np.broadcast_to(cutoff, x.shape)
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    s = 0.0
    for i in range(len(x)):
        s = (1 - a[i]) * x[i] + a[i] * s
        y[i] = s
    return y


def bandpass(x, lo, hi):
    return onepole_lp(x, hi) - onepole_lp(onepole_lp(x, hi), lo)


def room(x, mix=0.22):
    """A small, warm space: a few feedback combs, low-passed."""
    out = np.zeros(len(x) + SR)
    out[: len(x)] += x
    wet = np.zeros_like(out)
    for d_ms, g in [(29.7, 0.72), (37.1, 0.70), (41.1, 0.68), (43.7, 0.66)]:
        d = int(SR * d_ms / 1000)
        buf = np.zeros_like(out)
        buf[: len(x)] = x
        for i in range(d, len(buf)):
            buf[i] += g * buf[i - d]
        wet += buf
    wet = onepole_lp(wet / 4, 3200)
    return (1 - mix) * out + mix * wet


def finish(x, tail_s, peak_db=-3.0):
    n = int(SR * tail_s)
    x = x[:n]
    fade = int(SR * 0.25)
    x[-fade:] *= np.linspace(1, 0, fade) ** 2
    x[: int(SR * 0.004)] *= np.linspace(0, 1, int(SR * 0.004))
    return x / np.max(np.abs(x)) * 10 ** (peak_db / 20)


def conch():
    dur = 2.2
    t = np.arange(int(SR * dur)) / SR
    f = 233.0
    # Breath brings the pitch up into tune, then a slow, late vibrato.
    glide = 0.94 + 0.06 * (1 - np.exp(-t / 0.09))
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.6) / 0.5, 0, 1)
    phase = 2 * np.pi * np.cumsum(f * glide * vib) / SR
    # Swell in, hold with a little rise, let go.
    env = np.clip(t / 0.38, 0, 1) ** 1.6
    env *= 1 + 0.12 * np.clip((t - 0.4) / 1.0, 0, 1)
    env *= np.where(t > 1.5, np.exp(-(t - 1.5) / 0.26), 1)
    env *= np.clip((dur - t) / 0.45, 0, 1) ** 2  # reach silence, no click
    x = np.zeros_like(t)
    for k in range(1, 15):
        fk = f * k
        formant = 1 + 1.6 * np.exp(-((fk - 950) / 380) ** 2)
        a = formant / k ** 0.85
        # Brass: upper harmonics bloom as the breath grows.
        x += a * env ** (1 + 0.22 * k) * np.sin(k * phase + rng.uniform(0, 6.28))
    breath = bandpass(rng.standard_normal(len(t)), 900, 3200)
    x += 0.06 * breath * env / np.max(np.abs(breath)) * np.max(np.abs(x))
    return finish(room(x, 0.26), dur + 0.6)


def flame():
    dur = 1.3
    t = np.arange(int(SR * dur)) / SR
    noise = rng.standard_normal(len(t))
    # The catch: air rushes in (filter opens), then settles to a soft burn.
    cutoff = 280 + 2300 * np.exp(-((t - 0.11) / 0.09) ** 2) + 520 * np.exp(-t / 0.5)
    whoosh = onepole_lp(onepole_lp(noise, cutoff), cutoff)
    env = np.clip(t / 0.035, 0, 1) * (0.25 + 0.75 * np.exp(-t / 0.32))
    env *= np.clip((dur - t) / 0.6, 0, 1) ** 2  # the burn settles to quiet
    x = whoosh * env
    # A low, soft thump under it.
    thump_f = 62 - 14 * np.clip(t / 0.25, 0, 1)
    x += 0.5 * np.std(x) * 3 * np.sin(2 * np.pi * np.cumsum(thump_f) / SR) * np.exp(-t / 0.09)
    # A few small crackles as the wick takes.
    for c in rng.uniform(0.08, 0.95, 9):
        i = int(c * SR)
        n = int(SR * rng.uniform(0.004, 0.012))
        burst = rng.standard_normal(n) * np.exp(-np.arange(n) / (n / 4))
        x[i : i + n] += burst * np.std(x) * rng.uniform(1.2, 2.6)
    return finish(room(x, 0.18), dur + 0.4, peak_db=-6.0)


def write(path, x):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


write("conch.wav", conch())
write("flame.wav", flame())
print("ok")
