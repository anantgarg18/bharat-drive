"""Find mapped tunnel portals and surface strips intersecting their approach footprints."""

import argparse
from collections import defaultdict
import json
from math import dist, floor, isfinite
from pathlib import Path

from audit_road_surfaces import overlap_area, rectangle


def covered(road):
    return road[14] < 0 and road[13] not in ("", "no")


def footprint(road, position, distance):
    start, end = tuple(road[:2]), tuple(road[2:4])
    other = end if start == position else start
    span = dist(position, other)
    if not span:
        return []
    scale = min(span, distance) / span
    return rectangle(position, tuple(a + (b - a) * scale for a, b in zip(position, other)), road[4])


def cells(polygon):
    x, y = zip(*polygon)
    return [(a, b)
            for a in range(floor(min(x) / 32), floor(max(x) / 32) + 1)
            for b in range(floor(min(y) / 32), floor(max(y) / 32) + 1)]


def audit(atlas, name, distance):
    roads = [road for tile in atlas["tiles"].values() for road in tile["r"]]
    named = [road for road in roads if road[7] == name and road[5] == 1]
    starts, ends = defaultdict(list), defaultdict(list)
    for road in named:
        starts[tuple(road[:2])].append(road)
        ends[tuple(road[2:4])].append(road)

    portals = []
    for point in sorted(starts.keys() & ends.keys()):
        if len(starts[point]) != 1 or len(ends[point]) != 1:
            continue
        before, after = ends[point][0], starts[point][0]
        if covered(before) == covered(after):
            continue
        surface = before if covered(after) else after
        if surface[14] != 0:
            continue
        portal = footprint(surface, point, distance)
        if portal:
            portals.append((point, surface, portal, covered(after)))

    portal_cells = defaultdict(set)
    for index, (_, _, portal, _) in enumerate(portals):
        for cell in cells(portal):
            portal_cells[cell].add(index)

    conflicts = defaultdict(list)
    for road in roads:
        a, b = tuple(road[:2]), tuple(road[2:4])
        if road[14] != 0 or a == b:
            continue
        rect = rectangle(a, b, road[4])
        matches = {index for cell in cells(rect) for index in portal_cells[cell]}
        for index in matches:
            _, surface, portal, _ = portals[index]
            if road is surface:
                continue
            area = overlap_area(portal, rect)
            if area > 0.05:
                conflicts[index].append({
                    "road": road[7], "start": a, "end": b, "overlap_m2": round(area, 2),
                })
    return [{
        "position": point,
        "entering_tunnel": entering,
        "checked_approach_length_m": round(min(distance, dist(surface[:2], surface[2:4])), 2),
        "surface_conflicts": sorted(conflicts[index], key=lambda row: -row["overlap_m2"]),
    } for index, (point, surface, _, entering) in enumerate(portals)]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("atlas", type=Path)
    parser.add_argument("road_name")
    parser.add_argument("--distance", type=float, default=30.0)
    args = parser.parse_args()
    if not isfinite(args.distance) or args.distance <= 0.0:
        parser.error("--distance must be positive")
    atlas = json.loads(args.atlas.read_bytes())
    print(json.dumps(audit(atlas, args.road_name, args.distance), indent=2))
