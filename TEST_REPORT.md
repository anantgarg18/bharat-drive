# Test report
Local engine: Godot 4.7.2, Linux headless; CI engine is 4.4.1.
Baseline strict runner: atlas, career, transmission pass; realism fails missing NCR database; import fails sandbox socket creation; scene/sandbox/smoke report leaked engine.wav playback despite functional success markers.
After explicit playback cleanup: integrated scene exits cleanly in isolated user directory. Invalid physics intervals regression passes cleanly using writable XDG directories. Python validator compiles and git diff --check passes.
Final suite output/logs: /workspace/bharat-validation. These checks do not establish graphical quality or Android performance. No device tests, APK export or screenshot verification performed in this checkpoint.
Device checklist: install separately named candidate; cold start offline; exercise all presets, touch layouts, pause/resume, save/load, garage, reverse/handbrake; collide at low/high speeds and oblique angles; verify no road penetration; inspect routes/intersections; drive 20 minutes for streaming/thermal measurements; restart and verify persistence.

Final suite: PASS atlas, career, driver_inputs, sandbox, transmission; FAIL import, realism, scene, smoke. Scene passed one isolated run but leaked again in the full suite. Audio cleanup is a partial mitigation, not a verified complete fix.

## Godot 4.4.1 rerun
All generated asset groups available; full realism test passes. Suite /workspace/bharat-validation-final passes import, atlas, career, driver inputs, realism, sandbox, scene, smoke and transmission. Added four-cycle engine/horn lifecycle regression; final checkpoint rerun in /workspace/bharat-validation-checkpoint. Audio assertions require playback start, explicit stop and resource detach, and strict runner checks shutdown diagnostics. Existing tests remain intact; smoke now frees its scene explicitly rather than terminating while playback is live.
Actual screenshots: /workspace/bharat-drive/{drive-preview,menu-preview,garage-preview,sandbox-preview,atlas-graphics-day,atlas-map-local,atlas-map-full}.png. NCR graphical log contains no ERROR/SHADER diagnostics. Software-rendering results are not mobile benchmarks.

Expanded suite: all 13 checks passed (Python rule tests plus Godot import and eleven GDScript test scripts), logs /workspace/bharat-validation-expanded. Collision matrix: 36 cases, four vehicle types, 5/40/83.333 m/s, -0.4/0/+0.4 rad wall approach. No tested road-plane displacement or wall crossing. Navigation: explicit one-way overrides, directed detours, disconnected destinations and nonfinite endpoints. Smooth rendering/population bounds pass. Second NCR screenshot run has no ERROR/SHADER diagnostics. Fresh graphical import completed but reported local Vulkan surface capability errors; subsequent strict headless import passes. CI Build 62 graphical import and strict tests passed, standard APK exported and signature checked; full job completion tracked separately.

Save audit: test_save_profiles reproduced sandbox loading career values before the fix (exit 1), then passed after restore switched to save_path(). Targeted career, sandbox integration and profile round-trip rerun all pass with no engine error diagnostics.

Recovered chatgpt-v35 commits through c97a877 and ran complete integrated suite: Python rules plus import and twelve GDScript scripts all PASS, logs /workspace/bharat-validation-integrated. Exact nearest lookup and viewport fit assertions pass. Build 64 at 8b4e768 is independently verified successful with all CI steps, signature schemes v1/v2/v3 and isolated candidate package. Its initial graphical import still logged Vulkan capability errors; next checkpoint disables GPU import compression and strengthens initial import diagnostic checks.

Traffic stress: 300 simulated seconds at 30 Hz, 1,794 active pose checks, no player/traffic overlap or invalid elevation, fixed 24-car pool and zero detailed traffic in Smooth. Invalid dt (NaN/infinity/negative/zero) leaves state unchanged. This is accelerated headless simulation, not real-time Android performance.

