# Unreleased — autonomous-v35
- Reject nonpositive/nonfinite vehicle time steps and neutralize nonfinite analog steering.
- Stop and detach engine/horn audio streams during vehicle teardown; reduces reproduced playback leakage, but full-suite leakage remains unresolved.
- Add invalid-time-step regression test and isolated-save offline validation runner with timeout and diagnostic failure detection.
- Establish persistent engineering records. No version increment or release declaration.

- Match Godot 4.4.1 and generate complete map/visual assets for local validation.
- Explicit audio shutdown before scene transitions/window close; four-cycle engine/horn regression and owned audio node on failed loading.
- Reject missing atlas data in regression; exercise clean smoke teardown.
- Enable autonomous branch CI, graphical asset import, strict isolated tests, unique artifact names.

- Correct explicit OSM two-way overrides on motorways and roundabouts; reject nonfinite route endpoints.
- Add 36-case collision matrix and directed/disconnected navigation regressions.
- Assert lightweight Smooth budgets; use Smooth/Balanced/High labels and readable FPS background.
- Prevent repeated scene-transition requests while audio shutdown is pending.
- Isolate development Android package and save data from stable installations; use development build suffix without claiming a new milestone.

- Fix sandbox restore opening the career save despite checking the sandbox path. Added a failing-before/passing-after independent profile round-trip test.

- Preserve newer chatgpt-v35 nearest-road indexing and map fitting commits through c97a877 on autonomous-v35.
- Add reproducible exact-match navigation CPU microbenchmark.
- Disable GPU texture compression for import hosts and reject all import ERROR diagnostics; runtime renderer and ETC2/ASTC export settings retained.
- Reject invalid traffic time steps; five-minute simulated Smooth traffic stress verifies fixed pool, bounded detail and no overlapping sampled poses.

- Add four original fictional shop-board designs using one 512x256 atlas and the existing one-batch sign geometry; still absent in Smooth. Add mandatory graphical shader/capture validation.
- Diagnose import errors as Godot LightmapGI editor capability checks on hosts without a Vulkan ICD. Install the free Mesa software Vulkan driver in CI; keep strict error checks and CPU import compression.

- Apply shared brake-to-reverse with a brief stop hold in NCR and the original map. Accelerator stops reverse movement before driving forward. Manual shifts use sequential R/N/forward gears with direction interlocks and neutral coast.
- Enlarge and space wheel, pedals and shift buttons using shared layout dimensions, with Android driving-zone safe-area insets.
- Remove coplanar straight road extension overlaps and tighten local junction matching. Add selective unmeasured Gurugram skyline variation while preserving sourced heights.
- Recover validated streaming and blocked-traffic work. Recycle long-stalled cars far behind the player while preserving nearby queues.

- Distinguish the Cyber City-inspired business district with bounded unmeasured glass towers and rooftop setbacks within existing footprint/material budgets. Keep New Colony and Delhi as separate viewpoints.

- Add finite-width, cross-tile overlap auditing and a first drivable grade-separated NCR flyover with level-aware support, traffic and routing.

- Add timed mapped NCR traffic heads and stop-line behaviour. Constrain inferred widths on verified opposing carriageways while preserving source measurements.
- Rebuild the City Auto as an open-sided three-wheeler, and diversify Classic commercial and market profiles with terraces, balconies and adjusted collision shapes.

- Persist separate NCR engine and horn volume choices. Stage profile writes before replacement and distinguish the elevated pilot on the map.

- Extend traversable NCR flyovers to Mahipalpur Bypass and Masoodpur with shared player, traffic and navigation profiles.
- Add district-specific facades and stepped NCR building profiles, plus Classic market awnings and office forecourts.
- Add independent NCR wheel and pedal sizes, visible reverse lamps, and graded-road chassis pitch.
- Trim a reviewed subset of conflicting inferred widths on unnamed dual carriageways without changing the road graph.

- Make NCR stopping distances account for vehicle length and reuse the nearest-node index during flyover initialization.
- Restyle the Metro Bus with a low-floor body, left-side boarding doors and a five-surface batched exterior.

