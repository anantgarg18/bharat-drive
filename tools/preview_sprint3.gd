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
		["atlas-s3-delhi.png",Vector3(8690.53,0.05,-4562.65),Vector3(8,18,14)],
		["atlas-s3-gurugram.png",Vector3(-9230,0.05,3860),Vector3(3,15,21)],
		["atlas-s3-mahipalpur.png",Vector3(1642.42,6.05,-5532.70),Vector3(22,15,12)],
		["atlas-s3-masoodpur.png",Vector3(3271.06,6.05,-4368.50),Vector3(20,17,13)]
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
			push_error("Could not save Sprint III screenshot")
			quit(1)
			return
	await game.close_game()
