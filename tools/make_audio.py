#!/usr/bin/env python3
"""Sintetiza la banda sonora y los efectos de System.Crash() sin samples."""

from __future__ import annotations

import math
import random
import struct
import subprocess
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AUDIO = ROOT / "audio"
MUSIC = AUDIO / "music"
SFX = AUDIO / "sfx"
SR = 44100
random.seed(5)


def osc(kind: str, phase: float) -> float:
    if kind == "sine":
        return math.sin(phase)
    if kind == "saw":
        return 2.0 * ((phase / math.tau) % 1.0) - 1.0
    if kind == "square":
        return 1.0 if math.sin(phase) >= 0 else -1.0
    if kind == "tri":
        return 2.0 * abs(2.0 * ((phase / math.tau) % 1.0) - 1.0) - 1.0
    return math.sin(phase)


def note(
    kind: str,
    freq: float,
    dur: float,
    amp: float = 0.2,
    attack: float = 0.01,
    release: float = 0.15,
) -> list[float]:
    n = int(dur * SR)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / SR
        phase += math.tau * freq / SR
        e = min(1.0, t / attack) if attack > 0 else 1.0
        if t > dur - release:
            e *= max(0.0, (dur - t) / release)
        out[i] = osc(kind, phase) * amp * e
    return out


def noise(dur: float, amp: float = 0.2, decay: float = 2.0) -> list[float]:
    n = int(dur * SR)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        out[i] = random.uniform(-1.0, 1.0) * amp * math.exp(-decay * t)
    return out


def mix(buffer: list[float], sound: list[float], at: float, gain: float = 1.0) -> None:
    start = int(at * SR)
    for i, value in enumerate(sound):
        idx = start + i
        if 0 <= idx < len(buffer):
            buffer[idx] += value * gain


def lowpass(samples: list[float], amount: float = 0.12) -> list[float]:
    out = []
    last = 0.0
    for value in samples:
        last += (value - last) * amount
        out.append(last)
    return out


def softclip(samples: list[float]) -> list[float]:
    return [math.tanh(value * 1.4) * 0.82 for value in samples]


def save_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    peak = max(1e-6, max(abs(v) for v in samples))
    scale = 0.92 / peak
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(
            b"".join(
                struct.pack("<h", int(max(-1.0, min(1.0, v * scale)) * 32767))
                for v in samples
            )
        )


def to_ogg(wav: Path, ogg: Path) -> None:
    ogg.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-loglevel",
            "error",
            "-i",
            str(wav),
            "-c:a",
            "libvorbis",
            "-q:a",
            "5",
            str(ogg),
        ],
        check=True,
    )


def make_music(name: str) -> None:
    bpm = {"menu": 84, "world1": 102, "world2": 126, "world3": 88, "boss": 142}[name]
    bars = 8
    beat = 60.0 / bpm
    total = bars * 4 * beat
    buf = [0.0] * int(total * SR)

    if name == "menu":
        chords = [
            [110.0, 164.81, 220.0],
            [98.0, 146.83, 196.0],
            [87.31, 130.81, 174.61],
            [98.0, 146.83, 196.0],
        ]
        for bar in range(bars):
            chord = chords[bar % 4]
            for f in chord:
                mix(buf, note("sine", f, beat * 3.6, 0.10, 0.6, 0.9), bar * 4 * beat)
            mix(
                buf,
                note("sine", chord[0] / 2, beat * 3.8, 0.10, 0.3, 0.8),
                bar * 4 * beat,
            )
            for step in range(8):
                f = chord[step % 3] * (2.0 if step % 4 else 1.0)
                mix(
                    buf,
                    note("tri", f, beat * 0.35, 0.025, 0.01, 0.2),
                    bar * 4 * beat + step * beat * 0.5,
                )
    elif name == "world1":
        for bar in range(bars):
            root = 55.0 * (1.0 if bar % 4 < 2 else 1.122)
            for b in range(4):
                mix(
                    buf,
                    note("saw", root, beat * 0.42, 0.12, 0.005, 0.1),
                    bar * 4 * beat + b * beat,
                )
            for step in range(8):
                if step % 2 == 0:
                    mix(
                        buf,
                        noise(0.035, 0.05, 40.0),
                        bar * 4 * beat + step * beat * 0.5,
                    )
                f = [220.0, 261.63, 329.63, 293.66][(bar + step) % 4]
                mix(
                    buf,
                    note("square", f, beat * 0.18, 0.025, 0.005, 0.08),
                    bar * 4 * beat + step * beat * 0.5,
                )
    elif name == "world2":
        arp = [220.0, 277.18, 329.63, 440.0, 329.63, 277.18]
        for bar in range(bars):
            for b in range(4):
                mix(
                    buf,
                    note("saw", 55.0, beat * 0.35, 0.14, 0.004, 0.08),
                    bar * 4 * beat + b * beat,
                )
            for step in range(16):
                f = arp[(bar * 2 + step) % len(arp)]
                mix(
                    buf,
                    note("square", f, beat * 0.11, 0.030, 0.002, 0.05),
                    bar * 4 * beat + step * beat * 0.25,
                )
            mix(buf, noise(0.08, 0.10, 22.0), bar * 4 * beat)
    elif name == "world3":
        for bar in range(bars):
            mix(buf, note("sine", 41.2, beat * 4, 0.13, 0.2, 1.2), bar * 4 * beat)
            mix(buf, note("saw", 58.27, beat * 4, 0.06, 0.4, 1.0), bar * 4 * beat)
            for step in range(6):
                f = random.choice([185.0, 196.0, 233.08, 277.18, 311.13])
                mix(
                    buf,
                    note("tri", f, beat * 0.28, 0.05, 0.005, 0.12),
                    bar * 4 * beat + step * beat * 0.66,
                )
            if bar % 2:
                mix(buf, noise(0.18, 0.10, 10.0), bar * 4 * beat + beat * 2.5)
    else:
        for bar in range(bars):
            for b in range(4):
                mix(
                    buf,
                    note("saw", 55.0, beat * 0.22, 0.17, 0.003, 0.05),
                    bar * 4 * beat + b * beat,
                )
                mix(
                    buf,
                    note("sine", 36.7, beat * 0.25, 0.12, 0.003, 0.08),
                    bar * 4 * beat + b * beat,
                )
            for step in range(8):
                mix(buf, noise(0.045, 0.08, 36.0), bar * 4 * beat + step * beat * 0.5)
            mix(
                buf, note("square", 110.0, beat * 0.4, 0.05, 0.005, 0.2), bar * 4 * beat
            )
            mix(
                buf,
                note("square", 146.83, beat * 0.4, 0.05, 0.005, 0.2),
                bar * 4 * beat + beat * 2,
            )

    buf = lowpass(buf, 0.30 if name != "world2" else 0.55)
    buf = softclip(buf)
    wav = AUDIO / f"{name}.wav"
    save_wav(wav, buf)
    to_ogg(wav, MUSIC / f"{name}.ogg")
    wav.unlink(missing_ok=True)