Build 66 failed the newly strict import error gate, exposing VK_KHR_surface capability probing. Official Godot 4.4.1 source traces this to LightmapGIEditorPlugin calling DisplayServer.can_create_rendering_device even under Compatibility. Local host has libvulkan but no ICD files. CPU compression alone is insufficient; next CI installs/selects Mesa's software Vulkan ICD. Tests are not weakened.
Signboard atlas rasterized and visually inspected (512x256, four readable original designs). Full headless suite with signs passed; actual shader render awaits new mandatory CI preview. /workspace/shop-signs.png is the atlas inspection, not a gameplay render.

Product-owner corrections use Godot 4.4.1. Targeted transmission test passes 2 → 1 → N → R and back, neutral no propulsion, motion interlock, 300 km/h limits, brake-to-reverse dwell, and reverse-to-forward through zero. Layout regression passes on 1280×720, 1440×720, 1600×720 and 1280×800 logical viewports for classic and mirrored NCR driving targets. Existing realism continues to exercise simultaneous steering and throttle. Streaming fixture passed eight alternating NCR relocations with a peak of nine resident Smooth chunks. Traffic recovery fixture verified the timeout, unchanged nearby queue, and disabled collider when recycling. Its initial use of a live audio driver left an unrelated dummy-mixer resource at shutdown. The traffic-only fixture now uses a minimal player node and passes cleanly. Full rerun logs are in /workspace/bharat-validation-corrections. Build 67 is the verified pre-correction graphical and APK baseline.

The full correction checkpoint at 011c3fd passed 17 checks in /workspace/bharat-validation-corrections, including the Python group. Build 68 run 49741000772 validates that checkpoint. The following road audit checkpoint regenerated the offline map with layer/tunnel metadata and passed Python rules and the streaming regression. The audit finds 376 strict interior centreline crossings, 375 between different explicit or inferred layers and one on the same layer. This test excludes endpoint crossings, collinear overlaps, surface widths, and clip seams.

Build 68 strict suite, packaging and APK verification steps passed. The standard Compatibility APK was uploaded as artifact 16972900735. Follow-up junction lane-marking cutbacks passed the complete Godot realism script against the regenerated NCR atlas. APK Build 68 precedes the layer metadata and lane-marking follow-ups.

Genuine Build 67 and 68 captures reviewed in /workspace/bharat-comparison. Before and after views use the same Gurugram and classic camera presets. Observed larger NCR steering wheel and pedals, plus classic pedals. Classic steering ring retained its old radius despite a larger hit target, and the NCR map attribution sat over the signal row. These visual findings are fixed in source and require another screenshot pass. Gurugram's tested location still has a similar skyline to Build 67. Four Python rule tests and realism passed on the regenerated map with improved road width and lane defaults. Physical Android remains untested.

Latest local desktop captures at /workspace/bharat-comparison/current show Cyber City's broad corridors and glass tower groups, New Colony's low-rise streets, and the Delhi view. Attribution has a separate backing and sits alongside the map. Godot exited 0 and /workspace/bharat-business-render.log contains no shader error. Compared with Build 67 and 68 captures, this demonstrates an additional business district viewpoint. It does not verify the full NCR architectural brief or handset performance.

NCR opacity follow-up passed four landscape touch regions and complete realism including independent wheel/accelerator/brake preference round-trip. Style resources are reused, with no measured frame-time improvement claimed.

Simple junction topology fixture verifies an orthogonal T-junction triangulates to one four-corner surface meeting the three trimmed approaches, and that a short approach retains fallback geometry. Godot realism and eight-location streaming regression pass with the production mesh code. The offline atlas contains 6,995 candidates under the same eligibility rules. Actual render inspection of this follow-up and broader intersection acceptance remain pending.

Actual joined-surface capture completed with exit 0 on Godot 4.4.1 Compatibility/llvmpipe. Inspected the surface meeting each of the three trimmed approaches at (8690.53, -4562.65). No script or shader error was reported in /workspace/bharat-junction-render.log. This verifies one rendered T-junction, not the set of all intersections.

