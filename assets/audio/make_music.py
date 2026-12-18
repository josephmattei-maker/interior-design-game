# Makes the records the walking mode's music players play. Every drum and synth is built here,
# so there is nothing sampled or borrowed. Run from the project folder: py assets/audio/make_music.py
import os
import wave

import numpy as np

RATE = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "music")
rng = np.random.default_rng(3)


def t_of(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def band(x, low=20, high=15000, order=4):
    spectrum = np.fft.rfft(x)
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / RATE), 1)
    spectrum *= 1 / np.sqrt(1 + (low / f) ** (2 * order)) / np.sqrt(1 + (f / high) ** (2 * order))
    return np.fft.irfft(spectrum, len(x))


def noise(seconds, low, high):
    out = band(rng.standard_normal(int(seconds * RATE)), low, high)
    return out / (np.abs(out).max() + 1e-9)


def drive(x, amount):
    return np.tanh(x * amount) / np.tanh(amount)


def edges(x, attack=0.002, release=0.02):
    a, r = int(attack * RATE), min(int(release * RATE), len(x))
    x[:a] *= np.linspace(0, 1, a)
    x[-r:] *= np.linspace(1, 0, r)
    return x


# --- Drums ---------------------------------------------------------------------------------

def kick(low=48, punch=1.0, long=0.22):
    t = t_of(long * 2.5)
    pitch = low + 130 * np.exp(-t / 0.022)
    body = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t / long)
    click = noise(len(t) / RATE, 1500, 6000) * np.exp(-t / 0.003)
    return edges(drive(body * 1.2 + click * 0.25 * punch, 1.6))


def snare():
    t = t_of(0.35)
    tone = (np.sin(2 * np.pi * 185 * t) + 0.6 * np.sin(2 * np.pi * 331 * t)) * np.exp(-t / 0.055)
    rattle = noise(0.35, 1200, 9000) * np.exp(-t / 0.09)
    return edges(drive(tone * 0.6 + rattle * 0.9, 1.8))


def clap():
    t = t_of(0.4)
    env = sum(np.where(t >= s, np.exp(-(t - s) / 0.008), 0) for s in (0, 0.011, 0.023))
    env = env + np.where(t >= 0.03, np.exp(-(t - 0.03) / 0.09), 0)
    return edges(drive(noise(0.4, 800, 5500) * env, 1.5))


def hat(long=0.035):
    t = t_of(long * 5)
    metal = sum(np.sign(np.sin(2 * np.pi * f * t + i)) for i, f in enumerate(
        (3140, 4350, 5220, 6170, 7690, 8930)))
    x = band(metal / 6 + rng.standard_normal(len(t)) * 0.6, 7000, 14000)
    return edges(x / np.abs(x).max() * np.exp(-t / long), 0.0005)


def rim():
    t = t_of(0.08)
    return edges((np.sin(2 * np.pi * 1750 * t) + noise(0.08, 2000, 7000)) * np.exp(-t / 0.008) * 0.6)


# --- Instruments ---------------------------------------------------------------------------

def eight_o_eight(note, long, slide_to=None, grit=2.2):
    t = t_of(long)
    f = np.full(len(t), hz(note))
    if slide_to is not None:
        a = np.clip((t - long * 0.55) / (long * 0.25), 0, 1)
        f = hz(note) * (hz(slide_to) / hz(note)) ** a
    f = f * (1 + 1.6 * np.exp(-t / 0.012))
    x = np.sin(2 * np.pi * np.cumsum(f) / RATE)
    x = drive(x * (0.75 + 0.5 * np.exp(-t / 0.3)), grit) * np.exp(-t / 1.4)
    return edges(band(x, 25, 1800, 2), 0.003, 0.04)


def rhodes(note, long):
    t = t_of(long + 0.3)
    f = hz(note)
    index = 1.7 * np.exp(-t / 0.35) + 0.25
    x = np.sin(2 * np.pi * f * t + index * np.sin(2 * np.pi * f * t))
    x += 0.25 * np.sin(2 * np.pi * f * 14 * t) * np.exp(-t / 0.025)
    x += 0.5 * np.sin(2 * np.pi * f * 1.004 * t + 0.6 * np.sin(2 * np.pi * f * t))
    env = np.exp(-t / 1.6) * np.where(t > long, np.exp(-(t - long) / 0.09), 1)
    return edges(x * env * (1 + 0.12 * np.sin(2 * np.pi * 4.6 * t)) * 0.5, 0.006)


