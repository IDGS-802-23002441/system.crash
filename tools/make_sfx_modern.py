#!/usr/bin/env python3
"""Sintetiza SFX modernos para System.Crash(): disparos láser, impactos con
cuerpo, explosiones y UI. Sin cuadradas de 8 bits; capas de ruido, sub y aire.
"""

from __future__ import annotations

import math
import random
import struct
import subprocess
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "audio" / "sfx"
SR = 48000
random.seed(23)


def exp_env(t: float, attack: float, decay: float) -> float:
    if t < attack:
        return t / max(attack, 1e-5)
    return math.exp(-(t - attack) * decay)


def lowpass(samples: list[float], amount: float) -> list[float]:
    out = []
    last = 0.0
    for s in samples:
        last += (s - last) * amount
        out.append(last)
    return out


def highpass(samples: list[float], amount: float) -> list[float]:
    low = lowpass(samples, amount)
    return [s - l for s, l in zip(samples, low)]


def reverb(
    samples: list[float], delay: float = 0.035, decay: float = 0.35
) -> list[float]:
    out = list(samples)
    d = int(delay * SR)
    for i in range(d, len(out)):
        out[i] += samples[i - d] * decay
    return out


def softclip(samples: list[float]) -> list[float]:
    return [math.tanh(s * 1.7) * 0.88 for s in samples]


def save(name: str, samples: list[float]) -> None:
    peak = max(1e-6, max(abs(s) for s in samples))
    scale = 0.93 / peak
    OUT.mkdir(parents=True, exist_ok=True)
    wav = OUT / (name + ".wav")
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(
            b"".join(
                struct.pack("<h", int(max(-1.0, min(1.0, s * scale)) * 32767))
                for s in samples
            )
        )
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
            "6",
            str(OUT / (name + ".ogg")),
        ],
        check=True,
    )
    wav.unlink(missing_ok=True)


def sweep(
    dur: float,
    f0: float,
    f1: float,
    amp: float,
    decay: float,
    noise_amp: float = 0.0,
    kind: str = "sine",
) -> list[float]:
    n = int(dur * SR)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = f0 + (f1 - f0) * min(1.0, t / dur)
        phase += math.tau * f / SR
        e = exp_env(t, 0.002, decay)
        if kind == "saw":
            val = 2.0 * ((phase / math.tau) % 1.0) - 1.0
        elif kind == "tri":
            val = 2.0 * abs(2.0 * ((phase / math.tau) % 1.0) - 1.0) - 1.0
        else:
            val = math.sin(phase)
        out[i] = val * amp * e
        if noise_amp:
            out[i] += random.uniform(-1, 1) * noise_amp * e
    return out


def thump(dur: float, f: float, amp: float, decay: float) -> list[float]:
    return sweep(dur, f, f * 0.45, amp, decay)


