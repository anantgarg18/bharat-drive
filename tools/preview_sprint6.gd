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
	var point:=Vector2(6725,4338)
	game.car.teleport(point,2.75)
	game.world.update_around(game.car.position,true)
	game.camera.position=game.car.position+Vector3(-11,24,17)
	game.camera.look_at(game.car.position)
	if not await save_frame("atlas-s6-nagpal.png"):return
	point=Vector2(8690.53,-4562.65)
	for view in [[1,"compact"],[3,"terrain"],[10,"metro"]]:
		game.car.select_vehicle(view[0],1 if view[0]==1 else 2)
		game.car.teleport(point,0.5)
		game.world.update_around(game.car.position,true)
		game.camera.position=game.car.position+Vector3(3.8,2.3,-5.5)
		game.camera.look_at(game.car.position+Vector3(0,0.65,0))
		if not await save_frame("atlas-s6-"+view[1]+".png"):return
	game.camera_mode=1
	game.car.speed=11.1
	game.car.set_cockpit(true)
	game.update_camera(1.0)
	game.screen.queue_redraw()
	if not await save_frame("atlas-s6-cockpit.png"):return
	await game.close_game()

func save_frame(filename: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(filename)==OK:return true
	push_error("Screenshot could not be saved: "+filename)
	quit(1)
	return false