def bell(note, long=0.5):
    t = t_of(long + 0.5)
    f = hz(note)
    x = np.sin(2 * np.pi * f * t + 2.2 * np.exp(-t / 0.18) * np.sin(2 * np.pi * f * 3.5 * t))
    return edges(x * np.exp(-t / 0.45), 0.002, 0.1)


def cowbell(note, long=0.22):
    t = t_of(long + 0.12)
    f = hz(note)
    x = np.sign(np.sin(2 * np.pi * f * t)) + 0.8 * np.sign(np.sin(2 * np.pi * f * 1.5 * t))
    x = band(x, f * 0.8, f * 5, 2) * (0.7 * np.exp(-t / 0.04) + 0.45 * np.exp(-t / 0.22))
    return edges(drive(x * 0.8, 2.5), 0.001, 0.05)


def saw(f, t, cutoff):
    x = np.zeros_like(t)
    for n in range(1, int(min(cutoff * 2, RATE * 0.45) / f) + 1):
        x += np.sin(2 * np.pi * n * f * t) / n / np.sqrt(1 + (n * f / cutoff) ** 4)
    return x * 0.6


def pad(notes, long, cutoff=1400):
    t = t_of(long + 0.4)
    x = sum(saw(hz(n) * 2 ** (c / 1200), t, cutoff) for n in notes for c in (-9, 0, 9))
    env = np.minimum(t / 0.25, 1) * np.where(t > long, np.exp(-(t - long) / 0.15), 1)
    return edges(x * env / (len(notes) * 1.8), 0.01, 0.1)


def synth(note, long, cutoff=2600, die=0.16):
    t = t_of(long)
    x = saw(hz(note), t, cutoff) + saw(hz(note) * 1.006, t, cutoff)
    return edges(x * np.exp(-t / die) * 0.7, 0.003, 0.02)


# --- Putting a track together --------------------------------------------------------------

class Track:
    def __init__(self, bpm, bars, swing=0.0):
        self.beat = 60 / bpm
        self.length = int(bars * 4 * self.beat * RATE)
        self.swing = swing
        self.dry = np.zeros((2, self.length))
        self.wet = np.zeros((2, self.length))
        self.ducked = np.zeros((2, self.length))
        self.kicks = []

    def when(self, bar, beat):
        # Off eighths land late when a track swings.
        late = self.swing if abs(beat % 1 - 0.5) < 0.01 else 0.0
        return (bar * 4 + beat + late) * self.beat

    def put(self, sound, bar, beat, loud, pan=0.0, send=0.0, duck=False):
        a = int(self.when(bar, beat) * RATE) % self.length
        gains = np.array([np.sqrt((1 - pan) / 2), np.sqrt((1 + pan) / 2)]) * 1.414 * loud
        target = self.ducked if duck else self.dry
        # What runs past the end wraps to the start, so the record loops without a gap.
        index = (a + np.arange(len(sound))) % self.length
        for side in range(2):
            np.add.at(target[side], index, sound * gains[side])
            if send:
                np.add.at(self.wet[side], index, sound * gains[side] * send)

    def kick_at(self, sound, bar, beat, loud):
        self.put(sound, bar, beat, loud)
        self.kicks.append(int(self.when(bar, beat) * RATE) % self.length)

    def mix(self, extra=None, room=1.6):
        duck = np.ones(self.length)
        shape = 1 - 0.6 * np.exp(-t_of(0.3) / 0.09)
        for a in self.kicks:
            index = (a + np.arange(len(shape))) % self.length
            duck[index] = np.minimum(duck[index], shape)
        out = self.dry + self.ducked * duck
        t = t_of(room)
        for side in range(2):
            tail = noise(room, 250, 5000) * np.exp(-t / (room / 5))
            tail[: int(0.02 * RATE)] = 0
            tail /= np.sqrt((tail ** 2).sum())
            spectrum = np.fft.rfft(self.wet[side]) * np.fft.rfft(tail, self.length)
            out[side] += np.fft.irfft(spectrum, self.length) * 0.6
            out[side] = band(out[side], 28, 13500)
        if extra is not None:
            out += extra
        out /= np.percentile(np.abs(out), 99.7)
        return drive(out * 0.85, 1.5)


