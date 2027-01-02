"""Writes the music loops in audio/ from scratch: plucked strings, pads and drums, all computed.

Run: python3 tools/make_music.py  (needs numpy and ffmpeg with libvorbis)
Every note's tail wraps round to the start, so the loops have no seam.
"""
import os
import subprocess
import sys

import numpy as np

RATE = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
rng = np.random.default_rng(7)


def hz(note):
    """MIDI note number to frequency."""
    return 440.0 * 2 ** ((note - 69) / 12)


class Loop:
    def __init__(self, bpm, bars):
        self.beat = 60.0 / bpm
        self.n = int(round(bars * 4 * self.beat * RATE))
        self.mix = np.zeros(self.n)

    def add(self, sound, beat, gain=1.0):
        at = int(round(beat * self.beat * RATE))
        idx = (at + np.arange(len(sound))) % self.n
        np.add.at(self.mix, idx, sound * gain)


def t_of(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def pluck(note, seconds=1.6, bright=0.5):
    """A plucked string: a few partials, the higher ones dying sooner."""
    t = t_of(seconds)
    f = hz(note)
    out = np.zeros(len(t))
    for k in range(1, 9):
        if f * k > RATE * 0.45:
            break
        out += np.sin(2 * np.pi * f * k * t * (1 + 0.0002 * k * k)) * bright ** (k - 1) * np.exp(-t * (1.8 + 1.5 * k))
    return out * np.minimum(1, t * 250) * np.clip((seconds - t) * 20, 0, 1)


def pad(note, seconds):
    """A soft held tone with a slow start and end."""
    t = t_of(seconds)
    f = hz(note)
    out = sum(np.sin(2 * np.pi * f * d * t + p) for d, p in ((1, 0), (1.004, 1), (0.996, 2))) / 3
    out += 0.25 * np.sin(2 * np.pi * 2 * f * t)
    return out * np.clip(t / 0.7, 0, 1) * np.clip((seconds - t) / 0.9, 0, 1)


def drum(f, seconds=0.35, snap=0.2):
    t = t_of(seconds)
    body = np.sin(2 * np.pi * (f * t + f * 0.06 * (1 - np.exp(-t * 30)))) * np.exp(-t * 11)
    return body + snap * rng.normal(0, 1, len(t)) * np.exp(-t * 70)


def tick(seconds=0.07):
    t = t_of(seconds)
    noise = rng.normal(0, 1, len(t))
    return np.diff(noise, prepend=0) * np.exp(-t * 75) * 0.5


def bowed(note, seconds):
    """A tense, trembling string."""
    t = t_of(seconds)
    f = hz(note)
    out = sum(np.sin(2 * np.pi * f * k * t) / k ** 1.4 for k in range(1, 6))
    return out * (0.65 + 0.35 * np.sin(2 * np.pi * 9 * t)) * np.clip(t / 0.08, 0, 1) * np.clip((seconds - t) / 0.15, 0, 1)


def calm():
    """Title and map: a slow walk in G over a pad."""
    song = Loop(80, 16)
    chords = [(43, 59, 62, 67), (38, 57, 62, 66), (40, 59, 64, 67), (36, 60, 64, 67)] * 3 + \
             [(36, 60, 64, 67), (43, 59, 62, 67), (38, 57, 62, 66), (43, 59, 62, 67)]
    tune = {0: [(0, 74), (1.5, 71), (2, 67)], 1: [(0, 69), (2, 74)], 2: [(0, 76), (1, 74), (2.5, 71)], 3: [(0, 72), (2, 67)],
            4: [(0, 74), (1, 76), (2, 79)], 5: [(0, 78), (2, 74)], 6: [(0, 76), (1.5, 74), (2, 71)], 7: [(0, 72), (3, 74)],
            9: [(0, 69), (1, 71), (2, 74)], 11: [(0, 72), (1, 71), (2, 67)],
            12: [(0, 76), (2, 72)], 13: [(0, 74), (2, 71)], 14: [(0, 69), (1, 71), (2, 66)], 15: [(0, 67)]}
    for bar, chord in enumerate(chords):
        at = bar * 4
        for note in chord[1:]:
            song.add(pad(note - 12, 4 * song.beat + 0.9), at, 0.16)
        song.add(pluck(chord[0], 2.4, 0.4), at, 0.5)
        for k, step in enumerate((1, 2, 3, 2, 1, 2, 3, 2)):
            song.add(pluck(chord[step], 1.2, 0.35), at + k * 0.5, 0.17 if k % 2 else 0.22)
        for beat, note in tune.get(bar, []):
            song.add(pluck(note, 2.0, 0.5), at + beat, 0.42)
    return song.mix


def battle():
    """The battle: a steady march in E minor."""
    song = Loop(104, 16)
    roots = [40, 40, 36, 38, 40, 40, 43, 38, 36, 36, 38, 38, 40, 43, 38, 40]
    thirds = {40: 3, 36: 4, 38: 4, 43: 4}
    for bar, root in enumerate(roots):
        at = bar * 4
        tones = [root + 12, root + 19, root + 24, root + 24 + thirds[root]]
        for k, step in enumerate((0, 1, 2, 1, 3, 1, 2, 1)):
            song.add(pluck(tones[step], 0.9, 0.55), at + k * 0.5, 0.3 if k % 4 == 0 else 0.2)
        for beat in (0, 1.5, 2, 3):
            song.add(pluck(root, 0.9, 0.5), at + beat, 0.5)
        song.add(drum(62), at, 0.75)
        song.add(drum(62), at + 2, 0.6)
        song.add(drum(95, 0.25, 0.3), at + 1, 0.3)
        song.add(drum(95, 0.25, 0.3), at + 3, 0.3)
        song.add(pad(root + 12, 4 * song.beat + 0.9), at, 0.18)
        if bar % 4 == 3:
            song.add(drum(110, 0.2, 0.3), at + 3.5, 0.28)
    for bar, notes in {4: (71, 74, 76), 5: (74, 71, 67), 6: (71, 74, 79), 7: (78, 74, 69),
                       12: (76, 79, 83), 13: (79, 74, 71), 14: (74, 78, 74), 15: (76,)}.items():
        for k, note in enumerate(notes):
            song.add(pluck(note, 1.5, 0.5), bar * 4 + (0, 1.5, 3)[k], 0.34)
    return song.mix


def tension():
    """Laid over the battle in sudden death: the same length, so the two stay in step."""
    song = Loop(104, 16)
    for bar in range(16):
        at = bar * 4
        song.add(bowed((76, 76, 79, 78)[bar % 4], 4 * song.beat), at, 0.11)
        song.add(bowed((71, 72, 71, 69)[bar % 4], 4 * song.beat), at, 0.1)
        for k in range(8):
            song.add(tick(), at + k * 0.5, 0.35 if k % 2 == 0 else 0.22)
        for beat in (0.5, 1.75, 2.5, 3.25, 3.5, 3.75):
            song.add(drum(80, 0.22, 0.25), at + beat, 0.32)
    return song.mix


def soften(x):
    """Rolls off the top a little, round the loop."""
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    spec *= 1 / np.sqrt(1 + (f / 6500) ** 4)
    spec[f < 30] = 0
    return np.fft.irfft(spec, len(x))


def main():
    os.makedirs(OUT, exist_ok=True)
    tracks = {"calm": soften(calm()), "battle": soften(battle()), "tension": soften(tension())}
    calm_gain = 0.5 / np.abs(tracks["calm"]).max()
    # The two battle layers share one gain, set by their loudest moment together.
    both = 0.8 / np.abs(tracks["battle"] + tracks["tension"]).max()
    gains = {"calm": calm_gain, "battle": both, "tension": both}
    for name, x in tracks.items():
        pcm = (x * gains[name] * 32767).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", os.path.join(OUT, name + ".ogg")], input=pcm, check=True)
        print(name, round(len(x) / RATE, 2), "s")


if __name__ == "__main__":
    sys.exit(main())
