import csv
import random
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from run_stream import expected_outputs, read_samples, simulate


class StreamTests(unittest.TestCase):
    def test_parse_and_reject(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "samples.txt"
            path.write_text("# comments\n-32768\n\n32767 # rail\n-1\n")
            self.assertEqual(read_samples(path), [-32768, 32767, -1])
            for invalid in ("", "32768\n", "-32769\n", "1 2\n", "1.5\n", "1_000\n", "\uff11\n"):
                path.write_text(invalid)
                with self.assertRaises(ValueError):
                    read_samples(path)

    def test_known_response(self):
        self.assertEqual([y for _, y in expected_outputs([16384, 0, 0, 0, 0])],
                         [2048, 6144, 6144, 2048, 0])
        self.assertEqual(list(expected_outputs([-1])), [(-4096, -1)])

    def test_utf8_bom_input(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "samples.txt"
            for contents in ("-32768\n32767\n", "# comments\n-32768\n32767\n"):
                with self.subTest(contents=contents):
                    path.write_text(contents, encoding="utf-8-sig")
                    self.assertEqual(read_samples(path), [-32768, 32767])

    def test_rtl_single_sample(self):
        self.assertEqual(simulate([-32768]), [(-134217728, -4096)])

    def test_rtl_seeded_stream(self):
        rng = random.Random(20261220)
        samples = [16384, 0, 0, 0, 0] + [-32768, 32767, -1, 1] * 8
        samples += [rng.randint(-32768, 32767) for _ in range(4096)]
        self.assertEqual(simulate(samples), list(expected_outputs(samples)))


class StreamCLITests(unittest.TestCase):
    def run_cli(self, samples, output, *options):
        script = Path(__file__).with_name("run_stream.py")
        return subprocess.run(
            [sys.executable, str(script), str(samples), "--out", str(output), *options],
            capture_output=True, text=True, timeout=60,
        )

    def test_export_and_refuse_existing_output(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            samples = root / "input samples.txt"
            output = root / "new directory" / "result.csv"
            samples.write_text("16384\n0\n0\n0\n0\n", encoding="utf-8")
            result = self.run_cli(samples, output)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("PASS: 5 RTL outputs", result.stdout)
            with output.open(encoding="utf-8", newline="") as source:
                rows = list(csv.reader(source))
            self.assertEqual(rows, [
                ["index", "input_q15", "raw", "output_q15"],
                ["0", "16384", "67108864", "2048"],
                ["1", "0", "201326592", "6144"],
                ["2", "0", "201326592", "6144"],
                ["3", "0", "67108864", "2048"],
                ["4", "0", "0", "0"],
            ])
            before = output.read_bytes()
            samples.write_text("1\n", encoding="utf-8")
            result = self.run_cli(samples, output)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("output already exists", result.stderr)
            self.assertEqual(output.read_bytes(), before)

    def test_invalid_input_does_not_publish_output(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            samples, output = root / "bad.txt", root / "result.csv"
            samples.write_text("32768\n", encoding="utf-8")
            result = self.run_cli(samples, output)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("outside signed 16-bit range", result.stderr)
            self.assertFalse(output.exists())

            result = self.run_cli(samples, samples)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("input and output must be different", result.stderr)
            self.assertEqual(samples.read_text(encoding="utf-8"), "32768\n")

    def test_flush_tail_is_explicit_and_matches_full_impulse_response(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            samples = root / "input.txt"
            output = root / "tail.csv"
            samples.write_text("16384\n", encoding="utf-8")
            result = self.run_cli(samples, output, "--flush-tail")
            self.assertEqual(result.returncode, 0, result.stderr)
            with output.open(encoding="utf-8", newline="") as source:
                self.assertEqual(list(csv.reader(source)), [
                    ["index", "input_q15", "raw", "output_q15"],
                    ["0", "16384", "67108864", "2048"],
                    ["1", "0", "201326592", "6144"],
                    ["2", "0", "201326592", "6144"],
                    ["3", "0", "67108864", "2048"],
                ])
            self.assertEqual(samples.read_text(encoding="utf-8"), "16384\n")


if __name__ == "__main__":
    unittest.main()