def night_shift():
    """Dark trap: bells over sliding 808s."""
    s = Track(142, 32)
    k, c, h, open_hat = kick(50, 1.0, 0.12), clap(), hat(), hat(0.16)
    roots = [29, 29, 25, 27]  # F1, F1, Db1, Eb1
    chords = [[53, 56, 60], [53, 56, 60], [49, 53, 56], [51, 55, 58]]
    riff = [[(0, 72), (0.75, 77), (1.5, 75), (2.5, 72), (3.25, 68)],
            [(0, 72), (0.75, 77), (1.5, 80), (2.5, 79), (3, 75)],
            [(0, 73), (0.75, 77), (1.5, 73), (2.5, 68), (3.25, 70)],
            [(0, 75), (0.75, 79), (1.5, 75), (2.5, 70), (3, 67)]]
    for bar in range(32):
        i = bar % 4
        drop = 4 <= bar < 20 or 24 <= bar < 32
        for beat, note in riff[i]:
            s.put(bell(note), bar, beat, 0.2, 0.15, 0.5, True)
            s.put(bell(note), bar, beat + 0.75, 0.06, -0.6, 0.5, True)
        s.put(pad(chords[i], 4 * s.beat, 900), bar, 0, 0.16 if drop else 0.24, 0, 0.3, True)
        if not drop:
            if bar in (3, 23):
                for j in range(8):
                    s.put(snare(), bar, 2 + j * 0.25, 0.12 + j * 0.04)
            continue
        for beat in (0, 1.75, 2.5) if i % 2 == 0 else (0, 0.75, 2.5, 3.5):
            s.kick_at(k, bar, beat, 0.75)
        s.put(eight_o_eight(roots[i], s.beat * 1.7), bar, 0, 0.55)
        s.put(eight_o_eight(roots[i], s.beat * 1.5, roots[i] + (12 if i == 1 else 3)), bar, 2.5, 0.55)
        s.put(c, bar, 2, 0.55, 0, 0.25)
        steps = [j * 0.5 for j in range(8)]
        if i == 1:
            steps = steps[:6] + [3 + j / 6 for j in range(6)]
        if i == 3:
            steps = steps[:4] + [2 + j * 0.25 for j in range(8)]
        for j, beat in enumerate(steps):
            s.put(h, bar, beat, 0.17 if j % 2 == 0 else 0.11, 0.3)
        if i == 3:
            s.put(open_hat, bar, 3.5, 0.14, -0.3, 0.2)
    return s.mix()


def concrete():
    """Boom bap: swung drums, electric piano chops and a round bass."""
    s = Track(90, 24, 0.13)
    k, sn, h = kick(52, 1.2, 0.14), snare(), hat(0.04)
    chords = [[60, 63, 67, 70, 74], [56, 60, 63, 67], [53, 56, 60, 63, 67], [55, 59, 62, 65]]
    roots = [36, 32, 29, 31]
    hook = [[(2.5, 79), (3, 82), (3.5, 79)], [(1.5, 75), (2.5, 72)],
            [(2.5, 77), (3, 75), (3.5, 72)], [(1, 74), (2.5, 71), (3.5, 67)]]
    for bar in range(24):
        i = bar % 4
        drums = 2 <= bar < 22
        for beat, long, loud in ((0, 1.3, 1.0), (1.5, 0.3, 0.6), (2.5, 1.2, 0.75)):
            for j, note in enumerate(chords[i]):
                s.put(rhodes(note, long * s.beat), bar, beat + j * 0.012, 0.12 * loud,
                      -0.4 + 0.2 * j, 0.25, True)
        if bar >= 8:
            for beat, note in hook[i]:
                s.put(bell(note, 0.3), bar, beat, 0.09, 0.35, 0.6, True)
        if not drums:
            continue
        for beat in (0, 0.75, 2.5) if i != 3 else (0, 1.5, 2.25, 2.5):
            s.kick_at(k, bar, beat, 0.8)
        for beat in (1, 3):
            s.put(sn, bar, beat, 0.62, 0, 0.2)
        for j in range(8):
            s.put(h, bar, j * 0.5, 0.17 if j % 2 == 0 else 0.1, 0.25)
        if i == 3:
            s.put(rim(), bar, 3.75, 0.25, -0.3, 0.2)
        for beat, note, long in ((0, roots[i], 0.7), (0.75, roots[i], 0.6), (2.5, roots[i] + 7, 0.5),
                                 (3, roots[i] + 12, 0.4), (3.5, roots[i] + 10, 0.4)):
            s.put(eight_o_eight(note, long * s.beat, grit=1.3), bar, beat, 0.45, 0, 0, True)
    seconds = s.length / RATE
    vinyl = noise(seconds, 300, 6000)[: s.length] * 0.006
    pops = rng.integers(0, s.length - 40, int(seconds * 9))
    for a in pops:
        vinyl[a : a + 40] += noise(40 / RATE, 900, 8000) * rng.uniform(0.01, 0.07)
    return s.mix(np.stack([vinyl, np.roll(vinyl, 700)]), 1.2)