Final integrated local run of the joined-junction checkpoint passed all 18 groups with Godot 4.4.1. Build 70 completed successfully. Build 71 was still running at the verification checkpoint.

Sprint II pilot: real Cyber City corridor traversal through swept vehicle movement, ascent/descent at under 10% slope, deck edge stop, directed route and elevated traffic assertions passed. The pinned engine captured and rendered both flyover views locally, with no shader or script errors. The source-width audit detects parallel partial overlap and avoids duplicate pair counting across cell boundaries. Full local suite logs are in /workspace/bharat-sprint2-grade. No physical Android testing.

Follow-up verifies 20 local validation groups in /workspace/bharat-sprint2-integrated, including opposed signal phases, red stopping/green release, regenerated road source and flyover coverage. Classic terrace work added afterwards passed the full scene test and graphical captures. The captured original City Auto has open sides and three configured wheels. Both Classic angles rendered in the previous and updated checkouts for reproducible comparison, without shader/script diagnostics. No handset benchmarks recorded.

## Physical Android checklist
- Use the Compatibility APK first on an arm64 Android handset. Record device, SoC, RAM, Android version, refresh rate, build, ambient conditions and preset. Install the extracted APK with the device installer or adb install BharatDrive.apk. Preserve any existing development save before changing installations. CI debug signing keys can differ by run and Android may reject an in-place upgrade.
- In airplane mode, cold launch, reopen after app backgrounding, and resume after an OS process kill. Check career, sandbox, NCR pose and volume/control profile independently. Repeat after saving on the flyover.
- On both a 16:9 landscape phone and a tall cutout phone in landscape, grade steering plus accelerator/brake multitouch, safe insets, manual G+/G− reach, opacity, pause and camera controls.
- Drive all four Sikandarpur ramps with live traffic in both cockpit and chase view. Use the smallest city car and the Metro Bus or Cargo Truck. Test the Cyber City, Mahipalpur Bypass and Masoodpur flyovers from both ends and drive the surface roads below them. Check vertical clearance, grade markings, vehicle and AI separation, and rerouting after missing a turn. Save underground and on a flyover, force-close, then restore without switching levels.
- On a quiet approach, test manual 2 → 1 → N → R and back, neutral coasting, reverse rejection while moving forward, and automatic braking through a stop into reverse. Use the accelerator to transition back through a stop. Repeat in the compact and bus on flat pavement and a graded road. Try bounded glancing impacts and check same-level recovery without sudden yaw or falling through the deck.
- Observe a full mapped red/green cycle with traffic enabled. Use two density presets. Check stop position, release and no intersection gridlock. Drive a Classic market and office route for comparison.
- After a 5-minute warmup, record a 20-minute Smooth run on the low-end device (Galaxy A03 3 GB proposed). Repeat Balanced/High on a capable device. Use the in-game benchmark at a dense NCR crossing, on the flyover, and while streaming repeatedly. Retain average FPS, p95 frame time, slow frames, and an Android Studio/Perfetto frame timeline if available. Sample adb shell dumpsys meminfo org.bharatdrive.candidate and adb shell dumpsys thermalservice at start/end; report RAM growth, visible pauses, throttling and battery state.
- Pass FPS targets only with measured sustained 30 FPS on the reference device and 60 FPS on the capable device. Record unsupported or unavailable devices separately.

The 20-group local follow-up suite passed in /workspace/bharat-sprint2-final. Independent NCR audio settings then passed lifecycle, saved-config and mute checks in targeted realism (/workspace/bharat-audio-realism.log). Verified Build 72 successful. Build 73 APK export/signature step succeeded for the preceding geometry/traffic/Classic checkpoint.

