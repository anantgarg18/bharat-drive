extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.screen.hide()
	game.car.teleport(Vector2(-2298.95,-757.17),0.6)
	game.world.update_around(game.car.position,true)
	var success:=true
	for vehicle in [[6,"city-auto"],[7,"ridge-pickup"]]:
		game.car.select_vehicle(vehicle[0],3)
		for weather in [[3,"day"],[1,"night"]]:
			game.weather=weather[0]
			game.cycle_weather()
			game.car.set_headlights(weather[1]=="night")
			game.car.set_cockpit(false)
			game.camera.position=game.car.global_transform*Vector3(-3.9,1.85,-4.9)
			game.camera.look_at(game.car.position+Vector3(0,0.95,0))
			success=await screenshot(vehicle[1],weather[1],"exterior") and success
			game.camera_mode=1
			game.car.set_cockpit(true)
			if is_instance_valid(game.car.cabin):
				game.car.cabin.update_instruments(0.0,0.0,850.0,0,true,game.car.effective_speed_cap())
			game.update_camera(1.0)
			success=await screenshot(vehicle[1],weather[1],"cockpit") and success
	if not success:push_error("One or more utility fleet screenshots could not be saved")
	await game.close_game()

func screenshot(vehicle: String, weather: String, view: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	return root.get_texture().get_image().save_png(dir.path_join("atlas-v37-%s-%s-%s.png"%[vehicle,weather,view]))==OK
