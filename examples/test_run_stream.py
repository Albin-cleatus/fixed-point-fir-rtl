import random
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
            for invalid in ("", "32768\n", "-32769\n", "1 2\n", "1.5\n"):
                path.write_text(invalid)
                with self.assertRaises(ValueError):
                    read_samples(path)

    def test_known_response(self):
        self.assertEqual([y for _, y in expected_outputs([16384, 0, 0, 0, 0])],
                         [2048, 6144, 6144, 2048, 0])
        self.assertEqual(list(expected_outputs([-1])), [(-4096, -1)])

    def test_rtl_single_sample(self):
        self.assertEqual(simulate([-32768]), [(-134217728, -4096)])

    def test_rtl_seeded_stream(self):
        rng = random.Random(20261220)
        samples = [16384, 0, 0, 0, 0] + [-32768, 32767, -1, 1] * 8
        samples += [rng.randint(-32768, 32767) for _ in range(4096)]
        self.assertEqual(simulate(samples), list(expected_outputs(samples)))


if __name__ == "__main__":
    unittest.main()
