"""Ideal differential small-signal check for Ienta Rev A Sheet 02.

A 1 V differential open-circuit source has two 50 ohm outputs.
Report voltage relative to 0.5 V at a matched differential load.
The model omits PCB and component parasitics and ADC switching.
"""
from math import log10, pi


def hf_db(mhz, capacitors=(27, 110, 110, 22, 3.3), inductors=(780, 1120, 780)):
    """Capacitances in pF and the sum of both series legs in nH per stage."""
    # Work backwards from 1 V differential at the converter pins.
    s = 2j * pi * mhz * 1e6
    v = 1.0
    current = s * (capacitors[4] + 4.0) * 1e-12 * v  # C19 and typical ADC
    v += current * (2 * 4.99)
    current += v / (2 * 49.9)  # VCM is the odd-mode midpoint
    for pf, nh in zip(capacitors[3:0:-1], inductors[::-1]):
        current += s * pf * 1e-12 * v
        v += s * nh * 1e-9 * current
    current += s * capacitors[0] * 1e-12 * v
    v += current * (100 + 2 / (s * 100e-9))
    return 20 * log10(abs(2 / v))


if __name__ == "__main__":
    for f in [0.1, 1, 10, 20, 25, 32, 39, 50, 64]:
        print(f"{f:5.1f} MHz  {hf_db(f):7.2f} dB")
    print("LF ideal RC pole (50 ohm source):", round(1 / (2*pi*2050*10e-9)), "Hz")
