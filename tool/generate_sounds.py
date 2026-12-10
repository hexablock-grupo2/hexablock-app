#!/usr/bin/env python3
"""Generates the original HexaBlock sound effects and the music loop.

Dev tool only (standard library, no dependencies). Every sound is built from
sine waves, so the output is original and has no third-party licence.

Usage: python3 -I tool/generate_sounds.py [output_dir]
Default output_dir: assets/audio (relative to the repository root).

Output (22050 Hz, mono, 16-bit PCM WAV):
  sfx/<id>.wav    one file per sound effect id
  music/loop.wav  seamless background loop
"""

import math
import struct
import sys
import wave
from pathlib import Path

SAMPLE_RATE = 22050
SFX_PEAK = 0.7
MUSIC_PEAK = 0.45
FADE_IN_S = 0.005
FADE_OUT_S = 0.03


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


def chirp(freq_from, freq_to, duration, decay=3.0):
    """Sine whose frequency glides linearly from one value to another."""
    count = int(duration * SAMPLE_RATE)
    samples = []
    phase = 0.0
    for i in range(count):
        t = i / SAMPLE_RATE
        freq = freq_from + (freq_to - freq_from) * (i / count)
        phase += 2 * math.pi * freq / SAMPLE_RATE
        samples.append(math.sin(phase) * math.exp(-decay * t / duration))
    return samples


def buzz(freq, duration):
    """Low, slightly rough tone (sine plus odd harmonics) for refusals."""
    count = int(duration * SAMPLE_RATE)
    samples = []
    for i in range(count):
        t = i / SAMPLE_RATE
        value = math.sin(2 * math.pi * freq * t)
        value += 0.4 * math.sin(2 * math.pi * 3 * freq * t)
        value += 0.2 * math.sin(2 * math.pi * 5 * freq * t)
        samples.append(value * math.exp(-2.0 * t / duration))
    return samples


def sequence(*parts):
    """Plays the given sample lists one after another."""
    result = []
    for part in parts:
        result.extend(part)
    return result


def finish_effect(samples):
    """Fades the edges (no clicks) and scales the peak to SFX_PEAK."""
    fade_out = int(FADE_OUT_S * SAMPLE_RATE)
    result = list(samples)
    fade_in(result, FADE_IN_S)
    for i in range(min(fade_out, len(result))):
        result[len(result) - 1 - i] *= i / fade_out
    return normalise(result, SFX_PEAK)


def fade_in(samples, seconds):
    """Ramps the start of the samples linearly from silence, in place."""
    count = int(seconds * SAMPLE_RATE)
    for i in range(min(count, len(samples))):
        samples[i] *= i / count


def normalise(samples, peak):
    """Scales the samples so the loudest one has the given peak (silence is kept)."""
    highest = max(abs(s) for s in samples)
    if highest == 0:
        return list(samples)
    return [s * peak / highest for s in samples]


def effects():
    """One entry per sound effect id of the sound contract."""
    c5, e5, g5, c6, e6 = (midi_to_hz(n) for n in (72, 76, 79, 84, 88))
    return {
        "place": sequence(tone(midi_to_hz(67), 0.06), tone(midi_to_hz(72), 0.09)),
        "clear": sequence(
            tone(c5, 0.07, 5), tone(e5, 0.07, 5), tone(g5, 0.07, 5), tone(c6, 0.15, 5)
        ),
        "merge": sequence(tone(midi_to_hz(64), 0.08), tone(midi_to_hz(71), 0.14)),
        "spawn": tone(midi_to_hz(79), 0.08, 8),
        "stack-merge": chirp(300, 650, 0.18),
        "complete": sequence(
            tone(c5, 0.08, 4),
            tone(e5, 0.08, 4),
            tone(g5, 0.08, 4),
            tone(c6, 0.08, 4),
            tone(e6, 0.08, 4),
        ),
        "fit-place": sequence(tone(midi_to_hz(60), 0.04, 8), tone(midi_to_hz(67), 0.08, 8)),
        "fit-remove": chirp(520, 300, 0.12),
        "rejected": sequence(buzz(130, 0.09), buzz(110, 0.13)),
        "game-over": sequence(
            tone(midi_to_hz(69), 0.09, 4),
            tone(midi_to_hz(65), 0.09, 4),
            tone(midi_to_hz(62), 0.09, 4),
            tone(midi_to_hz(57), 0.13, 4),
        ),
    }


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
        for step in range(8):
            note = arpeggio[step % len(arpeggio)] + 12
            pluck = tone(midi_to_hz(note), 1.0, decay=5.0)
            fade_in(pluck, 0.01)
            add(start_s + step * step_s, [0.22 * s for s in pluck])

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
    default_dir = Path(__file__).resolve().parent.parent / "assets" / "audio"
    out_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else default_dir

    for effect_id, samples in effects().items():
        finished = finish_effect(samples)
        path = out_dir / "sfx" / f"{effect_id}.wav"
        write_wav(path, finished)
        report(path, finished)

    loop = music()
    path = out_dir / "music" / "loop.wav"
    write_wav(path, loop)
    report(path, loop)


if __name__ == "__main__":
    main()
