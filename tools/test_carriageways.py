import unittest

from carriageways import trim_inferred_carriageways


class CarriagewayTests(unittest.TestCase):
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
