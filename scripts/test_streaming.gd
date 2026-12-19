extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
const World = preload("res://scripts/atlas_world.gd")
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	var point := Vector2(500.0,-210.0)
	if World.road_endpoint_key(point,0)==World.road_endpoint_key(point,1) or World.road_endpoint_key(point)==World.road_endpoint_key(point+Vector2(0.12,0.0)):
		push_error("Junction key merged distinct grade layers or nearby endpoints")
		quit(1)
		return
	var arms := [[Vector2.RIGHT,25.0,10.0],[Vector2.LEFT,25.0,10.0],[Vector2.UP,25.0,10.0]]
	var outline := World.junction_boundary(Vector2.ZERO,arms,10.0)
	if outline.size()!=4 or Geometry2D.triangulate_polygon(outline).size()!=6:
		push_error("Orthogonal T-junction did not produce one closed surface")
		quit(1)
		return
	for corner in outline:
		if not is_equal_approx(absf(corner.x),5.0) or not is_equal_approx(absf(corner.y),5.0):
			push_error("Junction surface failed to meet the trimmed approaches")
			quit(1)
			return
	arms[0][2]=7.0
	arms[2][2]=5.5
	var mixed:=World.junction_boundary(Vector2.ZERO,arms,10.0)
	if Geometry2D.triangulate_polygon(mixed).is_empty() or not mixed.has(Vector2(5,3.5)) or not Geometry2D.is_point_in_polygon(Vector2(-2.75,-5),mixed):
		push_error("Mixed-width junction disconnected a narrow approach")
		quit(1)
		return
	arms[2][1]=8.0
	if not World.junction_boundary(Vector2.ZERO,arms,10.0).is_empty():
		push_error("Short junction did not preserve its fallback geometry")
		quit(1)
		return
	var branch_a:=[0.0,0.0,40.0,0.0,12.0,1,"primary","Merge",2,"asphalt",-1,"","","",0]
	var branch_b:=[10.0,4.0,30.0,4.0,12.0,1,"primary","Merge",2,"asphalt",-1,"","","",0]
	var span_start:=Vector2(0,6)
	var span_end:=Vector2(40,6)
	var split:=World.fork_visible_spans(span_start,span_end,branch_a,[branch_a,branch_b])
	if split!=[Vector2(0,0.25),Vector2(0.75,1)]:
		push_error("A partial fork overlap erased an exposed kerb or left internal pavement marked")
		quit(1)
		return
	var diagonal_end:=Vector2(40,0)
	var diagonal_start:=Vector2(0,8)
	var skewed:=World.fork_visible_spans(diagonal_start,diagonal_end,branch_a,[branch_b])
	if skewed!=split or World.fork_visible_spans(Vector2(0,-6),Vector2(40,-6),branch_a,[branch_b])!=[Vector2(0,1)]:
		push_error("Fork clipping failed for a skewed or external edge")
		quit(1)
		return
	var branch_c:=branch_b.duplicate()
	branch_c[0]=20.0
	branch_c[2]=40.0
	if World.fork_visible_spans(span_start,span_end,branch_a,[branch_b,branch_c])!=[Vector2(0,0.25)]:
		push_error("Two shared branches left an internal marking")
		quit(1)
		return
	branch_b[5]=-1
	branch_c[14]=1
	if World.fork_visible_spans(span_start,span_end,branch_a,[branch_b,branch_c])!=[Vector2(0,1)]:
		push_error("Fork clipping treated opposing or vertically separated roads as a shared merge")
		quit(1)
		return
	var atlas = Atlas.new()
	if not atlas.load_map():
		push_error("Streaming test requires offline map")
		quit(1)
		return
	var world = World.new()
	world.atlas = atlas
	world.quality_level = 0
	root.add_child(world)
	var permanent := world.get_child_count()
	var locations: Array[Vector3] = []
	for name in ["Malviya Nagar Metro Station", "New Colony Gurugram"]:
		var result = atlas.search(name)
		if result.is_empty():
			push_error("Streaming fixture location missing")
			quit(1)
			return
		locations.append(Vector3(float(result[0][1]),0.05,float(result[0][2])))
	var peak_chunks := 0
	for cycle in range(8):
		var position = locations[cycle%2]
		world.update_around(position,true)
		await process_frame
		world.refresh_tree_lod(position)
		peak_chunks = maxi(peak_chunks,world.chunks.size())
		if world.chunks.size()>9 or not world.pending_chunks.is_empty() or world.get_child_count()!=permanent+world.chunks.size():
			push_error("Retired streaming chunks remained resident")
			quit(1)
			return
		for group in world.tree_lod_groups:
			if not is_instance_valid(group) or not group.is_inside_tree():
				push_error("Vegetation LOD retained a retired chunk")
				quit(1)
				return
	var edge = locations[0]
	edge.x = floorf(edge.x/400.0)*400.0+395.0
	world.update_around(edge,true)
	world.update_around(edge,false,Vector3(83.33,0,0))
	if world.chunks.size()+world.pending_chunks.size()>12:
		push_error("Smooth predictive strip exceeded twelve chunks")
		quit(1)
		return
	var fast:=Vector3(138.89,0,0)
	edge.x=floorf(edge.x/400.0)*400.0+120.0
	world.update_around(edge,true)
	var initial: int=world.prefetch_count
	world.update_around(edge,false,fast)
	if world.prefetch_count<=initial or world.chunks.size()+world.pending_chunks.size()>12:
		push_error("500 km/h predictive streaming did not stage the next strip within its budget")
		quit(1)
		return
	var high_speed_ms: float=world.sample_stream_peak_ms
	print("STREAM: high-speed lookahead physical chunk budget ",world.chunks.size()+world.pending_chunks.size(),
		"; peak local build time through scenario ",high_speed_ms," ms")
	world.queue_free()
	await process_frame
	print("PASS: eight distant streaming relocations; peak ",peak_chunks," chunks, retired nodes freed and prefetch bounded")
	quit(0)
