extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	var anchor:=Vector2(8749.85,-4402.35)
	var pose:=Vector3(anchor.x,0.05,anchor.y)
	var key:="%d,%d"%[floori(anchor.x/400.0),floori(anchor.y/400.0)]
	game.quality=1
	game.apply_quality()
	game.world.update_around(pose,true)
	var chunk: Node=game.world.chunks.get(key)
	var gate: Node=chunk.get_node_or_null("MalviyaGate") if is_instance_valid(chunk) else null
	var triangles:=0
	var surfaces:=0
	var okay:=is_instance_valid(gate)
	if okay:
		var placement: Transform3D=chunk.get_meta("malviya_gate")
		var center:=Vector2(placement.origin.x,placement.origin.z)
		okay=center.distance_to(anchor)<=5.5 and game.atlas.clear_street_point(center,0.25)
		for child in gate.get_children():
			if child is MultiMeshInstance3D:
				var imported: Mesh=child.multimesh.mesh
				surfaces+=imported.get_surface_count()
				triangles+=floori(imported.get_faces().size()/3.0)
			elif child is CollisionObject3D:okay=false
		okay=okay and surfaces==3 and triangles<=850
	game.quality=0
	game.apply_quality()
	game.world.update_around(pose,true)
	var smooth: Node=game.world.chunks.get(key)
	okay=okay and not smooth.has_meta("malviya_gate") and game.world.chunks.size()<=9
	game.car.stop_audio()
	await create_timer(0.18).timeout
	game.queue_free()
	await process_frame
	if not okay:push_error("Malviya station placement, material budget or Smooth exclusion failed")
	else:print("PASS: mapped Malviya Gate 1 canopy, ",triangles," triangles, ",surfaces," surfaces and no added Smooth landmark")
	quit(0 if okay else 1)
