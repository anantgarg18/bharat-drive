extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
const RouteMap = preload("res://scripts/atlas_route_map.gd")

func _initialize() -> void:
	var atlas:=Atlas.new()
	if not atlas.load_map():
		push_error("Map data required for the projection benchmark")
		quit(1)
		return
	var view:=RouteMap.new()
	view.small_map=true
	var mid:=Vector2(8690.53,-4562.65)
	var roads: Array[PackedVector2Array]=[]
	for key in ["21,-12","21,-11","22,-12","22,-11"]:
		for r in atlas.tiles.get(key,{}).get("r",[]):
			roads.append(PackedVector2Array([Vector2(r[0],r[1]),Vector2(r[2],r[3])]))
	if roads.is_empty():
		view.free()
		quit(1)
		return
	var times: Array[PackedInt64Array]=[PackedInt64Array(),PackedInt64Array()]
	for trial in range(24):
		var angle:=float(trial%4)*0.38
		var baseline:=reference_projection(view,roads,mid,angle)
		var current:=view.project_roads(roads,mid,angle,0.43,Vector2(95,95),95)
		if baseline.size()!=current.size():
			push_error("Projection changed the number of visible endpoints")
			view.free()
			quit(1)
			return
		for i in range(baseline.size()):
			if baseline[i].distance_to(current[i])>0.002:
				push_error("Projection moved a visible endpoint by over 0.002 pixels")
				view.free()
				quit(1)
				return
		for index in range(2):
			var mode:=(trial+index)%2
			var start:=Time.get_ticks_usec()
			for repeat in range(100):
				if mode==0:reference_projection(view,roads,mid,angle)
				else:view.project_roads(roads,mid,angle,0.43,Vector2(95,95),95)
			times[mode].append(Time.get_ticks_usec()-start)
	for mode in range(2):
		times[mode].sort()
		print("MAP PROJECTION mode=",["reference","fast"][mode]," strips=",roads.size(),
			" median_us=",0.005*(times[mode][11]+times[mode][12]))
	view.free()
	quit()

func reference_projection(view: RouteMap,roads: Array[PackedVector2Array],mid: Vector2,angle: float) -> PackedVector2Array:
	var points:=PackedVector2Array()
	for segment in roads:
		var a:=(segment[0]-mid).rotated(-angle)*0.43
		var b:=(segment[1]-mid).rotated(-angle)*0.43
		var clipped:=view.clip_circle(a,b,92.0)
		if clipped.size()!=2:continue
		points.append(Vector2(95,95)+clipped[0])
		points.append(Vector2(95,95)+clipped[1])
	return points
