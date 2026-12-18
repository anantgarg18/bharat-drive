# Current known issues

- v0.35 acceptance is open. Android installation workflows, touch ergonomics, sustained FPS, thermals and memory require physical-device measurements.
- NCR supports Cyber City, Mahipalpur Bypass and Masoodpur flyovers. Other bridges generally use the flat simulation. The mapped Sikandarpur Underpass and other tunnels lack physical depth, portal clearance and depressed terrain. A tagged lower road beneath the pilot's low approach needs a clearance and height review.
- Ground-level road overlap remains. The current width-aware audit flags 9,090 unjoined same-layer source strip pairs over 0.05 m² before junction trimming. Review mixed-width, close parallel, skewed and cross-chunk intersections on actual geometry.
- The exported road graph uses basic direction rules. Complex turns, detailed intersection priority, overtaking and adaptive signal phases are not implemented. Signal timing and approach grouping are illustrative. The largest strongly connected group has 101,473 routable nodes; remaining directional components need source review.
- District variation and fleet updates cover representative environments and the City Auto. The full map and vehicle visual acceptance checklist is still open.
- Full per-file asset provenance and trademark audit remains outstanding. Keep the existing attribution and associated ODbL map artifact.
- CI debug signing keys can differ between builds. An update over a previously installed development APK may fail signature matching. Keep device saves when testing upgrades.

Previous blockers resolved through validated development builds include Godot version mismatch, missing generated assets, shutdown audio leaks, sandbox reading the career save, and Vulkan software-host import diagnostics.

The first Sikandarpur portal audit flags an unnamed surface-road overlap at the northbound entrance footprint near (-1958.35, 415.21). Review the affected crossing and full ramp footprint before building cutouts. The negative-height support test exercises a synthetic fixture. Sikandarpur remains an unmodelled tunnel in gameplay.
