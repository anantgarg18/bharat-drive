extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
const Driver = preload("res://scripts/driver.gd")
const Traffic = preload("res://scripts/atlas_traffic.gd")
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	var atlas = Atlas.new()
	if not atlas.load_map():
		push_error("Traffic stress requires map")
		quit(1)
		return
	var player = Driver.new()
	root.add_child(player)
	var origin = atlas.road_spawn(Vector2(8500,-4500),1000)
	var point: Vector2 = origin["position"]
	player.position = Vector3(point.x,0.05,point.y)
	var traffic = Traffic.new()
	traffic.atlas = atlas
	traffic.player = player
	root.add_child(traffic)
	traffic.active_budget = 6
	traffic.detail_budget = 0
	traffic.reset_nearby()
	var before: Array[Vector3] = []
	for car in traffic.cars:before.append(car.position)
	for invalid in [NAN, INF, -1.0, 0.0]:traffic.tick(invalid)
	for i in range(traffic.cars.size()):
		if traffic.cars[i].position != before[i]:
			push_error("Invalid traffic timestep changed state")
			quit(1)
			return
	var bend:=Traffic.turn_speed(Vector2.RIGHT,Vector2.DOWN,4.0)
	if not is_inf(Traffic.turn_speed(Vector2.RIGHT,Vector2.RIGHT,4.0)) or bend>=13.0 or Traffic.turn_speed(Vector2.RIGHT,Vector2.DOWN,9.0)>=bend:
		push_error("Traffic turn-speed planning failed to distinguish straight, car and bus turns")
		quit(1)
		return
	var wide:=Vector3(2.1,1.95,4.8)
	var bus:=Vector3(2.5,3.25,9.0)
	for yaw in [0.0,PI/5,PI/2,PI]:
		var close:=Vector3(2.6,0.05,0.0).rotated(Vector3.UP,yaw)
		var far:=Vector3(12,0.05,0.0).rotated(Vector3.UP,yaw)
		if not traffic.rectangles_overlap(Vector3.ZERO,yaw,wide,close,yaw+PI/2,bus) or traffic.rectangles_overlap(Vector3.ZERO,yaw,wide,far,yaw+PI/2,bus):
			push_error("Angled bus clearance changed with world heading")
			quit(1)
			return
		if traffic.rectangles_overlap(Vector3.ZERO,yaw,wide,close+Vector3.UP*4.0,yaw+PI/2,bus):
			push_error("Elevated traffic was mistaken for a surface collision")
			quit(1)
			return
	var active_samples := 0
	for frame in range(9000):
		traffic.tick(1.0/30.0)
		if frame%30 != 0:continue
		for i in range(traffic.cars.size()):
			var car = traffic.cars[i]
			if not car.visible:continue
			active_samples += 1
			if not car.position.is_finite() or absf(car.position.y-0.05)>0.001 or traffic.overlaps_player(i) or traffic.overlaps_traffic(i):
				push_error("Traffic overlap or invalid pose in five-minute simulation")
				quit(1)
				return
		if traffic.visible_detail_count != 0 or traffic.cars.size()!=24:
			push_error("Traffic pool/detail budget grew")
			quit(1)
			return
	if active_samples==0:
		push_error("Stress simulation had no active traffic")
		quit(1)
		return
	print("PASS: 300 simulated seconds of Smooth traffic; ",active_samples," active pose checks, fixed pool and no overlaps")
	player.stop_audio()
	await create_timer(0.15).timeout
	traffic.queue_free()
	player.queue_free()
	await process_frame
	quit(0)
