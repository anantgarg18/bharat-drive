# Development plan and version roadmap

The v0.35 functional scope is frozen at verified Build 86. RC work is limited to release gates and reproducible blockers described in [RELEASE_ACCEPTANCE.md](RELEASE_ACCEPTANCE.md). Tag the validated RC commit, preserve links to its signed Android artifacts and branch `development-v36` from the validated checkpoint. Handset acceptance is required for stable approval and can proceed independently of development.

## Version policy

Lock the acceptance set below before implementing each version. Changing it requires an explicitly documented change in scope. Put newly discovered non-blocking improvements in their assigned future milestone. Keep offline operation and existing save compatibility. Changes must pass the existing strict Godot suite. At integration checkpoints verify package/version metadata and v1/v2/v3 signatures for both Android variants. Scope-dependent desktop evidence counts as desktop evidence. Device performance and stable release approval require the corresponding physical checks and owner approval. Additional expenditure stays at ₹0.

| Version | Focus | Finite acceptance criteria |
| --- | --- | --- |
| v0.35 | Frozen release candidate | Pass the five gates in RELEASE_ACCEPTANCE.md, with the two handset gates explicitly pending for the RC. Preserve the existing APKs and the tagged candidate. |
| v0.36 | Major graphics and architecture | Add visibly distinct original streetscape assets on one NCR route and one Classic route. Capture the same two approaches before and after. In Smooth, the added optional meshes contribute zero draw calls. On Balanced, each route adds at most six material passes per streamed tile, with no new road or navigation blockage. |
| v0.37 | Premium vehicles and interiors | Upgrade two vehicles from different classes. Each retains working automatic/manual controls, wheel motion and a readable cockpit through day and night. Publish matched renders and mesh counts within a budget recorded before modelling. |
| v0.38 | Advanced traffic intelligence | Improve yielding and queue release at one signalised junction and one merge. Both complete a repeatable five-minute seeded scenario without vehicle overlap, plus 20 successful queue releases per junction. |
| v0.39 | Android performance optimisation | Record matched 20-minute runs on a low-end and capable handset. Smooth holds median 30 FPS on the selected low-end device without sustained stalls. Improve p95 frame time by at least 10% on one fixed route, with no material regression on the second device. |
| v0.40 | Navigation and geographical accuracy | Audit five high-priority map locations against source data. Correct confirmed discrepancies and pass ten directed routes plus one off-route replan per location. |
| v0.41 | Missions and gameplay | Add two distinct offline mission types with starting, completing, failing, restarting and saving covered by end-to-end tests. |
| v0.42 | Garage and customisation | Add two previewable cosmetic categories to the garage. Apply and revert each, and verify choices persist per vehicle after a restart. |
| v0.43 | Weather and environmental realism | Add one bounded weather scenario with a repeatable transition into and out of it. Capture both night and daylight and verify road loading and graphics presets throughout. |
| v0.44 | Advanced driving physics | Improve one braking and one cornering characteristic against fixed measures. Complete a matrix of three vehicles, two surfaces and all current collision speeds without regressing level recovery. |
| v0.45 | Map expansion | Add one connected area with at least 2 km of drivable roads. Verify routes in and out and keep Smooth within its existing 12-chunk prefetch budget. |
| v0.46 | Premium interface | Improve the map and driving settings flows. Verify four common actions on two landscape aspect ratios with no clipped or inaccessible controls. |
| v0.47 | Offline progression | Make two progression milestones unlock rewards entirely offline. Verify restart persistence, legacy save migration and recovery from one interrupted save. |
| v0.48 | Advanced simulation | Add one opt-in simulation system with documented behaviour, a repeatable 20-minute run and a compatibility check with an existing career save. |
| v0.49 | Comprehensive quality assurance | Pass the full automated and Android installation matrices on two devices. Complete regression triage with zero reproducible release blockers and record all accepted limitations. |
| v0.50 | Consolidated major release | Produce and verify both signed release candidates from one tagged checkpoint, lock the offline save migration and run one end-to-end acceptance pass on each reference device. Seek explicit approval for stable publication. |
