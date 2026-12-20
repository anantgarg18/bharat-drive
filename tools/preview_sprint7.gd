extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.loaded:
		push_error("NCR data required for captures")
		quit(1)
		return
	game.set_physics_process(false)
	game.car.teleport(Vector2(4055,-5660),2.75)
	game.world.update_around(game.car.position,true)
	game.camera.position=game.car.position+Vector3(3,39,21)
	game.camera.look_at(game.car.position)
	if not await save_frame("atlas-s7-nelson.png"):return
	var point:=Vector2(8690.53,-4562.65)
	for view in [[2,"sedan"],[8,"van"]]:
		# Keep render settings and the camera identical across checkpoints.
		if game.car.has_method("set_smooth_exterior"):
			game.car.set_smooth_exterior(view[0]==2)
		game.car.select_vehicle(view[0],1)
		game.car.teleport(point,0.5)
		game.world.update_around(game.car.position,true)
		game.camera.position=game.car.position+Vector3(4.7,2.55,-6.35)
		game.camera.look_at(game.car.position+Vector3(0,0.85,0))
		if not await save_frame("atlas-s7-"+view[1]+".png"):return
	await game.close_game()

func save_frame(filename: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(filename)==OK:return true
	push_error("Screenshot could not be saved: "+filename)
	quit(1)
	return false
