# Known issues
- Full realism test needs generated assets/atlas.json and downloaded licensed visual assets; absent locally.
- Local Godot 4.7.2 differs from CI 4.4.1; compatibility must be checked.
- Editor import reports socket creation failures in sandbox.
- Flat ROAD_Y lock cannot support elevated roads, slopes or underpasses.
- No physical Android testing or measured device FPS.
- Existing external asset URLs and attribution require audit before release.

- Audio playback resource leakage remains intermittent in scene/smoke after explicit cleanup; investigate under pinned 4.4.1 and default headless audio driver.

## Updated status
Missing assets and engine mismatch resolved locally. Audio scene/sandbox/smoke failures resolved in pinned-engine regression using explicit attached-node shutdown; verify repeated lifecycle and CI before claiming broader completion. Fresh headless glTF import has Godot dummy texture errors; use graphical import then headless regression. No Android device available. Current source still not v0.35.
