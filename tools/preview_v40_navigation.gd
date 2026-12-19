extends SceneTree

const Featured=preload("res://scripts/featured_gurugram.gd")

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.spawn_place(Featured.PLACES[2])
	game.update_camera(1.0)
	game.screen.open_search()
	game.screen.quick_search("Sector 7 Centre")
	var success:=await screenshot("search")
	for place in game.atlas.search("Sector 7 Centre"):
		if place[0]=="Sector 7 Centre, Gurugram":
			game.set_destination(place)
			await process_frame
			game.screen.active_route_map.fit_route()
			success=await screenshot("route") and success
			break
	if not success:push_error("Could not save the navigation renders")
	await game.close_game()

func screenshot(view: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	return root.get_texture().get_image().save_png(dir.path_join("atlas-v40-%s.png"%view))==OK
