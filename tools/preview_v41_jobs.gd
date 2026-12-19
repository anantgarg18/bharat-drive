extends SceneTree

const Featured=preload("res://scripts/featured_gurugram.gd")
const Jobs=preload("res://scripts/ncr_jobs.gd")

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.spawn_place(Featured.PLACES[3])
	game.weather=3
	game.cycle_weather()
	game.update_camera(1.0)
	if not game.screen.has_method("open_jobs"):
		game.screen.open_pause()
		await screenshot("jobs")
		await game.close_game()
		return
	game.screen.open_jobs()
	var success:=await screenshot("jobs")
	for definition in [[Jobs.Type.SHUTTLE,"shuttle"],[Jobs.Type.CARGO,"cargo"]]:
		if not game.begin_job(definition[0]):
			push_error("Could not start the preview mission")
			break
		var origin: Vector2=game.jobs.pickup
		var destination: Vector2=game.jobs.dropoff
		var heading:=(destination-origin).normalized()
		game.car.teleport(origin,atan2(-heading.x,-heading.y))
		game.world.update_around(game.car.position,true)
		game.update_job(0.9)
		game.update_camera(1.0)
		success=await screenshot(definition[1]) and success
	if not success:push_error("Could not save the mission gameplay previews")
	await game.close_game()

func screenshot(view: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	return root.get_texture().get_image().save_png(dir.path_join("atlas-v41-%s.png"%view))==OK
