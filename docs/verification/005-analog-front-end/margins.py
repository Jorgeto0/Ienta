"""Deterministic ideal differential filter stress screen and nominal budgets."""
from itertools import product
from math import pi
from response import hf_db


def corners():
    # Stress C15-C18 by ±5%, C19 by ±0.25 pF and each L by ±2%.
    # Both inductors in a pair contribute to the same series branch.
    for signs in product((-1, 1), repeat=11):
        caps = [v * (1 + 0.05*s) for v, s in zip([27, 110, 110, 22], signs)]
        caps.append(3.3 + signs[4] * 0.25)
        coils = [v * (1 + 0.02*s) for v, s in zip([390, 560, 390]*2, signs[5:])]
        yield caps, [a + b for a, b in zip(coils[:3], coils[3:])]


if __name__ == "__main__":
    print("Wanted MHz | Image MHz | Gain dB (min..max) | Separation dB (min..max)")
    for f in [15, 20, 25]:
        pairs = [(hf_db(f, c, l), hf_db(64-f, c, l)) for c, l in corners()]
        gains = [a for a, b in pairs]
        sep = [a-b for a, b in pairs]
        print(f"{f:10} | {64-f:9} | {min(gains):7.2f}..{max(gains):6.2f} | {min(sep):6.2f}..{max(sep):6.2f}")
    print("VBUS nominal", 1.242 * (1+26.7/10))
    for sign, vref in [(-1, 1.223), (1, 1.260)]:
        print("Reference and divider only", vref*(1+2.67*(1+sign*.001)/(1-sign*.001)))
    for f in [20, 25]:
        print(f"{f} MHz, 70 dB jitter-only SNR limit {1e6*10**(-70/20)/(2*pi*f):.3f} ps RMS")
