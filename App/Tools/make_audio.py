#!/usr/bin/env python3
"""Computes all music and sound effects of the game. Needs nothing but Python.

Usage: python3 App/Tools/make_audio.py   (writes to App/Resources/Audio)
"""
import array
import math
import random
import subprocess
import tempfile
import wave
from pathlib import Path

RATE = 32_000
OUT = Path(__file__).resolve().parent.parent / "Resources" / "Audio"
TAU = 2 * math.pi


def note(name):
    """Frequency of a note such as 'A4' or 'F#5'."""
    steps = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    semitone = steps[name[0]] + (1 if "#" in name else 0)
    return 440 * 2 ** ((semitone - 9) / 12 + int(name[-1]) - 4)


def silence(seconds):
    return [0.0] * int(seconds * RATE)


def mix(track, sound, at=0.0, gain=1.0, wrap=False):
    start = int(at * RATE)
    size = len(track)
    for index, sample in enumerate(sound):
        position = start + index
        if position >= size:
            if not wrap:
                break
            position %= size  # tails ring into the start, so the loop is seamless
        track[position] += sample * gain


def marimba(frequency, seconds=0.9):
    return [
        (math.sin(TAU * frequency * t) + 0.35 * math.sin(TAU * frequency * 4 * t) * math.exp(-18 * t))
        * math.exp(-5.5 * t) * min(1, t * 400)
        for t in (i / RATE for i in range(int(seconds * RATE)))
    ]


def pad(frequencies, seconds):
    result = []
    for i in range(int(seconds * RATE)):
        t = i / RATE
        swell = math.sin(math.pi * min(1, t / seconds)) ** 0.6
        value = sum(math.sin(TAU * f * t + 0.25 * math.sin(TAU * 0.7 * t)) for f in frequencies)
        result.append(value * swell / len(frequencies))
    return result


def bass(frequency, seconds=0.7):
    return [
        (math.sin(TAU * frequency * t) + 0.2 * math.sin(TAU * frequency * 2 * t)) * math.exp(-3.5 * t) * min(1, t * 200)
        for t in (i / RATE for i in range(int(seconds * RATE)))
    ]


def sweep(start, end, seconds, decay=4.0, wobble=0.0):
    result, phase = [], 0.0
    for i in range(int(seconds * RATE)):
        t = i / RATE
        frequency = start * (end / start) ** (t / seconds) * (1 + wobble * math.sin(TAU * 18 * t))
        phase += TAU * frequency / RATE
        result.append(math.sin(phase) * math.exp(-decay * t) * min(1, t * 300))
    return result


def noise(seconds, decay, smoothing, seed=1):
    source, value, result = random.Random(seed), 0.0, []
    for i in range(int(seconds * RATE)):
        value += (source.uniform(-1, 1) - value) * smoothing
        result.append(value * math.exp(-decay * i / RATE) * min(1, i / RATE * 60))
    return result


def honk(frequency, seconds, drive, attack, release):
    return [
        math.tanh(drive * math.sin(TAU * frequency * t)) * min(1, t * attack, (seconds - t) * release)
        for t in (i / RATE for i in range(int(seconds * RATE)))
    ]


def melody(notes, step, gain=0.6):
    track = silence(step * len(notes) + 0.9)
    for index, name in enumerate(notes):
        if name:
            mix(track, marimba(note(name)), index * step, gain)
    return track


def layered(seconds, *sounds):
    track = silence(seconds)
    for sound, at, gain in sounds:
        mix(track, sound, at, gain)
    return track


def music():
    """32 cheerful bars in C major, 104 beats per minute."""
    beat = 60 / 104
    chords = [
        ("C3", ["C4", "E4", "G4"]), ("A2", ["A3", "C4", "E4"]),
        ("F2", ["F3", "A3", "C4"]), ("G2", ["G3", "B3", "D4"]),
    ]
    verse = [
        "E5", None, "G5", None, "A5", "G5", "E5", None, "C5", None, "E5", None, "D5", None, "C5", None,
        "A4", None, "C5", None, "F5", "E5", "C5", None, "D5", None, "G5", None, "D5", None, None, None,
    ]
    chorus = [
        "G5", "E5", "G5", None, "C6", None, "B5", "A5", "A5", None, "E5", None, "C5", "D5", "E5", None,
        "F5", None, "A5", "G5", "F5", None, "E5", "C5", "D5", None, "E5", None, "D5", None, "G4", None,
    ]
    bridge = [
        "C5", None, None, "E5", None, None, "G5", None, "E5", None, None, "C5", None, None, "A4", None,
        "F4", None, None, "A4", None, None, "C5", None, "B4", None, None, "D5", None, "G5", None, None,
    ]
    parts = [verse, verse, chorus, chorus, bridge, verse, chorus, bridge]
    track = silence(len(parts) * 16 * beat)
    shaker = noise(0.07, 60, 0.9)
    marimbas = {}
    for part_index, part in enumerate(parts):
        part_start = part_index * 16 * beat
        for bar, (root, chord) in enumerate(chords):
            start = part_start + bar * 4 * beat
            mix(track, pad([note(n) for n in chord], 4.4 * beat), start, 0.16, wrap=True)
            for hit in (0, 1.5, 2, 3.5):
                mix(track, bass(note(root)), start + hit * beat, 0.34, wrap=True)
            for eighth in range(8):
                name = chord[(eighth * 2) % 3]
                sound = marimbas.setdefault(name, marimba(note(name), 0.5))
                mix(track, sound, start + eighth * beat / 2, 0.10, wrap=True)
                mix(track, shaker, start + eighth * beat / 2, 0.10 if eighth % 2 else 0.05, wrap=True)
        for step, name in enumerate(part):
            if name:
                sound = marimbas.setdefault(name, marimba(note(name)))
                mix(track, sound, part_start + step * beat / 2, 0.34, wrap=True)
    return track


