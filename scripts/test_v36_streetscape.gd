extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var classic=preload("res://main.tscn").instantiate()
	root.add_child(classic)
	classic.set_physics_process(false)
	var arcade: MultiMeshInstance3D=classic.world.arcade_detail
	if not is_instance_valid(arcade) or arcade.multimesh.instance_count<3 or arcade.multimesh.mesh.get_surface_count()>6:
		await finish(classic,"Classic arcade exceeded its material budget or was not instanced")
		return
	print("Classic market arcade placements: ",classic.world.classic_arcades.size(),"; first: ",classic.world.classic_arcades[0])
	classic.world.set_streetscape_detail(0)
	if arcade.is_visible_in_tree():
		await finish(classic,"The Classic arcade submitted optional geometry on Smooth")
		return
	classic.world.set_streetscape_detail(1)
	if not arcade.is_visible_in_tree():
		await finish(classic,"The Classic arcade failed to reappear on Balanced")
		return
	await retire(classic)
	var ncr=preload("res://atlas.tscn").instantiate()
	root.add_child(ncr)
	ncr.set_physics_process(false)
	await process_frame
	var neighborhood:=Vector3(-9919.385,0.05,2638.054)
	ncr.world.set_quality(1,neighborhood)
	ncr.world.update_around(neighborhood,true)
	var lattice_count:=0
	for chunk in ncr.world.chunks.values():
		var lattice: Node3D=chunk.get_node_or_null("ColonyLattice")
		if lattice==null:continue
		var passes:=0
		for instance in lattice.get_children():
			passes+=instance.multimesh.mesh.get_surface_count()
			lattice_count+=instance.multimesh.instance_count
		if passes>6 or lattice.get_meta("placements").size()>8:
			await finish(ncr,"New Colony lot exceeded its architectural batch budget")
			return
		print("New Colony lattice positions: ",lattice.get_meta("placements"))
	if lattice_count==0:
		await finish(ncr,"New Colony route has no visible optional facade meshes")
		return
	ncr.world.set_quality(0,neighborhood)
	for chunk in ncr.world.chunks.values():
		if chunk.has_node("ColonyLattice"):
			await finish(ncr,"New Colony optional geometry is resident on Smooth")
			return
	print("PASS: two architecture routes, zero Smooth detail and bounded Balanced batches")
	await finish(ncr,"")

func retire(game: Node) -> void:
	game.car.stop_audio()
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame

func finish(game: Node,error: String) -> void:
	await retire(game)
	if not error.is_empty():push_error(error)
	quit(0 if error.is_empty() else 1)
