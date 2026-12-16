import unittest

from audit_road_surfaces import audit, overlap_area, rectangle


class RoadSurfaceTests(unittest.TestCase):
    def test_partial_parallel_overlap_without_centreline_intersection(self):
        left = rectangle((0, 0), (12, 0), 4)
        right = rectangle((4, 3), (14, 3), 4)
        self.assertAlmostEqual(overlap_area(left, right), 8)
        self.assertEqual(overlap_area(left, rectangle((12, 0), (18, 0), 4)), 0)

    def test_strips_crossing_tile_boundary_are_counted_once(self):
        a = [29, 0, 37, 0, 4, 0, "service", "A", 1, "", -1, "", "", "", 0]
        b = [32, 3, 41, 3, 4, 0, "service", "B", 1, "", -1, "", "", "", 0]
        atlas = {"tiles": {"first": {"r": [a]}, "second": {"r": [b]}}}
        self.assertEqual(audit(atlas)["pair_counts"], {"same_layer_unjoined": 1})
        b[-1] = 1
        self.assertEqual(audit(atlas)["pair_counts"], {"different_layer": 1})
