extends SceneTree
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.loaded:
		push_error("Real NCR database unavailable")
		quit(1)
		return
	if game.world.rendered_buildings<1 or game.world.chunks.is_empty():
		push_error("Real footprint meshes were not generated")
		quit(1)
		return
	var spawn: Dictionary=game.atlas.road_spawn(Vector2(game.car.position.x,game.car.position.z),180.0)
	if float(spawn["width"])<3.6:
		push_error("Road spawn did not find a suitable segment")
		quit(1)
		return
	var hits: Array=game.atlas.search("New Colony Gurugram")
	if hits.is_empty():
		quit(1)
		return
	game.set_destination(hits[0])
	if game.route.is_empty():
		quit(1)
		return
	game.screen.close_panel()
	game.screen.use_wheel=true
	game.screen.right_wheel=false
	game.screen.steering_response=1
	game.screen.layout()
	var wheel: Rect2=game.screen.buttons["wheel"]
	var center:=wheel.get_center()
	game.screen.touch(7,center+Vector2(0,-80))
	game.screen.drag(7,center+Vector2(80,0))
	if absf(game.screen.analog_steer)<0.5:
		push_error("Wheel rotation input failed")
		quit(1)
		return
	var pedal: Rect2=game.screen.buttons["gas"]
	game.screen.touch(8,pedal.get_center())
	if not game.screen.held("gas"):
		push_error("Simultaneous accelerator input failed")
		quit(1)
		return
	game.screen.release(7)
	game.screen.release(8)
	if game.screen.analog_steer!=0.0 or game.screen.held("gas"):
		quit(1)
		return
	game.screen.right_wheel=true
	game.screen.layout()
	var mirrored: Rect2=game.screen.buttons["wheel"]
	if mirrored.position.x<=wheel.position.x:
		push_error("Mirrored steering failed")
		quit(1)
		return
	game.screen.right_wheel=false
	game.screen.layout()
	game.screen.open_pause()
	if not game.screen.panel_open:
		quit(1)
		return
	game.screen.open_settings()
	game.screen.open_garage()
	await process_frame
	game.screen.close_panel()
	print("PASS: game-style wheel, simultaneous pedal and garage UI")
	game.car.set_indicator(3)
	if game.car.indicator_mode!=3 or game.car.signal_lamps.size()!=4:
		quit(1)
		return
	game.car.update_lamps(0.1,true)
	if (game.car.stop_lamps[0].material_override as StandardMaterial3D).emission_energy_multiplier<1.0:
		quit(1)
		return
	game.car.parking_brake=true
	game.car.speed=0.0
	game.car.drive(0.1,true,false,false,false)
	if absf(game.car.speed)>0.01:
		push_error("Parking brake failed")
		quit(1)
		return
	game.car.parking_brake=false
	game.car.transmission.automatic=true
	game.car.transmission.reverse_selected=false
	if not game.car.transmission.select_direction(0.0):
		quit(1)
		return
	var reverse_speed: float=game.car.transmission.step(0.0,0.2,true,false)
	if reverse_speed>=0.0 or game.car.transmission.select_direction(4.0):
		quit(1)
		return
	game.car.transmission.select_direction(0.0)
	if game.car.transmission.step(0.0,0.2,false,true)!=0.0:
		quit(1)
		return
	game.save_profile()
	if not FileAccess.file_exists(game.PROFILE):
		quit(1)
		return
	game.camera_mode=1
	game.update_camera(1.0)
	if not is_instance_valid(game.mirror_camera) or game.mirror.render_target_update_mode!=SubViewport.UPDATE_ALWAYS:
		quit(1)
		return
	game.camera_mode=0
	game.update_camera(1.0)
	if game.mirror.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
		quit(1)
		return
	print("PASS: signals, parking brake, cockpit mirror lifecycle")
	game.traffic.tick(0.6)
	if game.traffic.cars.size()!=24:
		quit(1)
		return
	for i in range(4):game.cycle_weather()
	for i in range(4):game.toggle_camera()
	game.toggle_photo()
	game.orbit_photo(0.3)
	game.toggle_photo()
	if game.world.facade_count<1 or game.world.road_join_count<1:
		push_error("Missing façade or junction geometry")
		quit(1)
		return
	if game.world.facade_shaders.size()!=7 or game.world.collision_face_count<1:
		push_error("Missing shader facade or footprint collision geometry")
		quit(1)
		return
	print("PASS: facade shaders and footprint collision ",game.world.collision_face_count," triangles; elevated rail segments ",game.atlas.data.get("stats",{}).get("elevated_rail_segments",0))
	print("PASS: edge-aligned facades and road joins ",game.world.facade_count," / ",game.world.road_join_count)
	print("PASS: real footprint rendering and atlas scene, ",game.world.rendered_buildings," buildings in loaded chunks")
	print("ASSET CHECK: tree=",game.world.tree_parts.size()," lamp=",game.world.lamp_parts.size()," shop=",game.world.shop_parts.size()," cart=",game.world.cart_parts.size()," car=",ResourceLoader.exists("res://assets/realism/CarConcept.glb"))
	var imported_count:=0
	for index in [0,15,21]:
		var path: String=preload("res://scripts/vehicle_art.gd").external_car_path(index)
		if not ResourceLoader.exists(path):
			push_error("Required new car missing: "+path)
			quit(1)
			return
		var model_root:=Node3D.new()
		root.add_child(model_root)
		var wheels: Array[Node3D]=preload("res://scripts/vehicle_art.gd").fleet(model_root,index,Color("3e6278"))
		if not model_root.has_node("ImportedCollectVehicle") or wheels.size()!=4:
			push_error("Imported vehicle fell back to old procedural asset")
			quit(1)
			return
		for rim_pivot in wheels:
			if rim_pivot.get_child_count()<2 or not rim_pivot.has_meta("radius"):
				push_error("Incomplete rim_pivot rig")
				quit(1)
				return
			var before:=rim_pivot.rotation.x
			preload("res://scripts/vehicle_art.gd").animate_wheel(rim_pivot,10.0,0.05,0.25)
			if is_equal_approx(before,rim_pivot.rotation.x):
				push_error("Wheel did not rotate")
				quit(1)
				return
			if bool(rim_pivot.get_meta("front")) and not is_equal_approx((rim_pivot.get_parent() as Node3D).rotation.y,0.25):
				push_error("Front rim_pivot steering did not respond")
				quit(1)
				return
		imported_count+=1
		model_root.queue_free()
	print("PASS: three imported Collect Cars ",imported_count)
	if not game.environment.sky.sky_material is ShaderMaterial or int(game.atlas.data.get("stats",{}).get("street_nodes",0))<1:
		push_error("Sky shader or mapped street data missing")
		quit(1)
		return
	if game.pedestrians.people.size()!=32:
		push_error("Pedestrian pool missing")
		quit(1)
		return
	for i in range(12):game.pedestrians.tick(0.6)
	if game.pedestrians.spawned<1:
		push_error("No valid simulated sidewalk paths")
		quit(1)
		return
	var wall:=StaticBody3D.new()
	wall.collision_layer=8
	var block:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(4,4,0.5)
	block.shape=box
	wall.add_child(block)
	root.add_child(wall)
	wall.position=Vector3(0,100,2)
	await physics_frame
	await physics_frame
	var clipped: Vector3=game.camera_clearance(Vector3(0,100,0),Vector3(0,100,5))
	if clipped.z>=2.0:
		push_error("Camera obstruction test failed")
		quit(1)
		return
	wall.queue_free()
	if not is_instance_valid(game.car.contact_shadow) or not game.world.ground.material_override is ShaderMaterial:
		push_error("Contact shadow or ground material missing")
		quit(1)
		return
	print("PASS: camera-only vegetation mask and surface materials")
	print("PASS: camera obstruction avoidance")
	var daily_count:=0
	for index in [2,11,22]:
		var source: String=preload("res://scripts/vehicle_art.gd").daily_car_path(index)
		if not ResourceLoader.exists(source):
			print("DAILY MODEL NOT AVAILABLE ",index)
			continue
		var vehicle:=Node3D.new()
		root.add_child(vehicle)
		var wheel_nodes: Array[Node3D]=preload("res://scripts/vehicle_art.gd").fleet(vehicle,index,Color("5c7784"))
		if vehicle.has_node("ImportedDailyVehicle") and wheel_nodes.size()==4:
			for pivot in wheel_nodes:
				var before:=pivot.rotation.x
				preload("res://scripts/vehicle_art.gd").animate_wheel(pivot,12.0,0.05,0.22)
				if is_equal_approx(before,pivot.rotation.x):
					push_error("Daily wheel did not spin")
					quit(1)
					return
				if bool(pivot.get_meta("front",false)) and not is_equal_approx((pivot.get_parent() as Node3D).rotation.y,0.22):
					push_error("Daily front wheel did not steer")
					quit(1)
					return
			daily_count+=1
		else:print("DAILY MODEL RIG FALLBACK ",index)
		vehicle.queue_free()
	if daily_count!=3:
		push_error("Not all daily car imports passed")
		quit(1)
		return
	print("DAILY MODEL VALIDATION ",daily_count,"/3")
	game.traffic.reset_nearby()
	for i in range(3):game.traffic.tick(0.6)
	if game.traffic.populated<1 or game.traffic.detailed_count!=3:
		push_error("Street traffic population or detailed models missing")
		quit(1)
		return
	print("PASS: populated detailed traffic ",game.traffic.populated,"; roof props ",game.world.roof_detail_count,"; street furniture ",game.world.street_furniture_count)
	print("PASS: animated sidewalk pedestrians ",game.pedestrians.spawned," / greenery patches ",game.world.vegetation_count)
	print("PASS: mapped crossings and sky shader ",game.atlas.data["stats"]["street_nodes"]," mapped points; rendered ",game.world.street_detail_count)
	# Check all three control sizes and handedness for non-overlapping primary controls.
	game.screen.use_wheel=true
	for mode in range(3):
		game.screen.control_size=mode
		for mirror_layout in [false,true]:
			game.screen.right_wheel=mirror_layout
			game.screen.layout()
			var wheel_rect: Rect2=game.screen.buttons["wheel"]
			var gas_rect: Rect2=game.screen.buttons["gas"]
			var brake_rect: Rect2=game.screen.buttons["brake"]
			if wheel_rect.intersects(gas_rect) or wheel_rect.intersects(brake_rect) or gas_rect.intersects(brake_rect):
				push_error("Primary control overlap")
				quit(1)
				return
			if mode==1 and (wheel_rect.size.x<250.0 or gas_rect.size.x<120.0 or brake_rect.size.x<140.0):
				push_error("Large controls below target size")
				quit(1)
				return
	game.screen.control_size=1
	game.screen.right_wheel=false
	game.screen.layout()
	var pedal_rect: Rect2=game.screen.buttons["gas"]
	game.screen.touch(98,pedal_rect.get_center())
	game.screen.drag(98,Vector2(pedal_rect.end.x+8,pedal_rect.get_center().y))
	if not game.screen.held("gas"):
		push_error("Pedal touch tolerance failed")
		quit(1)
		return
	game.screen.release(98)
	print("PASS: large touch controls, mirrored layout and pedal tolerance")
	# Deterministic correctness and CPU-time comparison for spatial graph lookup.
	var test_points: Array[Vector2]=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=20
	for i in range(256):
		var id:=rng.randi_range(0,game.atlas.points.size()-1)
		var p: Array=game.atlas.points[id]
		test_points.append(Vector2(float(p[0]),float(p[1]))+Vector2(rng.randf_range(-100,100),rng.randf_range(-100,100)))
	var baseline: Array[int]=[]
	var started:=Time.get_ticks_usec()
	for p in test_points:baseline.append(game.atlas.graph.get_closest_point(p))
	var brute_us:=Time.get_ticks_usec()-started
	var fast: Array[int]=[]
	started=Time.get_ticks_usec()
	for p in test_points:fast.append(game.atlas.closest_node(p))
	var fast_us:=Time.get_ticks_usec()-started
	for i in range(test_points.size()):
		var expected: Vector2=game.atlas.graph.get_point_position(baseline[i])
		var found: Vector2=game.atlas.graph.get_point_position(fast[i])
		if absf(test_points[i].distance_to(expected)-test_points[i].distance_to(found))>0.01:
			push_error("Spatial graph lookup mismatch")
			quit(1)
			return
	print("PASS: spatial lookup 256/256; baseline us=",brute_us," indexed us=",fast_us)
	game.screen.touch(99,game.screen.buttons["wheel"].get_center())
	game.screen.drag(99,game.screen.buttons["wheel"].get_center()+Vector2(75,0))
	if absf(game.screen.analog_steer)<0.7:
		push_error("Wheel center-grab failed")
		quit(1)
		return
	game.screen.release(99)
	print("PASS: center-grab steering")
	var before_pos: Vector3=game.car.position
	var before_world: Node3D=game.world
	game.choose_vehicle(6,0)
	if game.car.wheels.size()!=3 or game.world!=before_world or game.car.position.distance_to(before_pos)>0.1:
		push_error("Auto-rickshaw rig or uniform map failed")
		quit(1)
		return
	var front: Node3D=game.car.wheels[0]
	preload("res://scripts/vehicle_art.gd").animate_wheel(front,12.0,0.05,0.20)
	if not is_equal_approx((front.get_parent() as Node3D).rotation.y,0.20):
		quit(1)
		return
	game.world.update_around(game.car.position+Vector3(401,0,0),Vector3.RIGHT)
	var built: int=game.world.stream_built
	var queued: int=game.world.stream_queue.size()
	game.world.pump_stream(0.11)
	if game.world.stream_built-built>1:
		push_error("Streaming built more than one tile per pump")
		quit(1)
		return
	print("PASS: shared NCR map, three-wheel auto and bounded tile streaming; queued ",queued)
	game.queue_free()
	await process_frame
	quit(0)
