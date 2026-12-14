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
