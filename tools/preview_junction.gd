extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	var game = load("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.loaded:
		push_error("NCR atlas unavailable for junction capture")
		quit(1)
		return
	# A mapped residential T-junction near Malviya Nagar.
	var position := Vector3(8690.53,0.05,-4562.65)
	game.car.position=position+Vector3(0,0,9)
	game.world.update_around(position,true)
	game.set_physics_process(false)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.position=position+Vector3(8,22,20)
	camera.look_at(position,Vector3.UP)
	camera.current=true
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("atlas-junction.png")!=OK:
		push_error("Could not save junction capture")
		quit(1)
		return
	await game.close_game()
