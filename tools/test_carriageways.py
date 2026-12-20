import unittest

from carriageways import trim_inferred_carriageways


class CarriagewayTests(unittest.TestCase):
    def test_reviewed_pataudi_pair_uses_source_names_and_keeps_outer_edges(self):
        east = [-10058.27, 4064.81, -10021.11, 4047.16, 12.0, 1, "primary", "Pataudi Road", 2, "asphalt", -1, "", "", "", 0, False]
        west = [-10014.94, 4051.58, -10055.39, 4070.73, 12.0, 1, "primary", "Gurgaon Rewari Narnaul Singhana Road", 2, "asphalt", -1, "", "", "", 0, False]
        displaced = [[r[0]+600, r[1], r[2]+600, *r[3:]] for r in (east, west)]
        tiles = {"reviewed": {"r": [east, west]}, "unreviewed": {"r": displaced}}
        self.assertEqual(trim_inferred_carriageways(tiles), 2)
        self.assertEqual([r[7] for r in (east, west)], ["Pataudi Road", "Gurgaon Rewari Narnaul Singhana Road"])
        for road in (east, west):
            self.assertEqual(road[4], 12.0)
            self.assertEqual(sum(edge > 0 for edge in road[16:]), 1)
            self.assertGreater(road[4]-sum(road[16:]), 4.9)
        self.assertTrue(all(len(road) == 16 for road in displaced))

    def test_unnamed_western_trunk_is_local_and_excludes_other_levels(self):
        east = [-10973.17, 5490.18, -10932.82, 5523.57, 12.0, 1, "trunk", "", 2, "", -1, "", "", "", 0, False]
        west = [-10933.51, 5532.24, -10971.36, 5500.99, 12.0, 1, "trunk", "", 2, "", -1, "50", "", "", 0, False]
        flyover = west.copy()
        flyover[14] = 1
        self.assertEqual(trim_inferred_carriageways({"r": {"r": [east, west, flyover]}}), 2)
        self.assertTrue(all(road[4] == 12.0 and sum(n > 0 for n in road[16:]) == 1 for road in (east,west)))
        self.assertEqual(len(flyover), 16)

    def test_opposing_named_inferred_widths_trim_both_sides(self):
        a=[0,0,50,0,12,1,"primary","A",2,"",-1,"","","",0,False]
        b=[50,6,0,6,12,1,"primary","A",2,"",-1,"","","",0,False]
        tiles={"a":{"r":[a]},"b":{"r":[b]}}
        self.assertEqual(trim_inferred_carriageways(tiles),2)
        self.assertEqual((a[4],b[4]),(5.85,5.85))

    def test_preserves_measured_width_and_different_levels(self):
        a=[0,0,50,0,12,1,"primary","A",2,"",-1,"","","",0,True]
        b=[50,6,0,6,12,1,"primary","A",2,"",-1,"","","",0,False]
        tiles={"a":{"r":[a,b]}}
        self.assertEqual(trim_inferred_carriageways(tiles),0)
        a[15]=False
        a[14]=1
        self.assertEqual(trim_inferred_carriageways(tiles),0)


    def test_unnamed_pairs_need_matching_arterial_metadata(self):
        a=[0,0,50,0,12,1,"primary","",2,"asphalt",-1,"40","","",0,False]
        b=[50,6,0,6,12,1,"primary","",2,"asphalt",-1,"50","","",0,False]
        tiles={"a":{"r":[a,b]}}
        self.assertEqual(trim_inferred_carriageways(tiles),0)
        b[11]="40"
        self.assertEqual(trim_inferred_carriageways(tiles),2)

    def test_close_pair_keeps_outside_width_and_separates_pavement(self):
        from audit_road_surfaces import audit
        a=[0,0,50,0,12,1,"primary","A",2,"",-1,"","","",0,False]
        b=[50,3.5,0,3.5,12,1,"primary","A",2,"",-1,"","","",0,False]
        tiles={"a":{"r":[a,b]}}
        self.assertEqual(trim_inferred_carriageways(tiles),2)
        self.assertEqual(a[:5],[0,0,50,0,12])
        self.assertEqual(b[:5],[50,3.5,0,3.5,12])
        self.assertEqual(a[16:], [0.0,4.33])
        self.assertEqual(b[16:], [0.0,4.33])
        self.assertFalse(audit({"tiles":tiles})["pair_counts"])

    def test_tiny_outer_allowance_preserves_four_tagged_lanes(self):
        from audit_road_surfaces import audit
        a=[0,0,50,0,12,1,"secondary","A",4,"",-1,"","","",0,False]
        b=[50,7.596,0,7.596,12,1,"secondary","A",4,"",-1,"","","",0,False]
        tiles={"a":{"r":[a,b]}}
        self.assertEqual(trim_inferred_carriageways(tiles),2)
        self.assertEqual(a[16:],[-0.07,2.27])
        self.assertAlmostEqual(a[4]-sum(a[16:]),9.8)
        self.assertFalse(audit({"tiles":tiles})["pair_counts"])
