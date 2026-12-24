extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.screen.open_progression()
	var success:=await screenshot("available")
	for job in range(2):
		if not game.begin_job(job):
			success=false
			break
		game.car.teleport(game.jobs.pickup,0.0)
		game.update_job(0.9)
		game.car.teleport(game.jobs.dropoff,0.0)
		game.update_job(0.9)
	game.screen.open_progression()
	success=await screenshot("unlocked") and success
	game.choose_vehicle(7,3,Vector2i(3,3))
	game.screen.open_garage()
	success=await screenshot("garage") and success
	if not success:push_error("Could not validate the progression renders")
	await game.close_game()

func screenshot(view: String) -> bool:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	return root.get_texture().get_image().save_png(dir.path_join("atlas-v47-%s.png"%view))==OK
