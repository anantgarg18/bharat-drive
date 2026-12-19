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
	game.quality=0
	game.apply_quality()
	game.car.select_vehicle(22,3)
	game.weather=3
	game.cycle_weather()
	game.camera.position=game.car.global_transform*Vector3(-3.9,1.85,-4.9)
	game.camera.look_at(game.car.position+Vector3(0,0.95,0))
	var primitives:=PackedInt32Array()
	var draws:=PackedInt32Array()
	for frame in range(8):
		await process_frame
		await RenderingServer.frame_post_draw
		primitives.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	primitives.sort()
	draws.sort()
	print("CROWN SMOOTH RENDER | primitives ",primitives[4]," | draws ",draws[4]," | chunks ",game.world.chunks.size())
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	if root.get_texture().get_image().save_png(dir.path_join("atlas-v39-smooth-crown.png"))!=OK:
		push_error("Could not save the Smooth render")
	await game.close_game()
