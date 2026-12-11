#!/usr/bin/env python3
"""Generates the original HexaBlock sound effects and the music loop.

Dev tool only (standard library, no dependencies). Every sound is built from
sine and triangle waves and a little filtered noise (fixed seed), so the
output is original and has no third-party licence.

Usage: python3 -I tool/generate_sounds.py [--no-music] [output_dir]
Default output_dir: assets/audio (relative to the repository root).
--no-music skips the loop, which takes most of the time.

Output (22050 Hz, mono, 16-bit PCM WAV):
  sfx/<id>.wav    one file per sound effect id
  music/loop.wav  seamless background loop
"""

import math
import random
import struct
import sys
import wave
from pathlib import Path

SAMPLE_RATE = 22050
SFX_PEAK = 0.9
SFX_RMS = 0.14
LOUDNESS_WINDOW_S = 0.4
MUSIC_PEAK = 0.45
FADE_IN_S = 0.003
FADE_OUT_S = 0.025
NOISE_SEED = 20261211


def midi_to_hz(note):
    """Equal-tempered frequency of a MIDI note number (A4 = 69 = 440 Hz)."""
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


def tone(freq, duration, decay=6.0):
    """Sine tone with a soft second harmonic and an exponential decay."""
    count = int(duration * SAMPLE_RATE)
    samples = []
    for i in range(count):
        t = i / SAMPLE_RATE
        wave_value = math.sin(2 * math.pi * freq * t)
        wave_value += 0.25 * math.sin(2 * math.pi * 2 * freq * t)
        samples.append(wave_value * math.exp(-decay * t / duration))
    return samples


def sequence(*parts):
    """Plays the given sample lists one after another."""
    result = []
    for part in parts:
        result.extend(part)
    return result


# ---------------------------------------------------------------------------
# Building blocks of the effects
# ---------------------------------------------------------------------------


def osc(kind, freq_from, freq_to, duration, gain):
    """Sine or triangle whose pitch glides exponentially from one value to another.

    The volume rises in 6 ms, then falls exponentially to silence.
    """
    attack = 0.006
    floor = 0.0001
    count = int(duration * SAMPLE_RATE)
    samples = []
    phase = 0.0
    for i in range(count):
        t = i / SAMPLE_RATE
        freq = freq_from * (freq_to / freq_from) ** (t / duration)
        phase += 2 * math.pi * freq / SAMPLE_RATE
        if kind == "triangle":
            value = 2 / math.pi * math.asin(math.sin(phase))
        else:
            value = math.sin(phase)
        if t < attack:
            level = floor + (gain - floor) * t / attack
        else:
            level = gain * (floor / gain) ** ((t - attack) / (duration - attack))
        samples.append(value * level)
    return samples


