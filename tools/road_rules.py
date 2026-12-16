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


def road_dimensions(tags, direction):
    """Return a conservative road width and lane count from OSM tags."""
    highway = tags.get('highway', 'residential')
    if highway in ('motorway', 'trunk', 'primary'):
        default_width, default_lanes = 12.0, 2
    elif highway in ('secondary', 'tertiary'):
        default_width, default_lanes = 8.0, 2
    elif highway.endswith('_link') or highway in ('service', 'living_street'):
        default_width, default_lanes = 4.2, 1
    else:
        default_width, default_lanes = 5.5, 1 if direction else 2
    try:
        lanes = int(str(tags.get('lanes', '')).strip())
        if not 1 <= lanes <= 8:
            raise ValueError
        default_width = max(default_width, lanes * (3.0 if default_width >= 8.0 else 2.65))
    except ValueError:
        lanes = default_lanes
    try:
        width = float(str(tags.get('width', '')).strip().removesuffix('m').strip())
        if not 3.0 <= width <= 24.0:
            raise ValueError
    except ValueError:
        width = min(24.0, default_width)
    return width, lanes


def has_measured_width(tags):
    try:
        width = float(str(tags.get('width', '')).strip().removesuffix('m').strip())
    except ValueError:
        return False
    return 3.0 <= width <= 24.0
