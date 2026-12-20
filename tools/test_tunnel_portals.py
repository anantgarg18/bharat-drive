import unittest

from audit_tunnel_portals import audit


def strip(a, b, name, layer=0, tunnel=""):
    return [*a, *b, 6.0, 1, "secondary", name, 2, "", 0, "", "", tunnel, layer]


class PortalAuditTest(unittest.TestCase):
    def test_surface_crossing_reported_on_entry_only(self):
        atlas = {"tiles": {"0,0": {"r": [
            strip((-40, 0), (0, 0), "Tunnel"),
            strip((0, 0), (40, 0), "Tunnel", -1, "yes"),
            strip((40, 0), (80, 0), "Tunnel"),
            strip((-10, -10), (-10, 10), "Service"),
            strip((50, -10), (50, 10), "Elevated", 1),
        ]}}}
        entry, exit = audit(atlas, "Tunnel", 30)
        self.assertEqual(entry["position"], (0, 0))
        self.assertTrue(entry["entering_tunnel"])
        self.assertEqual(entry["surface_conflicts"][0]["road"], "Service")
        self.assertAlmostEqual(entry["surface_conflicts"][0]["overlap_m2"], 36.0)
        self.assertFalse(exit["entering_tunnel"])
        self.assertFalse(exit["surface_conflicts"])
