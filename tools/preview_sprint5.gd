extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game = load("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.loaded:
		push_error("Atlas unavailable")
		quit(1)
		return
	game.set_physics_process(false)
	var camera:=Camera3D.new()
	game.add_child(camera)
	camera.current=true
	var scenes := [
		["atlas-s5-road-delhi.png",Vector3(1286.4,0.05,-6087.5),Vector3(4,27,29)],
		["atlas-s5-road-gurugram.png",Vector3(-8681,0.05,3430),Vector3(13,26,25)],
		["atlas-s5-delhi-district.png",Vector3(8690.53,0.05,-4562.65),Vector3(8,18,14)],
	]
	for scene in scenes:
		var position: Vector3=scene[1]
		game.car.position=position
		game.world.update_around(position,true)
		camera.position=position+scene[2]
		camera.look_at(position,Vector3.UP)
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(scene[0])!=OK:
			push_error("Could not save Sprint V screenshot")
			quit(1)
			return
	await game.close_game()
