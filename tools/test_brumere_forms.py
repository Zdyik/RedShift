"""Run with python tools/test_brumere_forms.py. Synthetic measurement fixtures."""
import unittest
import numpy as np
import cv2 as cv
from brumere_forms import measure


def inspect(a, focus=None):
    return measure(cv.cvtColor(a,cv.COLOR_GRAY2BGR),np.ones_like(a,bool) if focus is None else focus)[0]


class Forms(unittest.TestCase):
    def test_disconnected_and_thin(self):
        frame=np.zeros((450,800),np.uint8)
        frame[30:150,35:250]=66
        frame[180:320,300:550]=67
        frame[350:358,10:510]=68
        frame[380:391,400:411]=69
        m=inspect(frame)
        self.assertEqual(m['stats']['patches'],2)
        self.assertTrue(m['stats']['lines']>0)
        self.assertGreater(m['stats']['longest'],200)

    def test_colour_support_not_brightness_alone(self):
        a=np.full((450,800,3),[36,45,113],np.uint8)
        a[:,400:]=[26,82,44]
        # Two hues with approximately matching luminance remain distinct.
        m,_=measure(a,np.ones(a.shape[:2],bool))
        self.assertEqual(m['stats']['patches'],2)

    def test_exposure_and_depth(self):
        a=np.zeros((450,800),np.uint8)
        a[:,100:220]=17
        a[:,300:450]=89
        a[:,510:690]=254
        m=inspect(a)
        self.assertEqual(m['stats']['patches'],2)
        self.assertGreater(m['stats']['dark'],20000)
        near=np.zeros_like(a,bool)
        near[:,300:450]=True
        m=inspect(a,near)
        self.assertEqual(m['stats']['patches'],1)
        self.assertEqual(m['stats']['dark'],0)
        self.assertEqual(inspect(a,near&False)['stats']['lines'],0)

    def test_scale(self):
        shares = []
        for width in (800,1600,2400):
            a=np.zeros((width*9//16,width),np.uint8)
            a[width//8:width//4,width//8:width//2]=80
            stats=inspect(a)['stats']
            self.assertEqual(stats['patches'],1)
            # The rectangle occupies 8.33% before edge windows are excluded.
            # The retained interior must stay consistent across resolutions.
            self.assertTrue(6.0 < stats['share'] < 8.34)
            shares.append(stats['share'])
            self.assertGreaterEqual(stats['lines'],2)
        self.assertLess(max(shares)-min(shares),.3)

    def test_grain_ramp_and_parallel_edges(self):
        flat=np.full((450,800),80,np.uint8)
        a=flat.copy()
        a[:,200:245]=41
        a[:,275:320]=41
        self.assertGreaterEqual(inspect(a)['stats']['repeated'],2)
        grain=flat+np.random.default_rng(16).integers(-26,27,flat.shape,dtype=np.int16)
        self.assertEqual(inspect(grain.astype(np.uint8))['stats']['patches'],0)
        ramp=np.tile(np.linspace(42,200,800,dtype=np.uint8),(450,1))
        self.assertLess(inspect(ramp)['stats']['share'],10)
        # Dithering at the quantisation floor should not evade detection.
        tiny=flat+np.indices(flat.shape,dtype=np.uint16).sum(0)%2
        self.assertGreater(inspect(tiny.astype(np.uint8))['stats']['share'],99)


if __name__=='__main__':
    unittest.main()
