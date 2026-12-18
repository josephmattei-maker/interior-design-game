# Makes the sound and music files as new versions of Joseph's examples. sfx/fire.wav and
# sfx/birds.wav are not made here: Joseph kept the ones the game already had.
# The examples stay in docs/references/audio (not in git); tools/decode_mp3.gd turns them into WAV.
# Run from the project folder: py assets/audio/make_audio.py
import os
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCES = os.path.join(HERE, "..", "..", "docs", "references", "audio", "wav")
RATE = 44100
MUSIC_RATE = 32000
rng = np.random.default_rng(21)


def load(name):
    """A source as stereo samples from -1 to 1, shape (frames, 2)."""
    with wave.open(os.path.join(SOURCES, name + ".wav")) as f:
        data = np.frombuffer(f.readframes(f.getnframes()), "<i2")
        return data.reshape(-1, f.getnchannels()).astype(float) / 32768


def save(path, samples, rate=RATE, peak=None, rms=None):
    """Writes at a set peak (short sounds) or average level in dB (long ones)."""
    if rms is not None:
        samples = samples * 10 ** (rms / 20) / np.sqrt((samples ** 2).mean())
        samples = 0.95 * np.tanh(samples / 0.95)
    else:
        samples = samples / np.abs(samples).max() * peak
    if samples.ndim == 2 and np.abs(samples[:, 0] - samples[:, 1]).max() < 0.002:
        samples = samples[:, 0]
    out = os.path.join(HERE, path + ".wav")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with wave.open(out, "wb") as f:
        f.setnchannels(1 if samples.ndim == 1 else 2)
        f.setsampwidth(2)
        f.setframerate(rate)
        f.writeframes((samples * 32767).astype("<i2").tobytes())


def pitch(samples, semitones):
    """Plays faster or slower, which moves the pitch with it."""
    step = 2 ** (semitones / 12)
    at = np.arange(0, len(samples) - 1, step)
    return np.stack([np.interp(at, np.arange(len(samples)), samples[:, c]) for c in (0, 1)], 1)


def shape(samples, low_db=0.0, high_db=0.0, cut_below=25.0):
    """Turns the bass and treble up or down."""
    n = len(samples) + 4096
    hz = np.fft.rfftfreq(n, 1 / RATE)
    low = 1 / (1 + (hz / 250) ** 2)
    high = 1 - 1 / (1 + (hz / 3000) ** 2)
    gain = 10 ** ((low_db * low + high_db * high) / 20)
    gain *= 1 / (1 + (cut_below / np.maximum(hz, 1)) ** 6)
    return np.fft.irfft(np.fft.rfft(samples, n, axis=0) * gain[:, None], n, axis=0)[: len(samples)]


def room(samples, wet, seconds, tail=True):
    """A small room round the sound, a little different in each ear."""
    t = np.arange(int(seconds * RATE)) / RATE
    air = rng.standard_normal((len(t), 2)) * np.exp(-t / (seconds / 6))[:, None]
    air[: int(0.008 * RATE)] = 0
    air /= np.sqrt((air ** 2).sum(0))
    n = len(samples) + len(air)
    echo = np.fft.irfft(np.fft.rfft(samples, n, axis=0) * np.fft.rfft(air, n, axis=0), n, axis=0)
    out = echo * wet
    out[: len(samples)] += samples
    return out if tail else out[: len(samples)]


