extends SceneTree
const Driver=preload("res://scripts/driver.gd")
const World=preload("res://scripts/atlas_world.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var car:=Driver.new()
	root.add_child(car)
	car.world_limit=20000.0
	car.set_driving_experience(true,500)
	var measured:=0.0
	for frame in range(1600):
		var before:=car.position
		car.drive(1.0/60.0,true,false,false,false)
		measured=before.distance_to(car.position)*60.0*3.6
		if measured>=499.95:break
	if absf(measured-500.0)>0.08 or absf(car.speed*3.6-measured)>0.08 or car.transmission.gear!=6:
		await finish(car,"Unlimited acceleration failed: %.3f km/h from movement"%measured)
		return
	print("PASS: %.3f km/h from independent vehicle displacement; gear 6"%measured)
	car.set_smooth_exterior(true)
	car.set_cockpit(true)
	if not car.shell.has_node("ApexExterior") or car.cabin.speed_readout.text!="500 km/h" or not "D6" in car.cabin.engine_readout.text or absf(car.cabin.speed_needle.rotation.z-deg_to_rad(-135.0))>0.01:
		await finish(car,"The original Apex exterior or cockpit speed/gear readout failed")
		return
	car.set_cockpit(false)
	for limit in Driver.Gearbox.FREE_LIMITS:
		car.set_driving_experience(true,limit)
		var speed:=0.0
		for frame in range(1600):speed=car.transmission.step(speed,1.0/60.0,true,false)
		if absf(speed*3.6-limit)>0.02:
			await finish(car,"Configured speed limit was not reached")
			return
	var manual:=Driver.Gearbox.new()
	manual.unlimited_limit=500.0
	manual.toggle(0.0)
	var manual_speed:=0.0
	for gear in range(1,7):
		for frame in range(1500):manual_speed=manual.step(manual_speed,1.0/60.0,true,false)
		var expected: float=Driver.Gearbox.LIMITS[gear-1]*500.0/300.0
		if absf(manual_speed*3.6-expected)>0.02 or manual.gear!=gear:
			await finish(car,"Unlimited manual ratio failed in gear %d"%gear)
			return
		if gear<6:manual.shift(1,manual_speed)
	for i in range(7):manual.shift(-1,manual_speed)
	if manual.gear!=0 or manual.step(manual_speed,1.0/60.0,true,false)>=manual_speed:
		await finish(car,"Unlimited manual mode lost neutral coasting or its reverse interlock")
		return
	print("PASS: six scaled manual limits, 500 km/h in gear 6 and reverse protection")
	car.set_driving_experience(true,120)
	var before_limit:=500.0/3.6
	var reduced:=car.transmission.step(before_limit,1.0/60.0,true,false)
	if reduced>=before_limit or before_limit-reduced>1.0:
		await finish(car,"Lowering the preset at speed caused an abrupt speed change")
		return
	var barrier:=StaticBody3D.new()
	barrier.collision_layer=4
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(16.0,4.0,0.2)
	shape.shape=box
	barrier.add_child(shape)
	root.add_child(barrier)
	barrier.position.y=2.0
	car.set_driving_experience(true,500)
	for kmh in [100,200,300,400,500]:
		car.teleport(Vector2(0,7),0.14)
		car.speed=float(kmh)/3.6
		car.collision_events=0
		await physics_frame
		for frame in range(20):
			car.drive(1.0/60.0,true,false,false,false)
			await physics_frame
			if car.collision_events>0:break
		if car.collision_events==0 or car.position.z<0.14 or absf(car.position.y-car.ROAD_Y)>0.001:
			await finish(car,"The swept traffic-wall collision failed at %d km/h"%kmh)
			return
	car.set_driving_experience(false,500)
	if car.effective_speed_cap()!=300.0:
		await finish(car,"Realistic mode inherited the Unlimited cap")
		return
	car.set_driving_experience(true,500)
	print("PASS: swept angled impacts at 100, 200, 300, 400 and 500 km/h")
	car.teleport(Vector2(0,400),0)
	car.speed=500.0/3.6
	car.road_support=func(point: Vector2, reference: float, tolerance: float) -> float:
		var height:=(400.0-point.y)*0.075
		return height if absf(height-reference)<=tolerance else NAN
	for frame in range(20):
		car.drive(1.0/60.0,true,false,true,false)
		if not car.position.is_finite() or absf(car.position.y-car.ROAD_Y-(400.0-car.position.z)*0.075)>0.02:
			await finish(car,"High-speed steering lost its graded road support")
			return
	for frame in range(500):
		car.drive(1.0/60.0,false,true,false,false)
		if is_zero_approx(car.speed):break
	if not is_zero_approx(car.speed) or absf(car.rotation.y)>0.60:
		await finish(car,"High-speed assist or braking failed")
		return
	var world:=World.new()
	world.chunks={"0,0":true}
	var limited:=world.resident_speed_limit(Vector3(390,0,200),Vector3.RIGHT,500.0/3.6,1.0/60.0)
	world.chunks["1,0"]=true
	var unrestricted:=world.resident_speed_limit(Vector3(390,0,200),Vector3.RIGHT,500.0/3.6,1.0/60.0)
	world.free()
	if limited>=30.0 or unrestricted<138.8:
		await finish(car,"Map streaming gate failed to slow for an unloaded tile or limited a resident approach")
		return
	print("PASS: graded high-speed corner, full braking and streaming guard, safe speeds %.2f/%.2f m/s"%[limited,unrestricted])
	await finish(car,"")

func finish(car: Node,error: String) -> void:
	car.stop_audio()
	await create_timer(0.15).timeout
	car.queue_free()
	await process_frame
	if not error.is_empty():push_error(error)
	quit(0 if error.is_empty() else 1)
