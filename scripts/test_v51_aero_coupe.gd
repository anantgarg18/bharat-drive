extends SceneTree

const Art=preload("res://scripts/vehicle_art.gd")
const Catalog=preload("res://scripts/catalog.gd")
const Driver=preload("res://scripts/driver.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var car:=Driver.new()
	root.add_child(car)
	car.set_smooth_exterior(true)
	car.select_vehicle(21,3)
	await create_timer(0.12).timeout
	var body:=car.shell.get_node_or_null("AeroCoupeExterior") as MeshInstance3D
	var counts:=mesh_counts(car.shell)
	var body_only:=Node3D.new()
	Art.aero_coupe(body_only,Color.WHITE,false)
	var exterior_counts:=mesh_counts(body_only)
	body_only.free()
	var baseline:=Node3D.new()
	Art.sculpted_car(baseline,21,Color.WHITE,false)
	var previous:=mesh_counts(baseline)
	baseline.free()
	var valid:=body!=null and car.wheels.size()==4 and car.collision_shape.size==Catalog.SIZES[21]
	if valid:
		var bounds:=body.mesh.get_aabb()
		valid=body.mesh.get_surface_count()==6 and bounds.size.z>4.3 and bounds.size.y>0.9
		valid=valid and exterior_counts.y<=previous.y and exterior_counts.x<=1450
		for axle in [0,2]:
			var front:=car.wheels[axle]
			Art.animate_wheel(front,12.0,0.05,0.21)
			valid=valid and absf(front.rotation.x)>0.1 and absf(front.get_parent().rotation.y-0.21)<0.001
	car.set_cockpit(true)
	if is_instance_valid(car.cabin):
		car.cabin.update_instruments(500.0/3.6,0.3,6500.0,6,true,500.0)
		valid=valid and car.cabin.speed_readout.text=="500 km/h" and car.cabin.engine_readout.text.begins_with("D6")
		valid=valid and car.cabin.eye.x>0.0 and absf(car.cabin.steering.rotation.z)>0.4
	else:
		valid=false
	car.stop_audio()
	await create_timer(0.18).timeout
	car.queue_free()
	await process_frame
	print("AERO Smooth triangles and surfaces: exterior and wheels ",exterior_counts,", previous ",previous,", with vehicle lamps ",counts)
	if not valid:
		push_error("Aero Coupe Smooth mesh, budget, wheel rig or cockpit verification failed")
	else:
		print("PASS: original Aero Coupe and 500 km/h cockpit")
	quit(0 if valid else 1)

func mesh_counts(node: Node) -> Vector2i:
	var total:=Vector2i.ZERO
	if node is MeshInstance3D and node.mesh!=null:
		total=Vector2i(floori(node.mesh.get_faces().size()/3.0),node.mesh.get_surface_count())
	for child in node.get_children():
		total+=mesh_counts(child)
	return total
