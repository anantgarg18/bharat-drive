# Current known issues
- v0.35 acceptance is not met. No physical Android FPS/thermal/memory or installation test.
- Flat ROAD_Y lock cannot support elevated drivable roads, slopes or underpasses.
- OSM routing respects simple direction tags but not complex turn restrictions; geometry is approximate and not a real-world navigation guide.
- Full per-file asset provenance/trademark audit remains outstanding; retain existing attribution.
- Build 64 succeeds but its graphical editor import logs Vulkan capability errors. CPU import compression is being tested to remove them; do not suppress diagnostics.
- New nearest-node index and route-fit work recovered from chatgpt-v35 requires integrated validation/build.

Resolved in verified Build 64: missing local assets, wrong engine version, reproduced audio resource leaks, missing-atlas false test pass, sandbox loading career profile, explicit two-way direction override. Automated results do not cover every device or collision geometry.
