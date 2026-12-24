extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.screen.open_search()
	var ok:=await screenshot("places")
	game.screen.quick_search("Malviya Nagar Metro Station, Delhi")
	game.set_destination(game.atlas.search("Malviya Nagar Metro Station, Delhi")[0])
	game.screen.active_route_map.fit_route()
	ok=await screenshot("route") and ok
	game.screen.open_settings()
	ok=await screenshot("settings") and ok
	if not ok:push_error("Could not save interface previews")
	await game.close_game()

func screenshot(view: String) -> bool:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	var suffix:="wide" if root.size.x>root.size.y*2 else "landscape"
	return root.get_texture().get_image().save_png(dir.path_join("atlas-v46-%s-%s.png"%[view,suffix]))==OK
