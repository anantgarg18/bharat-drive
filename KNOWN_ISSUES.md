# Current known issues

- v0.35 acceptance is open. Android installation workflows, touch ergonomics, sustained FPS, thermals and memory require physical-device measurements.
- NCR supports Cyber City, Mahipalpur Bypass and Masoodpur flyovers and the two Sikandarpur Underpass carriageways. Modelled slopes and clearance are illustrative. Other bridges and tunnels generally use the flat simulation.
- Ground-level road overlap remains. The current width-aware audit flags 9,090 unjoined same-layer source strip pairs over 0.05 m² before junction trimming. Review mixed-width, close parallel, skewed and cross-chunk intersections on actual geometry.
- The exported road graph uses basic direction rules. Complex turns, detailed intersection priority, overtaking and adaptive signal phases are not implemented. Signal timing and approach grouping are illustrative. The largest strongly connected group has 101,473 routable nodes; remaining directional components need source review.
- District variation and fleet updates cover representative environments and the City Auto. The full map and vehicle visual acceptance checklist is still open.
- Full per-file asset provenance and trademark audit remains outstanding. Keep the existing attribution and associated ODbL map artifact.
- CI debug signing keys can differ between builds. An update over a previously installed development APK may fail signature matching. Keep device saves when testing upgrades.

Previous blockers resolved through validated development builds include Godot version mismatch, missing generated assets, shutdown audio leaks, sandbox reading the career save, and Vulkan software-host import diagnostics.

The Sikandarpur surface conflict near (-1958.35, 415.21) remains visible as overlapping source strips at grade. The descent starts after that crossing. The south ramps begin or end away from the cluster of crossings. Validate live handset traffic and cameras at both portals.

The Pataudi corrections reduce the finite-width same-layer unjoined strip inventory to 8,715. Nelson's mapped shared pavement and genuine source intersections still contribute candidates. Traffic now brakes for planned turns, with junction priority and overtaking still incomplete. The district entrances and Classic vaults are reusable and bounded, with map-wide silhouette changes still partial. Handset performance, thermal behaviour and actual Android touch acceptance remain unverified.

The four Gurugram routes use genuine nearby mapped roads and original approximate architecture. Full landmark-by-landmark accuracy, distinctive buildings along the entire approaches, further fleet modelling and physical-device validation remain open. The 500 km/h road demonstration is a controlled traffic-disabled simulation; handset traffic, long high-speed sessions and sustained Android frame pacing remain to be measured.

## Release acceptance boundaries

The v0.49 long-vehicle spawn race reproduced on the old source at an 8.51 m gap and now passes the exact geometry check. Map-wide source overlap counts include shared geometry and remain audit candidates. Earlier handset gates remain open, including installation and the paired v0.39 p95, median FPS, memory and thermal runs. Android debug builds use isolated package IDs. Transferring saves between package IDs requires an explicit backup and restore.
