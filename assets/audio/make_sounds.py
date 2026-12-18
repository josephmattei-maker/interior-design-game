# Makes the walking mode's sound effects. Everything is synthesized here, so there is
# nothing borrowed in it. Run from the project folder: py assets/audio/make_sounds.py
import os
import wave

import numpy as np

RATE = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "walk")
rng = np.random.default_rng(11)


def t_of(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(seconds, low, high):
    """Noise with only the band from low to high Hz left in it."""
    n = int(seconds * RATE)
    spectrum = np.fft.rfft(rng.standard_normal(n))
    hz = np.fft.rfftfreq(n, 1 / RATE)
    shape = 1 / (1 + (low / np.maximum(hz, 1)) ** 4) / (1 + (hz / high) ** 4)
    out = np.fft.irfft(spectrum * shape, n)
    return out / (np.abs(out).max() + 1e-9)


def ring(seconds, modes):
    """A struck object: (Hz, loudness, seconds to die away) for each of its ringing modes."""
    t = t_of(seconds)
    out = np.zeros_like(t)
    for hz, loud, die in modes:
        out += loud * np.sin(2 * np.pi * hz * t + rng.uniform(0, 6.28)) * np.exp(-t / die)
    out *= np.minimum(t / 0.0015, 1)
    return out


def mix(length, *parts):
    """Lays parts, each (start seconds, samples, loudness), into one sound."""
    out = np.zeros(int(length * RATE))
    for start, samples, loud in parts:
        a = int(start * RATE)
        b = min(a + len(samples), len(out))
        out[a:b] += samples[: b - a] * loud
    return out


def room(samples, wet, seconds):
    """A soft room round the sound."""
    t = t_of(seconds)
    tail = noise(seconds, 150, 3500) * np.exp(-t / (seconds / 5))
    tail[: int(0.012 * RATE)] = 0
    tail /= np.sqrt((tail ** 2).sum())
    n = len(samples) + len(tail)
    echo = np.fft.irfft(np.fft.rfft(samples, n) * np.fft.rfft(tail, n), n)
    out = echo * wet
    out[: len(samples)] += samples
    return out


def save(name, samples, peak=0.8):
    samples = samples / (np.abs(samples).max() + 1e-9) * peak
    fade = min(int(0.03 * RATE), len(samples))
    samples[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((samples * 32767).astype("<i2").tobytes())


def notes(chime, seconds):
    """A soft mallet chime. chime: (start seconds, Hz, loudness)."""
    out = np.zeros(int(seconds * RATE))
    for start, hz, loud in chime:
        sound = ring(seconds - start, [(hz, 0.7, 0.45), (hz * 2, 0.15, 0.2), (hz * 3.93, 0.12, 0.05)])
        a = int(start * RATE)
        out[a : a + len(sound)] += sound[: len(out) - a] * loud
    return room(out, 0.2, 1.2)


# --- The other sounds ----------------------------------------------------------------------

def click(hz):
    return mix(0.09, (0, noise(0.008, 1500, 7000) * np.exp(-t_of(0.008) / 0.0018), 0.8),
               (0, ring(0.08, [(hz, 0.5, 0.008), (hz * 2.3, 0.25, 0.005), (240, 0.6, 0.016)]), 0.7))


def effects():
    save("switch", room(mix(0.2, (0, click(1750), 0.7), (0.035, click(2300), 1.0)), 0.12, 0.4), 0.55)

    # A fire: a low breathing rush with crackles of many sizes, joined end to end.
    length, over = 9.0, 1.0
    t = t_of(length + over)
    fire = noise(length + over, 40, 420) * (0.75 + 0.25 * np.sin(2 * np.pi * 0.31 * t)
                                             * np.sin(2 * np.pi * 0.73 * t)) * 0.28
    fire += noise(length + over, 1800, 6000) * 0.012
    for _ in range(170):
        long = rng.uniform(0.002, 0.014)
        snap = noise(long * 4, rng.uniform(700, 2500), rng.uniform(3500, 9000)) * np.exp(-t_of(long * 4) / long)
        a = rng.integers(0, len(fire) - len(snap))
        fire[a : a + len(snap)] += snap * min(rng.pareto(2.2) * 0.12, 0.8)
    n, o = int(length * RATE), int(over * RATE)
    ramp = np.linspace(0, 1, o)
    fire[:o] = fire[:o] * ramp + fire[n : n + o] * (1 - ramp)
    save_loop("fire", fire[:n], 0.6)

    # The mailbox: the little door swings and knocks on its stop.
    tin = ring(0.6, [(410, 0.5, 0.09), (1130, 0.35, 0.07), (1870, 0.22, 0.05), (2750, 0.12, 0.03)])
    scrape = noise(0.2, 900, 3200) * np.sin(np.pi * t_of(0.2) / 0.2) ** 2
    save("mailbox", room(mix(0.8, (0, scrape, 0.18), (0.17, tin, 0.8),
                             (0.17, noise(0.02, 300, 4000) * np.exp(-t_of(0.02) / 0.004), 0.6)), 0.15, 0.5))

    # Paper: soft swishes with tiny creases in them.
    paper = []
    for start, long in ((0.0, 0.2), (0.17, 0.28)):
        swish = noise(long, 1200, 6500) * np.sin(np.pi * t_of(long) / long) ** 2
        paper.append((start, swish, 0.35))
        for _ in range(14):
            crease = noise(0.006, 2000, 9000) * np.exp(-t_of(0.006) / 0.0012)
            paper.append((start + rng.uniform(0, long * 0.9), crease, rng.uniform(0.05, 0.35)))
    save("paper", mix(0.55, *paper), 0.45)

    coins = []
    for i in range(9):
        f = rng.uniform(2900, 4400)
        coin = ring(0.3, [(f, 0.5, 0.05), (f * 1.48, 0.35, 0.035), (f * 2.09, 0.2, 0.025)])
        coins.append((i * 0.055 + rng.uniform(0, 0.03), coin, rng.uniform(0.35, 1.0)))
    save("coins", room(mix(0.9, *coins), 0.18, 0.6), 0.55)

    wood = ring(0.12, [(780, 0.6, 0.016), (1460, 0.35, 0.01), (330, 0.4, 0.022)])
    save("cue", mix(0.14, (0, wood, 1.0), (0, noise(0.006, 1000, 6000), 0.25)), 0.7)
    ball = ring(0.08, [(2150, 0.7, 0.006), (3900, 0.4, 0.004), (1180, 0.2, 0.009)])
    save("clack", mix(0.09, (0, ball, 1.0), (0, noise(0.003, 2500, 9000), 0.3)), 0.6)
    thud = ring(0.2, [(130, 1.0, 0.035), (210, 0.4, 0.02)])
    roll = noise(0.45, 90, 700) * np.exp(-t_of(0.45) / 0.16) * (0.6 + 0.4 * np.sin(2 * np.pi * 26 * t_of(0.45)))
    save("pocket", mix(0.65, (0, thud, 1.0), (0.05, roll, 0.45), (0.33, ball, 0.18)), 0.7)

    def metal(hz, die):
        return mix(0.12, (0, ring(0.1, [(hz, 0.5, die), (hz * 1.71, 0.35, die * 0.7),
                                        (hz * 2.93, 0.2, die * 0.5)]), 0.8),
                   (0, noise(0.012, 1500, 8000) * np.exp(-t_of(0.012) / 0.0025), 0.9))

    def wood(loud):
        return ring(0.3, [(88, 1.0, 0.055), (143, 0.6, 0.04), (262, 0.35, 0.025),
                          (431, 0.2, 0.016), (690, 0.1, 0.01)]) * loud

    air = noise(0.7, 60, 700) * np.sin(np.pi * t_of(0.7) / 0.7) ** 2
    handle = noise(0.09, 600, 3000) * np.sin(np.pi * t_of(0.09) / 0.09)
    save("door_open", room(mix(1.0, (0, handle, 0.25), (0.07, metal(1150, 0.012), 0.7),
                               (0.16, metal(820, 0.018), 1.0), (0.17, wood(0.35), 1.0),
                               (0.22, air, 0.22)), 0.14, 0.5), 0.65)
    slap = noise(0.05, 150, 3500) * np.exp(-t_of(0.05) / 0.009)
    save("door_close", room(mix(0.9, (0, air[: int(0.3 * RATE)], 0.14), (0.26, wood(1.0), 1.0),
                                (0.26, slap, 0.6), (0.285, metal(980, 0.014), 0.55),
                                (0.34, metal(1400, 0.008), 0.25)), 0.16, 0.6), 0.75)

    save("win", notes([(0.0, 523, 0.7), (0.12, 659, 0.8), (0.24, 784, 0.9), (0.36, 1047, 1.0)], 1.8), 0.6)
    save("lose", notes([(0.0, 392, 0.8), (0.22, 311, 0.8), (0.44, 233, 1.0)], 1.8), 0.55)
    save("reveal", notes([(0.0, 440, 0.6), (0.09, 554, 0.7), (0.18, 659, 0.8), (0.3, 880, 1.0)], 2.4), 0.55)


def save_loop(name, samples, peak):
    # No fade at the end, so it joins itself without a gap.
    samples = samples / (np.abs(samples).max() + 1e-9) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((samples * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    effects()
    print("made", len(os.listdir(OUT)), "files in", OUT)
