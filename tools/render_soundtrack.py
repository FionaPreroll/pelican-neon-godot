"""Render the original After Hours synth arrangement to a loopable stereo Ogg.

Requires NumPy and libsndfile 1.x with Ogg Vorbis support. Run from the repository root.
"""

import ctypes as c
from ctypes.util import find_library
from pathlib import Path

import numpy as np


RATE = 44100
BEAT = 60 / 112
BAR = 4 * BEAT
BARS = 16
FRAMES = round(RATE * BAR * BARS)
TAU = np.pi * 2
rng = np.random.default_rng(814)
mix = np.zeros((FRAMES, 2), dtype=np.float64)
notes = [
    (45, (57, 60, 64, 71)),  # A minor add9
    (41, (53, 57, 60, 64)),  # F major 7
    (48, (55, 60, 64, 67)),  # C major
    (43, (55, 59, 62, 69)),  # G add9
]
motifs = [
    [(0, 76, 0.62), (0.75, 79, 0.32), (1.25, 81, 0.94), (2.50, 76, 0.42), (3.25, 71, 0.58)],
    [(0, 72, 0.58), (0.75, 76, 0.32), (1.50, 77, 0.73), (2.75, 76, 0.38), (3.25, 72, 0.57)],
    [(0.25, 79, 0.47), (1.0, 84, 0.69), (2.0, 83, 0.46), (2.75, 79, 0.90)],
    [(0, 74, 0.56), (0.75, 79, 0.40), (1.50, 81, 0.46), (2.25, 79, 0.62), (3.25, 71, 0.67)],
]


def time_axis(duration):
    return np.arange(round(duration * RATE)) / RATE


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def add(at, signal, level, pan=0.0):
    start = round(at * RATE)
    indices = (start + np.arange(signal.size)) % FRAMES
    mix[indices, 0] += signal * level * np.sqrt((1 - pan) / 2)
    mix[indices, 1] += signal * level * np.sqrt((1 + pan) / 2)


def envelope(t, duration, attack, release):
    return np.minimum(t / attack, 1) * np.clip((duration - t) / release, 0, 1)


def saw(phase, harmonics):
    return sum(np.sin(phase * harmonic) / harmonic for harmonic in range(1, harmonics + 1))


def noise(t):
    return rng.uniform(-1, 1, t.size)


for bar in range(BARS):
    start = bar * BAR
    root, chord = notes[bar % 4]
    for voice, note in enumerate(chord):
        duration = BAR + 0.22
        t = time_axis(duration)
        phase = TAU * hz(note) * t
        pad = (saw(phase * 0.997, 4) + saw(phase * 1.004, 4)) * 0.52
        pad *= envelope(t, duration, 0.23, 0.40) * (0.88 + 0.12 * np.sin(TAU * t * 1.2 + voice))
        add(start - 0.04, pad, 0.041, (voice - 1.5) * 0.43)
    for step in range(8):
        t = time_axis(0.27)
        note = root - 12 + [0, 0, 12, 0, 7, 0, 12, 0][step]
        phase = TAU * hz(note) * t
        bass = (np.sin(phase) + 0.46 * np.sin(2 * phase) + np.exp(-11 * t) * 0.28 * np.sin(3 * phase))
        add(start + step * BEAT / 2, bass * envelope(t, 0.27, 0.008, 0.085), 0.22)

    for step in range(16):
        t = time_axis(0.22)
        note = chord[[0, 2, 1, 3, 0, 3, 2, 1][step % 8]] + (12 if step % 4 == 3 else 0)
        phase = TAU * hz(note) * t
        arp = (np.sin(phase) + 0.32 * np.sin(2 * phase)) * np.exp(-20 * t) * envelope(t, 0.22, 0.003, 0.05)
        at = start + step * BEAT / 4
        add(at, arp, 0.072, -0.47 if step % 2 else 0.47)
        add(at + BEAT * 0.75, arp, 0.030, 0.62 if step % 2 else -0.62)

    if bar % 8 >= 2:
        for beat, note, beats in motifs[bar % 4]:
            duration = beats * BEAT + 0.077
            t = time_axis(duration)
            phase = TAU * hz(note) * t + 0.17 * np.sin(TAU * 5.3 * t)
            lead = (saw(phase, 5) * 0.58 + saw(phase * 1.003, 3) * 0.34)
            lead *= envelope(t, duration, 0.034, 0.092)
            at = start + beat * BEAT
            add(at, lead, 0.13, 0.08)
            add(at + BEAT * 0.75, lead, 0.046, -0.63)
            add(at + BEAT * 1.50, lead, 0.023, 0.66)

    for beat in range(4):
        t = time_axis(0.22)
        sweep = 49 * t + 5.0 * (1 - np.exp(-t * 29))
        kick = (np.sin(TAU * sweep) * np.exp(-15 * t) + noise(t) * np.exp(-t * 150) * 0.20)
        add(start + beat * BEAT, kick * envelope(t, 0.22, 0.002, 0.035), 0.49)
    for beat in (1, 3):
        t = time_axis(0.29)
        raw = noise(t)
        body = np.sin(TAU * (149 * t + 0.9 * (1 - np.exp(-t * 35)))) * np.exp(-22 * t)
        snare = (raw - np.roll(raw, 1) * 0.56) * np.exp(-9 * t) * 0.62 + body * 0.52
        snare *= envelope(t, 0.29, 0.002, 0.075)
        add(start + beat * BEAT, snare, 0.28, 0.13)
        add(start + beat * BEAT + 0.019, snare, 0.068, -0.46)
    for step in range(8):
        duration = 0.15 if step % 2 else 0.075
        t = time_axis(duration)
        raw = noise(t)
        hat = (raw - np.roll(raw, 1)) * np.exp(-t * (28 if step % 2 else 61))
        add(start + step * BEAT / 2, hat * envelope(t, duration, 0.001, 0.027),
            0.061 if step % 2 else 0.035, -0.46 if step % 2 else 0.28)

master = np.tanh(mix * 1.36)
master *= 0.94 / np.max(np.abs(master))
samples = np.ascontiguousarray(master, dtype=np.float32)


class SoundFileInfo(c.Structure):
    _fields_ = [
        ("frames", c.c_int64), ("samplerate", c.c_int), ("channels", c.c_int),
        ("format", c.c_int), ("sections", c.c_int), ("seekable", c.c_int),
    ]


library_name = find_library("sndfile")
if not library_name:
    raise RuntimeError("libsndfile is required to encode the soundtrack")
sndfile = c.CDLL(library_name)
sndfile.sf_open.argtypes = [c.c_char_p, c.c_int, c.POINTER(SoundFileInfo)]
sndfile.sf_open.restype = c.c_void_p
sndfile.sf_writef_float.argtypes = [c.c_void_p, c.POINTER(c.c_float), c.c_int64]
sndfile.sf_writef_float.restype = c.c_int64
sndfile.sf_close.argtypes = [c.c_void_p]
path = Path("audio/after_hours.ogg")
info = SoundFileInfo(0, RATE, 2, 0x200000 | 0x0060, 0, 0)
handle = sndfile.sf_open(bytes(path), 0x20, c.byref(info))
if not handle:
    raise RuntimeError("Could not open Ogg output")
try:
    if sndfile.sf_writef_float(handle, samples.ctypes.data_as(c.POINTER(c.c_float)), FRAMES) != FRAMES:
        raise RuntimeError("Incomplete soundtrack write")
finally:
    sndfile.sf_close(handle)
