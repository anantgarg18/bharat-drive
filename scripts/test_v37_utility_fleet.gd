extends SceneTree

const Driver=preload("res://scripts/driver.gd")
const Catalog=preload("res://scripts/catalog.gd")
const Art=preload("res://scripts/vehicle_art.gd")

func _initialize() -> void:call_deferred("verify")

func verify() -> void:
	var car:=Driver.new()
	root.add_child(car)
	await create_timer(0.1).timeout
	for model in [6,7]:
		car.set_smooth_exterior(true)
		car.select_vehicle(model,0)
		var body_path:= "CityAutoBody" if model==6 else "RidgePickupBody"
		var body: MeshInstance3D=car.shell.get_node(body_path)
		var body_triangles:=body.mesh.get_faces().size()/3
		var full:=mesh_counts(car.shell)
		print("FLEET Smooth ",Catalog.NAMES[model],": body ",body_triangles," triangles and ",body.mesh.get_surface_count()," surfaces; with wheels and lamps ",full)
		if body_triangles<500 or body_triangles>1800 or body.mesh.get_surface_count()>6 or car.wheels.size()!=(3 if model==6 else 4) or car.collision_shape.size!=Catalog.SIZES[model]:
			await finish(car,"Vehicle mesh, wheel or collision-dimension gate failed")
			return
		var front: Node3D=car.wheels[0]
		Art.animate_wheel(front,10.0,0.05,0.23)
		if absf(front.rotation.x)<0.1 or absf(front.get_parent().rotation.y-0.23)>0.001:
			await finish(car,"Front wheel stopped steering or spinning")
			return
		car.set_smooth_exterior(false)
		var detailed:=mesh_counts(car.shell)
		print("FLEET Balanced ",Catalog.NAMES[model],": with wheels and lamps ",detailed)
		if detailed.x<=full.x or car.wheels.size()!=(3 if model==6 else 4):
			await finish(car,"Detail switch did not retain the wheel rig")
			return
		car.set_cockpit(true)
		car.cabin.update_instruments(500.0/3.6,0.42,5150.0,6,false,500.0)
		if car.cabin.speed_readout.text!="500 km/h" or not car.cabin.engine_readout.text.begins_with("6") or (car.cabin.handlebar!=(model==6)):
			await finish(car,"500 km/h instruments or cockpit steering style failed")
			return
		var steering: Node3D=car.cabin.steering
		if absf(steering.rotation.y if model==6 else steering.rotation.z)<0.10:
			await finish(car,"Cockpit steering did not animate")
			return
		car.set_cockpit(false)
		car.set_headlights(true)
		car.update_lamps(0.0,true)
		if car.lights.size()!=(1 if model==6 else 2) or not car.lights[0].visible or car.stop_lamps[0].material_override.emission_energy_multiplier<1.0:
			await finish(car,"Utility lighting did not respond")
			return
		car.set_driving_experience(false,500)
		if car.effective_speed_cap()!=Catalog.TOPS[model]:
			await finish(car,"Realistic mode failed to restore the vehicle-specific top speed")
			return
		car.transmission.automatic=true
		car.speed=0.0
		for frame in range(30):car.drive(1.0/60.0,false,true,false,false)
		if car.speed>=0.0:
			await finish(car,"Automatic braking did not enter reverse")
			return
		car.transmission.toggle(0.0)
		for expected in [0,-1,0,1,2,3,4,5,6]:
			car.transmission.shift(-1 if expected<car.transmission.gear else 1,0.0)
			if car.transmission.gear!=expected:
				await finish(car,"Manual gear sequence regressed")
				return
	print("PASS: utility bodies, trim tiers, real collision dimensions, wheel animation, lights, gearbox and 500 km/h instruments")
	await finish(car,"")

func mesh_counts(node: Node) -> Vector2i:
	var total:=Vector2i.ZERO
	if node is MeshInstance3D and node.mesh!=null:
		total=Vector2i(floori(node.mesh.get_faces().size()/3.0),node.mesh.get_surface_count())
	for child in node.get_children():total+=mesh_counts(child)
	return total

func finish(car: Node,error: String) -> void:
	car.stop_audio()
	await create_timer(0.18).timeout
	car.queue_free()
	await process_frame
	if not error.is_empty():push_error(error)
	quit(0 if error.is_empty() else 1)
