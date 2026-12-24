# Development plan and version roadmap

The v0.35 functional scope is frozen at verified Build 86. RC work is limited to release gates and reproducible blockers described in [RELEASE_ACCEPTANCE.md](RELEASE_ACCEPTANCE.md). Tag the validated RC commit, preserve links to its signed Android artifacts and branch `development-v36` from the validated checkpoint. Handset acceptance is required for stable approval and can proceed independently of development.

## Version policy

Lock the acceptance set below before implementing each version. Changing it requires an explicitly documented change in scope. Put newly discovered non-blocking improvements in their assigned future milestone. Keep offline operation and existing save compatibility. Changes must pass the existing strict Godot suite. At integration checkpoints verify package/version metadata and v1/v2/v3 signatures for both Android variants. Scope-dependent desktop evidence counts as desktop evidence. Device performance and stable release approval require the corresponding physical checks and owner approval. Additional expenditure stays at ₹0.

| Version | Focus | Finite acceptance criteria |
| --- | --- | --- |
| v0.35 | Frozen release candidate | Pass the five gates in RELEASE_ACCEPTANCE.md, with the two handset gates explicitly pending for the RC. Preserve the existing APKs and the tagged candidate. |
| v0.36 | Major graphics and architecture | Add visibly distinct original streetscape assets on one NCR route and one Classic route. Capture the same two approaches before and after. In Smooth, the added optional meshes contribute zero draw calls. On Balanced, each route adds at most six material passes per streamed tile, with no new road or navigation blockage. |
| v0.37 | Premium vehicles and interiors | Upgrade City Auto and Ridge Pickup. Both retain automatic/manual controls and wheel motion, and gain readable dedicated cockpits in day and night views. Each new Smooth body has at most 1,800 triangles and six material surfaces, excluding intentionally separate animated wheels. Publish matched renders and separate whole-vehicle counts. |
| v0.38 | Advanced traffic intelligence | Improve yielding and queue release at one signalised junction and one merge. Both complete a repeatable five-minute seeded scenario without vehicle overlap, plus 20 successful queue releases per junction. |
| v0.39 | Android performance optimisation | Record matched 20-minute runs on a low-end and capable handset. Smooth holds median 30 FPS on the selected low-end device without sustained stalls. Improve p95 frame time by at least 10% on one fixed route while keeping the second device within 5% of its baseline. |
| v0.40 | Navigation and geographical accuracy | Audit five high-priority map locations against source data. Correct confirmed discrepancies and pass ten directed routes plus one off-route replan per location. |
| v0.41 | Missions and gameplay | Add two distinct offline mission types with starting, completing, failing, restarting and saving covered by end-to-end tests. |
| v0.42 | Garage and customisation | Add two previewable cosmetic categories to the garage. Apply and revert each, and verify choices persist per vehicle after a restart. |
| v0.43 | Weather and environmental realism | Add one monsoon shower scenario with repeatable transitions in and out. Capture night and daylight. Smooth adds zero real-time lights and all presets retain the existing road loading limits. |
| v0.44 | Advanced driving physics | For the standard road sedan, bring dry stops from 60 km/h into a 16–28 m range and limit single-step yaw to 3° at 120 km/h. Pass the matrix for three vehicles, two surfaces and all existing collision speeds. |
| v0.45 | Map expansion | Add one connected area with at least 2 km of drivable roads. Verify routes in and out and keep Smooth within its existing 12-chunk prefetch budget. |
| v0.46 | Premium interface | Improve route selection and driving settings. Verify destination selection, map recenter, preset change and control reset at 16:9 and 20:9 with no clipped or inaccessible controls. |
| v0.47 | Offline progression | Make two progression milestones unlock rewards entirely offline. Verify restart persistence, legacy save migration and recovery from one interrupted save. |
| v0.48 | Advanced simulation | Add opt-in time-of-day traffic demand with three scheduled density periods. Verify all transitions in a 20-minute accelerated-clock run without exceeding the active traffic cap. Load and drive an existing career save with the option off. |
| v0.49 | Comprehensive quality assurance | Pass the full automated and Android installation matrices on two devices. Complete regression triage with zero reproducible release blockers and record all accepted limitations. |
| v0.50 | Consolidated major release | Produce and verify both signed release candidates from one tagged checkpoint, lock the offline save migration and run one end-to-end acceptance pass on each reference device. Seek explicit approval for stable publication. |

### Device-dependent v0.39 gate

The v0.39 engineering checkpoint and telemetry instructions are in PERFORMANCE_REPORT.md. Keep its original handset acceptance criteria unchanged. Independent v0.40 navigation work can start from the validated v0.39 development checkpoint while the matched physical runs are pending.

### Engineering handoff after v0.50

The finite engineering scope through v0.50 is preserved in `v0.50-rc.1` at `c3b4cf6`. Build 105 passed both signed Android exports and the consolidated regression suite. The v0.39 matched physical performance gate and the v0.49/v0.50 two-handset installation and gameplay gates stay open. Treat any later improvements as development work on `development-v51`, with their own test evidence and downloadable development packages.

Earlier signed engineering checkpoints created in this sprint are `v0.45-rc.1` (Build 98), `v0.46-rc.1` (99), `v0.47-rc.1` (101), `v0.48-rc.1` (106) and `v0.49-rc.1` (107). See the branch histories and release acceptance records for exact links.
