"""Small deterministic fixtures for tools/surface_audit.py."""
import unittest
import cv2 as cv
import numpy as np
from surface_audit import audit, repeats


class SurfaceAudit(unittest.TestCase):
    @staticmethod
    def rectangle(scale):
        a = np.full((int(960*scale), int(1600*scale), 3), 2, np.uint8)
        cv.rectangle(a, (int(300*scale), int(260*scale)),
                     (int(1160*scale), int(690*scale)), (97, 139, 155), -1)
        return a

    def test_scale_and_contrast(self):
        scores = []
        for scale in (.5, 1., 1.5):
            s, p, lines, _ = audit(self.rectangle(scale))
            self.assertEqual(s['regions'], 1)
            self.assertGreaterEqual(s['candidates'], 4)
            self.assertGreater(s['excluded'], s['area'])
            self.assertTrue(all(l['support'] >= .72 for l in lines))
            scores.append(s['share'])
        self.assertLess(max(scores)-min(scores), .6)

    def test_stripes_holes_and_small_objects(self):
        a = self.rectangle(1.)
        a[:] = 255
        a[260:276, 300:1350] = 65
        a[530:580, 128:171] = 108
        self.assertEqual(audit(a)[0]['area'], 0)

    def test_weak_compression_noise(self):
        a = self.rectangle(.5)
        noise = np.random.default_rng(4).normal(0, 1.4, a.shape)
        a = np.clip(a + noise, 0, 255).astype(np.uint8)
        noisy = cv.imdecode(cv.imencode(".jpg", a, [cv.IMWRITE_JPEG_QUALITY, 90])[1], 1)
        self.assertGreater(audit(noisy)[0]['share'], 20.)

    def test_ramp_and_coloured_texture(self):
        a = np.repeat(np.linspace(0, 255, 800, dtype=np.uint8)[None, :, None], 480, axis=0)
        # Adjacent pixels are almost identical but a ramp cannot count as
        # an entire flat area. The median colour bounds its extent.
        self.assertLess(audit(np.repeat(a, 3, axis=2))[0]['share'], 25.)
        b = np.zeros((480, 800, 3), np.uint8)
        b[:] = np.where((np.indices((480,800))[1, :, :, None] // 4) % 2,
                        [220, 141, 67], [33, 111, 196])
        self.assertEqual(audit(b)[0]['area'], 0)

    def test_repetition(self):
        def lines(pitches):
            return [{'xy': [12, h, 670, h]} for h in pitches]
        self.assertEqual(len(repeats(lines([19, 59, 99, 139]), 1.)), 1)
        self.assertEqual(len(repeats(lines([19, 29, 121, 179]), 1.)), 0)
        self.assertEqual(len(repeats(lines([19, 22, 25, 28]), 1.)), 0)
        self.assertEqual(len(repeats(lines([19, 59, 99]), 1.)), 0)


if __name__ == "__main__":
    unittest.main()

