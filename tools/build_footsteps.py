"""Synthesize original wood and carpet footfalls with separate heel and toe contacts."""

import math
from pathlib import Path
import random
import struct
import wave


def pulse(time, delay, attack, decay):
    age = time - delay
    return (1 - math.exp(-age / attack)) * math.exp(-age / decay) if age > 0 else 0


def build(path, carpet, variant):
    rate = 32000
    rng = random.Random(24724 + 337 * variant + 47 * carpet)
    pressure = 0.86 + rng.random() * 0.25
    toe = 0.063 + rng.random() * 0.039
    mode = (63 if carpet else 113) + rng.uniform(-14, 14)
    soft, movement = 0.0, 0.0
    data = bytearray()
    for frame in range(round(rate * (0.25 if carpet else 0.30))):
        time = frame / rate
        white = rng.uniform(-1, 1)
        soft += (0.086 if carpet else 0.21) * (white - soft)
        movement += 0.015 * (white - movement)
        heel = pulse(time, 0, 0.0028, 0.029)
        roll = pulse(time, toe, 0.007, 0.037)
        if carpet:
            sound = heel * (0.27 * movement + 0.081 * math.sin(math.tau * mode * time))
            sound += 0.15 * (heel * 0.54 + roll * 0.82) * soft
        else:
            board = 0.10 * math.sin(math.tau * mode * time) + 0.055 * math.sin(math.tau * mode * 2.21 * time)
            sound = heel * (board + 0.12 * soft) + roll * (0.084 * soft + 0.041 * math.sin(math.tau * mode * (time - toe)))
            sound += 0.12 * pulse(time, 0, 0.0009, 0.008) * (white - soft)
        tail = min(1, (0.29 - time) * 45) if not carpet else min(1, (0.248 - time) * 50)
        data.extend(struct.pack("<h", round(32767 * sound * max(0, tail) * pressure)))
    with wave.open(str(path), "wb") as clip:
        clip.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        clip.writeframes(data)


if __name__ == "__main__":
    assets = Path(__file__).resolve().parents[1] / "game" / "assets"
    for kind in ("oak", "rug"):
        for take in range(4):
            build(assets / f"footfall_{kind}_{take + 1}.wav", kind == "rug", take)
