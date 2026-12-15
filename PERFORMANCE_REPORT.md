# Performance report
No Android FPS, thermal, memory or battery measurements collected. No 30/60 FPS achievement claimed.
Proposed low-end reference: Samsung Galaxy A03 (3 GB RAM); device availability unconfirmed. Run Smooth for 20 minutes through dense traffic, markets and streaming boundaries. Record average/p95/p99 frame time, slow frames, memory, temperature and battery use; repeat Balanced/High on a capable device. Desktop headless duration is not rendering performance.

2026-12-14: Strict preset regression asserts Smooth render scale <=0.58, no shadows/MSAA/detailed AI cars, active traffic <=6 and pedestrians <=6. These are configuration budgets, not achieved FPS. Desktop screenshots use Mesa llvmpipe; observed HUD FPS is unsuitable for Android extrapolation. Four-cycle audio lifecycle and 36 wall impacts pass on Godot 4.4.1.

## Nearest-road CPU benchmark
Godot 4.4.1 Linux headless, 104,444 routable nodes, seed 350064, 1,000 queries near sampled nodes. All indexed results matched exhaustive search. Separate run after regression completion: indexed mean 44.999 microseconds / p95 102; exhaustive mean 2973.047 microseconds / p95 4042. About 66x lower mean lookup time in this workload. Single software-host microbenchmark, not Android FPS, thermal performance or a universal speedup. Reproduce with tools/benchmark_navigation.gd. Raw output /workspace/navigation-benchmark-final.log.