def biquad(samples, kind, freq):
    """Filters the samples with a low-pass, high-pass or band-pass biquad."""
    q = 1.0 if kind == "bandpass" else 0.707
    w0 = 2 * math.pi * freq / SAMPLE_RATE
    alpha = math.sin(w0) / (2 * q)
    cosine = math.cos(w0)
    if kind == "lowpass":
        b0, b1, b2 = (1 - cosine) / 2, 1 - cosine, (1 - cosine) / 2
    elif kind == "highpass":
        b0, b1, b2 = (1 + cosine) / 2, -(1 + cosine), (1 + cosine) / 2
    else:
        b0, b1, b2 = alpha, 0.0, -alpha
    a0, a1, a2 = 1 + alpha, -2 * cosine, 1 - alpha
    x1 = x2 = y1 = y2 = 0.0
    result = []
    for x in samples:
        y = (b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0
        x2, x1 = x1, x
        y2, y1 = y1, y
        result.append(y)
    return result


def noise(rng, kind, freq, duration, gain):
    """Filtered white noise that falls exponentially from `gain` to silence."""
    count = int(duration * SAMPLE_RATE)
    floor = 0.0001
    raw = [rng.uniform(-1.0, 1.0) for _ in range(count)]
    filtered = biquad(raw, kind, freq)
    return [
        value * gain * (floor / gain) ** (i / SAMPLE_RATE / duration)
        for i, value in enumerate(filtered)
    ]


class Mix:
    """Sample lists added together, each starting at its own time."""

    def __init__(self):
        self.samples = []

    def add(self, start_s, signal):
        start = int(round(start_s * SAMPLE_RATE))
        missing = start + len(signal) - len(self.samples)
        if missing > 0:
            self.samples.extend([0.0] * missing)
        for i, value in enumerate(signal):
            self.samples[start + i] += value
        return self


def marimba(mix, rng, freq, at=0.0, gain=0.3, duration=0.4):
    """A wooden note: a sine, a short bright overtone and a tap of soft noise."""
    mix.add(at, osc("sine", freq, freq, duration, gain))
    mix.add(at, osc("sine", freq * 3.98, freq * 3.98, 0.09, gain * 0.3))
    mix.add(at, noise(rng, "lowpass", 2500, 0.02, gain * 0.25))


PENTATONIC = [0, 2, 4, 7, 9]


def ladder(k):
    """Pitch of rung k (0 to 15) of a rising pentatonic ladder from 392 Hz."""
    k = min(k, 15)
    semitones = PENTATONIC[k % 5] + 12 * (k // 5)
    return 392.0 * 2.0 ** (semitones / 12)


def step(n):
    """Step `n` (1 to 8) of the ladder: the same note rises with each step."""
    rng = random.Random(NOISE_SEED)
    mix = Mix()
    marimba(mix, rng, ladder(n - 1), 0, 0.32, 0.4)
    return mix.samples


def pick():
    mix = Mix()
    marimba(mix, random.Random(NOISE_SEED), 660, 0, 0.12, 0.12)
    return mix.samples


def place():
    rng = random.Random(NOISE_SEED)
    mix = Mix()
    marimba(mix, rng, 330, 0, 0.36, 0.22)
    mix.add(0, noise(rng, "lowpass", 900, 0.04, 0.25))
    return mix.samples


def fit_place():
    rng = random.Random(NOISE_SEED)
    mix = Mix()
    marimba(mix, rng, 392, 0, 0.34, 0.2)
    marimba(mix, rng, 587, 0.07, 0.34, 0.35)
    return mix.samples


def fit_remove():
    rng = random.Random(NOISE_SEED)
    mix = Mix()
    mix.add(0, noise(rng, "bandpass", 900, 0.14, 0.16))
    marimba(mix, rng, 494, 0.02, 0.16, 0.18)
    return mix.samples


def turn():
    rng = random.Random(NOISE_SEED)
    mix = Mix()
    mix.add(0, noise(rng, "highpass", 2000, 0.03, 0.2))
    marimba(mix, rng, 523, 0, 0.1, 0.08)
    return mix.samples


def spawn():
    return osc("sine", 620, 990, 0.09, 0.14)


def complete():
    rng = random.Random(NOISE_SEED)
    mix = Mix()
    for i in range(5):
        marimba(mix, rng, ladder(3 + i), i * 0.055, 0.28, 0.55)
    return mix.samples


def rejected():
    """A low thud, clearly lower than every other effect."""
    rng = random.Random(NOISE_SEED)
    mix = Mix()
    mix.add(0, osc("triangle", 175, 75, 0.2, 0.75))
    mix.add(0, osc("sine", 120, 55, 0.22, 0.5))
    mix.add(0, noise(rng, "lowpass", 320, 0.07, 0.5))
    return mix.samples


def warn():
    rng = random.Random(NOISE_SEED)
    mix = Mix()
    marimba(mix, rng, 440, 0, 0.25, 0.25)
    marimba(mix, rng, 440, 0.16, 0.25, 0.3)
    return mix.samples


def win():
    rng = random.Random(NOISE_SEED)
    mix = Mix()
    for i, freq in enumerate([523, 659, 784, 1047]):
        marimba(mix, rng, freq, i * 0.12, 0.34, 0.6)
    for freq in [523, 659, 784, 1047, 1319]:
        mix.add(0.5, osc("triangle", freq, freq, 1.3, 0.09))
        marimba(mix, rng, freq, 0.5, 0.16, 1.2)
    return mix.samples


def lose():
    mix = Mix()
    for i, freq in enumerate([392, 330, 262]):
        mix.add(i * 0.24, osc("triangle", freq, freq * 0.985, 0.5, 0.32))
    mix.add(0.72, osc("triangle", 131, 128, 1.0, 0.35))
    mix.add(0.72, osc("sine", 196, 192, 1.0, 0.25))
    return mix.samples


def game_over():
    return sequence(
        tone(midi_to_hz(69), 0.09, 4),
        tone(midi_to_hz(65), 0.09, 4),
        tone(midi_to_hz(62), 0.09, 4),
        tone(midi_to_hz(57), 0.13, 4),
    )


# ---------------------------------------------------------------------------
# Finishing
# ---------------------------------------------------------------------------

# Loudness of each effect relative to the others (1.0 when not listed).
LEVELS = {
    "pick": 0.7,
    "turn": 0.7,
    "spawn": 0.8,
    "rejected": 1.1,
}


def fade_in(samples, seconds):
    """Ramps the start of the samples linearly from silence, in place."""
    count = int(seconds * SAMPLE_RATE)
    for i in range(min(count, len(samples))):
        samples[i] *= i / count


def fade_out(samples, seconds):
    """Ramps the end of the samples linearly down to silence, in place."""
    count = int(seconds * SAMPLE_RATE)
    for i in range(min(count, len(samples))):
        samples[len(samples) - 1 - i] *= i / count


def normalise(samples, peak):
    """Scales the samples so the loudest one has the given peak (silence is kept)."""
    highest = max(abs(s) for s in samples)
    if highest == 0:
        return list(samples)
    return [s * peak / highest for s in samples]


def rms(samples):
    return math.sqrt(sum(s * s for s in samples) / len(samples))


def finish_effect(effect_id, samples):
    """Fades the edges (no clicks), then sets the loudness without clipping.

    The loudness is the RMS of the first LOUDNESS_WINDOW_S, so long tails do not
    make a sound louder. A sound that would pass SFX_PEAK is limited by its peak.
    """
    result = list(samples)
    fade_in(result, FADE_IN_S)
    fade_out(result, FADE_OUT_S)
    head = result[: int(LOUDNESS_WINDOW_S * SAMPLE_RATE)]
    gain = SFX_RMS * LEVELS.get(effect_id, 1.0) / rms(head)
    gain = min(gain, SFX_PEAK / max(abs(s) for s in result))
    return [s * gain for s in result]


def effects():
    """One entry per sound effect id of the sound contract."""
    table = {
        "pick": pick(),
        "place": place(),
        "fit-place": fit_place(),
        "fit-remove": fit_remove(),
        "turn": turn(),
        "spawn": spawn(),
        "complete": complete(),
        "rejected": rejected(),
        "warn": warn(),
        "win": win(),
        "lose": lose(),
        "game-over": game_over(),
    }
    for n in range(1, 9):
        table[f"step-{n}"] = step(n)
    return table


def smoothstep(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


def music():
    """A 16 s Am - F - C - G loop: soft pads plus a plucked arpeggio.

    Notes that ring past the end of the loop wrap around to its start, so
    the last sample continues smoothly into the first one.
    """
    chord_s = 4.0
    total = int(4 * chord_s * SAMPLE_RATE)
    buffer = [0.0] * total
    chords = [
        (45, [57, 60, 64]),  # Am
        (41, [57, 60, 65]),  # F
        (48, [55, 60, 64]),  # C
        (43, [55, 59, 62]),  # G
    ]

    def add(start_s, signal):
        start = int(start_s * SAMPLE_RATE)
        for i, value in enumerate(signal):
            buffer[(start + i) % total] += value

    for index, (bass, notes) in enumerate(chords):
        start_s = index * chord_s
        attack_s, release_s = 0.8, 1.2
        length = int((chord_s + release_s) * SAMPLE_RATE)
        for note in [bass] + notes:
            freq = midi_to_hz(note)
            level = 0.5 if note == bass else 0.3
            signal = []
            for i in range(length):
                t = i / SAMPLE_RATE
                envelope = smoothstep(t / attack_s)
                if t > chord_s:
                    envelope *= 1 - smoothstep((t - chord_s) / release_s)
                signal.append(level * envelope * math.sin(2 * math.pi * freq * t))
            add(start_s, signal)

        arpeggio = notes + [notes[1]]
        step_s = chord_s / 8
        for step_index in range(8):
            note = arpeggio[step_index % len(arpeggio)] + 12
            pluck = tone(midi_to_hz(note), 1.0, decay=5.0)
            fade_in(pluck, 0.01)
            add(start_s + step_index * step_s, [0.22 * s for s in pluck])

    return normalise(buffer, MUSIC_PEAK)


def write_wav(path, samples):
    path.parent.mkdir(parents=True, exist_ok=True)
    frames = b"".join(
        struct.pack("<h", int(round(max(-1.0, min(1.0, s)) * 32767))) for s in samples
    )
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(SAMPLE_RATE)
        out.writeframes(frames)


def report(path, samples):
    duration_ms = len(samples) * 1000 / SAMPLE_RATE
    peak = max(abs(s) for s in samples)
    size_kb = path.stat().st_size / 1024
    print(f"{path.name:18} {duration_ms:8.0f} ms  peak {peak:.2f}  {size_kb:7.1f} KB")


def main():
    args = sys.argv[1:]
    with_music = "--no-music" not in args
    folders = [arg for arg in args if arg != "--no-music"]
    default_dir = Path(__file__).resolve().parent.parent / "assets" / "audio"
    out_dir = Path(folders[0]) if folders else default_dir

    for effect_id, samples in effects().items():
        finished = finish_effect(effect_id, samples)
        path = out_dir / "sfx" / f"{effect_id}.wav"
        write_wav(path, finished)
        report(path, finished)

    if with_music:
        loop = music()
        path = out_dir / "music" / "loop.wav"
        write_wav(path, loop)
        report(path, loop)


if __name__ == "__main__":
    main()