## Sprint III
Pinned Godot 4.4.1. Ground-to-ground drives traverse Cyber City, Mahipalpur Bypass and Masoodpur, with ascent, descent, graded approaches and a 10% profile slope limit. Cyber City retains elevated traffic, route and deck-edge coverage. Added reverse and manual-neutral lamp assertions, and independent NCR resize checks at four landscape viewport sizes. The Python carriageway tests include unnamed dual-road eligibility and an ambiguity guard. Live desktop NCR before/after renders used matching viewpoints on Build 74 and the development source, and Classic market and office renders exercised the new batched frontage. Images and exact commands are documented in PROGRESS.md. Physical Android testing remains pending.

All 20 groups passed on regenerated Sprint III data in /workspace/bharat-sprint3-final. The later vehicle-length traffic checkpoint passed mapped signals, deterministic recovery, 300-second Smooth stress (1,794 active pose checks), and all three flyover traversals. The first direct command used an unwritable XDG data directory. The writable-directory rerun passed.

Build 75 passed CI import, regression, graphical captures, both Android exports and apksigner. The local indexed-grade follow-up passed flyover and navigation tests plus 1,000 exact-match lookup comparisons. Head-on and oblique ramp impacts at 8 and 28 m/s both stop before the barrier and retain support. Metro Bus follow-up passed scene, 300-second traffic stress and the 36-case collision matrix. Real Compatibility gameplay renders include separated boarding doors and roof cap on the rendered Metro Bus. The new bus, queue spacing and grade-build speedup are ahead of Build 75.

The portal audit regression detects intersecting ground strips at entries and ignores elevated strips. The mapped Sikandarpur audit found four portals. One approach intersects an unnamed surface strip in the first 23.91 m. NCR control regression verifies signal and digital steering button order in both handedness settings and four landscape viewports.

Post-Build-75 Godot 4.4.1 integration passed all 20 groups in /workspace/bharat-sprint3-head, including the redesigned bus, touch corrections and tunnel-support fixture. Navigation and realism then passed again after removal of duplicate map route projection.

Sprint IV targeted flyover test traverses both Sikandarpur carriageways using the production driver and sampler. It checks all four ramps, ground and tunnel support at the same projected point, tunnel-level routing, underground AI pose and all three prior flyovers. Genuine desktop Compatibility captures show the portal and covered section. Physical Android acceptance remains pending.

All 20 groups passed during the Sprint IV integration. Log directory /workspace/bd4-full. After adding level-aware spawns, the targeted terrain, navigation, 300-second Smooth traffic and realism reruns passed. Streamed ceiling and retaining wall rays verified tunnel collision geometry. Classic lobby glazing passed the integrated scene test. Matched desktop captures are in /workspace/bd4-captures.

Build 76 run 50258445350 completed successfully. All CI regression and real-image gates passed. Compatibility 17209028073 and Vulkan 17209393651 passed apksigner and Android badging. Physical Android testing remains pending.

Source follow-up checks passed for tall-vehicle clearance, signal phases, the fixed traffic pool, streamed tunnel walls and ceilings, and a 17 m/s impact into a production tunnel wall. Visual suspension changes preserve flat and ramp collision tests. The uphill cockpit test verifies headlight pitch and visibility.

Sprint V updated road audit verifies that adjacent inferred pavement clips preserve source coordinates and remove the planar overlap on a synthetic two-lane fixture. Matched real views show the removed internal kerbs and corrected edge paint at Abdul Gaffar Khan Marg. The production map's nodes, edges and routable IDs match the baseline exactly. Existing verified Sikandarpur and prior flyover behaviour remains a regression gate.

Build 77 attempt was canceled after the test harness hit a roof helper signature mismatch. The corrected targeted realism check passed, including all four live portal test cases and exact map pinch focus. An initial save fixture used teleport to change position, which intentionally writes a new save. The passing test moves the body without replacing the saved file, then restores it.

Sprint VI adds a four-lane median regression, real GLB import and draw-budget checks, steering axle and wheel spin assertions, and live cockpit speed and mode checks. The targeted realism run passed all four Sikandarpur ramps with bus/truck traffic and save/reload, then all three original vehicle rigs. The first local headless import logged a Godot dummy-renderer thumbnail diagnostic for the new GLBs. GUI import produces the actual cached assets, then the strict headless suite runs on the cache. The CI workflow imports graphically before headless validation.

