extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.car.teleport(Vector2(-2298.95,-757.17),0.6)
	game.world.update_around(game.car.position,true)
	game.camera_mode=3
	game.update_camera(1.0)
	game.traffic.set_density(24)
	game.quality=2
	game.apply_quality()
	game.traffic.detail_budget=0
	game.traffic_schedule.enabled=true
	var label:=Label.new()
	label.position=Vector2(28,26)
	label.add_theme_font_size_override("font_size",23)
	label.add_theme_color_override("font_outline_color",Color.BLACK)
	label.add_theme_constant_override("outline_size",7)
	game.get_child(0).add_child(label)
	game.screen.hide()
	var passed:=true
	for item in [[60.0,"overnight"],[450.0,"commute"]]:
		game.traffic.reset_nearby()
		game.traffic.rng.seed=279
		game.traffic_schedule.minute=item[0]
		game.traffic_schedule.allowance=0.0
		for frame in range(950):
			game.update_traffic_schedule(0.1)
			game.traffic.tick(0.1)
		var present:=0
		for npc in game.traffic.cars:
			if npc.visible:present+=1
		label.text="%s  |  %d active vehicles within the traffic simulation"%[game.traffic_schedule.display(),present]
		passed=await save(item[1]) and passed
	label.hide()
	game.screen.show()
	game.screen.open_settings()
	await process_frame
	for button in game.screen.body.find_children("*","Button",true,false):
		if button.text.begins_with("Traffic schedule"):
			game.screen.settings_scroll.ensure_control_visible(button)
			break
	passed=await save("settings") and passed
	if not passed:push_error("Could not save traffic schedule renders")
	await game.close_game()

func save(suffix: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	return root.get_texture().get_image().save_png(dir.path_join("atlas-v48-traffic-%s.png"%suffix))==OK
