# Progress
Current milestone: baseline validation and stability; v0.35 NOT complete.
Branch: autonomous-v35, based on ad37a2c7807a8de0cff4ef5a7d83814b434c07b2.
Last verified upstream build: GitHub Actions 49278979369, Build 61, success on v0.27 baseline. No mission APK built.
Completed: cloned latest development branch; inspected workflows, driver, test inventory, project settings and asset declarations; implemented partial playback cleanup and invalid vehicle time-step handling; added strict offline runner.
Tests: see TEST_REPORT.md and /workspace/bharat-validation. Last upstream verified commit above; mission checkpoint is the commit containing this document (resolve git log -1).
Outstanding: pinned-engine validation, complete generated assets, collision matrix, navigation/traffic audits, visual review, performance measurement, Android export and device testing. Release/tag inventory still needs provider inspection (clone has no tags).
Known defects/limitations: see KNOWN_ISSUES.md. All Android performance and release readiness claims unverified.
Next action: obtain Godot 4.4.1 using existing workflow download URL; generate map and visual assets via existing tools with authorized network access; run python3 tools/validate.py --godot /path/to/godot --logs /workspace/bharat-validation. Diagnose remaining failures without weakening tests. Continue DEVELOPMENT_PLAN.md. Do not merge main.

Checkpoint 7775538 pushed to origin/autonomous-v35. Final suite retains scene/smoke leaks; prioritize this before feature expansion. Workflow branch filter excludes autonomous-v35; no new Actions build triggered.

## Resumed checkpoint — 2026-12-14
Godot 4.4.1 installed at /workspace/godot-4.4.1/Godot_v4.4.1-stable_linux.x86_64. Fetched origin; 4e69411 remained latest. Generated map via BBBike PBF after Overpass failure: 107575 nodes, 117233 edges, 111036 buildings. Acquired 32 visual assets and decoded compressed geometry using existing CI dependencies. Strict full regression passed before adding repeated audio lifecycle coverage; final suite in /workspace/bharat-validation-checkpoint.
Audio diagnosis: stopping after child removal leaves pending playback; stop while attached, allow mixer processing, then free. Added explicit transition/close handling and repeated lifecycle test. Engine loop uses non-spatial playback; horn remains spatial. Missing WAV node now owned even on load failure. Atlas absence now fails its test.
Graphical preview captured both original and NCR scenes on Mesa llvmpipe. Reviewed drive-preview.png and atlas-graphics-day.png; no Android FPS inference. Headless initial glTF import reports dummy-renderer null texture diagnostics; CI initial import now uses its existing xvfb software display, followed by strict headless tests. Incremental local import passes. Fresh CI import still must verify this change.
Branch enabled for CI with uniquely named APK artifacts. Next: verify workflow result and download APK; if failure inspect exact job log. Then expand collision/navigation tests and fix findings. v0.35 remains incomplete.

Expanded checkpoint: all 13 local checks pass with Godot 4.4.1. Implemented directed-road rule correction, finite navigation input validation, 36 collision cases, Smooth budgets, readable FPS and duplicate transition protection. Updated map regenerated successfully. Draft PR https://github.com/anantgarg18/bharat-drive/pull/1 targets streetscape-v27. Build 62 (9484c8c) standard APK export/signature step succeeded; artifact 16752720711. New checkpoint introduces separate org.bharatdrive.candidate Android package and dev version suffix; verify its next workflow before recommending installation. Source release version remains v0.27 baseline; v0.35 not complete.

Build 62 completed successfully (run 49288572624; commit 9484c8c). Build 63 (run 49289584526; commit ab9ef6f) validates navigation/collision/UI updates and separate development app packaging. Further audit reproduced and fixed sandbox restore reading the career file. Targeted career/sandbox/save-profile checks pass. Next build must include this fix; preserve older artifacts.

## ChatGPT takeover checkpoint
Branch chatgpt-v35 is based on autonomous-v35 commit 8b4e7684cb303ec670db469e4905f6f59c82e766 (newer than 4e69411). Provider confirmed Builds 62 and 63 succeeded; Build 64 tests the latest sandbox save isolation fix. Added exact spatial nearest-road indexing with bounded exhaustive fallback, traffic spawn integration, aspect-ratio-correct route fit, nonfinite zoom/route guards, route revision redraw tracking and test assertions. Candidate packaging retained. New CI must pass before the checkpoint is installable; physical-device measurements and v0.35 acceptance remain outstanding. No paid assets or production merge.