- Open the two Sikandarpur tunnel carriageways with authored ramps, retaining walls, overhead markers and tunnel-level navigation.
- Expand NCR podium and setback variation and replace repetitive western Classic blocks with open-court market buildings.
- Add an original batched cargo-truck body while retaining the existing drivetrain and collision dimensions.

### Sprint VII development integration

- Clip inferred kerbs and solid edge markings at the Nelson Mandela Marg merge so exposed sections remain visible.
- Add original curved Urban Van and Smooth-mode Executive Sedan meshes with batched exteriors and animated wheels.
- Give compact, utility and heavy vehicles distinct accelerator, service-brake and steering responses while retaining both gearbox modes.
- Correct overlapping opposing asphalt strips and internal kerbs on the reviewed Pataudi corridor.
- Add original modular Delhi entrance arches, Gurugram office canopies and Classic vaulted market shelters.
- Slow simulated cars and heavy vehicles before sharp turns. Reduce oriented collision-check calculation cost.
- Ease the NCR minimap zoom into an upcoming turn and show surface, flyover and tunnel route segments with different colours.

### Special Gurugram development integration

- Add a Featured Locations panel for connected Cyber City, Sector 4, Sector 7 and New Colony starts and routing.
- Add footprint-aligned Gurugram district architecture, including Cyber City chamfered office profiles, Sector 4 gates, Sector 7 storefronts and New Colony shuttered terrace bays.
- Add an original Apex GT Smooth exterior, eight physical right-hand cockpits and live speed, RPM and gear instrumentation.
- Add the Realistic and Unlimited Free Drive experiences with six configurable speed limits up to 500 km/h, high-speed steering assistance and a predictive NCR streaming guard.
- Add a curved Cyber City Rapid Metro station canopy aligned to the mapped rail and measured station podium, with courtyard planting and clear-setback market carts.
- Add an original low-cost Urban Swiftback hatchback exterior and real-expressway validation at 500 km/h.
- Record HUD speed, independently measured displacement speed and time spent under the streaming limit in optional NCR telemetry.
- Raise the digital speed, RPM and gear readouts above the steering rim, add an analogue speed needle and verify 500 km/h in both automatic and manual modes.

### v0.35 RC scope freeze

- Freeze the verified Build 86 gameplay feature set. Keep the handset checklist as a stable release gate and move non-blocking expansion to v0.36 through v0.50.
- Build a labelled Android candidate from the frozen source and check both packages and all three APK signature schemes.
- Open v0.36 development from the frozen checkpoint, beginning with distinct streetscape architecture for Classic and NCR.

### v0.36 early development

- Give the Classic Market sandstone bays and indigo shutters, and give road-facing New Colony terraces projecting jali screens.
- Retain existing architecture and collision on Smooth and batch the optional Balanced and High details without extra shadow passes.

## v0.37 utility fleet

- Rebuilt City Auto and Ridge Pickup with original Blender shells and batched trim. Smooth keeps the new silhouettes with lighter wheels and omits optional trim.
- Added City Auto's central handlebar, seating and instruments, and Ridge Pickup's dedicated right-hand-drive cabin, cargo tray and instrument panel. Both support the existing speed limits, gear readouts, lighting and wheel animation.

## v0.38 traffic yielding

- Give competing approaches at mapped signals and directed merges a shared reservation. Drivers wait outside the turning space and let the rear of the granted vehicle clear first.
- Hold new traffic spawns outside controlled junctions and retain existing directional edges, lane placement and grade-aware collision tests.

## v0.39 performance checkpoint

- Smooth loads lower-cost player vehicle meshes, including the Crown SUV, and keeps traffic on lightweight proxies. Balanced and High retain the detailed variants.
- Cache repeated lane-offset queries per streamed neighbourhood and reuse the same lane geometry and directions.
- Add median FPS, longest continuous stall, maximum frame time and device metadata to the optional performance report.

## v0.40 NCR geography and navigation

- Add an independently searchable Sector 7 Centre destination from the mapped residential area while preserving the featured Sector 7 Extension Road start.
- Route the Malviya Nagar station alias consistently to mapped Gate 1 and correct the no-extract New Colony fallback.
- Join the correct first edge when the driver starts beyond its first waypoint, and replan when the car takes the wrong elevation at a stacked junction.

## v0.41 offline NCR jobs

