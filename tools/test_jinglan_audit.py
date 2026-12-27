"""Run python tools/test_jinglan_audit.py in the same environment as the scan."""
import unittest
import numpy as np
import cv2 as cv
from jinglan_audit import inspect, qualify


class JinglanAuditTests(unittest.TestCase):
    @staticmethod
    def view():
        img = np.full((450,800,3), 2, np.uint8)
        zone = np.zeros_like(img)
        zone[:,:,1] = 175
        return img,zone

    def test_depth_and_tone(self):
        img,zone = self.view()
        img[:,:240] = (70,70,70)
        img[:,240:480] = (160,180,190)
        img[:,480:670] = (100,88,110)
        zone[:,:240] = (182,2,2)
        zone[:,240:480] = (4,3,153)
        m = inspect(img,zone)[0]["stats"]
        self.assertEqual(m["regions"],1)
        self.assertGreater(m["full_area"],m["area"]*3)
        self.assertEqual(m["water"],240*450)
        self.assertGreater(m["excluded"],30000)
        self.assertAlmostEqual(m["share"],m["area"]/m["near"]*100,places=3)

    def test_no_near_data(self):
        img,zone = self.view()
        zone[:] = (140,0,0)
        img[:,:500] = 120
        m = inspect(img,zone)[0]["stats"]
        self.assertGreater(m["long_edges"],0)
        self.assertIsNone(m["share"])
        self.assertEqual(m["area"]+m["small_area"]+m["candidates"],0)

    def test_compact_does_not_overlap(self):
        img,zone = self.view()
        cv.rectangle(img,(30,80),(62,111),(103,134,157),-1)
        cv.rectangle(img,(302,90),(722,310),(140,145,125),-1)
        row = inspect(img,zone)[0]
        m = row["stats"]
        self.assertEqual(m["regions"],1)
        self.assertEqual(m["small"],1)
        self.assertGreaterEqual(m["small_area"],225)
        self.assertEqual(m["area"]+m["small_area"]+m["excluded"],sum(i["pixels"] for i in row["areas"]))

    def test_sky_on_smooth_side(self):
        y = np.indices((80,520))[0]
        line = dict(xy=[4,40,510,40],length=506.,suspect=True,both=False)
        qualify(line,y>=40,y<40,1.)
        self.assertTrue(line["foreground"])
        self.assertFalse(line["suspect"])
        line["suspect"] = True
        qualify(line,y>=40,y>=40,1.)
        self.assertTrue(line["suspect"])
        self.assertFalse(line["both"])

    def test_size_mismatch(self):
        img,zone = self.view()
        with self.assertRaises(ValueError):
            inspect(img,zone[:-1])


if __name__=="__main__":
    unittest.main()
