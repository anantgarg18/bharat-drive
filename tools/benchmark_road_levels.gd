extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
func _initialize() -> void:
	var atlas=Atlas.new()
	if not atlas.load_map():
		quit(1)
		return
	var rng:=RandomNumberGenerator.new()
	rng.seed=76
	var pairs:=PackedVector3Array()
	for key in atlas.grades.corridors:
		if not key.begins_with(atlas.grades.UNDERPASS):continue
		for s in atlas.grades.corridors[key]:
			for sample in range(5):
				var p: Vector2=s[0].lerp(s[1],0.5)+Vector2(rng.randf_range(-20,20),rng.randf_range(-20,20))
				pairs.append(Vector3(p.x,p.y,0.0))
				pairs.append(Vector3(p.x,p.y,lerpf(s[3],s[4],0.5)))
	var times: Array[PackedInt64Array]=[PackedInt64Array(),PackedInt64Array()]
	for rep in range(5):
		for row in pairs:
			var p:=Vector2(row.x,row.y)
			var start:=Time.get_ticks_usec()
			var indexed: int=atlas.nearest_level_node(p,row.z)
			times[0].append(Time.get_ticks_usec()-start)
			start=Time.get_ticks_usec()
			var previous:=reference_lookup(atlas,p,row.z)
			times[1].append(Time.get_ticks_usec()-start)
			if indexed!=previous:
				push_error("Level lookup mismatch")
				quit(1)
				return
	for records in times:
		records.sort()
		print("LEVEL QUERIES ",records.size()," median_us=",records[records.size()/2]," p95_us=",records[int(records.size()*0.95)])
	quit()
func reference_lookup(atlas,point: Vector2,height: float) -> int:
	var closest: int=atlas.nearest_node(point)
	if not atlas.grades.contains_point(point):return closest if absf(height)<=2.0 else -1
	var center:=Vector2i(floori(point.x/atlas.NODE_CELL),floori(point.y/atlas.NODE_CELL))
	var best:=INF
	var result:=-1
	for x in range(-2,3):
		for y in range(-2,3):
			for id in atlas.node_bins.get(center+Vector2i(x,y),[]):
				if atlas.graph.is_point_disabled(id):continue
				var p: Vector2=atlas.graph.get_point_position(id)
				if absf(float(atlas.grades.heights.get(p,0.0))-height)>2.0:continue
				var distance:=point.distance_squared_to(p)
				if distance<best or (distance==best and id<result):
					best=distance
					result=id
	return result if result>=0 or absf(height)>2.0 else closest
