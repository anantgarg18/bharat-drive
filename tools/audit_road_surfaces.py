"""Measure overlaps between finite-width NCR road strips across all tiles.

Junction trims are a separate rendering operation. Shared endpoints are
reported separately so intentional joins do not inflate unrelated conflicts.
"""
import argparse
from collections import Counter, defaultdict
import heapq
import json
from math import floor, hypot
from pathlib import Path

from audit_roads import cross, subtract


def rectangle(a, b, width):
    dx, dy = subtract(b, a)
    length = hypot(dx, dy)
    x, y = -dy * width / (2 * length), dx * width / (2 * length)
    return [(a[0] - x, a[1] - y), (b[0] - x, b[1] - y),
            (b[0] + x, b[1] + y), (a[0] + x, a[1] + y)]


def overlap_area(subject, clipping):
    polygon = subject
    for i, a in enumerate(clipping):
        edge = subtract(clipping[(i + 1) % len(clipping)], a)
        if not polygon:
            return 0.0
        output = []
        previous = polygon[-1]
        prior_distance = cross(edge, subtract(previous, a))
        for point in polygon:
            distance = cross(edge, subtract(point, a))
            if (distance >= 0.0) != (prior_distance >= 0.0):
                t = prior_distance / (prior_distance - distance)
                output.append((previous[0] + (point[0] - previous[0]) * t,
                               previous[1] + (point[1] - previous[1]) * t))
            if distance >= 0.0:
                output.append(point)
            previous, prior_distance = point, distance
        polygon = output
    if len(polygon) < 3:
        return 0.0
    origin = polygon[0]
    return abs(sum(cross(subtract(polygon[i], origin), subtract(polygon[i + 1], origin))
                   for i in range(1, len(polygon) - 1))) * 0.5


def audit(atlas):
    bins = defaultdict(list)
    strips = []
    counts = Counter()
    areas = Counter()
    largest = defaultdict(list)
    for tile in atlas["tiles"].values():
        for road in tile["r"]:
            a, b = tuple(road[:2]), tuple(road[2:4])
            if a == b or road[4] <= 0:
                continue
            layer = road[14] if len(road) > 14 else None
            if len(road)>17:
                minus,plus=road[16:18]
                length=hypot(*subtract(b,a))
                ox=(a[1]-b[1])*(minus-plus)/(2*length)
                oy=(b[0]-a[0])*(minus-plus)/(2*length)
                rect=rectangle((a[0]+ox,a[1]+oy),(b[0]+ox,b[1]+oy),road[4]-minus-plus)
            else:
                rect = rectangle(a, b, road[4])
            xs, ys = zip(*rect)
            bounds = min(xs), min(ys), max(xs), max(ys)
            cells = [(i, j) for i in range(floor(bounds[0] / 32), floor(bounds[2] / 32) + 1)
                     for j in range(floor(bounds[1] / 32), floor(bounds[3] / 32) + 1)]
            candidates = {index for cell in cells for index in bins[cell]}
            for index in candidates:
                c, d, other_layer, other_rect, other_bounds, other_name = strips[index]
                if (bounds[0] >= other_bounds[2] or bounds[2] <= other_bounds[0]
                        or bounds[1] >= other_bounds[3] or bounds[3] <= other_bounds[1]):
                    continue
                area = overlap_area(rect, other_rect)
                if area < 0.05:
                    continue
                if layer is None or other_layer is None:
                    category = "unknown_layer"
                elif layer != other_layer:
                    category = "different_layer"
                elif a in (c, d) or b in (c, d):
                    category = "shared_endpoint"
                else:
                    category = "same_layer_unjoined"
                counts[category] += 1
                areas[category] += area
                entry = (round(area, 3), len(strips), index, road[7], other_name, a, b, c, d)
                heap = largest[category]
                if len(heap) < 15:
                    heapq.heappush(heap, entry)
                else:
                    heapq.heappushpop(heap, entry)
            for cell in cells:
                bins[cell].append(len(strips))
            strips.append((a, b, layer, rect, bounds, road[7]))
    return {"strips": len(strips), "minimum_area_m2": 0.05, "pair_counts": dict(counts),
            "summed_pair_areas_m2": {key: round(value, 2) for key, value in areas.items()},
            "largest_pairs": {key: [{"area_m2": row[0], "road_names": row[3:5], "endpoints": row[5:]}
                                   for row in sorted(heap, reverse=True)] for key, heap in largest.items()}}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("atlas", type=Path)
    args = parser.parse_args()
    print(json.dumps(audit(json.loads(args.atlas.read_bytes())), indent=2))
