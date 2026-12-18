extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
func _initialize() -> void:
	var atlas := Atlas.new()
	if not atlas.load_map():
		push_error("Required offline atlas data unavailable")
		quit(1)
		return
	if atlas.signal_nodes.is_empty():
		push_error("Mapped traffic signals did not bind to road nodes")
		quit(1)
		return
	var a := atlas.search("Malviya Nagar Metro Station")
	var b := atlas.search("New Colony Gurugram")
	if a.is_empty() or b.is_empty():
		push_error("Missing expected destinations")
		quit(1)
		return
	var start := Vector2(float(a[0][1]),float(a[0][2]))
	var finish := Vector2(float(b[0][1]),float(b[0][2]))
	var path := atlas.route(start,finish)
	if path.size()<2:
		push_error("No connected example route")
		quit(1)
		return
	# Compare the spatial query against Godot's exhaustive nearest lookup.
	var rng:=RandomNumberGenerator.new()
	rng.seed=20261214
	for i in range(96):
		var q:=start.lerp(finish,rng.randf())+Vector2(rng.randf_range(-1200.0,1200.0),rng.randf_range(-1200.0,1200.0))
		var indexed:=atlas.nearest_node(q)
		var expected:=atlas.graph.get_closest_point(q)
		if indexed<0 or absf(atlas.graph.get_point_position(indexed).distance_to(q)-atlas.graph.get_point_position(expected).distance_to(q))>0.01:
			push_error("Spatial nearest node mismatch")
			quit(1)
			return
	if atlas.nearest_node(Vector2(NAN,0))!=-1:
		push_error("Spatial lookup accepted invalid coordinates")
		quit(1)
		return
	print("PASS: indexed nearest-road queries match exhaustive graph search")
	print("PASS: real OSM place search and road route, path nodes ",path.size())
	quit(0)
