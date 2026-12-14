"""Independent integer oracle with an elastic transport model and seeded resets."""
import argparse
import random
from pathlib import Path

COEFF = (4096, 12288, 12288, 4096)


def generate(seed, count):
    rng = random.Random(seed)
    hist = [0] * 4
    stage = [None, None]
    rows = []
    accepted = retired = flushed = stalls = full_resets = 0

    def tick(reset, valid, ready, sample):
        nonlocal hist, stage, accepted, retired, flushed, stalls, full_resets
        first, last = stage
        vacancy = last is None or ready
        input_ready = not reset and (first is None or vacancy)
        output_valid = not reset and last is not None
        raw = last if output_valid else 0
        rows.append((int(reset), int(valid), int(ready), sample,
                     int(input_ready), int(output_valid), raw // 32768, raw))
        if reset:
            flushed += sum(value is not None for value in stage)
            full_resets += int(all(value is not None for value in stage))
            hist, stage = [0] * 4, [None, None]
            return False
        if output_valid and ready:
            retired += 1
        if output_valid and not ready:
            stalls += 1
        if vacancy:
            stage[1], stage[0] = first, None
        if valid and input_ready:
            assert stage[0] is None
            hist = [sample] + hist[:3]
            stage[0] = sum(a * b for a, b in zip(COEFF, hist))
            accepted += 1
        return valid and input_ready

    tick(1, 0, 0, 0)
    tick(0, 1, 0, 32767)
    tick(0, 1, 0, -32768)
    tick(0, 1, 0, 42)
    tick(1, 1, 1, 42)  # full pipeline, reset takes priority over both handshakes
    held = None
    rails = (-32768, -32767, -1, 0, 1, 32766, 32767)
    for _ in range(count):
        reset = rng.random() < 0.025
        ready = rng.random() < 0.60
        if held is None and rng.random() < 0.80:
            held = rng.choice(rails) if rng.random() < 0.2 else rng.randint(-32768, 32767)
        if tick(reset, held is not None, ready, held if held is not None else 0) or reset:
            held = None
    if held is not None:
        assert tick(0, 1, 1, held)
    for _ in range(3):
        tick(0, 0, 1, 0)
    assert stage == [None, None]
    assert accepted == retired + flushed
    assert full_resets and stalls and retired
    print(f"seed={seed} cycles={len(rows)} accepted={accepted} retired={retired} "
          f"flushed={flushed} stalled={stalls} full_resets={full_resets}")
    return rows


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--count", type=int, default=10000)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text("".join(" ".join(map(str, row)) + "\n"
                                for row in generate(args.seed, args.count)))
