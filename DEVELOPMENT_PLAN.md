# Development plan
Baseline: streetscape-v27 ad37a2c7807a8de0cff4ef5a7d83814b434c07b2, successful GitHub Build 61.
1. Reproduce baseline using Godot 4.4.1 and generated map/material/model assets; audit licenses and releases.
2. Validate collision recovery across vehicle sizes, speeds and obstacle angles; preserve flat-road constraints until an elevation system exists.
3. Audit navigation connectivity and traffic intersections; fix demonstrable defects.
4. Improve environment and vehicle presentation within existing Smooth budgets.
5. Validate save/control flows and benchmark streaming, rendering and memory.
6. Produce independently named Android candidate, inspect screenshots, then physical-device acceptance. No automatic production merge or release publication.

## Sprint III continuation
Use the three validated flyovers as the positive-height baseline. Prototype the two Sikandarpur tunnel cores and their portal terrain geometry next, as recorded in PROGRESS.md. Validate both travel directions, ground-level crossings, traffic clearance, routing and pose restore. Preserve the observed one-way graph. Continue the district and fleet visual pass and collect physical Android performance results before declaring candidate acceptance.

## Sprint VII continuation

The Nelson and Pataudi corrections and low-cost fleet models are integration checkpoints on autonomous-v35. Continue with rendered audits of remaining high-area overlaps, district rooflines and frontage beyond the first modular entrances, and level-aware traffic junction priority. Close the existing handset checklist before stable release.
