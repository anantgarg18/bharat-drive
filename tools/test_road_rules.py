import unittest
from road_rules import road_dimensions, road_direction, vertical_road_tags

class RoadDirectionTests(unittest.TestCase):
    def test_explicit_two_way_overrides_default(self):
        for default in ({'highway': 'motorway'}, {'junction': 'roundabout'}):
            for value in ('no', '0', 'false'):
                self.assertEqual(road_direction(dict(default, oneway=value)), 0)

    def test_forward_reverse_and_defaults(self):
        for value in ('yes', '1', 'true'):
            self.assertEqual(road_direction({'oneway': value}), 1)
        for value in ('-1', 'reverse'):
            self.assertEqual(road_direction({'oneway': value}), -1)
        self.assertEqual(road_direction({'highway': 'motorway'}), 1)
        self.assertEqual(road_direction({'junction': 'roundabout'}), 1)
        self.assertEqual(road_direction({'highway': 'residential'}), 0)

    def test_vertical_tags_preserve_explicit_layers(self):
        self.assertEqual(vertical_road_tags({'bridge': 'yes', 'layer': '2'}), ('yes', '', 2))
        self.assertEqual(vertical_road_tags({'tunnel': 'yes'}), ('', 'yes', -1))
        self.assertEqual(vertical_road_tags({'bridge': 'no', 'layer': 'invalid'}), ('no', '', 0))
        self.assertEqual(vertical_road_tags({'bridge': 'yes', 'layer': '0'}), ('yes', '', 0))

    def test_road_hierarchy_uses_tags_and_conservative_defaults(self):
        self.assertEqual(road_dimensions({'highway': 'service'}, 0), (4.2, 1))
        self.assertEqual(road_dimensions({'highway': 'residential'}, 1), (5.5, 1))
        self.assertEqual(road_dimensions({'highway': 'motorway_link', 'lanes': '2'}, 1), (5.3, 2))
        self.assertEqual(road_dimensions({'highway': 'primary', 'width': '10.5 m', 'lanes': '3'}, 0), (10.5, 3))
        self.assertEqual(road_dimensions({'highway': 'primary', 'width': 'NaN', 'lanes': '99'}, 0), (12.0, 2))

if __name__ == '__main__':
    unittest.main()
