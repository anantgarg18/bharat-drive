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


def vertical_road_tags(tags):
    """Preserve source topology hints without assigning surveyed elevations."""
    bridge = str(tags.get('bridge', '')).strip().lower()
    tunnel = str(tags.get('tunnel', '')).strip().lower()
    try:
        layer = int(tags['layer'])
    except (KeyError, TypeError, ValueError):
        if bridge and bridge != 'no' and not (tunnel and tunnel != 'no'):
            layer = 1
        elif tunnel and tunnel != 'no' and not (bridge and bridge != 'no'):
            layer = -1
        else:
            layer = 0
    return bridge, tunnel, layer