All 20 local Sprint VI integration groups passed, including strict cached import, the three rig/speed display checks, transmission, collision and streaming tests, and all four tunnel ramps. The source-only follow-up also passed scene and garage, road grade, four landscape touch layouts, three expanded cockpit configurations and the mixed-width T-junction regression. No physical Android testing took place.

The targeted follow-up passed flyover/underpass, streaming, scene, realism and touch validation. Regression checks prove the Balanced tunnel pool illuminates in daylight, Smooth uses no dynamic tunnel lights, and eligible mixed-width junctions retain their narrow approach cross-sections.

Build 79's Compatibility APK passed metadata and v1/v2/v3 signature validation. Build 79 and 78 Vulkan logs show signed packages followed by badging failure on the Godot 4.4.1 binary manifest feature types. The follow-up tests the two-feature manifest normalization. CI will now withhold the Vulkan artifact unless both signature and package metadata checks complete successfully.

The Nelson Mandela follow-up passed production streaming, the narrow mixed-width junction fixture, and a same-direction branch fixture that rejects opposing-carriageway and exterior-edge matches. Matched desktop renders show the inferred kerbs and solid paint removed from the shared pavement. Routing and collisions were unchanged by this cosmetic correction.

Targeted recovery validation checked matching surface and underground road spawns at both covered Sikandarpur carriageways. No unrelated road level was substituted. Flyover, Realism and Navigation suites passed.

Build 80 Actions run 50317001389 finished successfully. Real desktop screenshot, strict regression, Android badging and v1/v2/v3 apksigner steps passed for both APKs. Build 79 Vulkan's manifest defect is corrected. The latest source checkpoint adds targeted-tested Nelson merge styling and road-level reset. No handset test was executed.

## Sprint VII

Build 81 (2ba220f) passed all 20 Godot 4.4.1 local validation groups. GitHub Actions run 50340034796 passed all steps, including the build, render and both APK metadata and v1/v2/v3 signature gates. The latest road/architecture follow-up adds a reviewed directional-alias unit case, original architecture import budgets, rotated vehicle clearance and turning-speed checks, and route elevation/zoom tests. The local review uses matched 1280×720 Compatibility screenshots in /workspace/bd7/{before,after}. The final groups and run are recorded in PROGRESS.md. Physical Android acceptance remains pending.

## Special Gurugram sprint

Godot 4.4.1 automated checks cover all six Unlimited presets, the Classic boulevard displacement and save/reload, 100–500 km/h swept impacts, graded corner/braking, new district geometry, bus-safe featured location starts and 12 directed routes. Matched Compatibility software-rendered screenshots include day street, cockpit, chase, overview and night for each location, plus two Apex exterior angles. Capture prerequisites and remaining Android testing are recorded in PROGRESS.md.

The 22-group full local regression passed for the Build 84 source. The station and Swiftback follow-up adds a geometry check against the mapped Cyber City rail, an independent speed-telemetry check and the real NCR expressway gate. The separate Linux Smooth expressway test reached 500.002 km/h and drove 1,451.2 m without a collision or entering an unloaded chunk; traffic was disabled in this controlled run. Controlled obstacle sweeps cover 100, 200, 300, 400 and 500 km/h. Run the handset checklist with traffic on as a separate validation.

The featured menu was rendered at 1280×720 and 1600×720 desktop landscape sizes. Its exact Cyber City search shows one featured locality plus distinct mapped flyover results. A separate Linux expressway run enabled Smooth traffic and reached 500.002 km/h with 4,627 traffic poses observed. Actual handset input, frame pacing, thermal state and sustained road streaming remain pending.

