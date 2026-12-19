extends SceneTree

const Atlas=preload("res://scripts/atlas_data.gd")
const Featured=preload("res://scripts/featured_gurugram.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	if not game.loaded:
		push_error("The geographic audit needs the offline NCR map")
		game.queue_free()
		await process_frame
		quit(1)
		return
	var atlas: Atlas=game.atlas
	var ok:=true
	var centre:=exact_result(atlas,"Sector 7 Centre, Gurugram")
	var metro:=exact_result(atlas,"Malviya Nagar Metro Station, Delhi")
	var gate:=exact_result(atlas,"Malviya Nagar Metro Station Gate Number 1")
	if centre.is_empty() or metro.is_empty() or gate.is_empty() or point(centre).distance_to(Vector2(-9733.0,2877.37))>75.0 or point(metro).distance_to(point(gate))>2.0:
		push_error("Audited Sector 7 centre or Malviya Nagar Gate 1 is missing or misplaced")
		ok=false
	else:
		var places:=Featured.PLACES.duplicate()
		places.append(metro)
		for place in places:
			var origin: Vector2=point(place)
			if place.size()>=7:
				var spawn: Dictionary=game.featured_spawn(place)
				if spawn.is_empty():
					push_error("No suitable featured departure road for %s" % place[0])
					ok=false
					continue
				origin=spawn["position"]
			else:
				origin=atlas.nearest(origin)
			ok=verify_location(game,place,origin) and ok
		ok=verify_grade_mismatch(game) and ok
	game.car.stop_audio()
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame
	quit(0 if ok else 1)

func exact_result(atlas: Atlas,name: String) -> Array:
	for place in atlas.search(name):
		if place[0]==name:return place
	return []

func point(place: Array) -> Vector2:
	return Vector2(place[1],place[2])

func verify_location(game: Node,place: Array,origin: Vector2) -> bool:
	var atlas: Atlas=game.atlas
	var source:=atlas.nearest_level_node(origin,0.0)
	var base:=Vector2i(floori(origin.x/Atlas.NODE_CELL),floori(origin.y/Atlas.NODE_CELL))
	var candidates: Array[int]=[]
	for x in range(-4,5):
		for y in range(-4,5):
			candidates.append_array(atlas.node_bins.get(base+Vector2i(x,y),[]))
	var spokes: Array[Vector2]=[]
	for id in candidates:
		var target:=atlas.graph.get_point_position(id)
		var distance:=target.distance_to(origin)
		if distance<140.0 or distance>425.0 or absf(float(atlas.grades.heights.get(target,0.0)))>0.5:continue
		var too_close:=false
		for previous in spokes:
			if previous.distance_squared_to(target)<95.0*95.0:
				too_close=true
				break
		if too_close:continue
		var outbound:=atlas.graph.get_id_path(source,id)
		var inbound:=atlas.graph.get_id_path(id,source)
		if outbound.size()<2 or inbound.size()<2:continue
		if not agrees(atlas,outbound,atlas.route(origin,target)) or not agrees(atlas,inbound,atlas.route(target,origin)):
			push_error("Runtime routing did not respect the source edges near %s" % place[0])
			return false
		spokes.append(target)
		if spokes.size()==5:break
	if spokes.size()!=5:
		push_error("Fewer than ten directed routes near %s" % place[0])
		return false
	game.car.teleport(spokes[0],0.0)
	game.set_destination(place)
	if game.route.size()<2:
		push_error("Could not select the destination %s" % place[0])
		return false
	game.screen.close_panel()
	game.update_route_progress(spokes[0],0.01)
	var original: PackedVector2Array=game.route.duplicate()
	var revision: int=game.route_revision
	var missed:=Vector2.INF
	for target in spokes:
		var path: PackedVector2Array=atlas.route(target,origin)
		if original.has(target) or path.size()<2:continue
		var a: Vector2=original[maxi(0,game.cursor-1)]
		var b: Vector2=original[game.cursor]
		if Geometry2D.get_closest_point_to_segment(target,a,b).distance_to(target)>80.0:
			missed=target
			break
	if not missed.is_finite():
		push_error("No separate road for the missed-turn fixture near %s" % place[0])
		return false
	game.car.teleport(missed,0.0)
	game.update_route_progress(missed,4.1)
	if game.route_revision!=revision+1 or game.route.size()<2 or game.route[0]!=missed or game.route==original:
		push_error("Off-route guidance did not replan near %s" % place[0])
		return false
	if not check_first_edge(game,candidates):
		push_error("Could not join the first legal edge near %s" % place[0])
		return false
	print("GEOGRAPHY ",place[0]," | 10 directed routes | missed-turn replan | forward edge join")
	return true

func agrees(atlas: Atlas,ids: PackedInt64Array,path: PackedVector2Array) -> bool:
	if path.size()!=ids.size():return false
	for i in range(ids.size()):
		if atlas.graph.get_point_position(ids[i])!=path[i]:return false
		if i>0 and not atlas.graph.are_points_connected(ids[i-1],ids[i],false):return false
	return true

func check_first_edge(game: Node,candidates: Array[int]) -> bool:
	var atlas: Atlas=game.atlas
	for id in candidates:
		var start:=atlas.graph.get_point_position(id)
		if atlas.grades.contains_point(start):continue
		for next in atlas.graph.get_point_connections(id):
			var end:=atlas.graph.get_point_position(next)
			if start.distance_to(end)<32.0 or atlas.grades.contains_point(end):continue
			var heading:=(end-start).normalized()
			var pos:=start+heading*13.0
			game.car.teleport(pos,atan2(-heading.x,-heading.y))
			game.route=PackedVector2Array([start,end])
			game.cursor=0
			game.advance_route(pos)
			return game.cursor==1
	return false

func verify_grade_mismatch(game: Node) -> bool:
	var atlas: Atlas=game.atlas
	for point_name in atlas.grades.heights:
		var height: float=atlas.grades.heights[point_name]
		if absf(height)<4.0 or not atlas.grades.contains_point(point_name):continue
		game.route=PackedVector2Array([point_name])
		game.cursor=0
		game.car.teleport(point_name,0.0,height)
		if game.off_route(point_name):
			push_error("The active level falsely triggered a reroute")
			return false
		game.car.teleport(point_name,0.0)
		if not game.off_route(point_name):
			push_error("GPS did not detect the wrong road level at the same planar position")
			return false
		return true
	push_error("No grade-separated fixture point was available")
	return false
