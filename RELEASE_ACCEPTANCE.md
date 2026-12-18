# v0.35 release acceptance

Sprint IV checkpoints are development builds. ₹0 additional expenditure. Stable releases and production remain intact.

| Area | Current evidence | Next acceptance check |
| --- | --- | --- |
| Sikandarpur and existing flyovers | Both tunnel directions and three flyovers implemented. Headless driving, support, routing and traffic tests pass. The portal and covered road rendered on desktop. | Drive all four portal ramps with traffic on an Android phone. Repeat with the bus and the least powerful car. Check high and cockpit cameras and save/reload underground. |
| Road geometry | Reviewed the four portal footprints. The north descent starts past the surface overlap, and the southern ramps use clear approaches. Other surface strip conflicts remain. | Review remaining finite-width pairs against joined rendered geometry. Extend grade separation only after checking the full deck or excavation width. |
| Driving and input | Existing manual, automatic, direction change, coast, collision, multitouch and responsive layout regressions pass. | Test real multi-finger input, cutouts and rotations on at least two landscape phones. Record impact and downhill braking behaviour. |
| Districts and fleet | NCR upper-storey variation and Classic market and office forms implemented and desktop-rendered. Original Metro Bus and cargo truck use batched exteriors. | Complete broader district, fleet, cockpit and asset provenance review. Test reported visual changes in real Android gameplay. |
| Traffic and navigation | Tunnel-aware heading and routing, level-separated traffic, signal and avoidance regressions pass. Later source adds level-aware spawning and optional diagnostics. | Play through junctions, self-recovery and GPS recalculations in live traffic. Add signal and overtaking cases where channels support them. |
| Profiles and saving | Automated independent profile, fallback and lifecycle coverage passes. | Install and run in airplane mode. Save, close and resume in the tunnel, on a flyover and in each game mode. |
| Android export | Build 75 has signed Compatibility and Vulkan artifacts. Build 76 is the Sprint IV integration. Check its recorded result in PROGRESS.md. | Confirm the exact exported APKs install and run. |
| Performance | Smooth preset budgets passed in simulation. Linux level-query timing is recorded in PERFORMANCE_REPORT.md. | Record p95 frame time, thermal throttling, memory and FPS over 20-minute runs on low-end and mid-range devices. |
| Hardware and release | Physical-device verification pending. v0.35 acceptance remains open. | Complete TEST_REPORT.md handset checks. Keep the production branch and stable releases untouched. |