For the high-speed handset gate, start with Compatibility, set Unlimited Free Drive, choose 500 km/h and enable high-speed assist. On a clear in-game expressway stretch, record the optional report and compare peak measured speed, HUD speed, stream-limit seconds and chunk timing. Repeat with traffic enabled and with Realistic selected, then return to the ordinary four-location and 20-minute device checks above.

Additional Linux checks on the final driving code exercised the opposite expressway carriageway with live traffic, where a swept impact near 500 km/h stopped the car on its resident surface chunk. A 20 Hz collision-step stress variant also stopped at all five tested speeds. One initial ad hoc invocation reported an audio resource remaining at process exit. The verbose rerun and the official 22-group suite completed without it.

Build 86, source dda1309, passed all 22 regression groups and GitHub Actions run 50477542255. Automated signed Compatibility and Vulkan packaging, the headless expressway check, and the separate genuine 500 km/h renderer capture passed. Android installation and physical-device performance are awaiting handset access.

## v0.37 utility fleet

`test_v37_utility_fleet.gd` checks both imported body meshes, Smooth and Balanced budgets, catalogue collider dimensions, animated wheel spin and steering, dashboard steering, the 500 km/h readout, working headlights and stop lamps, realistic speed caps, automatic reverse and the full manual gear sequence. The targeted test passed with Godot 4.4.1. Compatibility desktop renders confirm readable digital speed, RPM and gear during both day and night. Replay `tools/preview_v37_utility_fleet.gd` for the eight camera and lighting combinations.

## v0.38 directed junction queues

`scripts/test_v38_junction_flow.gd` exercised one mapped signal and one mapped merge, each for 300 seeded simulated seconds at 30 Hz. The signal cleared 63 vehicles with 28 successful stop-and-release events. The merge cleared 114 vehicles with 53 stop-and-release events. Each approach recorded over five queue releases. The replay reported no collider overlap or starvation over 44 seconds. The existing signal, traffic recovery, 300-second Smooth traffic, featured route and flyover tests also passed. Desktop Compatibility captures using `tools/preview_v38_junction_flow.gd` show a bus clearing the merge while the following queue waits. Road topology, traffic signal timing and terrain are unchanged.

## v0.39 performance regression

`test_v39_performance_budgets.gd` verifies the Smooth Crown SUV triangle cap and animated front wheels, restoration of the detailed Balanced SUV, two quality changes without retained traffic rigs, bounded lane offsets with map-tile invalidation, and the telemetry median/stall math. The targeted regression and actual matched Compatibility render passed locally. Use the matched handset procedure in PERFORMANCE_REPORT.md before marking the version accepted.

## v0.40 five-location source audit

The offline BBBike NCR extract supplies DLF Cyber City locality node 2727388994, Sector 4 suburb node 2733423622, New Colony suburb node 2733423630 and Malviya Nagar Gate 1 node 5586450405. The existing Sector 7 starting landmark follows the mapped Extension Road ways 1426812084 and 1426812085. The mapped Sector 7 residential area is roughly 770 m east of that road, so the area centroid from way 35344475 now has its own searchable destination. The metro alias uses Gate 1 independent of record order. The New Colony fallback now uses the audited suburb coordinates. Regenerating the extract preserved all 107,575 nodes, 117,233 edges and 104,444 routable IDs.

`test_v40_geographic_routes.gd` verifies ten directed routes, one missed-turn replan and one forward first-edge join at each of five destinations. Each route matches every directed graph edge. Its grade scenario detects the wrong road level even at the same map position. The desktop Compatibility render shows the new searchable Sector 7 Centre and a 1.1 km route from the existing extension-road departure. The v0.39 handset benchmark remains separate.

## v0.41 NCR jobs

`test_v41_ncr_jobs.gd` presses the actual menu buttons and exercises the existing NCR game scene, route and ConfigFile save. It checks stationary pickup, correct road level, deadline and cargo-damage failures, restart, both successful drop-offs, single counting, and cold reloading of both a completed and an in-progress trip. The cargo test supplies impact values at the normal driver-to-job boundary. The existing swept collision and navigation tests cover the underlying movement systems separately. The desktop renderer captured the pause menu baseline, the jobs panel and both active trip HUDs.

