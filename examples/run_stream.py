"""Simulate the actual FIR RTL on signed decimal Q1.15 samples and verify CSV results."""
import argparse
import csv
import re
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MAX_SAMPLES = 1_000_000


def read_samples(path):
    samples = []
    for line_no, line in enumerate(path.read_text(encoding="utf-8-sig").splitlines(), 1):
        line = line.partition("#")[0].strip()
        if not line:
            continue
        if not re.fullmatch(r"[+-]?[0-9]+", line):
            raise ValueError(f"line {line_no}: expected one signed decimal integer")
        sample = int(line, 10)
        if not -32768 <= sample <= 32767:
            raise ValueError(f"line {line_no}: sample outside signed 16-bit range")
        samples.append(sample)
        if len(samples) > MAX_SAMPLES:
            raise ValueError(f"at most {MAX_SAMPLES} samples are supported")
    if not samples:
        raise ValueError("sample file is empty")
    return samples


def expected_outputs(samples):
    # Independent direct convolution: no RTL pre-adders or shift-add expression.
    hist = [0, 0, 0, 0]
    for sample in samples:
        hist = [sample] + hist[:3]
        raw = sum(c * x for c, x in zip((4096, 12288, 12288, 4096), hist))
        yield raw, raw // 32768


def simulate(samples):
    with tempfile.TemporaryDirectory(prefix="fir-stream-") as directory:
        temp = Path(directory)
        src, dst, sim = temp / "samples.txt", temp / "results.txt", temp / "stream.vvp"
        src.write_text("".join(f"{x}\n" for x in samples), encoding="utf-8")
        subprocess.run([
            "iverilog", "-g2012", "-Wall", "-s", "file_stream_tb", "-o", str(sim),
            str(ROOT / "rtl/fir4_pipeline.v"), str(ROOT / "examples/file_stream_tb.sv")
        ], check=True, timeout=60)
        subprocess.run([
            "vvp", str(sim), f"+samples={src}", f"+results={dst}", f"+count={len(samples)}"
        ], check=True, timeout=120)
        actual = [tuple(map(int, line.split())) for line in dst.read_text().splitlines()]
    if len(actual) != len(samples):
        raise ValueError(f"expected {len(samples)} output rows, received {len(actual)}")
    for index, (got, expected) in enumerate(zip(actual, expected_outputs(samples))):
        if got != expected:
            raise ValueError(f"sample {index}: RTL {got} != reference {expected}")
    return actual


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("samples", type=Path, help="one signed decimal Q1.15 integer per line")
    parser.add_argument("--out", type=Path, required=True, help="verified output CSV")
    parser.add_argument("--flush-tail", action="store_true",
                        help="append three zero inputs to emit the remaining FIR response")
    args = parser.parse_args()
    try:
        if args.samples.resolve() == args.out.resolve():
            raise ValueError("input and output must be different files")
        if args.out.exists() or args.out.is_symlink():
            raise ValueError(f"output already exists: {args.out}")
        samples = read_samples(args.samples)
        if args.flush_tail:
            if len(samples) > MAX_SAMPLES - 3:
                raise ValueError(f"at most {MAX_SAMPLES - 3} input samples with --flush-tail")
            samples.extend([0, 0, 0])
        results = simulate(samples)
        args.out.parent.mkdir(parents=True, exist_ok=True)
        # Do not generate a result file until every RTL output agrees with the oracle.
        with args.out.open("x", encoding="utf-8", newline="") as output:
            writer = csv.writer(output)
            writer.writerow(("index", "input_q15", "raw", "output_q15"))
            for i, (sample, (raw, y)) in enumerate(zip(samples, results)):
                writer.writerow((i, sample, raw, y))
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        parser.exit(1, f"error: {error}\n")
    print(f"PASS: {len(samples)} RTL outputs match independent convolution; {args.out}")


if __name__ == "__main__":
    main()
