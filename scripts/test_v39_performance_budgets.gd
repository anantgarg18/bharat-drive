extends SceneTree

const Driver=preload("res://scripts/driver.gd")
const Traffic=preload("res://scripts/atlas_traffic.gd")
const Atlas=preload("res://scripts/atlas_data.gd")
const Game=preload("res://scripts/atlas_game.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var car:=Driver.new()
	car.smooth_exterior=true
	car.model=22
	root.add_child(car)
	await create_timer(0.1).timeout
	var smooth:=triangles(car.shell)
	var ok:=not car.shell.has_node("ImportedDailyVehicle") and smooth<2500 and car.wheels.size()==4
	var wheel:=car.wheels[0]
	preload("res://scripts/vehicle_art.gd").animate_wheel(wheel,10.0,0.05,0.24)
	ok=ok and absf(wheel.rotation.x)>0.1 and is_equal_approx(wheel.get_parent().rotation.y,0.24)
	car.set_smooth_exterior(false)
	var balanced:=triangles(car.shell)
	ok=ok and car.shell.has_node("ImportedDailyVehicle") and balanced>smooth*4 and car.wheels.size()==4
	print("CROWN SUV TRIANGLES including wheels and lamps | Smooth ",smooth," | Balanced ",balanced)
	car.stop_audio()
	var traffic:=Traffic.new()
	traffic.atlas=Atlas.new()
	traffic.player=car
	root.add_child(traffic)
	ok=ok and traffic.proxy_count==24 and traffic.detailed_count==0 and traffic.cars[0].get_node_or_null("NearDetail")==null
	for cycle in range(2):
		traffic.configure_detail(true)
		ok=ok and traffic.detailed_count==3 and traffic.records[0]["wheels"].size()==4
		traffic.configure_detail(false)
		ok=ok and traffic.detailed_count==0 and traffic.visible_detail_count==0 and traffic.proxy_count==24
		ok=ok and traffic.records[0]["wheels"].is_empty() and traffic.cars[0].get_node_or_null("NearDetail")==null
	print("SMOOTH TRAFFIC | 24 proxies | 0 retained detailed rigs after two quality changes")
	ok=lane_cache(traffic,car) and ok
	var game:=Game.new()
	var summary:=game.summarize_frames(PackedFloat32Array([31.0,50.0,80.0,33.0,17.0,62.0]))
	ok=ok and is_equal_approx(summary["median_fps"],1000.0/41.5) and summary["longest_stall_ms"]==130.0
	ok=ok and summary["hitches"]==3 and summary["max_frame_ms"]==80.0 and summary["p95_ms"]==80.0
	game.free()
	await create_timer(0.18).timeout
	traffic.queue_free()
	car.queue_free()
	await process_frame
	if not ok:push_error("Smooth geometry, traffic budget, lane-cache or telemetry regression")
	else:print("PASS: Smooth player and traffic budgets, bounded cache and handset timing summaries")
	quit(0 if ok else 1)

func lane_cache(traffic: Traffic,car: Driver) -> bool:
	traffic.atlas.tiles={
		"0,0":{"r":[[10.0,10.0,30.0,10.0,9.0,1]]},
		"2,0":{"r":[[810.0,10.0,850.0,10.0,8.0,0]]},
	}
	car.position=Vector3(10,0,10)
	traffic.refresh_lanes()
	var a:=Vector2(10,10)
	var b:=Vector2(30,10)
	for i in range(1224):
		var offset:=traffic.lane_offset(a+Vector2(i*0.001,0),b)
		if not is_zero_approx(offset):return false
	if traffic.lane_offsets.size()!=Traffic.MAX_CACHED_LANE_EDGES:return false
	car.position.x=810
	traffic.refresh_lanes()
	if not traffic.lane_offsets.is_empty():return false
	var first:=traffic.lane_offset(Vector2(810,10),Vector2(850,10))
	var second:=traffic.lane_offset(Vector2(810,10),Vector2(850,10))
	return is_equal_approx(first,8.0*0.21) and second==first and traffic.lane_offsets.size()==1

func triangles(node: Node) -> int:
	var count:=0
	if node is MeshInstance3D and node.mesh!=null:
		count=floori(node.mesh.get_faces().size()/3.0)
	for child in node.get_children():count+=triangles(child)
	return count
