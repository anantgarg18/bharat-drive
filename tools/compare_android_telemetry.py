#!/usr/bin/env python3
"""Compare the measured portion of Bharat Drive's matched Android runs."""

import argparse
import json
import math
from pathlib import Path

MATCHED_SETTINGS = (
    "renderer", "initial_profile", "initial_target_fps", "experience", "speed_limit_kmh",
)


def number(report, field):
    value = report.get(field)
    if type(value) not in (float, int) or not math.isfinite(value) or value < 0:
        raise ValueError(f"Missing or invalid {field}")
    return float(value)


def compare(baseline, candidate):
    # Build 91 predates metadata and median FPS in the in-game report.
    if baseline.get("os", "Android") != "Android" or candidate.get("os") != "Android":
        raise ValueError("Use physical Android captures for the matched runs")
    if not candidate.get("device_model"):
        raise ValueError("Record the candidate device model")
    if baseline.get("device_model", candidate["device_model"]) != candidate["device_model"]:
        raise ValueError("The paired device models differ")
    for field in MATCHED_SETTINGS:
        if field not in baseline or field not in candidate or baseline[field] != candidate[field]:
            raise ValueError(f"The two runs need matching {field}")
    for report in (baseline, candidate):
        if number(report, "duration_seconds") < 1200 or number(report, "frames") < 1:
            raise ValueError("Each report needs a complete 20-minute capture")
    before = number(baseline, "p95_ms")
    after = number(candidate, "p95_ms")
    if before <= 0 or after <= 0:
        raise ValueError("Both p95 frame times must be positive")
    fps = number(candidate, "median_fps")
    if fps <= 0:
        raise ValueError("The candidate median FPS must be positive")
    return before, after, fps, (1 - after / before) * 100


def read_report(path):
    report = json.loads(path.read_text())
    if not isinstance(report, dict):
        raise ValueError("Expected a JSON object from performance_report.json")
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("low_baseline", type=Path)
    parser.add_argument("low_candidate", type=Path)
    parser.add_argument("capable_baseline", type=Path)
    parser.add_argument("capable_candidate", type=Path)
    args = parser.parse_args()
    try:
        low_base, low_candidate, capable_base, capable_candidate = (
            read_report(path) for path in vars(args).values()
        )
        if low_candidate.get("initial_profile") != "Smooth":
            raise ValueError("Use Smooth on the low-end reference handset")
        low = compare(low_base, low_candidate)
        capable = compare(capable_base, capable_candidate)
    except (ValueError, OSError) as error:
        parser.error(str(error))

    print("Pair\tBaseline p95 (ms)\tCandidate p95 (ms)\tCandidate median FPS\tp95 improvement (%)")
    for label, metrics in (("Low-end", low), ("Capable", capable)):
        print("\t".join([label, *(f"{value:.2f}" for value in metrics)]))
    better, other = sorted((low[3], capable[3]), reverse=True)
    numeric_gate = low[2] >= 30 and better >= 10 - 1e-6 and other >= -5 - 1e-6
    print("Numeric v0.39 checks", "met" if numeric_gate else "open")
    print("Confirm the device pairing and route from the test notes.")
    print("Record sustained stalls, memory and thermal evidence separately.")


if __name__ == "__main__":
    main()
