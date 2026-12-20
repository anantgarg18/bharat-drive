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
	var grade_cases:=0
	for level in [-6.0,6.0]:
		wall.position.y=level+2.0
		car.road_support=func(point: Vector2,reference: float,tolerance: float) -> float:
			var height:float=level+(8.0-point.y)*0.08
			return height if absf(height-reference)<=tolerance else NAN
		for model in [1,4,5]:
			for yaw in [-0.33,0.33]:
				car.select_vehicle(model,0)
				car.position=Vector3(0,car.ROAD_Y+level,8.0)
				car.rotation.y=yaw
				car.speed=20.0
				car.collision_events=0
				await physics_frame
				for tick in range(90):
					car.drive(1.0/60.0,false,false,false,false)
					await physics_frame
					var expected: float=car.ROAD_Y+level+(8.0-car.position.z)*0.08
					if absf(car.position.y-expected)>0.025:
						push_error("Grade collision moved a vehicle away from its support level")
						quit(1)
						return
					if car.collision_events>0:break
				if car.collision_events==0 or car.speed!=0.0:
					push_error("Expected a swept guard-wall impact on the grade")
					quit(1)
					return
				var impact: Vector3=car.position
				for tick in range(55):
					car.drive(1.0/60.0,false,true,false,false)
					await physics_frame
				if car.speed>=0.0 or car.position.z<=impact.z+0.1 or absf(car.position.y-(car.ROAD_Y+level+(8.0-car.position.z)*0.08))>0.025:
					push_error("Reverse recovery failed: level %s model %s yaw %s impact %s current %s speed %.2f hold %.2f" % [level,model,yaw,impact,car.position,car.speed,car.transmission.reverse_hold])
					quit(1)
					return
				grade_cases+=1
	print("PASS: ",grade_cases," angled ramp impacts and automatic reverse recoveries above and below ground")
	car.stop_audio()
	await create_timer(0.15).timeout
	car.queue_free()
	wall.queue_free()
	await process_frame
	print("PASS: ", cases, " swept wall impacts across four vehicles, three speeds and three angles")
	quit(0)