def make_sfx() -> None:
    specs = {
        "shoot": lambda: (
            note("square", 880, 0.09, 0.22, 0.002, 0.08) + noise(0.04, 0.08, 60.0)
        ),
        "hit": lambda: noise(0.07, 0.25, 45.0),
        "hurt": lambda: (
            note("saw", 180, 0.30, 0.22, 0.005, 0.25) + noise(0.08, 0.10, 30.0)
        ),
        "death": lambda: (
            note("saw", 220, 0.85, 0.25, 0.005, 0.7) + noise(0.5, 0.12, 5.0)
        ),
        "jump": lambda: note("sine", 360, 0.13, 0.18, 0.005, 0.1),
        "dash": lambda: noise(0.18, 0.22, 14.0),
        "pickup": lambda: (
            note("sine", 880, 0.08, 0.16, 0.002, 0.06)
            + note("sine", 1320, 0.12, 0.12, 0.002, 0.1)
        ),
        "portal": lambda: (
            note("tri", 220, 0.70, 0.18, 0.05, 0.6)
            + note("sine", 440, 0.70, 0.10, 0.05, 0.6)
        ),
        "buy": lambda: (
            note("square", 660, 0.07, 0.14, 0.002, 0.05)
            + note("square", 990, 0.12, 0.14, 0.002, 0.1)
        ),
        "click": lambda: note("sine", 1200, 0.04, 0.12, 0.001, 0.03),
        "error": lambda: note("square", 110, 0.22, 0.18, 0.002, 0.2),
        "unlock": lambda: (
            note("tri", 523.25, 0.5, 0.12, 0.01, 0.4)
            + note("tri", 659.25, 0.5, 0.12, 0.05, 0.4)
            + note("tri", 783.99, 0.6, 0.12, 0.1, 0.5)
        ),
        "enemy_shoot": lambda: note("saw", 520, 0.12, 0.14, 0.003, 0.1),
        "charge": lambda: noise(0.35, 0.14, 5.0),
        "spawn": lambda: note("square", 180, 0.18, 0.14, 0.003, 0.15),
        "phase": lambda: note("sine", 55, 0.9, 0.24, 0.01, 0.8) + noise(0.4, 0.10, 6.0),
        "laser": lambda: (
            note("saw", 70, 0.55, 0.20, 0.01, 0.4)
            + note("saw", 140, 0.55, 0.10, 0.01, 0.4)
        ),
        "laser_charge": lambda: note("sine", 220, 0.75, 0.12, 0.05, 0.1),
        "explosion": lambda: noise(0.9, 0.35, 4.0),
    }
    for name, fn in specs.items():
        buf = fn()
        buf = lowpass(buf, 0.6)
        buf = softclip(buf)
        wav = AUDIO / f"{name}.wav"
        save_wav(wav, buf)
        to_ogg(wav, SFX / f"{name}.ogg")
        wav.unlink(missing_ok=True)


def main() -> None:
    MUSIC.mkdir(parents=True, exist_ok=True)
    SFX.mkdir(parents=True, exist_ok=True)
    for name in ("menu", "world1", "world2", "world3", "boss"):
        make_music(name)
        print("música:", name)
    make_sfx()
    print("efectos:", len(list(SFX.glob("*.ogg"))))


if __name__ == "__main__":
    main()
