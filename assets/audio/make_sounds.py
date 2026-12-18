# Makes the walking mode's sounds and piano pieces. Everything is synthesized here, so there is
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


# --- The piano -----------------------------------------------------------------------------

STEPS = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6,
         "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def midi(name):
    return 12 * (int(name[-1]) + 1) + STEPS[name[:-1]]


def piano(note, held, force):
    """One key: stretched partials, two strings a hair apart, a felt thump, then the damper."""
    key = midi(note)
    f = 440 * 2 ** ((key - 69) / 12)
    ring_time = 3.6 * 2 ** ((60 - key) / 30)
    length = min(held + 0.45, ring_time * 2.2)
    t = t_of(length)
    out = np.zeros_like(t)
    stiff = 0.00012 * 2 ** ((key - 60) / 18)
    for n in range(1, 17):
        hz = n * f * np.sqrt(1 + stiff * n * n)
        if hz > RATE * 0.45:
            break
        loud = n ** -1.15 * np.exp(-(n - 1) * (0.62 - 0.42 * force))
        loud *= 0.35 + 0.65 * abs(np.sin(np.pi * n / 8.3))
        die = ring_time / (1 + 0.32 * (n - 1))
        body = 0.65 * np.exp(-t / (die * 0.22)) + 0.35 * np.exp(-t / die)
        for cents in (-0.7, 0.8):
            out += 0.5 * loud * body * np.sin(2 * np.pi * hz * 2 ** (cents / 1200) * t + n * 0.7)
    out *= np.minimum(t / (0.009 - 0.005 * force), 1)
    thump = noise(0.03, 80, 900 + 2500 * force) * np.exp(-t_of(0.03) / 0.006)
    out[: len(thump)] += thump * 0.12
    out *= np.where(t > held, np.exp(-(t - held) / 0.11), 1)
    return out * force ** 1.4


def play(notes, seconds, wet=0.22):
    """notes: (start seconds, name, held seconds, force)."""
    out = np.zeros(int(seconds * RATE))
    for start, name, held, force in notes:
        start = max(0.0, start + rng.normal(0, 0.006))
        sound = piano(name, held, force * rng.uniform(0.94, 1.05))
        a = int(start * RATE)
        b = min(a + len(sound), len(out))
        out[a:b] += sound[: b - a]
    return room(out, wet, 1.8)


def song(bpm, beats, bars, pattern, slow_from=2):
    """bars: (left hand notes low to high, "melody:beats ..."). pattern says which of the left
    hand notes sound on which beat: (beat, index or indexes, beats held, force)."""
    notes = []
    at = 0.0
    for number, (left, tune) in enumerate(bars):
        left = left.split()
        beat = 60 / bpm
        behind = number - (len(bars) - slow_from)
        if behind >= 0:
            # Easing off towards the end.
            beat *= 1.12 + 0.14 * behind
        last = number == len(bars) - 1
        # Phrases of four bars swell and fall.
        swell = (0.92, 1.0, 1.06, 0.94)[number % 4]
        for when, which, long, force in pattern:
            for k, i in enumerate(which if isinstance(which, tuple) else (which,)):
                if not last:
                    notes.append((at + when * beat, left[i], long * beat, force * swell))
        if last:
            for k, name in enumerate(left):
                notes.append((at + k * 0.09, name, beats * beat * 1.6, 0.36))
        here = 0.0
        for token in tune.split():
            name, long = token.split(":")
            long = float(long)
            if name != "-":
                for k, one in enumerate(name.split("+")):
                    notes.append((at + here * beat, one, long * beat * 1.04,
                                  (0.62 if k == 0 else 0.42) * swell))
            here += long
        assert abs(here - beats) < 0.001, (number, tune, here)
        at += beats * beat
    return play(notes, at + 3.5)


def flowing():
    # Eighth notes rolling up and back under the tune.
    return [(i * 0.5, n, 1.6 if i == 0 else 0.9, 0.36 if i == 0 else 0.25)
            for i, n in enumerate((0, 1, 2, 3, 2, 1, 3, 1))]


