extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
func _initialize() -> void:
	var atlas = Atlas.new()
	if not atlas.load_map():
		push_error("Map required for navigation benchmark")
		quit(1)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 350064
	var ids = atlas.graph.get_point_ids()
	var indexed_times: Array[int] = []
	var exhaustive_times: Array[int] = []
	for i in range(1000):
		var point = atlas.graph.get_point_position(ids[rng.randi_range(0, ids.size()-1)]) + Vector2(rng.randf_range(-120,120),rng.randf_range(-120,120))
		var start := Time.get_ticks_usec()
		var indexed: int = atlas.nearest_node(point)
		indexed_times.append(Time.get_ticks_usec()-start)
		start = Time.get_ticks_usec()
		var exhaustive: int = atlas.graph.get_closest_point(point)
		exhaustive_times.append(Time.get_ticks_usec()-start)
		if indexed != exhaustive:
			push_error("Indexed query mismatch")
			quit(1)
			return
	indexed_times.sort()
	exhaustive_times.sort()
	var indexed_total := 0
	var exhaustive_total := 0
	for duration in indexed_times:indexed_total += duration
	for duration in exhaustive_times:exhaustive_total += duration
	print(JSON.stringify({"engine":Engine.get_version_info()["string"],"queries":1000,"nodes":atlas.graph.get_point_count(),"indexed_mean_us":indexed_total/1000.0,"indexed_p95_us":indexed_times[949],"exhaustive_mean_us":exhaustive_total/1000.0,"exhaustive_p95_us":exhaustive_times[949],"exact_matches":1000,"scope":"Linux headless CPU query microbenchmark; not Android FPS"}))
	quit(0)
