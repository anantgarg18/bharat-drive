# v0.35 release acceptance

The listed checkpoints are development builds. ₹0 additional expenditure. Stable releases and production remain intact.

| Area | Current evidence | Next acceptance check |
| --- | --- | --- |
| Sikandarpur and existing flyovers | Both tunnel directions and three flyovers implemented. Headless driving, support, routing and traffic tests pass. The portal and covered road rendered on desktop. | Drive all four portal ramps with traffic on an Android phone. Repeat with the bus and the least powerful car. Check high and cockpit cameras and save/reload underground. |
| Road geometry | Reviewed the four portal footprints. The north descent starts past the surface overlap, and the southern ramps use clear approaches. Nagpal opposing strips preserve four tagged lanes each and no longer overlap at the audited pair. The Nelson Mandela merge follow-up removes interior kerbs and solid edge paint. Nelson kerb and paint tapers and the reviewed Pataudi opposing-road surfaces are corrected. Remaining high-area candidates require rendered review. | Review remaining finite-width pairs against joined rendered geometry. Extend grade separation only after checking the full deck or excavation width. |
| Driving and input | Existing manual, automatic, direction change, coast, collision, multitouch and responsive layout regressions pass. | Test real multi-finger input, cutouts and rotations on at least two landscape phones. Record impact and downhill braking behaviour. |
| Districts and fleet | NCR upper-storey variation and Classic market and office forms implemented and desktop-rendered. Original Metro Bus and cargo truck use batched exteriors. Seven original Blender bodies and eight right-hand cockpits have automated and rendered evidence. Delhi and Gurugram original entrances and Classic canopies have matched Compatibility renders. | Complete broader district, fleet, cockpit and asset provenance review. Test reported visual changes in real Android gameplay. |
| Traffic and navigation | Tunnel-aware heading and routing, level-separated traffic, signal and avoidance regressions pass. Level-aware spawning, moving traffic headway, anchored pinch and map pins passed automated checks. | Check planned corner braking and coloured grade guidance in live traffic. Play through junctions, self-recovery and GPS recalculations. Add signal and overtaking cases where channels support them. |
| Profiles and saving | Automated independent profile, fallback and lifecycle coverage passes. | Install and run in airplane mode. Save, close and resume in the tunnel, on a flyover and in each game mode. |
| Android export | Build 86 passed CI, package metadata and v1/v2/v3 signature verification on both Android variants. Use the exact verified artifacts for handset checks. | Confirm the exact exported APKs install and run. |
| Performance | Smooth preset budgets passed in simulation. Linux level-query and 15% map projection improvement are recorded in PERFORMANCE_REPORT.md. The Smooth sedan geometry count and oriented collision CPU measurement are recorded. Both handset presets are pending. | Record p95 frame time, thermal throttling, memory and FPS over 20-minute runs on low-end and mid-range devices. |
| Hardware and release | Physical-device verification pending. v0.35 acceptance remains open. | Complete TEST_REPORT.md handset checks. Keep the production branch and stable releases untouched. |

## Special sprint acceptance

| Requirement | Evidence | Remaining |
| --- | --- | --- |
| Four connected Gurugram locations | Offline OSM anchors, four suitable surface starts, 12 directed routes and matched desktop gameplay captures | Drive all routes on Android and improve landmark-specific detail and coverage |
| Premium vehicles | Original Smooth Apex and Swiftback meshes, eight right-hand cockpits, analogue and digital speed, RPM and gear readouts | Broader fleet redesign and device render assessment |
| Unlimited Free Drive | Classic 500.001 km/h and mapped NCR 500.002 km/h from displacement, with six limits, grade and obstacle tests, manual gear ratios and live traffic | Measure actual Android high-speed streaming, long-distance braking and thermal behaviour |
