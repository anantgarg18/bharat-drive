# Bharat Drive — Android prototype 0.1.0
Offline Delhi-inspired 3D driving prototype. Fictional circular 1 km radius map, arm64 Android, landscape, 30 FPS target (optional 60). One generic car, simple traffic, touch controls, chase and first-person cameras, minimap, local autosave. Placeholder geometry and generated 1024x1024 textures; not photorealistic, not a 1:1 Delhi recreation.

## Build
Open Actions > Build Android prototype > Run workflow (or use the run triggered by pushing main). Standard GitHub-hosted runners on public repos are free. Download BharatDrive-Android from the successful run's Artifacts, extract and install BharatDrive.apk. Debug key is temporary, so future builds may require uninstalling the previous APK, deleting local saves. Keep Play Protect enabled.

For local editing generate assets with `python3 tools/textures.py`, open project.godot in Godot 4.4.1 and run. Android export requires matching templates, Java 17 and Android SDK. The build workflow generates textures and performs a headless import and smoke test before export. Device testing and actual FPS are unverified. No Internet permission or backend. More vehicles and realistic graphics are future milestones.

This repository version regenerates textures instead of storing the large binary images in the original ZIP; source is adapted for the automated build.
