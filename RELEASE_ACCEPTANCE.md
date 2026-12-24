# Release acceptance

## v0.35 scope freeze

**Status: release candidate pending Android handset acceptance.** The verified functional baseline is Build 86 at dda1309. The freeze preserves Classic and NCR Free Drive, offline saves and settings, featured Gurugram destinations, route guidance, existing vehicles and cockpit instruments, traffic, both gearboxes, the six Unlimited speed limits, all graphic presets, and existing roads including Sikandarpur and the flyovers.

| Release gate | Evidence and required result | Status |
| --- | --- | --- |
| Build and offline content | Godot 4.4.1 imports the map and assets. All 22 strict validation groups pass, including lifecycle, saves and recovery. | RC Build 87 passed. |
| Drive, route and stream | All 12 directed featured routes work. Sikandarpur and flyover routes retain level separation. Manual and automatic gearboxes, 100–500 km/h swept impacts and loaded-chunk boundaries pass. The mapped expressway test reaches at least 499.9 km/h with at most 12 resident Smooth chunks. | RC Build 87 passed. |
| Android packaging | Compatibility and Vulkan Mobile both export with correct package and version metadata. Each passes APK v1, v2 and v3 signature verification. | RC Build 87 passed both variants. |
| Offline handset use | Install and cold launch in airplane mode on a low-end device with Compatibility and on a Vulkan-capable device with the Mobile APK. From the four featured starts, confirm a journey, map destination, steering and pedals with simultaneous touch, cabin view, and a saved pose restored after force-close. Drive both Sikandarpur carriageways and one flyover. | Pending physical devices. Required for stable approval. |
| Handset reliability | Drive for 20 minutes on each device using the existing report. Log preset, median FPS, p95 frame time, peak memory and thermal state. Any crash, unrecoverable freeze, lost save, blocked core route or reproducible unusable controls/performance blocks stable approval. | Pending physical devices. Future tuning targets belong to v0.39. |

A reproducible crash, save loss, failed install or offline launch, impassable route in the frozen scope, failure to load collision geometry safely, regression in working inputs or gearboxes, signing failure, or confirmed licensing blocker justifies an RC fix. The isolated exit warning from the ad hoc 20 Hz probe did not reproduce in its rerun or the strict lifecycle suite. Treat it as a known issue unless it reproduces in a shipping flow.

Broader visual fidelity and original architecture are v0.36. Additional vehicles and interiors are v0.37. Advanced traffic is v0.38. Further performance targets are v0.39. Broader geographic audits and non-blocking road geometry improvements are v0.40. Further missions and UI features follow the roadmap. These items do not expand v0.35.

### v0.35.0-rc.1 downloads

Build 87 packages 7b0c6b1, tagged v0.35-rc.1. All 22 local validation groups and the full GitHub workflow passed. The expressway fixture reached 500.002 km/h with 12 peak resident chunks on the Linux runner. Both APKs have version code 1087 and verified v1/v2/v3 signatures. GitHub Actions lists retention through 19 March 2027 for these archives.

