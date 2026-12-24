# Performance report
No Android FPS, thermal, memory or battery measurements collected. No 30/60 FPS achievement claimed.
Proposed low-end reference: Samsung Galaxy A03 (3 GB RAM); device availability unconfirmed. Run Smooth for 20 minutes through dense traffic, markets and streaming boundaries. Record average/p95/p99 frame time, slow frames, memory, temperature and battery use; repeat Balanced/High on a capable device. Desktop headless duration is not rendering performance.

2026-12-14: Strict preset regression asserts Smooth render scale <=0.58, no shadows/MSAA/detailed AI cars, active traffic <=6 and pedestrians <=6. These are configuration budgets, not achieved FPS. Desktop screenshots use Mesa llvmpipe; observed HUD FPS is unsuitable for Android extrapolation. Four-cycle audio lifecycle and 36 wall impacts pass on Godot 4.4.1.

## Nearest-road CPU benchmark
Godot 4.4.1 Linux headless, 104,444 routable nodes, seed 350064, 1,000 queries near sampled nodes. All indexed results matched exhaustive search. Separate run after regression completion: indexed mean 44.999 microseconds / p95 102; exhaustive mean 2973.047 microseconds / p95 4042. About 66x lower mean lookup time in this workload. Single software-host microbenchmark, not Android FPS, thermal performance or a universal speedup. Reproduce with tools/benchmark_navigation.gd. Raw output /workspace/navigation-benchmark-final.log.

## Sprint II traffic CPU microbenchmark
Linux headless Godot 4.4.1, fixed Delhi spawn, 600 warmup ticks then 12,000 traffic ticks per density and software rendering excluded. Retained identical spawns and avoidance-block totals (36/2048 at six; 54/11826 at twenty).
- Six cars: 80.10 to 72.22 µs mean per tick, p95 200-tick block averages 99.93 to 90.88 µs.
- Twenty cars: 446.52 to 382.01 µs mean, p95 block averages 525.46 to 445.20 µs.
- Reproduce with tools/benchmark_traffic.gd. Raw runs /workspace/bharat-traffic-{before,after}.log. These are single Linux CPU samples; physical Android performance remains unmeasured.

## Sprint III rendering budget
District patterns use an existing wall batch and one material texture lookup per fragment in the facade shader (previously two). Stepped buildings are capped at 24 per NCR chunk above Smooth. Classic additions reuse existing material batches. These changes were rendered on Linux and are not handset frame-time or memory measurements.

The grade builder now reuses the exact nearest-node index. On Linux headless Godot 4.4.1, 16 alternating builds per mode produced identical corridor geometry and heights. Median grade-build time was 253.59 ms with exhaustive queries and 64.06 ms with the index. The benchmark includes scanning source strips but excludes asset parsing and rendering. Reproduce with tools/benchmark_navigation.gd followed by -- --grades. Raw output /workspace/bharat-s3-benchmark-grades-final.log.

## Sprint IV level-aware lookups
Linux headless Godot 4.4.1, 2,650 seeded surface and tunnel queries around both Sikandarpur chains. The fast path returned identical node IDs to the local level scan. Median time declined from 84 to 19 µs and p95 from 131 to 69 µs in the controlled run. Reproduce with godot --headless --path . --script res://tools/benchmark_road_levels.gd. This measures CPU query cost on the Cloud Linux instance. Mobile frame time, thermals and sustained FPS are pending.

### Sprint V handset logging
Settings offers an optional 20-minute run alongside the 15-second check. The game samples wall-clock frame intervals while driving and records mean FPS, p95 and p99 frame time, slow frames, peak draw and primitive counts, streaming metrics, and once-per-second peaks of active traffic, resident chunks and Godot static memory. Static memory is the engine monitor and can depend on the build configuration. It does not measure Android process RSS. The summary is written to user://performance_report.json. Telemetry remains inactive by default. No physical Android results collected.

## Sprint VI map projection
Recovered the Sprint V route projection work. In a Godot 4.4.1 Linux headless benchmark over 475 Delhi map segments, visible endpoints agree within 0.002 pixels and median projection time fell from 256.62 to 217.92 µs. Run tools/benchmark_map_projection.gd. This measures CPU projection only. Three new GLBs total about 52 KiB on disk. Vehicle exteriors remain at up to six material surfaces. Device frame rates remain unmeasured.

