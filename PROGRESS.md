# Bharat Drive resume state

Branch: autonomous-v35. Target v0.35 remains incomplete. Never merge production or publish a stable release without approval. Zero additional expenditure.

## Verified baseline and build
- Latest verified source/APK: 8b4e7684cb303ec670db469e4905f6f59c82e766, Build 64, successful run https://github.com/anantgarg18/bharat-drive/actions/runs/49289839699.
- Standard artifact: BharatDrive-Android-autonomous-v35-64, ID 16752289769. ZIP SHA256 beb64eada9d9c8108ae4cb999365c0fe3790a7aa1a45d9b535b36555d26c0837.
- Verified CI APK signatures v1/v2/v3, package org.bharatdrive.candidate, version 0.27-dev.64 / code 1064. Separate from stable installation. Vulkan variant also exported; not device tested.
- Builds 62 and 63 also succeeded. Preserve all artifacts/releases.
- Draft review: https://github.com/anantgarg18/bharat-drive/pull/1 against streetscape-v27.

## Completed and recovered
Godot 4.4.1 matches CI. Generated offline map, materials, 32 visual assets and decoded meshes. Fixed audio teardown ordering, invalid driving inputs, explicit OSM two-way overrides, sandbox restore isolation, duplicate scene transitions and FPS contrast. Tests cover 36 swept wall collisions, repeated audio teardown, navigation, save profiles and Smooth budgets. Desktop/NCR screenshots captured and inspected; no Android FPS claim.
Recovered newer chatgpt-v35 work through c97a877 by fast-forward (descendant of 8b4e768): exact nearest-node spatial index, traffic lookup integration, aspect-correct route fitting and route-redraw revision. Preserve that branch/history. Integration suite logs: /workspace/bharat-validation-integrated.
Current change disables GPU texture compression during import to avoid Vulkan surface probing on software build hosts. Runtime renderer and Android texture format unchanged. Import CI now fails on any ERROR diagnostic. Must verify next clean CI import.

## Environment and commands
Repository /workspace/bharat-drive. Engine /workspace/godot-4.4.1/Godot_v4.4.1-stable_linux.x86_64.
Run: python3 tools/validate.py --godot /workspace/godot-4.4.1/Godot_v4.4.1-stable_linux.x86_64 --logs /workspace/bharat-validation --timeout 300
Use writable XDG directories for direct Godot calls. Sandbox blocks editor sockets; authorized outside-sandbox execution was needed. Generated .import/.uid files and tools/__pycache__ are untracked generated files, not lost source edits.
Run CPU query benchmark: godot --headless --path . --script res://tools/benchmark_navigation.gd. This is not a device FPS test.

## Outstanding and next action
1. Finish integrated suite, push checkpoint, verify new CI run including error-clean import and APK signature/package metadata.
2. Continue traffic intersection/blocked recovery and streaming stress tests; inspect defects before expanding visuals.
3. Complete per-file asset provenance audit, responsive UI checks and resource/memory measurements.
4. Android hardware acceptance: Smooth 30 FPS on proposed Galaxy A03 3 GB reference; 60 FPS on a capable device. No hardware supplied and no target achieved claim.
5. Elevated roads/underpasses remain incompatible with flat-road lock. Real traffic rules/turn restrictions, terrain realism and remaining roadmap work require further development.

No new stable release or production merge. See TEST_REPORT.md, KNOWN_ISSUES.md and DEVELOPMENT_PLAN.md for limits. Do not repeat completed asset generation unless inputs change.

Integrated suite and added traffic stress passed. Navigation microbenchmark is recorded in PERFORMANCE_REPORT.md. Traffic invalid-dt guard and 300-second simulation test added. Next CI checkpoint must verify CPU-only import compression and all accumulated changes.

7599f2b was pushed; Build 66 run 49600887365 failed the stricter initial import gate because editor LightmapGI capability probing still lacks a Vulkan ICD. New workflow installs/selects Mesa software Vulkan (free); do not relax the error gate. Original four-board sign atlas added without additional frontage batches; Smooth unchanged. Headless suite passed; mandatory sign shader screenshot step must pass in next build. Latest verified APK remains Build 64.

