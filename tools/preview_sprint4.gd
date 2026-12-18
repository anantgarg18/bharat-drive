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
		["atlas-s4-delhi.png",Vector3(8690.53,0.05,-4562.65),Vector3(8,18,14)],
		["atlas-s4-gurugram.png",Vector3(-9230,0.05,3860),Vector3(3,15,21)],
		["atlas-s4-portal.png",Vector3(-1946.7,-2.15,438.9),Vector3(-23,17,-27)],
		["atlas-s4-tunnel.png",Vector3(-1929.1,-5.95,506.5),Vector3(-0.8,2.5,-4.0)],
	]
	if OS.get_cmdline_user_args().has("--baseline"):
		scenes[2][1].y=0.05
		scenes[3][1].y=0.05
	for scene in scenes:
		var position: Vector3=scene[1]
		game.car.position=position
		game.world.update_around(position,true)
		camera.position=position+scene[2]
		camera.look_at(position,Vector3.UP)
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(scene[0])!=OK:
			push_error("Could not save Sprint IV screenshot")
			quit(1)
			return
	await game.close_game()