The Sprint VI rerun matched projected endpoints and measured 353.80 to 300.87 µs median per 475-strip workload, approximately 15% lower in the measured Linux runs under local workload. Absolute timing varies with host load. The follow-up retains no cockpit allocations before first opening the view, renders static garage previews once or on resize, and caps shadow-free tunnel lighting at zero, two and three lights by graphics preset.

## Sprint VII geometry and collision-check cost

The imported Smooth Executive Sedan has 1,560 total vehicle-mesh triangles and 18 surfaces including the animated wheels. The licensed Balanced/High sedan has 137,812 triangles and 93 surfaces in the corresponding scene subtree. The Urban Van has 1,352 triangles and 18 surfaces, including wheels. The original sedan and van exteriors account for 952 and 744 triangles respectively. These are mesh counts, with no FPS measurement inferred.

Linux Godot 4.4.1, 100,000 identical seeded oriented vehicle collision checks, three runs each. Median baseline 193.16 ms, candidate 109.08 ms (43.5% reduction for this operation). All three run pairs returned the same result hash. Five minutes of simulated Smooth traffic used the same fixed pool and registered 1,794 active pose checks without overlap. The SAT timing is a focused CPU microbenchmark. Mobile frame pacing, memory and thermal results remain pending the 20-minute reference handset tests.

Reproduce the isolated collision query comparison with Godot 4.4.1 and tools/benchmark_traffic_collision.gd. Run the same script from both checkouts and compare the result hash before comparing timings.

## Special sprint high-speed engineering

Fixed-step Godot simulations measured 500.001 km/h from independent world displacement on Classic's central boulevard. The step guard test at a 10 m boundary allowed 14.14 m/s with the next tile absent and 138.89 m/s when resident. Unlimited NCR prefetch can look 315 m ahead and stays inside the existing Smooth chunk budget. These fixtures measure vehicle speed and residency behaviour. Physical Android loading latency, frames, memory and thermal measurements remain open.

The Smooth Delhi–Gurugram Expressway scenario in tools/benchmark_featured_expressway.gd traversed 1,451.2 m along the mapped surface corridor at a peak of 500.002 km/h. It loaded 18 new chunks, staged six forward prefetches, peaked at 12 resident chunks, and recorded 13.381 ms as the longest measured new chunk construction on Linux. The speed guard did not intervene on that uninterrupted run. The missing-neighbour test separately verifies intervention. The game telemetry now reports peak HUD speed, peak horizontal displacement speed and time under the streaming limit for future handset captures.

With Smooth live traffic enabled on the same expressway route, the fixed-step run counted 4,627 active AI poses and again reached 500.002 km/h by displacement. Peak loaded chunks remained 12, with six prefetches and no speed-guard intervention. Peak new chunk construction was 11.339 ms in that Linux run. Reproduce with tools/benchmark_featured_expressway.gd and user argument --live-traffic. The different chunk timing between runs is not an Android performance comparison.

### Matched Cyber City desktop renderer counts

At one fixed 1280×720 Compatibility view, the baseline and final commits each measured 177 draw calls and 100,435 primitives on Smooth. Balanced moved from 945,973 to 946,225 primitives at 378 draw calls. High moved from 1,366,860 to 1,367,116 primitives at 541 draw calls. The Smooth and Balanced views held nine chunks, and High held 25. These are eight-frame median renderer counts from a stationary Linux scene. They cover one matched viewpoint and leave handset FPS and sustained frame pacing for device acceptance.

## v0.37 utility fleet geometry

Godot 4.4.1 imported mesh counts, including wheels and excluding the driver's separate dynamic lamp overlays. City Auto went from 2,644 triangles and 25 material surfaces to 1,144 and 15 on Smooth. Ridge Pickup went from 3,340 triangles and 21 surfaces to 1,464 and 18 on Smooth. Their six-surface Smooth body batches use 784 and 984 triangles respectively. Balanced and High retain detailed wheels and trim. These are geometry counts. The handset frame-time and thermal gates remain open.

