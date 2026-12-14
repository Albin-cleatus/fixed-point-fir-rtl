"""Analytical response of the ideal four-tap FIR; no measured hardware claims."""
import math


def magnitude(f_over_fs):
    if not 0 <= f_over_fs <= 0.5:
        raise ValueError("Frequency must be between DC and Nyquist.")
    return abs(math.cos(math.pi * f_over_fs)) ** 3


def main():
    cutoff = math.acos(2 ** (-1 / 6)) / math.pi
    assert math.isclose(magnitude(cutoff), 2 ** (-0.5))
    assert magnitude(0) == 1
    assert magnitude(0.5) < 1e-12
    print(f"Half-power cutoff: {cutoff:.8f} * fs")
    for f in (0, 0.1, 0.2, 0.25, 0.3, 0.4, 0.5):
        value = magnitude(f)
        db = "-inf" if value < 1e-12 else f"{20 * math.log10(value):.3f}"
        print(f"f/fs={f:.2f} |H|={value:.8f} dB={db}")


if __name__ == "__main__":
    main()