- Add a timed New Colony to Sector 4 passenger shuttle and an impact-sensitive Sector 7 Extension Road to New Colony cargo run.
- Use existing road-level routing for both legs and require a short stop on the correct level for pickup and drop-off.
- Save active legs, the timer or cargo condition, and per-job completion counts. Both jobs can be restarted from the new NCR Driving Jobs panel.

## v0.42 NCR garage customisation

- Preview and apply factory, matte or gloss body finishes and stock, ivory or charcoal number plates. Save choices for each vehicle independently.
- Apply a finish to local materials on the painted panels. Keep the existing vehicle proportions, colliders, wheels and renderer presets.
- Open one static showroom frame per preview change, with wider vehicle navigation buttons and separate cosmetic reset.

## v0.43 repeatable NCR monsoon

- Start a short monsoon shower from Driving Settings during day, sunset, night or existing rain. The shower builds for six seconds, holds for thirty and fades for nine, with early ending available.
- Fade wet road materials, reduce daylight and visibility, and reuse a batched rain overlay. No new real-time lights or streamed map content are required.

## v0.44 grip, braking and high-speed steering

- Calibrate Realistic road-speed braking so the Executive Sedan stops within the measured 16–28 m target from 60 km/h. Class-specific brake scales and reduced grip on wet asphalt affect stopping distance.
- Blend in a 3° yaw-step limit at 120 km/h and above while retaining the existing low-speed steering, manual gears, automatic direction changes and Unlimited motion safeguards.

## v0.45 Pataudi Road West

- Extend the connected NCR map west of Sector 10A using the mapped Pataudi Road approaches, service streets and local building footprints.
- Add the searchable Pataudi Road West destination and use the existing large-vehicle clearance rule when starting there.
- Preserve the existing source nodes and edges, new directional restrictions and the twelve-chunk Smooth prefetch budget.

## v0.46 driving interface

- Launch NCR Free Drive, Featured Locations and NCR driving jobs directly from the home screen. Keep Classic Free Drive and resume separate.
- Add quick destination filters for Malviya Nagar and Pataudi Road West, an explicit map recenter action and a clearer navigation notice.
- Group settings by function, add a persistent touch-control reset and show revs alongside speed and gear on the exterior driving HUD.

## v0.47 offline driving record

- Track NCR distance, world-displacement speed records and completed passenger and cargo jobs.
- Unlock the Pearl finish after a completed passenger trip and the Teal plate after a completed cargo delivery. Existing locations, vehicles and stock cosmetics remain available.
- Migrate prior job completions through the existing offline profile and atomic replacement path.

## v0.48 optional traffic schedule

- Add an opt-in accelerated town clock with overnight, daytime and commuting demand. Demand changes affect new spawns and retain nearby vehicles.
- Prioritise appropriate vehicles from the existing pool in corporate, residential, market and arterial districts. Existing traffic, graphics and collision caps continue to apply.
- Store the optional schedule and clock locally, with the existing behaviour as the default for older profiles.

## v0.49 release QA

- Prevent a bus and truck from spawning into one another just beyond the old 8.5 m clearance radius. Keep clearance level-aware so flyover traffic remains independent of the surface road.
- Gate both exported Android manifests on ARM64 and absence of the Internet permission. Repeat the 500 km/h NCR run with live traffic during release integration.

## v0.50 consolidated release candidate

- Package the Compatibility and Vulkan Mobile candidates from one source checkpoint with explicit build provenance and file checksums.
- Add an offline Android debug-profile backup and restore utility for transfers between isolated app packages, preserving a separate archive of the target's previous profile.


### v0.50-rc.1 validation

- Build 105 passed the consolidated 36-group regression matrix and both signed ARM64 exports.
- Pinned the attributed OpenStreetMap atlas to make builds independent of map provider availability.
- Preserved the exact packaged commit as `v0.50-rc.1`. Handset acceptance and production approval remain open.

## Post-v0.50 development

- Added a mapped, offline Cyber City parking practice with a physical bay, route marker and persistent results.
- Indexed road-facing architectural placement per chunk while preserving the placement order and transforms.
- Added a host tool to compare matched twenty-minute handset telemetry without changing the device acceptance criteria.