## Mandatory product-owner playtest corrections
Build 67 succeeded at 7d9e528. It passed the strict import and shop-sign shader gates. Standard APK artifact 16910416067, run https://github.com/anantgarg18/bharat-drive/actions/runs/49601987851. Use Build 67 previews as the pre-correction comparison.
This is a partial correction checkpoint. Shared automatic pedal reverse, manual direction interlock and neutral coasting, and enlarged desktop/mobile logical driving controls are implemented. NCR rendering no longer extends every road strip 0.35 m past its ends, no longer places square patches at straight continuations, and uses centimetre endpoint matching for local junctions. The current extract audit found 0 exact duplicate centreline segments among 139363 and 0 duplicate graph edges among 117233. This is not a full geometric overlap audit. Gurugram has seeded taller unmeasured corporate and apartment massing. Delhi retains lower mapped fabric with more brick variation. Existing tagged heights remain authoritative.
Next: verify correction CI/export and compare actual Delhi/Gurugram and control screenshots with Build 67. Then reconstruct shared junction surfaces across chunk boundaries, model grade-separated roads and ramps with per-layer vehicle support, and audit topology and distinct districts in every mode. The driver still uses a flat road plane, so elevated driving acceptance is unmet. Individual touch positioning and opacity, physical Android touch/size/performance, full road overlap acceptance and substantial architecture acceptance remain open. Product-owner correction sprint remains the current priority.

Correction commit 011c3fd pushed. All 17 local checks pass. Build 68 run https://github.com/anantgarg18/bharat-drive/actions/runs/49741000772 is the first correction build. Later topology audit checkpoint retains bridge, tunnel and layer tags and avoids cross-layer junction-key merges. Its targeted Python and streaming tests passed on regenerated data. python3 tools/audit_roads.py assets/atlas.json reports 375 different-layer centreline intersections and one same-layer strict interior crossing. Investigate that remaining same-layer pair against source OSM, then implement approach elevations, ramp transitions and road-following collision support. Data does not yet provide physical clearance or ramps. Audit checkpoint defers a second APK build until it can include the next geometry change.

Build 68 exported and signature-checked the correction APK from 011c3fd. Standard artifact https://github.com/anantgarg18/bharat-drive/actions/runs/49741000772/artifacts/16972900735. It uses the separate development package. Extract BharatDrive.apk from the downloaded ZIP and open it on an arm64 Android handset or run adb install BharatDrive.apk. Physical-device checks remain pending. Follow-up lane paint stops before multi-arm junctions, and the post-Build-68 realism test passes on regenerated layer-aware data. The flagged same-layer crossing at projected (657.17,1241.54) is a tunnel-tagged service road crossing Acharya Shri Tulsi Marg (both source layer -1), so it needs source review before any connection is added.

Build 68 completed successfully. Before/after CI captures inspected at /workspace/bharat-comparison/{before,after}/. NCR controls and both sets of pedals are visibly larger. Build 68 classic steering graphics used a fixed radius and its NCR map attribution crowded the signal row. Follow-up scales the classic drawing from the touch rectangle and moves attribution alongside the minimap. Captures show no substantial skyline change at the tested Gurugram location, so architectural acceptance remains unmet. The generator now estimates narrower service/connector lanes and parses valid source width/lane tags. Rules, regenerated-map realism and logical touch layout tests pass. Next build should validate the visual HUD fixes and road hierarchy together.

Build 69 run https://github.com/anantgarg18/bharat-drive/actions/runs/49741997426 covers ecf5176, including the classic wheel redraw and conservative road widths. The next architecture checkpoint adds a separate Cyber City-inspired business profile for unmeasured buildings, retains New Colony's low-rise identity, and reuses the existing glass batch for bounded rooftop setbacks. Local Godot realism and actual Compatibility desktop capture pass. Inspect /workspace/bharat-comparison/current/atlas-graphics-business.png against atlas-graphics-day.png and atlas-graphics-gurugram.png. The glass skyline is distinct in this view. Streetscape diversity across all maps, accurate ramps, and device performance still require validation.

Builds 69 and 70 track ecf5176 (road hierarchy and wheel rendering) and 710e132 (business skyline). Build 68 remains the last confirmed artifact until newer CI completes. NCR now offers independent persisted wheel, accelerator and brake opacity (100, 75 or 55 percent). HUD panel styles are cached by their finite colour/state sets, avoiding repeated allocations when drawing the controls. Touch layout and full NCR realism, including opacity save/reload and simultaneous driving input, passed. This follow-up defers a further APK until the next road checkpoint. Individual free placement and independent sizes remain open.

The junction surface checkpoint builds a single triangulated surface for qualifying at-grade T/four-way intersections and trims the adjoining strips to meet it. The generated atlas has 6,995 eligible local junctions by the width, angle, layer and segment-length filters. Skewed, mixed-width, short, cross-chunk and grade-separated junctions still require follow-up. Targeted realism and streaming passed, including a geometric test for the approach boundary. The latest builds must be checked before packaging this follow-up together with opacity.
