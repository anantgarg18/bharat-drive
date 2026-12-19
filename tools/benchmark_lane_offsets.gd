extends SceneTree

const Atlas=preload("res://scripts/atlas_data.gd")
const Traffic=preload("res://scripts/atlas_traffic.gd")

func _initialize() -> void:
	call_deferred("measure")

func measure() -> void:
	var atlas:=Atlas.new()
	if not atlas.load_map():
		push_error("Offline atlas required")
		quit(1)
		return
	var traffic:=Traffic.new()
	var player:=Node3D.new()
	player.position=Vector3(-2298.95,0.05,-757.17)
	traffic.player=player
	traffic.atlas=atlas
	traffic.refresh_lanes()
	var work: Array[Vector4]=[]
	var seen: Dictionary={}
	var cells: Array=traffic.lanes.keys()
	cells.sort()
	for cell in cells:
		for road in traffic.lanes[cell]:
			var edge:=Vector4(road[0],road[1],road[2],road[3])
			if seen.has(edge):continue
			work.append(edge)
			seen[edge]=true
			if work.size()>=384:break
		if work.size()>=384:break
	var offsets:=PackedFloat32Array()
	var samples:=PackedFloat64Array()
	for pass_index in range(31):
		var started:=Time.get_ticks_usec()
		for edge in work:
			offsets.append(traffic.lane_offset(Vector2(edge.x,edge.y),Vector2(edge.z,edge.w)))
		if pass_index>0:samples.append(float(Time.get_ticks_usec()-started)/work.size())
	samples.sort()
	print("LANE OFFSETS | ",work.size()," unique directed edges | median %.3f us | hash %s" % [samples[15],hash(offsets)])
	traffic.free()
	player.free()
	quit()