def redline():
    """Phonk: cowbells, clipped kick and a growling 808."""
    s = Track(130, 32)
    k, c, h, open_hat = kick(46, 1.3, 0.2), clap(), hat(0.025), hat(0.12)
    lines = [[(0, 73), (0.5, 73), (1, 76), (1.5, 73), (2, 80), (2.75, 78), (3.5, 76)],
             [(0, 73), (0.5, 73), (1, 76), (1.5, 73), (2, 71), (2.75, 68), (3.5, 71)]]
    for bar in range(32):
        i = bar % 4
        full = 4 <= bar < 20 or 22 <= bar < 32
        for beat, note in lines[bar % 2]:
            s.put(cowbell(note), bar, beat, 0.27 if full else 0.17, 0.1, 0.3, True)
        s.put(pad([49, 56, 61] if i < 2 else [45, 52, 57], 4 * s.beat, 700), bar, 0, 0.14, 0, 0.4, True)
        if not full:
            if bar in (3, 21):
                for j in range(8):
                    s.put(c, bar, 2 + j * 0.25, 0.12 + j * 0.05)
            continue
        for beat in (0, 1, 2, 3) if bar >= 12 else (0, 0.75, 2, 2.75):
            s.kick_at(drive(k * 2.0, 2.0), bar, beat, 0.62)
        for beat in (1, 3):
            s.put(c, bar, beat, 0.42, 0, 0.3)
        root = 25 if i < 2 else 21 if i == 2 else 23
        for beat, long, to in ((0, 1.4, None), (1.5, 0.9, None), (2.5, 1.4, root + 12 if i == 3 else None)):
            s.put(eight_o_eight(root, long * s.beat, to, 4.5), bar, beat, 0.4, 0, 0, True)
        for j in range(16):
            s.put(h, bar, j * 0.25, 0.14 if j % 4 == 2 else 0.07, -0.25)
        s.put(open_hat, bar, 3.5, 0.12, 0.3, 0.2)
    return s.mix(room=1.4)


def after_hours():
    """Night drive: a pulsing bass, gated drums and a slow lead."""
    s = Track(102, 32)
    k, sn, h = kick(55, 0.8, 0.16), snare(), hat(0.03)
    big = np.concatenate([sn, np.zeros(int(0.2 * RATE))])
    big += noise(len(big) / RATE, 500, 6000)[: len(big)] * np.where(t_of(len(big) / RATE)[: len(big)] < 0.26, 0.35, 0)
    big = edges(big)
    chords = [[57, 60, 64, 67], [53, 57, 60, 64], [48, 52, 55, 59], [55, 59, 62, 64]]
    roots = [33, 29, 36, 31]
    lead = [[(0, 76, 2), (2, 74, 1), (3, 72, 1)], [(0, 69, 3), (3, 72, 1)],
            [(0, 74, 1.5), (1.5, 76, 0.5), (2, 79, 2)], [(0, 74, 4)]]
    for bar in range(32):
        i = bar % 4
        drums = 4 <= bar < 28
        s.put(pad(chords[i], 4 * s.beat, 1800), bar, 0, 0.22, 0, 0.35, True)
        for j in range(16):
            note = chords[i][(0, 1, 2, 3, 2, 1)[j % 6]] + 12
            s.put(synth(note, 0.2, 1400 + 120 * min(bar, 16), 0.07), bar, j * 0.25, 0.09,
                  0.5 if j % 2 else -0.5, 0.35, True)
        if 12 <= bar < 28:
            for beat, note, long in lead[i]:
                s.put(rhodes(note, long * s.beat), bar, beat, 0.2, 0, 0.5, True)
                s.put(synth(note, long * s.beat, 2200, 1.2), bar, beat, 0.08, 0.1, 0.5, True)
        if not drums:
            continue
        for j in range(8):
            s.put(synth(roots[i] + (12 if j % 2 else 0), s.beat * 0.45, 700, 0.3), bar, j * 0.5, 0.36, 0, 0, True)
        for beat in (0, 2):
            s.kick_at(k, bar, beat, 0.75)
        for beat in (1, 3):
            s.put(big, bar, beat, 0.45, 0, 0.45)
        for j in range(8):
            s.put(h, bar, j * 0.5, 0.11, 0.3)
    return s.mix(room=2.4)


TRACKS = {"night_shift": night_shift, "concrete": concrete, "redline": redline,
          "after_hours": after_hours}


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, make in TRACKS.items():
        samples = make() * 0.92
        with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
            f.setnchannels(2)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes((samples.T * 32767).astype("<i2").tobytes())
        print(name, round(samples.shape[1] / RATE, 1), "s, rms", round(float(np.sqrt((samples ** 2).mean())), 3))
