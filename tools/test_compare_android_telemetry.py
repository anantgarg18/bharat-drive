import unittest

from compare_android_telemetry import compare


class AndroidTelemetryTest(unittest.TestCase):
    def setUp(self):
        self.baseline = {
            "renderer": "gl_compatibility",
            "initial_profile": "Smooth",
            "initial_target_fps": 30,
            "experience": "Realistic",
            "speed_limit_kmh": 250,
            "duration_seconds": 1200.1,
            "p95_ms": 40.0,
            "frames": 30000,
        }
        self.candidate = {
            **self.baseline,
            "os": "Android",
            "device_model": "Unit test Android handset",
            "p95_ms": 36.0,
            "median_fps": 30.1,
        }

    def test_older_report_can_be_paired_without_optional_metadata(self):
        before, after, fps, delta = compare(self.baseline, self.candidate)
        self.assertEqual((before, after, fps), (40.0, 36.0, 30.1))
        self.assertAlmostEqual(delta, 10.0)

    def test_rejects_a_different_renderer_or_desktop_candidate(self):
        for bad in ({"renderer": "mobile"}, {"os": "Linux"}):
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                compare(self.baseline, {**self.candidate, **bad})

    def test_rejects_truncated_samples_and_impossible_timings(self):
        for bad in ({"duration_seconds": 15}, {"p95_ms": float("nan")}, {"p95_ms": 0}):
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                compare(self.baseline, {**self.candidate, **bad})


if __name__ == "__main__":
    unittest.main()
