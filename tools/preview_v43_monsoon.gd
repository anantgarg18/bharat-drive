extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.screen.close_panel()
	game.car.teleport(Vector2(-2298.95,-757.17),0.6)
	game.world.update_around(game.car.position,true)
	game.update_camera(1.0)
	var success:=true
	for case in [[0,"day"],[2,"night"]]:
		game.weather=posmod(case[0]-1,4)
		game.cycle_weather()
		success=await screenshot(case[1],"dry") and success
		game.toggle_monsoon()
		game.update_monsoon(6.0)
		success=await screenshot(case[1],"monsoon") and success
		game.toggle_monsoon()
		game.update_monsoon(9.5)
	if not success:push_error("Could not save the daytime and night-time monsoon screenshots")
	await game.close_game()

func screenshot(time_of_day: String,condition: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	return root.get_texture().get_image().save_png(dir.path_join("atlas-v43-%s-%s.png"%[time_of_day,condition]))==OK