def morning_porch():
    g, em, c, d = "G2 D3 B3 D4", "E2 B2 G3 B3", "C3 G3 B3 E4", "D3 A3 C4 F#4"
    am, bm, dsus = "A2 E3 C4 E4", "B2 F#3 A3 D4", "D3 A3 D4 G4"
    bars = [
        (g, "B4:1.5 A4:0.5 G4:1 D5:1"), (em, "B4:3 G4:0.5 A4:0.5"),
        (c, "B4:1.5 C5:0.5 D5:1 E5:1"), (d, "A4:3 -:1"),
        (g, "B4:1.5 A4:0.5 G4:1 D5:1"), (em, "G5:2 F#5:1 E5:1"),
        (c, "D5:1.5 E5:0.5 C5:1 B4:1"), (d, "A4:3.5 D5:0.5"),
        (c, "E5:1 G5:1.5 E5:0.5 D5:1"), (bm, "D5:2 B4:1 F#4:1"),
        (am, "C5:1 E5:1.5 C5:0.5 B4:1"), (dsus, "A4:2 B4:1 D5:1"),
        (g, "B4:1.5 A4:0.5 G4:1 D5:1"), (c, "E5:1.5 D5:0.5 C5:1 G4:1"),
        (d, "A4:1 B4:1 A4:1 F#4:1"), (g, "G4+B4:4"),
    ]
    return song(84, 4, bars, flowing())


def rainy_window():
    fm, gm, dm, e = "F2 C3 A3 E4", "G2 D3 B3 F#4", "D2 A2 F3 C4", "E2 B2 G#3 D4"
    am, am2 = "A2 E3 C4 E4", "A2 E3 G3 C4"
    waltz = [(0, 0, 2.9, 0.36), (1, (1, 2), 1.0, 0.2), (2, (2, 3), 1.0, 0.18)]
    bars = [
        (fm, "-:3"), (gm, "-:3"),
        (fm, "E5:2 C5:1"), (gm, "D5:2 B4:1"), (fm, "C5:1 B4:1 A4:1"), (am, "B4:3"),
        (fm, "E5:2 A5:1"), (gm, "G5:2 D5:1"), (dm, "F5:1 E5:1 C5:1"), (e, "B4:3"),
        (dm, "A4:1 C5:1 F5:1"), (am2, "E5:2 C5:1"), (dm, "D5:1 C5:1 A4:1"), (e, "G#4:2 B4:1"),
        (fm, "E5:2 C5:1"), (gm, "D5:2 B4:1"), (e, "C5:1 B4:1 G#4:1"), (am, "A4+C5:3"),
    ]
    return song(78, 3, bars, waltz)


def lamp_left_on():
    f, dm, bb, c = "F2 C3 A3 C4", "D2 A2 F3 A3", "Bb1 F2 D3 F3", "C2 G2 E3 Bb3"
    gm, am, c7 = "G2 D3 Bb3 D4", "A2 E3 C4 E4", "C3 G3 Bb3 E4"
    rock = [(0, 0, 3.8, 0.33), (1, 1, 0.9, 0.2), (2, (2, 3), 1.8, 0.2)]
    bars = [
        (f, "A4:2 C5:2"), (dm, "F5:3 E5:1"), (bb, "D5:2 F5:2"), (c, "C5:4"),
        (f, "A4:2 C5:2"), (am, "E5:3 C5:1"), (gm, "D5:1 C5:1 Bb4:1 A4:1"), (c7, "G4:4"),
        (bb, "F5:2 D5:2"), (am, "E5:2 C5:2"), (gm, "D5:2 Bb4:2"), (c7, "C5:3 -:1"),
        (f, "A4:2 C5:2"), (bb, "D5:2 A4:2"), (c7, "Bb4:2 G4:2"), (f, "F4+A4:4"),
    ]
    return song(66, 4, bars, rock)