## v0.42 garage styles

`test_v42_garage_styles.gd` uses the actual garage buttons, verifies the changed material and number plates in the 3D viewport before applying, checks that the driving vehicle and colliders keep their expected dimensions, verifies separate saved choices for two vehicles, and clears each cosmetic independently through the normal controls. It reopens the NCR scene after saving both variants and after reverting. `tools/preview_v42_garage.gd` reproduces factory, ivory/matte and charcoal/gloss showroom renders.

## v0.43 weather

`test_v43_monsoon.gd` starts the shower from the actual settings UI at midday and at night in Smooth, Balanced and High. It checks buildup, hold, gradual fade and exact baseline restoration. Existing streaming residency, high-speed distance safeguards and live light counts are checked before and during the shower. Replay `tools/preview_v43_monsoon.gd` for the matched dry and monsoon comparisons.

## v0.44 handling and collision matrix

The Executive Sedan's 60 km/h dry braking distance moved from 7.578 m to 18.257 m. Wet asphalt at the production 0.78 grip level yielded 23.445 m. The full-input sedan yaw measurement at 120 km/h went from 7.230° to 3.000° in the tested 60 Hz and 30 Hz integration steps. `test_v44_handling.gd` passed 42 impacts across a compact car, the Executive Sedan and a bus. It covers dry level pavement, wet inclined pavement and seven speeds spanning the existing low-speed wall, high-speed wall and 500 km/h matrices. The manual, automatic, invalid-delta and Unlimited high-speed groups also passed. `tools/preview_v44_braking.gd` captured the measured dry stop on the mapped expressway with a debug marker at brake application.

## v0.45 map expansion

`test_v45_pataudi_expansion.gd` requires at least 2,000 metres of new connected roads inside the selected source polygon, validates the location and both directed paths, and streams along both routes at the existing Smooth budget with high-speed forward prefetch. It exercises departure clearance and driving for a full-length bus. The prior atlas nodes and edges were independently compared against matching prefixes of the regenerated atlas. `tools/preview_v45_pataudi.gd` captures the actual offline search panel, route and road.

## v0.46 interface

`scripts/test_v46_interface.gd` selects a real Malviya Nagar route, recenters a panned map, changes the graphics preset, and resets altered touch controls through the settings buttons at 1280×720 and 1600×720. It verifies visible button bounds, touch rectangles and saved defaults. `tools/preview_v46_interface.gd` renders the actual interface at both sizes.

## v0.47 progression and save reliability

`scripts/test_v47_progression.gd` uses the real NCR scene to earn rewards, reload a profile saved before progression existed, preserve an independently stored vehicle style, leave a truncated `.pending` file, and recover the last committed profile. The next ordinary save safely replaces its staging file. Existing Classic career, sandbox and NCR job regressions remain in the integration suite.

## v0.48 traffic

The production NCR traffic scheduler ran 1,200 simulated seconds with each of six stops across the four featured Gurugram districts, Delhi and the expressway. The six-car and twenty-car runs peaked at their caps with no invalid or overlapping sampled poses. During declining demand 30 and 201 nearby poses respectively remained in the pool. The repeated six-car roster hash was 864644474. The legacy scene checks used the normal Classic career and NCR profile reads. Replay `tools/preview_v48_traffic_schedule.gd` for actual overnight, commute and settings renders.

## v0.49 release verification

`scripts/test_v49_release_safety.gd` fails on the previous fixed-radius spawn clearance and passes on the swept-body clearance. It checks the overlapping bus and truck at 8.51 m, a clear gap and a vehicle six metres above the road. Release CI additionally requires both Android manifests to expose the ARM64 build without Internet permission, and runs the mapped 500 km/h route with live traffic.

## v0.50 profile migration and handset acceptance