## v0.39 engineering measurements

The Smooth Crown SUV changes from 157,255 to 1,156 mesh triangles including wheels and the separate lamp overlays. Its four wheels retain travel and steering animation. The fixed Cyber City Compatibility view at 1280×720 and nine resident chunks measured 236,787 to 133,226 submitted primitives and 201 to 125 draw calls across eight rendered frames. The matching views show the lighter mesh in Smooth. Balanced and High retain the licensed detailed model. Smooth loads 24 AI proxies and zero detailed traffic rigs. Two graphics-preset cycles restored and released the same six optional detail slots.

Godot 4.4.1 headless benchmark `tools/benchmark_lane_offsets.gd` over 384 local directed edges measured median warm lookup time of 10.281 µs before and 0.326 µs after over three paired runs. All result hashes were 1274305096. The cache is bounded at 1,024 entries and purged at the existing traffic-neighbourhood change. Whole traffic tick results were mixed across the three pairs. At the six-car budget, median mean time was 88.05 to 85.26 µs and median p95 block time was 114.42 to 99.20 µs. At twenty cars it was 453.16 to 452.66 µs mean and 525.66 to 555.96 µs p95 block time. Spawns and safety blocks were identical. These measurements cover one Linux host and the software renderer.

### Matched handset runs

Use Build 91 as the baseline for the v0.39 candidate. On each reference phone, select Compatibility, the Crown SUV, the same graphics preset and the same adaptive setting. Start in DLF Cyber City, route to New Colony and repeat the route as needed to reach twenty minutes. Run a separate capable-handset Vulkan pass. Keep direction, traffic setting, weather, target FPS, starting temperature and warmup consistent across each pair. Record the optional in-game performance report right after each run, plus Android memory and thermal snapshots at start and finish. Candidate reports include device metadata, median FPS, p95/p99 frame intervals and the longest consecutive run of frames above 50 ms. Pull the report from the debug package with `adb exec-out run-as <package> cat files/performance_report.json > performance_report.json`. Attach raw results and compare them against DEVELOPMENT_PLAN.md. Physical-device gates are pending.

## v0.43 monsoon budgets

The shower reuses the road materials, atmosphere and existing lighting. The automated day/night pairs measured no added real-time lights or new resident chunks. The scripted stationary sites report nine resident chunks on Smooth and Balanced, and 25 on High. The existing predictive speed safeguard returned the same value before and during the shower in all six cases. Rain uses one batched line draw with at most 36, 72 or 96 streaks per configured preset. No Android performance claims are made from these checks.


### v0.50 Build 105 CI measurements

The Godot/Linux mapped expressway replay measured 500.002 km/h by displacement over 1,451.2 m. Both isolated and live-traffic runs recorded 12 peak resident chunks, six predictive loads and zero governed frames. The longest individual chunk operation was 8.120 ms without live traffic and 7.653 ms with live traffic. These are individual run timings. The v0.39 matched twenty-minute Android performance and thermal gate remains open. [Exact CI logs](https://github.com/anantgarg18/bharat-drive/actions/runs/51652913479/artifacts/17796560436)

## Post-candidate street-front queries

The 40 m frontage grid runs once per streamed tile and limits facade queries to roads whose padded bounds intersect the query cell. Over seven measured iterations across eight map tiles in Godot 4.4.1 Linux headless, median time for 1,307 buildings dropped from 590.297 ms to 57.520 ms, including grid construction. The 829 storefronts and 1,763 facade modules returned the same transform fingerprint, 497709972. This measures the isolated placement workload, and the twelve-chunk Smooth budget is unchanged. Reproduce with `tools/benchmark_frontage_grid.gd` on the baseline and candidate.

Summarise the numeric part of the physical v0.39 gate with `python3 tools/compare_android_telemetry.py low-baseline.json low-candidate.json capable-baseline.json capable-candidate.json`. Build 91's in-game baseline report predates its device metadata. Attach the handset model, build numbers, identical route and settings, memory and thermal captures, and sustained-stall observations. The helper's result is limited to the p95 thresholds and the observed low-end median FPS.