SOUNDS = {
    "music": music,
    "fish": lambda: melody(["E6", "A6"], 0.06, 0.5),
    "shell": lambda: melody(["C6", "E6", "G6"], 0.07, 0.5),
    "treasure": lambda: melody(["C5", "E5", "G5", "C6", "E6", "G6"], 0.08, 0.5),
    "heal": lambda: melody(["G5", "C6"], 0.12, 0.6),
    "life": lambda: melody(["C5", "G5", "E5", "C6", "G6"], 0.1, 0.5),
    "power": lambda: layered(0.8, (sweep(300, 1400, 0.6, 2, 0.05), 0, 0.4), (marimba(note("C6")), 0.3, 0.4)),
    "hurt": lambda: sweep(620, 180, 0.45, 4, 0.12),
    "pop": lambda: layered(0.3, (sweep(300, 1500, 0.12, 12), 0, 0.7), (noise(0.2, 25, 0.6), 0.05, 0.5)),
    "sleep": lambda: melody(["G5", "E5", "C5", "G4"], 0.22, 0.5),
    "dash": lambda: layered(0.45, (noise(0.4, 9, 0.22), 0, 1.6), (sweep(220, 620, 0.25, 8), 0, 0.3)),
    "splash": lambda: layered(0.8, (noise(0.7, 6, 0.35), 0, 1.3), (sweep(500, 160, 0.3, 9), 0, 0.3)),
    "camera": lambda: layered(0.35, (noise(0.05, 80, 0.95), 0, 1.0), (noise(0.09, 50, 0.9, 2), 0.11, 0.9)),
    "checkpoint": lambda: melody(["C5", "F5", "A5", "C6"], 0.1, 0.5),
    "talk": lambda: layered(0.4, (sweep(420, 560, 0.1, 10), 0, 0.5), (sweep(520, 380, 0.13, 10), 0.13, 0.5)),
    "whale": lambda: layered(2.2, (sweep(170, 330, 1.1, 1.2, 0.015), 0, 0.6), (sweep(330, 190, 1.1, 1.4, 0.015), 1.0, 0.45)),
    "bark": lambda: layered(0.6, *(
        (sound, at, gain) for at in (0, 0.22)
        for sound, gain in ((sweep(620, 300, 0.13, 14), 0.6), (sweep(1240, 640, 0.1, 18), 0.25), (noise(0.09, 30, 0.5), 0.5))
    )),
    "rumble": lambda: layered(1.5, (noise(1.4, 1.8, 0.02, 3), 0, 3.0), (sweep(70, 42, 1.4, 1.6, 0.06), 0, 0.7), (noise(0.12, 40, 0.8, 4), 0.55, 0.3), (noise(0.1, 45, 0.8, 5), 0.95, 0.25)),
    "horn": lambda: layered(2.0, *(
        (honk(f, d, 3, 12, 8), at, 0.35)
        for f in (116.5, 146.8) for d, at in ((0.35, 0), (1.2, 0.55))
    )),
    "coral": lambda: layered(0.8, (sweep(260, 1200, 0.12, 12), 0, 0.7), (melody(["C6", "E6", "G6"], 0.06, 0.3), 0.09, 1)),
    "alert": lambda: layered(0.6, *(
        (honk(f, d, 2, 60, 25), at, 0.35)
        for f, d, at in ((185, 0.15, 0), (262, 0.32, 0.2))
    )),
    # Chain links that clink faster and faster.
    "anchor": lambda: layered(1.3, *(
        (sound, 1.15 * (1 - (1 - link / 16) ** 1.7), gain) for link in range(16)
        for sound, gain in ((sweep(720 + link % 3 * 40, 700, 0.1, 45), 0.5), (sweep(1930 - link % 4 * 60, 1900, 0.08, 55), 0.3), (noise(0.03, 150, 0.9, link), 0.4))
    )),
    "tap": lambda: melody(["G5"], 0.05, 0.5),
    "win": lambda: melody(["C5", "C5", "C5", "G5", None, "E5", "G5", "C6", "E6", None, "C6"], 0.13, 0.55),
}


def write(name, samples):
    peak = max(abs(s) for s in samples)
    level = 0.55 if name == "music" else 0.8
    data = array.array("h", (int(s / peak * level * 32_767) for s in samples))
    with tempfile.NamedTemporaryFile(suffix=".wav") as file:
        with wave.open(file.name, "wb") as wav:
            wav.setnchannels(1)
            wav.setsampwidth(2)
            wav.setframerate(RATE)
            wav.writeframes(data.tobytes())
        if name == "music":
            # ALAC keeps the exact length, which AAC would pad and thereby break the loop.
            subprocess.run(["afconvert", "-f", "m4af", "-d", "alac", file.name, OUT / f"{name}.m4a"], check=True)
        else:
            subprocess.run(["afconvert", "-f", "caff", "-d", "ima4", file.name, OUT / f"{name}.caf"], check=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, build in SOUNDS.items():
        write(name, build())
        print(name)
