extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.weather=3
	game.cycle_weather()
	var anchor:=Vector3(8749.85,0.05,-4402.35)
	game.car.teleport(Vector2(8721,-4406),0.14)
	game.world.update_around(anchor,true)
	game.screen.hide()
	game.camera.position=anchor+Vector3(-24,4.2,8)
	game.camera.look_at(anchor+Vector3(1.2,1.7,0.3))
	var ok:=await screenshot("street")
	game.camera.position=anchor+Vector3(-13,5.5,8)
	game.camera.look_at(anchor+Vector3(0,1.75,0))
	ok=await screenshot("entrance") and ok
	if not ok:push_error("Could not save the Malviya metro images")
	await game.close_game()

func screenshot(view: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	return root.get_texture().get_image().save_png(dir.path_join("atlas-v51-malviya-%s.png"%view))==OK
