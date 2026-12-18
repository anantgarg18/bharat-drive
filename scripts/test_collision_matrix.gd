extends SceneTree
const Driver = preload("res://scripts/driver.gd")
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60.0, 4.0, 0.2)
	shape.shape = box
	wall.add_child(shape)
	root.add_child(wall)
	wall.position.y = 2.0
	var car = Driver.new()
	root.add_child(car)
	car.world_limit = 1000.0
	var cases := 0
	for model in [0, 4, 9, 22]:
		car.select_vehicle(model, 0)
		for yaw in [-0.4, 0.0, 0.4]:
			for initial_speed in [5.0, 40.0, 83.333333]:
				car.position = Vector3(0, car.ROAD_Y, 8)
				car.rotation = Vector3(0, yaw, 0)
				car.speed = initial_speed
				car.velocity = Vector3.ZERO
				car.collision_events = 0
				await physics_frame
				for tick in range(180):
					car.drive(1.0/60.0, false, false, false, false)
					await physics_frame
					if not car.position.is_finite() or absf(car.position.y-car.ROAD_Y)>0.001 or car.position.z<0.1:
						push_error("Vehicle crossed wall or road plane: model %d speed %f yaw %f" % [model, initial_speed, yaw])
						quit(1)
						return
					if car.collision_events>0:break
				if car.collision_events==0 or absf(car.speed)>0.001:
					push_error("Impact failed to stop vehicle")
					quit(1)
					return
				cases += 1
	car.stop_audio()
	await create_timer(0.15).timeout
	car.queue_free()
	wall.queue_free()
	await process_frame
	print("PASS: ", cases, " swept wall impacts across four vehicles, three speeds and three angles")
	quit(0)
