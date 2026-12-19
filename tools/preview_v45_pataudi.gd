extends SceneTree

const Featured=preload("res://scripts/featured_gurugram.gd")

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.spawn_place(Featured.PLACES[1])
	game.weather=3
	game.cycle_weather()
	game.screen.open_search()
	game.screen.quick_search("Pataudi Road West")
	var ok:=await screenshot("search")
	for place in game.atlas.search("Pataudi Road West, Gurugram"):
		if place[0]!="Pataudi Road West, Gurugram":continue
		game.set_destination(place)
		await process_frame
		game.screen.active_route_map.fit_route()
		ok=await screenshot("route") and ok
		game.spawn_place(place)
		game.camera_mode=0
		game.update_camera(1.0)
		ok=await screenshot("drive") and ok
		break
	if not ok:push_error("Could not save Pataudi Road West gameplay captures")
	await game.close_game()

func screenshot(view: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	return root.get_texture().get_image().save_png(dir.path_join("atlas-v45-%s.png"%view))==OK
