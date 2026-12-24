extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.quality=0
	game.apply_quality()
	game.weather=3
	game.cycle_weather()
	game.screen.hide()
	game.car.teleport(Vector2(-2298.95,-757.17),0.6)
	game.world.update_around(game.car.position,true)
	game.car.select_vehicle(21,3)
	var success:=true
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	for view in [["front",Vector3(-3.9,1.74,-4.6)],["rear",Vector3(3.6,1.85,4.5)]]:
		game.camera.position=game.car.global_transform*view[1]
		game.camera.look_at(game.car.position+Vector3(0,0.65,0))
		await process_frame
		await RenderingServer.frame_post_draw
		var output:=dir.path_join("atlas-v51-aero-%s.png"%view[0])
		success=root.get_texture().get_image().save_png(output)==OK and success
	game.camera_mode=1
	game.car.set_cockpit(true)
	game.update_camera(1.0)
	await process_frame
	await RenderingServer.frame_post_draw
	success=root.get_texture().get_image().save_png(dir.path_join("atlas-v51-aero-cockpit.png"))==OK and success
	if not success:
		push_error("Could not save the Aero Coupe screenshots")
	await game.close_game()
