# Unreleased — autonomous-v35
- Reject nonpositive/nonfinite vehicle time steps and neutralize nonfinite analog steering.
- Stop and detach engine/horn audio streams during vehicle teardown; reduces reproduced playback leakage, but full-suite leakage remains unresolved.
- Add invalid-time-step regression test and isolated-save offline validation runner with timeout and diagnostic failure detection.
- Establish persistent engineering records. No version increment or release declaration.

- Match Godot 4.4.1 and generate complete map/visual assets for local validation.
- Explicit audio shutdown before scene transitions/window close; four-cycle engine/horn regression and owned audio node on failed loading.
- Reject missing atlas data in regression; exercise clean smoke teardown.
- Enable autonomous branch CI, graphical asset import, strict isolated tests, unique artifact names.
