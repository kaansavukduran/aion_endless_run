"""Render the original 30-second Fener Taslağı loop without samples."""

from pathlib import Path
import subprocess
import tempfile
import wave

import numpy as np


RATE = 32_000
BEAT = 60 / 96
BARS = 12
LENGTH = round(BARS * 4 * BEAT * RATE)
OUT = Path(__file__).resolve().parents[1] / "assets/audio/mission1-workshop.ogg"

# An original C-Dorian melody. Each entry is a beat offset, MIDI note, and
# note length in beats. The last phrase resolves softly into the first bar.
MELODY = [
    [(0.5, 72, .55), (1.5, 75, .45), (2.25, 79, .55), (3.5, 81, .35)],
    [(0.0, 77, .65), (1.5, 75, .5), (2.0, 74, .55), (3.0, 72, .8)],
    [(0.5, 70, .55), (1.5, 74, .45), (2.25, 77, .55), (3.5, 79, .35)],
    [(0.0, 75, .8), (1.75, 74, .45), (2.5, 69, .55), (3.25, 67, .65)],
    [(0.5, 72, .55), (1.5, 75, .45), (2.25, 81, .6), (3.5, 82, .4)],
    [(0.0, 81, .7), (1.5, 77, .5), (2.25, 75, .45), (3.0, 72, .65)],
    [(0.5, 70, .55), (1.5, 74, .45), (2.25, 77, .55), (3.5, 81, .4)],
    [(0.0, 79, .7), (1.75, 77, .45), (2.5, 74, .55), (3.25, 67, .65)],
    [(0.5, 72, .6), (1.5, 79, .45), (2.25, 84, .55), (3.5, 81, .4)],
    [(0.0, 77, .6), (1.5, 75, .45), (2.25, 74, .55), (3.0, 72, .75)],
    [(0.5, 74, .6), (1.5, 77, .45), (2.25, 81, .6), (3.5, 79, .4)],
    [(0.0, 75, .65), (1.5, 74, .5), (2.25, 69, .5), (3.0, 67, .7)],
]
CHORDS = [
    (48, 55, 63, 67), (41, 53, 60, 69), (46, 53, 62, 65), (43, 53, 58, 62),
    (48, 55, 63, 69), (41, 53, 60, 67), (46, 53, 62, 65), (43, 53, 58, 62),
    (48, 55, 63, 67), (41, 53, 60, 69), (46, 53, 62, 65), (43, 53, 58, 62),
]


def synth(note: float, duration: float, voice: str) -> np.ndarray:
    t = np.arange(round(duration * RATE)) / RATE
    phase = 2 * np.pi * (440 * 2 ** ((note - 69) / 12)) * t
    if voice == "chime":
        signal = np.sin(phase) * np.exp(-5 * t)
        signal += .28 * np.sin(2.005 * phase) * np.exp(-9 * t)
        signal += .09 * np.sin(3.99 * phase) * np.exp(-18 * t)
    elif voice == "wood":
        signal = (np.sin(phase) + .55 * np.sin(2.71 * phase)) * np.exp(-33 * t)
    elif voice == "bass":
        signal = (np.sin(phase) + .22 * np.sin(2 * phase)) * np.exp(-3.5 * t)
    else:
        signal = (np.sin(phase) + .18 * np.sin(2 * phase)) * np.exp(-3.1 * t)
    return signal * np.minimum(1, t / .007) * np.minimum(1, (duration - t) / .07)


def add(loop: np.ndarray, start: float, note: float, length: float,
        voice: str, volume: float, pan: float) -> None:
    waveform = synth(note, length, voice) * volume
    indexes = (round(start * RATE) + np.arange(len(waveform))) % LENGTH
    stereo = np.sqrt([1 - pan, pan])
    loop[indexes] += waveform[:, None] * stereo


def main() -> None:
    loop = np.zeros((LENGTH, 2))
    for bar, (phrase, chord) in enumerate(zip(MELODY, CHORDS, strict=True)):
        start = bar * 4 * BEAT
        for offset, note, beats in phrase:
            add(loop, start + offset * BEAT, note, beats * BEAT + .34, "chime", .19, .65)
            add(loop, start + offset * BEAT + .135, note, .32, "chime", .029, .19)
        add(loop, start, chord[0] - 12, 1.1, "bass", .22, .5)
        add(loop, start + 2.25 * BEAT, chord[1] - 12, .84, "bass", .135, .5)
        for tone, offset in zip(chord[1:], (.75, 1.75, 2.75), strict=True):
            add(loop, start + offset * BEAT, tone, .87, "plucked", .084, .3)
        for offset, pitch, strength in ((0, 49, .085), (1.5, 59, .06), (2, 52, .07), (3.5, 61, .045)):
            add(loop, start + offset * BEAT, pitch, .17, "wood", strength, .56)
    loop *= .67 / np.max(np.abs(loop))
    with tempfile.TemporaryDirectory() as directory:
        raw = Path(directory) / "workshop.wav"
        with wave.open(str(raw), "wb") as stream:
            stream.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
            stream.writeframes((loop * 32767).astype("<i2").tobytes())
        subprocess.run([
            "ffmpeg", "-v", "error", "-y", "-i", str(raw), "-c:a", "libvorbis",
            "-q:a", "4", str(OUT),
        ], check=True)


if __name__ == "__main__":
    main()
