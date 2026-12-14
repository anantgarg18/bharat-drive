# Unreleased — autonomous-v35
- Reject nonpositive/nonfinite vehicle time steps and neutralize nonfinite analog steering.
- Stop and detach engine/horn audio streams during vehicle teardown; reduces reproduced playback leakage, but full-suite leakage remains unresolved.
- Add invalid-time-step regression test and isolated-save offline validation runner with timeout and diagnostic failure detection.
- Establish persistent engineering records. No version increment or release declaration.
