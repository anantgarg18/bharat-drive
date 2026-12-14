"""Offline OpenStreetMap driving direction rules shared by map generation/tests."""
def road_direction(tags):
    value = str(tags.get('oneway', '')).strip().lower()
    if value in ('no', '0', 'false'):
        return 0
    if value in ('-1', 'reverse'):
        return -1
    if value in ('yes', '1', 'true'):
        return 1
    return 1 if tags.get('junction') == 'roundabout' or tags.get('highway') == 'motorway' else 0
