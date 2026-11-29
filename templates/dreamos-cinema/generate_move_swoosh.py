#!/usr/bin/env python3
"""Make the short, quiet, downward-filtered navigation swoosh used by DreamOS Cinema."""

import math
import random
import struct
import sys
import wave


def main(path):
    rate = 48_000
    duration = 0.26
    count = round(rate * duration)
    rng = random.Random(851)
    low_state = high_state = 0.0
    samples = []

    for index in range(count):
        t = index / rate
        p = t / duration
        # A quick, feathered attack followed by a soft taper.
        envelope = max(0.0, math.sin(math.pi * p)) ** 1.35 * math.exp(-1.35 * p)
        # The filtered noise falls in pitch, like a small sweep of air across glass.
        low_cut = 420.0 + 230.0 * (1.0 - p)
        high_cut = 1450.0 + 7000.0 * (1.0 - p)
        noise = rng.uniform(-1.0, 1.0)
        low_state += (1.0 - math.exp(-2.0 * math.pi * low_cut / rate)) * (noise - low_state)
        high_state += (1.0 - math.exp(-2.0 * math.pi * high_cut / rate)) * (noise - high_state)
        airy = high_state - low_state * 0.72
        phase = 2.0 * math.pi * (760.0 * t - 850.0 * t * t / (2.0 * duration))
        samples.append(envelope * (0.82 * airy + 0.10 * math.sin(phase)))

    peak = max(abs(sample) for sample in samples) or 1.0
    gain = (10.0 ** (-18.0 / 20.0)) / peak
    with wave.open(path, "wb") as out:
        out.setparams((1, 2, rate, count, "NONE", "not compressed"))
        out.writeframes(b"".join(
            struct.pack("<h", max(-32768, min(32767, round(sample * gain * 32767))))
            for sample in samples
        ))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: generate_move_swoosh.py output.wav")
    main(sys.argv[1])