def fade(samples, in_s=0.002, out_s=0.03):
    out = samples.copy()
    a, b = min(int(in_s * RATE), len(out)), min(int(out_s * RATE), len(out) // 2)
    out[:a] *= np.linspace(0, 1, a)[:, None]
    out[-b:] *= np.linspace(1, 0, b)[:, None]
    return out


def trim(samples, start=0.04, end=0.004, lead=0.003):
    """Cuts the dead space before the sound starts and after it has died away."""
    loud = np.abs(samples).max(1)
    first = np.argmax(loud > loud.max() * start)
    last = len(loud) - np.argmax(loud[::-1] > loud.max() * end)
    return fade(samples[max(first - int(lead * RATE), 0): last], out_s=min(0.05, (last - first) / RATE / 4))


# --- Short sounds ---------------------------------------------------------------------------------

def footsteps():
    """Cuts the walk into single steps, then makes each new step from two of them."""
    walk = load("footsteps")
    hop = int(0.005 * RATE)
    loud = np.array([np.abs(walk[i:i + hop]).max() for i in range(0, len(walk) - hop, hop)])
    starts, i = [], 0
    while i < len(loud):
        if loud[i] > 0.12 and (i < 4 or loud[i - 4:i].max() < 0.12):
            starts.append(i * hop)
            i += int(0.3 * RATE / hop)
        else:
            i += 1
    steps = []
    for a, b in zip(starts, starts[1:] + [len(walk)]):
        step = walk[max(a - int(0.004 * RATE), 0): min(a + int(0.38 * RATE), b - int(0.03 * RATE))]
        steps.append(fade(step, out_s=0.08))
    # The most ordinary steps: neither stamps nor scuffs.
    peaks = np.array([np.abs(s).max() for s in steps])
    plain = np.argsort(np.abs(peaks - np.median(peaks)))[:24]
    for n in range(12):
        main, under = steps[plain[n]], steps[plain[12 + n]]
        length = min(len(main), len(under))
        made = main[:length] + under[:length] * 0.3
        made = pitch(made, rng.uniform(-0.9, 0.9))
        made = shape(made, rng.uniform(-2, 2), rng.uniform(-3, 1), cut_below=45)
        made = fade(room(made, 0.05, 0.18, tail=False), out_s=0.08)
        level = np.sqrt((made[: int(0.12 * RATE)] ** 2).mean())
        made *= min(0.1 / level, 0.85 / np.abs(made).max())
        save("sfx/step_%d" % (n + 1), made, peak=np.abs(made).max())
    return len(starts)


def doors():
    for name, source in (("door_open", "door_open"), ("door_close", "door_close")):
        example = trim(load(source), start=0.06 if name == "door_open" else 0.04, end=0.01)
        for n, (semitones, low, high) in enumerate([(-0.9, 1.5, -2), (-0.3, -1, 0), (0.7, -2, 1.5)]):
            made = shape(pitch(example, semitones), low, high)
            save("sfx/%s_%d" % (name, n + 1), fade(room(made, 0.09, 0.35), out_s=0.15), peak=0.7)


def light_switch():
    click = trim(load("switch"), start=0.08, end=0.02)
    for n, (semitones, high) in enumerate([(-0.8, -1.5), (0.3, 0.0), (1.1, -0.5)]):
        made = shape(pitch(click, semitones), rng.uniform(-1, 1), high)
        save("sfx/switch_%d" % (n + 1), fade(room(made, 0.05, 0.12), out_s=0.03), peak=0.65)


def night():
    """A night outdoors, from two stretches of the example laid over each other."""
    example = load("night")
    length = min(int(60 * RATE), len(example) * 2 // 3)
    edge = int(5 * RATE)
    loop = np.zeros((length, 2))
    for start, loud, semitones in ((0, 1.0, -0.5), (length // 2, 0.6, 0.4)):
        source = pitch(example, semitones)
        part = tiled(np.roll(source, -start, axis=0), length + edge, 3.0)
        part[:edge] *= np.sin(np.linspace(0, np.pi / 2, edge))[:, None]
        part[-edge:] *= np.cos(np.linspace(0, np.pi / 2, edge))[:, None]
        place(loop, start, part * loud)
    save("sfx/night", loop, rms=-30)


def ui_and_cues():
    tick = trim(load("select_short"), start=0.05, end=0.01)
    save("sfx/ui_tick", fade(room(shape(pitch(tick, -1.3), 1, -2), 0.06, 0.05), out_s=0.015), peak=0.6)
    select = trim(load("select_long"), end=0.015)
    save("sfx/ui_select", fade(room(shape(pitch(select, 1.2), 0, -1), 0.07, 0.12)), peak=0.6)
    refused = trim(load("rejection"), end=0.015)
    save("sfx/refused", fade(room(shape(pitch(refused, -1.2), 1, -1.5), 0.07, 0.15)), peak=0.6)
    thud = trim(load("thud"), start=0.08, end=0.01)
    for n, semitones in enumerate([-1.0, 0.2, 1.1]):
        made = shape(pitch(thud, semitones), rng.uniform(-2, 1), rng.uniform(-2, 2))
        save("sfx/thud_%d" % (n + 1), fade(room(made, 0.06, 0.2)), peak=0.7)
    gold = trim(load("gold"), end=0.012)
    made = pitch(gold, 1.5)
    later = pitch(gold, -2.0)
    both = np.zeros((max(len(made), len(later) + 3000), 2))
    both[: len(made)] += made
    both[3000: 3000 + len(later)] += later * 0.3
    save("sfx/gold", fade(room(shape(both, 0, -2), 0.1, 0.5), out_s=0.3), peak=0.6)


def level_up():
    example = trim(load("level_up"), end=0.012)
    made = shape(pitch(example, -1.0), 0, -2)
    save("sfx/level_up", fade(room(made, 0.1, 0.5), out_s=0.25), peak=0.65)


# --- Long sounds and music ------------------------------------------------------------------------

def place(into, at, samples):
    """Adds samples into a loop, wrapping past the end so it has no seam."""
    index = (np.arange(len(samples)) + at) % len(into)
    np.add.at(into, index, samples)


def smear(samples, seconds, window=0.35):
    """Stretches a sound into a smooth wash (the 'paulstretch' method)."""
    size = int(window * RATE)
    hop = size // 4
    ramp = np.hanning(size)[:, None]
    out = np.zeros((int(seconds * RATE) + size, 2))
    frames = int(seconds * RATE) // hop + 1
    for n, a in enumerate(np.linspace(0, len(samples) - size - 1, frames).astype(int)):
        spectrum = np.abs(np.fft.rfft(samples[a:a + size] * ramp, axis=0))
        turned = spectrum * np.exp(2j * np.pi * rng.random(spectrum.shape))
        out[n * hop: n * hop + size] += np.fft.irfft(turned, size, axis=0) * ramp
    return out[: int(seconds * RATE)]


def tiled(samples, length, overlap):
    """Repeats a sound with soft joins until it fills the length."""
    edge = int(overlap * RATE)
    piece = samples.copy()
    piece[:edge] *= np.sin(np.linspace(0, np.pi / 2, edge))[:, None]
    piece[-edge:] *= np.cos(np.linspace(0, np.pi / 2, edge))[:, None]
    out = np.zeros((length, 2))
    for a in range(0, length, len(piece) - edge):
        part = piece[: length - a]
        out[a: a + len(part)] += part
    return out


def main_theme():
    """About four minutes of slow pads: the example's sound, moving through eight new chords."""
    pads = load("pads")[int(1.5 * RATE):]
    section, cross = 30.0, 8.0
    chords = [0, -5, -3, 2, 0, -7, -4, -2]
    loop = np.zeros((int(section * len(chords) * RATE), 2))
    for n, semitones in enumerate(chords):
        source = pitch(pads, semitones)
        start = int(rng.uniform(0, len(source) - 9 * RATE))
        wash = smear(source[start: start + 9 * RATE], section + cross)
        detail = tiled(np.roll(source, -start, axis=0), len(wash), 2.0)
        part = wash / wash.std() * 0.8 + detail / detail.std() * 0.45
        edge = int(cross * RATE)
        part[:edge] *= np.sin(np.linspace(0, np.pi / 2, edge))[:, None]
        part[-edge:] *= np.cos(np.linspace(0, np.pi / 2, edge))[:, None]
        place(loop, int(n * section * RATE), part)
    save_music("main_theme", loop, rms=-20)


def save_music(name, loop, rms):
    keep = int(len(loop) * MUSIC_RATE / RATE)
    spectrum = np.fft.rfft(loop, axis=0)[: keep // 2 + 1]
    save("music/" + name, np.fft.irfft(spectrum, keep, axis=0), rate=MUSIC_RATE, rms=rms)


def onsets(samples, hop=512, size=2048):
    """How much new sound starts at each moment."""
    mono = samples.mean(1)
    frames = np.array([np.abs(np.fft.rfft(mono[a:a + size] * np.hanning(size)))
                       for a in range(0, len(mono) - size, hop)])
    return np.maximum(np.diff(np.log1p(frames), axis=0), 0).sum(1)


def flute():
    """The flute's own notes, played in a new order and a tone lower."""
    example = pitch(load("flute"), -2)
    strength = onsets(example)
    cuts = [0]
    for i in range(2, len(strength) - 2):
        if strength[i] == strength[i - 2:i + 3].max() and strength[i] > np.percentile(strength, 93):
            if (i * 512 - cuts[-1]) > 0.55 * RATE:
                cuts.append(i * 512)
    cuts.append(len(example))
    edge = int(0.12 * RATE)
    notes = [example[max(a - edge, 0): b] for a, b in zip(cuts, cuts[1:]) if b - a > edge * 2]
    order, at = [], 0
    while at < 60 * RATE:
        # Mostly the next note along, sometimes a jump: new phrases that still sound played.
        pick = (order[-1] + 1) % len(notes) if order and rng.random() < 0.5 \
            else int(rng.integers(len(notes)))
        order.append(pick)
        at += len(notes[pick]) - edge
    loop = np.zeros((at, 2))
    at = 0
    for pick in order:
        note = notes[pick].copy()
        note[:edge] *= np.sin(np.linspace(0, np.pi / 2, edge))[:, None]
        note[-edge:] *= np.cos(np.linspace(0, np.pi / 2, edge))[:, None]
        place(loop, at, note)
        at += len(note) - edge
    echoed = room(loop, 0.18, 1.8)
    loop = np.zeros_like(loop)
    place(loop, 0, echoed)
    save_music("flute_rain", loop, rms=-21)


def beat_tune(name, source, semitones, order):
    """A tune cut into its bars and put back together in a new order."""
    example = shape(pitch(load(source), semitones), 0, -3)
    strength = onsets(example)
    strength = strength - strength.mean()
    like = np.correlate(strength, strength, "full")[len(strength) - 1:]
    low, high = int(1.6 * RATE / 512), int(4.4 * RATE / 512)
    lag = low + int(np.argmax(like[low:high]))
    # Refine the bar length on the fourth repeat, which pins it down four times as closely.
    near = lag * 4 - 4 + int(np.argmax(like[lag * 4 - 4: lag * 4 + 5]))
    bar = near * 512 // 4
    first = np.argmax(np.abs(example).max(1) > 0.05)
    loudness = np.abs(example).max(1)
    last = len(loudness) - np.argmax(loudness[::-1] > loudness.max() * 0.2)
    count = max(int(round((last - first) / bar)), 1)
    edge = int(0.012 * RATE)
    loop = np.zeros((bar * len(order), 2))
    for n, pick in enumerate(order):
        a = first + (pick % count) * bar
        piece = example[max(a - edge, 0): a + bar + edge].copy()
        piece[:edge] *= np.linspace(0, 1, edge)[:, None]
        piece[-edge:] *= np.linspace(1, 0, edge)[:, None]
        place(loop, n * bar - edge, piece)
    echoed = room(loop, 0.1, 0.9)
    loop = np.zeros_like(loop)
    place(loop, 0, echoed)
    save_music(name, loop, rms=-19)
    print(name, "bar %.2fs, %d bars in the example" % (bar / RATE, count))


def room_tone():
    """The quiet of a room, from two stretches of the example laid over each other."""
    example = load("room_tone")[int(2 * RATE): int(48 * RATE)]
    length = int(36 * RATE)
    loop = np.zeros((length, 2))
    edge = int(4 * RATE)
    for start, loud in ((0, 1.0), (int(9 * RATE), 0.6)):
        part = example[start: start + length + edge].copy()
        part[:edge] *= np.sin(np.linspace(0, np.pi / 2, edge))[:, None]
        part[-edge:] *= np.cos(np.linspace(0, np.pi / 2, edge))[:, None]
        place(loop, start, part * loud)
    spectrum = np.fft.rfft(loop, axis=0)
    hz = np.fft.rfftfreq(length, 1 / RATE)
    spectrum *= (1 / (1 + (30 / np.maximum(hz, 1)) ** 4))[:, None]
    quiet = np.fft.irfft(spectrum, length, axis=0)
    save("sfx/room_tone", quiet, rms=-32)


if __name__ == "__main__":
    print(footsteps(), "steps found")
    doors()
    ui_and_cues()
    light_switch()
    room_tone()
    night()
    main_theme()
    flute()
    beat_tune("sunny_steps", "loop6", -2, [0, 1, 2, 3, 4, 5, 2, 3, 0, 1, 6, 7, 4, 5, 6, 7])
    beat_tune("bright_drive", "loop7", 1, [0, 1, 2, 3, 6, 7, 4, 5, 8, 9, 10, 11, 6, 7, 10, 11])
    level_up()
