"""Audit the offline atlas for duplicate edges and unconnected centreline crossings."""
import argparse
from collections import Counter, defaultdict
import json
from math import floor
from pathlib import Path


def cross(a, b):
    return a[0] * b[1] - a[1] * b[0]


def subtract(a, b):
    return a[0] - b[0], a[1] - b[1]


def interior_cross(a, b, c, d):
    ab, cd = subtract(b, a), subtract(d, c)
    denominator = cross(ab, cd)
    if abs(denominator) < 0.01:
        return None
    ac = subtract(c, a)
    t, u = cross(ac, cd) / denominator, cross(ac, ab) / denominator
    if 0.001 < t < 0.999 and 0.001 < u < 0.999:
        return round(a[0] + t * ab[0], 2), round(a[1] + t * ab[1], 2)
    return None


def audit(atlas):
    cells = defaultdict(list)
    endpoints = Counter()
    categories = Counter()
    samples = defaultdict(list)
    layer_pairs = Counter()
    segments = []
    for tile in atlas["tiles"].values():
        for road in tile["r"]:
            a, b = tuple(road[:2]), tuple(road[2:4])
            bridge = str(road[12]) if len(road) > 12 else ""
            tunnel = str(road[13]) if len(road) > 13 else ""
            layer = int(road[14]) if len(road) > 14 else None
            endpoints[tuple(sorted((a, b))), bridge, tunnel, layer] += 1
            cells_for_road = [(x, y)
                              for x in range(floor(min(a[0], b[0]) / 64), floor(max(a[0], b[0]) / 64) + 1)
                              for y in range(floor(min(a[1], b[1]) / 64), floor(max(a[1], b[1]) / 64) + 1)]
            neighbours = {index for cell in cells_for_road for index in cells[cell]}
            for index in sorted(neighbours):
                c, d, other_bridge, other_layer = segments[index]
                point = interior_cross(a, b, c, d)
                if point is None:
                    continue
                kind = "bridge_tagged" if any(tag and tag != "no" for tag in (bridge, other_bridge)) else "no_bridge_tag"
                categories[kind] += 1
                if layer is not None and other_layer is not None:
                    layer_pairs["same" if layer == other_layer else "different"] += 1
                if len(samples[kind]) < 12:
                    samples[kind].append(point)
            for cell in cells_for_road:
                cells[cell].append(len(segments))
            segments.append((a, b, bridge, layer))
    graph_edges = Counter(tuple(sorted(edge[:2])) for edge in atlas["edges"])
    return {
        "centreline_segments": len(segments),
        "duplicate_centreline_segments": sum(count - 1 for count in endpoints.values()),
        "graph_edges": len(atlas["edges"]),
        "duplicate_graph_edges": sum(count - 1 for count in graph_edges.values()),
        "interior_crossings_by_bridge_tag": dict(categories),
        "interior_crossings_by_layer": dict(layer_pairs),
        "sample_crossing_coordinates_metres": dict(samples),
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("atlas", type=Path)
    args = parser.parse_args()
    print(json.dumps(audit(json.loads(args.atlas.read_bytes())), indent=2))
