extends SceneTree

const Driver=preload("res://scripts/driver.gd")
const STEP:=1.0/60.0
const IMPACT_SPEEDS: Array[float]=[5.0,40.0,100.0/3.6,200.0/3.6,300.0/3.6,400.0/3.6,500.0/3.6]

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var car:=Driver.new()
	car.model=2
	car.smooth_exterior=true
	root.add_child(car)
	await create_timer(0.1).timeout
	var dry:=stopping_distance(car,1.0)
	var wet:=stopping_distance(car,0.78)
	var worst_yaw:=0.0
	car.steering_gain=1.35
	for delta in [STEP,2.0*STEP]:
		car.teleport(Vector2(0,100),0.0)
		car.drive_grip=1.0
		car.speed=120.0/3.6
		car.steer_smoothed=1.0
		car.drive(delta,true,false,true,false)
		worst_yaw=maxf(worst_yaw,absf(rad_to_deg(car.rotation.y)))
	print("HANDLING | sedan stop at 60 dry %.3f m wet %.3f m | max 120 km/h yaw %.3f deg"%[dry,wet,worst_yaw])
	var wall:=StaticBody3D.new()
	wall.collision_layer=1
	var geometry:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(40,4,0.30)
	geometry.shape=shape
	wall.add_child(geometry)
	root.add_child(wall)
	var cases:=0
	for grip in [1.0,0.78]:
		var rise:=0.0 if grip==1.0 else 0.06
		wall.position.y=2.0+rise*9.0
		car.road_support=func(point: Vector2,reference: float,tolerance: float) -> float:
			var height: float=(9.0-point.y)*rise
			return height if absf(height-reference)<tolerance else NAN
		for model in [1,2,4]:
			car.select_vehicle(model,0)
			car.set_driving_experience(true,500)
			car.drive_grip=grip
			for speed in IMPACT_SPEEDS:
				car.teleport(Vector2(0,9),-0.22 if grip==1.0 else 0.18)
				car.speed=speed
				car.collision_events=0
				await physics_frame
				var support_ok:=true
				for frame in range(150):
					car.drive(STEP,true,false,false,false)
					await physics_frame
					if car.position.z<0.15 or absf(car.position.y-car.ROAD_Y-(9.0-car.position.z)*rise)>0.023:
						support_ok=false
						break
					if car.collision_events>0:break
				if not support_ok or car.collision_events!=1 or not is_zero_approx(car.speed):
					push_error("Swept impact failed for vehicle %d, traction %.2f, speed %.1f km/h"%[model,grip,speed*3.6])
				else:cases+=1
	car.stop_audio()
	await create_timer(0.16).timeout
	car.queue_free()
	wall.queue_free()
	await process_frame
	var ok:=dry>=16.0 and dry<=28.0 and wet>dry and worst_yaw<=3.001 and cases==42
	if not ok:push_error("The measured handling or 42-case swept collision budget failed")
	else:print("PASS: 42 swept impacts across three vehicles and two surfaces")
	quit(0 if ok else 1)

func stopping_distance(car: Driver,grip: float) -> float:
	car.teleport(Vector2.ZERO,0.0)
	car.drive_grip=grip
	car.transmission.automatic=false
	car.transmission.gear=2
	car.speed=60.0/3.6
	for frame in range(300):
		car.drive(STEP,false,true,false,false)
		if is_zero_approx(car.speed):return -car.position.z
	return INF