- [Compatibility APK archive](https://github.com/anantgarg18/bharat-drive/actions/runs/50479915221/artifacts/17306413811)
- [Vulkan Mobile APK archive](https://github.com/anantgarg18/bharat-drive/actions/runs/50479915221/artifacts/17307285917)
- [Build 87 validation and package logs](https://github.com/anantgarg18/bharat-drive/actions/runs/50479915221/artifacts/17306388770)

### Preserved Build 86 evidence

- [Compatibility APK archive](https://github.com/anantgarg18/bharat-drive/actions/runs/50477542255/artifacts/17305477636)
- [Vulkan Mobile APK archive](https://github.com/anantgarg18/bharat-drive/actions/runs/50477542255/artifacts/17305234317)
- [Strict validation, package and signature logs](https://github.com/anantgarg18/bharat-drive/actions/runs/50477542255/artifacts/17305822697)

Stable publication requires explicit approval after handset acceptance. The next development branch can proceed while that gate remains open.

## v0.36 acceptance

The finite acceptance criteria for v0.36 and each subsequent version are in [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md). Freeze the active version when its documented gates pass. Add later non-critical work to the relevant future version.

Build 88 passed the first v0.36 integration on development-v36 at 3169f50. The Classic Market and New Colony each have matched desktop comparisons. Each design uses three material surfaces, contributes zero optional draws on Smooth and adds no road, collision or navigation data. The 23 regression groups and both isolated Android exports passed, including v1/v2/v3 signing and version 0.36.0-dev.88 (1088) metadata.

- [v0.36 Compatibility archive](https://github.com/anantgarg18/bharat-drive/actions/runs/50480363110/artifacts/17307071329)
- [v0.36 Vulkan Mobile archive](https://github.com/anantgarg18/bharat-drive/actions/runs/50480363110/artifacts/17307201390)
- [Build 88 validation and package logs](https://github.com/anantgarg18/bharat-drive/actions/runs/50480363110/artifacts/17307291227)

## v0.37 acceptance

City Auto and Ridge Pickup have original Blender bodywork, animated wheels and dedicated readable day/night cockpits. Both preserve catalogue collision dimensions, automatic and manual transmission, and the 500 km/h cockpit readout. Body budgets pass at 784 and 984 Smooth triangles, with six surfaces each. Whole-vehicle counts are in PERFORMANCE_REPORT.md. Compatibility desktop captures were visually reviewed. Android candidate packaging and handset validation are tracked separately.

## v0.38 acceptance

The two required mapped scenarios each ran for five simulated minutes without overlap. The NCR signal recorded 28 queue releases after a complete stop, and the Gurugram merge recorded 53. The reproducible Compatibility renders and independent traffic and grade-separated regressions passed locally. Both Android APK exports, signatures and handset behavior are separate evidence.

## v0.39 progress

Smooth vehicle geometry, traffic detail residency and lane-offset caching have automated gates. Matched desktop renders measure the scene primitive and draw reductions in PERFORMANCE_REPORT.md. The two 20-minute handset runs, 30 FPS median on the low-end handset, and p95 improvement across the device pair remain open. The v0.39 APK is a development checkpoint pending these finite requirements.

## v0.40 acceptance

Five destinations were checked against the local OSM extract. Confirmed discrepancies were corrected without modifying the graph. All 50 directed-route checks, five missed-turn replans and the grade-separation check passed on Godot 4.4.1. The Sector 7 search and route were visually inspected in actual desktop Compatibility renders. Android exports and handset acceptance are recorded separately.

## v0.41 acceptance

The two different offline job types passed start, failure, restart, completion and profile reload through the regular NCR game scene and menus. The shuttle fails on elapsed ride time. Cargo fails when collisions reduce its condition to zero. A moving car and a car on the wrong elevation cannot complete a pickup. Each completed job is counted once. Actual desktop Compatibility captures show the jobs menu and each active trip. Android export and handset acceptance are tracked separately.

## v0.42 acceptance

The NCR garage previews two new cosmetic categories. Each can be applied and reverted independently. The Executive Sedan and Ridge Pickup were saved with different finishes and plates, loaded after scene restart, and reverted without affecting the other vehicle. Genuine desktop showroom renders at 16:9 and 20:9 showed the changed plates and body finishes. Android packaging and handset use remain separate evidence.

## v0.43 acceptance

The timed shower can be started during each lighting condition. Daytime and nighttime transitions were tested in all three graphics presets. The sky, wet surfaces, visibility and batched rain were visually reviewed in matched Compatibility views. All tested cases retained the exact streaming budget and added zero real-time lights. Both APK exports and physical-device use remain separately tracked.

## v0.44 acceptance

The standard sedan stops from 60 km/h in 18.257 m on dry asphalt, inside the 16–28 m requirement. The measured 120 km/h yaw step stays within 3°. The three-vehicle collision matrix passes all 42 tests on dry level and wet inclined pavement. Matched desktop renders reproduce the real stopping positions. Android export and handset behavior are tracked separately.

## v0.45 acceptance

The bounded Pataudi Road West addition contains 16,416.37 m of new source road segments in the connected drivable graph for the local extract. Regeneration preserved the complete prior node and edge arrays and added 527 nodes, 608 edges and 15 streaming tiles. The actual GPS graph routes through 131 nodes westbound from Sector 4 and 122 nodes in the return direction. The Smooth test reached exactly 12 resident-plus-pending chunks and retained the supported surface. Genuine Compatibility screenshots show search, the new route and its departure. GitHub packaging and handset acceptance are tracked separately.

## v0.46 interface

The scripted real NCR UI passes the destination, recenter, graphics preset and touch reset gates at 16:9 and 20:9. Tappable map controls and steering and pedal bounds were checked in both layouts. The desktop render script captures Featured Locations, navigation and settings. Android signing and physical touch are separate gates.

## v0.47 offline progression

Both reward milestones were tested through normal offline mission handlers. Legacy job completions unlock their matching reward. The game restores the committed profile after an interrupted pending write, including job counts, the speed record and per-vehicle cosmetics. Rendering, Android signatures and handset evidence are separate.

## v0.48 traffic schedule

The three demand levels and six transitions passed the seeded twenty-minute replay at two population caps. The repeated Smooth run returned the same roster fingerprint. The schedule does not remove nearby traffic when demand falls. Existing Classic career and NCR profiles started and drove with the feature off. Rendered evidence and Android exports are verified separately.

## v0.49 consolidated QA

The release matrix includes the measured sedan braking/yaw gates, graded collisions, all Unlimited speed limits, traffic junctions and schedules, expanded-road connectivity, layouts, progression, offline saves and both Android renderers. The added spawn test reproduces and fixes a real bus–truck overlap. Physical installation and gameplay on the two reference handsets remain pending. Audit-only road overlap candidates are tracked in KNOWN_ISSUES.md.

## v0.50 consolidated candidate

The independently verifiable gates cover the full Godot suite, mapped 500 km/h driving with and without live traffic, genuine interface and traffic renders, separate ARM64 packages without Internet permission, matching package versions, v1/v2/v3 APK signatures and a common source commit. The APK checksums are recorded in the exact run's Build-logs archive.

Both handset acceptance passes, the two-device installation matrix, physical performance and owner approval for production remain open. The earlier v0.39 p95, median FPS, memory and thermal targets are unchanged. The signed debug candidate uses an isolated package in each renderer.


### Build 105 evidence

All 36 strict Godot/Python groups, the 500 km/h runs with and without live traffic, and the required desktop render steps passed on `c3b4cf6`. Both `org.bharatdrive.development.v50` and its `.mobile` counterpart are ARM64 with no Internet permission. The package version is `0.50.0-rc.1` (1105) and v1/v2/v3 signatures passed. The two-device installation, offline gameplay and sustained performance gates remain open. [CI and artifacts](https://github.com/anantgarg18/bharat-drive/actions/runs/51652913479)
