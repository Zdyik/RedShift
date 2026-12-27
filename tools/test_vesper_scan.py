"""16:9 fixtures for the offline Vesper screen-space audit. No game files needed."""
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np

from surface_audit import audit, local_field, measure_patches
from vesper_scan import assess, combine, validate


def panel(width=800):
    """A midtone insert, half against shadow and half against clipped light."""
    height = width * 9 // 16
    frame = np.zeros((height, width, 3), np.uint8)
    frame[:, width // 2:] = 255
    frame[height // 4:3 * height // 4, width // 4:3 * width // 4] = (115, 125, 141)
    return frame


class VesperScan(unittest.TestCase):
    def test_midtone_only_and_original_preserved(self):
        frame = panel()
        original = frame.copy()
        stats, patches, _, marked = audit(frame)
        self.assertCountEqual([p["zone"] for p in patches], ["dark", "hot", "body"])
        body = next(p for p in patches if p["zone"] == "body")
        self.assertEqual(stats["regions"], 1)
        self.assertEqual(stats["area"], body["pixels"])
        self.assertEqual(stats["excluded"], sum(p["pixels"] for p in patches if p != body))
        self.assertGreater(stats["share"], 21.)
        self.assertLess(stats["share"], 25.)
        self.assertTrue(np.array_equal(frame, original))
        self.assertFalse(np.array_equal(marked, original))

    def test_geometry_scales_with_capture_resolution(self):
        small, large = (audit(panel(w))[0] for w in (800, 1600))
        self.assertAlmostEqual(small["share"], large["share"], delta=.65)
        self.assertGreater(small["length"], 1000.)
        self.assertAlmostEqual(large["length"] / small["length"], 2., delta=.08)

    def test_exact_area_boundary_after_filtering(self):
        # 2,800 reference pixels scale to 2,625 in a 1600 x 900 frame.
        # Pass a prefiltered field to isolate the component-size decision.
        _, _, _, scale = local_field(np.zeros((900, 1600, 3), np.uint8))
        lab = np.zeros((120, 140, 3), np.float32)
        lab[:, :, 0] = 45.
        field = np.zeros(lab.shape[:2], bool)
        field[10:45, 10:85] = True
        field[70:90, 2:138] = True  # More pixels, too narrow to count.
        patches, _ = measure_patches(lab, field, scale)
        self.assertEqual([p["pixels"] for p in patches], [2625])
        field[10, 10] = False
        self.assertFalse(measure_patches(lab, field, scale)[0])

    def test_nearly_uniform_panel_survives_dither(self):
        frame = panel()
        jitter = np.random.default_rng(514).integers(-2, 3, size=frame.shape, dtype=np.int16)
        noisy = np.clip(frame + jitter, 0, 255).astype(np.uint8)
        self.assertAlmostEqual(audit(noisy)[0]["share"], audit(frame)[0]["share"], delta=.45)

    def test_edge_class_depends_on_both_flanks(self):
        # The centre contrast step stays fixed while the neighbouring
        # surfaces change. Ignore any secondary lines in the ribbing itself.
        x = np.arange(800) + .5 - 400
        strip = (abs(x) > 2) & (abs(x) < 17)
        for count in range(3):
            with self.subTest(textured_flanks=count):
                ribbed = strip & ((count == 2) | ((count == 1) & (x > 0)))
                row = np.where(x < 0, 82, 168) + 24 * ribbed * np.sin(abs(x) * 1.65)
                frame = np.broadcast_to(row[None, :, None], (450, 800, 3)).astype(np.uint8)
                edges = audit(frame)[2]
                centre = [e for e in edges if e["length"] > 400
                          and all(abs(u - 400) <= 2 for u in e["xy"][::2])]
                self.assertTrue(centre)
                for edge in centre:
                    self.assertEqual(edge["suspect"], count < 2)
                    self.assertEqual(edge["both"], count == 0)

    def test_short_separated_edges_do_not_join(self):
        frame = np.full((450, 800, 3), 77, np.uint8)
        for x in range(60, 745, 120):
            frame[150:210, x:x+60] = 177
        self.assertEqual(audit(frame)[0]["long_edges"], 0)
        frame[150:210, 60:720] = 177
        self.assertGreaterEqual(audit(frame)[0]["both"], 2)

    def test_periodic_blades_count_once(self):
        row = np.where((np.arange(800) // 62) % 2, 63, 196)
        frame = np.broadcast_to(row[None, :, None], (450, 800, 3)).astype(np.uint8)
        stats, _, edges, _ = audit(frame)
        self.assertGreater(stats["repeats"], 0)
        self.assertGreaterEqual(sum(abs(e.get("periodic", 0) - 62) < 2 for e in edges), 4)
        self.assertEqual(stats["candidates"], sum(e["suspect"] for e in edges))
        self.assertAlmostEqual(stats["length"], sum(e["length"] for e in edges if e["suspect"]), 1)


class ReviewRules(unittest.TestCase):
    def test_review_thresholds_are_inclusive_and_repeats_advisory(self):
        def review(shade=0, **values):
            stats = dict(width=1600, height=900, largest=14399, area=115199,
                         length=1359.9, candidates=5, both=0, repeats=8)
            shot = dict(stats=stats | values, areas=[dict(zone="dark", pixels=shade)])
            assess(shot)
            return shot["flags"]

        self.assertFalse(review(143999))
        for limit in (dict(largest=14400), dict(area=115200), dict(length=1360),
                      dict(candidates=6), dict(both=1), dict(shade=144000)):
            with self.subTest(limit=limit):
                self.assertEqual(len(review(**limit)), 1)

    def test_reject_missing_or_mismatched_frames(self):
        with TemporaryDirectory() as path:
            with self.assertRaises(ValueError):
                validate(Path(path), {"camera": {}})
        tours = {}
        for side, width in (("before", 800), ("after", 1600)):
            stats = dict(width=width, height=900, area=0, largest=0, candidates=0, length=0, both=0)
            tours[side] = {"camera": dict(stats=stats, areas=[])}
        with self.assertRaisesRegex(ValueError, "resolution"):
            combine({"camera": {}}, tours)


if __name__ == "__main__":
    unittest.main()
