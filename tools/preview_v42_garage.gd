extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.choose_vehicle(7,3)
	game.screen.open_garage()
	var success:=await screenshot("factory")
	if game.screen.get("cosmetic_preview")!=null:
		game.screen.cosmetic_preview=Vector2i(1,1)
		game.screen.show_garage()
		success=await screenshot("matte") and success
		game.screen.cosmetic_preview=Vector2i(2,2)
		game.screen.show_garage()
		success=await screenshot("gloss") and success
	if not success:push_error("Could not save the garage cosmetic previews")
	await game.close_game()

func screenshot(view: String) -> bool:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	return root.get_texture().get_image().save_png(dir.path_join("atlas-v42-%s.png"%view))==OK
