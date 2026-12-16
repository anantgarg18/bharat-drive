"""Summarise legal directed reachability of the exported road graph."""
import argparse
from collections import Counter
import json
from pathlib import Path


def components(graph, nodes):
    done = set()
    order = []
    for node in nodes:
        if node in done:
            continue
        done.add(node)
        stack = [(node, iter(graph[node]))]
        while stack:
            here, edges = stack[-1]
            there = next(edges, None)
            if there is None:
                stack.pop()
                order.append(here)
            elif there not in done:
                done.add(there)
                stack.append((there, iter(graph[there])))
    return order


def audit(atlas):
    count = len(atlas["nodes"])
    routable = set(atlas.get("routable", range(count)))
    graph = [[] for _ in range(count)]
    reverse = [[] for _ in range(count)]
    for a, b, direction in atlas["edges"]:
        if a not in routable or b not in routable:
            continue
        if direction >= 0:
            graph[a].append(b)
            reverse[b].append(a)
        if direction <= 0:
            graph[b].append(a)
            reverse[a].append(b)
    order = components(graph, sorted(routable))
    visited = set()
    sizes = Counter()
    for node in reversed(order):
        if node in visited:
            continue
        stack = [node]
        visited.add(node)
        size = 0
        while stack:
            here = stack.pop()
            size += 1
            for pred in reverse[here]:
                if pred not in visited:
                    visited.add(pred)
                    stack.append(pred)
        sizes[size] += 1
    return {
        "source_nodes": count, "routable_nodes": len(routable),
        "strong_components": sum(sizes.values()),
        "largest_strong_components": sorted(sizes.elements(),reverse=True)[:12],
        "no_incoming": sum(not reverse[node] for node in routable),
        "no_outgoing": sum(not graph[node] for node in routable),
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("atlas", type=Path)
    args = parser.parse_args()
    print(json.dumps(audit(json.loads(args.atlas.read_bytes())),indent=2))