def main() -> None:
    # Disparo principal: cuerpo grave, aire corto y click. Menos "piu", más golpe.
    shoot = sweep(0.18, 980, 165, 0.30, 12.0, noise_amp=0.12)
    for i, s in enumerate(thump(0.20, 68, 0.58, 9.0)):
        if i < len(shoot):
            shoot[i] += s
    for i, s in enumerate(thump(0.16, 155, 0.32, 16.0)):
        if i < len(shoot):
            shoot[i] += s
    for i, s in enumerate(sweep(0.07, 2100, 900, 0.07, 28.0, kind="tri")):
        if i < len(shoot):
            shoot[i] += s
    save("shoot", reverb(shoot, 0.032, 0.20))

    # Capa de graves para que cada disparo tenga peso aunque el arma sea rápida.
    bass = thump(0.22, 56, 0.70, 8.0)
    for i, s in enumerate(thump(0.22, 112, 0.24, 12.0)):
        bass[i] += s
    for i in range(min(420, len(bass))):
        bass[i] += random.uniform(-1, 1) * 0.10 * math.exp(-i / 90.0)
    save("shoot_bass", lowpass(bass, 0.30))

    # Impacto pop: click, crack y golpe bajo.
    hit = sweep(0.13, 520, 180, 0.24, 30.0, noise_amp=0.22)
    for i, s in enumerate(thump(0.13, 105, 0.42, 19.0)):
        hit[i] += s
    for i in range(min(140, len(hit))):
        hit[i] += (1.0 if i < 28 and i % 2 else 0.0) * 0.12 * math.exp(-i / 20.0)
    save("hit", softclip(hit))

    # Disparo enemigo: plasma descendente.
    enemy = sweep(0.22, 920, 160, 0.26, 10.0, noise_amp=0.10, kind="saw")
    save("enemy_shoot", lowpass(enemy, 0.45))

    # Explosión: ruido filtrado + sub.
    n = int(0.85 * SR)
    boom = [0.0] * n
    for i in range(n):
        t = i / SR
        e = math.exp(-t * 4.5)
        boom[i] = random.uniform(-1, 1) * 0.35 * e
        boom[i] += math.sin(math.tau * (55 + 25 * math.exp(-t * 10)) * t) * 0.35 * e
    boom = lowpass(boom, 0.25)
    save("explosion", softclip(boom))

    save("dash", highpass(sweep(0.22, 260, 2100, 0.22, 12.0, noise_amp=0.18), 0.08))
    save("jump", reverb(sweep(0.12, 260, 620, 0.18, 22.0, kind="sine"), 0.02, 0.22))
    save(
        "pickup",
        [
            a + b
            for a, b in zip(
                sweep(0.14, 880, 880, 0.16, 17.0), sweep(0.18, 1320, 1320, 0.10, 14.0)
            )
        ],
    )
    save("portal", reverb(sweep(0.80, 180, 620, 0.16, 2.4), 0.06, 0.28))
    save(
        "buy",
        [
            a + b
            for a, b in zip(
                sweep(0.10, 760, 760, 0.15, 28.0), sweep(0.16, 1140, 1140, 0.10, 18.0)
            )
        ],
    )
    save("click", sweep(0.04, 1700, 1500, 0.11, 50.0))
    save("error", lowpass(sweep(0.28, 170, 120, 0.22, 7.0, kind="saw"), 0.25))
    save(
        "unlock",
        [
            a + b + c
            for a, b, c in zip(
                sweep(0.55, 523.25, 523.25, 0.10, 4.0),
                sweep(0.62, 659.25, 659.25, 0.09, 4.0),
                sweep(0.70, 783.99, 783.99, 0.08, 4.0),
            )
        ],
    )
    save("charge", highpass(sweep(0.40, 140, 1400, 0.18, 5.0, noise_amp=0.10), 0.05))
    save("spawn", sweep(0.25, 900, 210, 0.16, 8.0, noise_amp=0.06, kind="tri"))
    save(
        "phase",
        reverb(
            [
                a + b
                for a, b in zip(
                    thump(0.9, 65, 0.35, 3.0), sweep(0.9, 90, 420, 0.12, 2.0)
                )
            ],
            0.05,
            0.3,
        ),
    )
    save(
        "laser",
        lowpass(
            [
                a + b
                for a, b in zip(
                    sweep(0.5, 95, 70, 0.22, 4.0, kind="saw"),
                    sweep(0.5, 190, 140, 0.12, 4.0, kind="saw"),
                )
            ],
            0.35,
        ),
    )
    save("laser_charge", sweep(0.75, 220, 980, 0.11, 1.2, noise_amp=0.02))
    save(
        "hurt",
        lowpass(
            [
                a + b
                for a, b in zip(
                    sweep(0.32, 210, 70, 0.22, 8.0, kind="saw"),
                    thump(0.32, 120, 0.18, 12.0),
                )
            ],
            0.4,
        ),
    )
    save(
        "death",
        reverb(
            lowpass(
                [
                    a + b
                    for a, b in zip(
                        sweep(0.95, 320, 45, 0.22, 3.0, kind="saw"),
                        sweep(0.95, 160, 32, 0.14, 3.0, noise_amp=0.04),
                    )
                ],
                0.35,
            ),
            0.08,
            0.3,
        ),
    )
    print("SFX modernos generados:", len(list(OUT.glob("*.ogg"))))


if __name__ == "__main__":
    main()