def sunday_pancakes():
    c, a7, dm, g7 = "C2 C3 E3 G3", "A1 A2 C#3 G3", "D2 D3 F3 A3", "G1 G2 F3 B3"
    f, fm, d7, am = "F2 F3 A3 C4", "F2 F3 Ab3 C4", "D2 D3 F#3 C4", "A1 A2 C3 E3"
    stride = [(0, 0, 0.8, 0.42), (1, (2, 3), 0.35, 0.26), (2, 1, 0.8, 0.36), (3, (2, 3), 0.35, 0.26)]
    bars = [
        (c, "E5:0.75 D#5:0.25 E5:1 G5:1 E5:1"), (a7, "C#5:1.5 E5:0.5 A4:2"),
        (dm, "F5:0.75 E5:0.25 F5:1 A5:1 F5:1"), (g7, "D5:1.5 B4:0.5 G4:2"),
        (c, "G4:0.67 C5:0.33 E5:0.67 G5:0.33 A5:1 G5:1"), (a7, "E5:1.5 C#5:0.5 E5:1 G5:1"),
        (dm, "F5:0.67 E5:0.33 D5:0.67 C5:0.33 B4:1 D5:1"), (g7, "C5:2 -:1 G4:1"),
        (f, "A4:0.67 C5:0.33 F5:1 A5:1.5 F5:0.5"), (fm, "Ab4:0.67 C5:0.33 F5:1 Ab5:2"),
        (c, "G5:0.67 E5:0.33 C5:1 E5:1 G5:1"), (a7, "C#5:1 E5:1 G5:1 E5:1"),
        (d7, "F#5:1.5 D5:0.5 A4:1 C5:1"), (g7, "B4:1 D5:1 F5:1 D5:1"),
        (c, "E5:0.67 D5:0.33 C5:1 G4:1 E4:1"), (c, "C5+E5:4"),
    ]
    return song(112, 4, bars, stride)


SONGS = {"morning_porch": morning_porch, "rainy_window": rainy_window,
         "lamp_left_on": lamp_left_on, "sunday_pancakes": sunday_pancakes}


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

    creak_t = t_of(0.45)
    pitch = 310 + 90 * np.sin(np.pi * creak_t / 0.45) + noise(0.45, 5, 40) * 35
    creak = np.sin(np.cumsum(pitch) * 2 * np.pi / RATE * 1.0)
    creak = (creak + 0.4 * creak ** 3) * np.sin(np.pi * creak_t / 0.45) ** 2
    creak *= np.clip(noise(0.45, 20, 70) * 2.5, 0, 1)
    save("door_open", room(mix(0.7, (0, click(900), 0.7), (0.06, creak, 0.12),
                               (0.03, noise(0.5, 80, 500) * np.sin(np.pi * t_of(0.5) / 0.5) ** 2, 0.16)), 0.18, 0.6), 0.55)
    bump = ring(0.3, [(95, 1.0, 0.05), (180, 0.5, 0.03), (420, 0.15, 0.015)])
    save("door_close", room(mix(0.45, (0, bump, 1.0), (0, noise(0.03, 200, 2500) * np.exp(-t_of(0.03) / 0.006), 0.5),
                                (0.07, click(1300), 0.45)), 0.15, 0.6), 0.6)

    save("win", play([(i * 0.11, n, 1.6, f) for i, (n, f) in enumerate(
        (("C4", 0.45), ("E4", 0.45), ("G4", 0.5), ("C5", 0.55), ("E5", 0.6), ("G5", 0.7)))], 3.0), 0.7)
    save("lose", play([(0.0, "Eb4", 0.5, 0.45), (0.32, "D4", 0.5, 0.4), (0.64, "A2", 1.4, 0.4),
                       (0.64, "C#4", 1.4, 0.35)], 3.0), 0.55)
    chime = play([(0.0, "F3", 2.0, 0.45), (0.0, "C4", 2.0, 0.35)] + [
        (0.06 + i * 0.09, n, 1.8, 0.4 + i * 0.04) for i, n in enumerate(("A4", "C5", "E5", "G5", "A5", "C6"))],
        3.6, 0.35)
    sparkle = [(0.55 + i * 0.07, ring(0.7, [(f, 0.5, 0.16), (f * 2.76, 0.15, 0.05)]), 0.16)
               for i, f in enumerate((2093, 2637, 3136, 4186, 3520))]
    save("reveal", mix(4.0, (0, chime, 1.0), *sparkle), 0.75)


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
    for name, make in SONGS.items():
        save(name, make(), 0.8)
    print("made", len(os.listdir(OUT)), "files in", OUT)