The offline profile transfer script is tested with a local shell executing the actual staging and rollback commands. The four host cases cover a three-file migration, preservation of unrelated saves, invalid archive rejection, a failed second-file commit and protection against overwriting a previous backup. Godot tests cover actual legacy profile interpretation and ignoring a truncated pending save. A physical Android transfer remains part of the device checklist.

### Two-device checklist

Run the same Compatibility build on a low-end reference phone and a capable phone. On the capable phone also install and repeat with the Vulkan Mobile APK. Download the GitHub artifact ZIP, extract the contained `BharatDrive.apk` or `BharatDrive-Mobile.apk` and install it on the matching ARM64 handset. The two renderer packages install separately.

1. Save an existing Classic career and NCR drive. Exit the old app, connect USB debugging and back up its exact package ID. For example, use `python3 tools/android_profile.py --package org.bharatdrive.development.v45 backup prior-profile.zip`. Exit the candidate app before restoring. For Compatibility use `python3 tools/android_profile.py --package org.bharatdrive.development.v50 restore prior-profile.zip --previous candidate-before-import.zip`. Use `org.bharatdrive.development.v50.mobile` for the Vulkan package and a different backup name. These commands use the debuggable candidate APKs and a local ADB connection. They do not synchronise files through a network.
2. Cold-launch in airplane mode after process stop. Confirm Classic and NCR, previous position, control sizes and opacity, both mission counts, earned cosmetics and driving settings. Test cancellation and restart of a passenger or cargo job and another quit/reload.
3. Check 16:9 or wide landscape touch as applicable, including cutouts. Hold steering and throttle together, then brake, mirror the controls, use manual G−/G+ through reverse and neutral, and verify automatic reverse braking and forward recovery.
4. Drive to the four featured Gurugram locations, Malviya Nagar and Pataudi Road West. Recenter and pinch the map, miss a GPS turn deliberately, drive across a flyover and through Sikandarpur in both directions. Check level-aware recovery after impact.
5. Start a monsoon shower, enable scheduled traffic and observe density change without a nearby respawn. Disable the schedule, restart and confirm the previous traffic setting.
6. Verify successive Unlimited limits through 500 km/h on a clear route, test high-speed braking and check the speed safeguard at an unloaded chunk boundary. Observe Smooth's resident-plus-pending cap.
7. For each of the two reference devices repeat the matched twenty-minute protocol in PERFORMANCE_REPORT.md against the verified v0.39 baseline. Record median FPS, median and p95 frame time, memory before and after, thermal state, visible stalls and any OS throttling. Keep the reports alongside the exact APK build IDs.


### Exact v0.50 Build 105

CI passed 36/36 strict groups, including atlas import, new traffic schedule replay, legacy save recovery and the offline profile transfer tests. Required 16:9 and 20:9, progression and scheduled-traffic renders passed. Both signatures and the package metadata were checked against the same commit.

| APK | SHA-256 |
| --- | --- |
| Compatibility | `e4c4ff817403670007b5d36e4849c57c8db41a01d01b599b58bf7c3a517d8f71` |
| Vulkan Mobile | `e2d5455aeaf644230af48111e281f25d334b4875d68fa7c54ccdec9f114c5000` |

[CI logs and provenance](https://github.com/anantgarg18/bharat-drive/actions/runs/51652913479/artifacts/17796560436)

## Post-candidate parking and facade indexing

The parking integration test routes from Cyber City, drives the City Compact from the mapped road into the bay and completes the stopped hold with zero collisions at approximately (-2419.59, -761.56). It rejects elevated, moving, crosswise and outside poses and restores completed counts from the normal NCR profile path. The passive outline uses one paint batch and has no collision. The feature remains on `development-v51`.

`test_v51_frontage_grid.gd` compares the new index against all roads in original order at 1,293 mapped buildings, including negative atlas coordinates and both NCR districts. The production storefront and modular facade transforms match exactly.
