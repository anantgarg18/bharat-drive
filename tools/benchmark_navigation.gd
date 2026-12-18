extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
const Grades = preload("res://scripts/road_grades.gd")
func _initialize() -> void:
	var atlas = Atlas.new()
	if not atlas.load_map():
		push_error("Map required for navigation benchmark")
		quit(1)
		return
	if OS.get_cmdline_user_args().has("--grades"):
		quit(0 if benchmark_grades(atlas) else 1)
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


func benchmark_grades(atlas: Atlas) -> bool:
	var grades := Grades.new()
	grades.build(atlas.tiles,atlas.graph,atlas.graph.get_closest_point)
	if grades.corridors!=atlas.grades.corridors or grades.heights!=atlas.grades.heights:
		push_error("Indexed and exhaustive builds produced different grade geometry")
		return false
	var samples: Array[PackedInt64Array]=[PackedInt64Array(),PackedInt64Array()]
	var lookups: Array[Callable]=[atlas.graph.get_closest_point,atlas.nearest_node]
	for run in range(32):
		var mode:=run%2
		var start:=Time.get_ticks_usec()
		grades.build(atlas.tiles,atlas.graph,lookups[mode])
		samples[mode].append(Time.get_ticks_usec()-start)
	for mode in range(2):
		samples[mode].sort()
		print("GRADE BUILD mode=",["exhaustive","indexed"][mode],
			" median_us=",0.5*(samples[mode][7]+samples[mode][8]),
			" p95_us=",samples[mode][15])
	return true
