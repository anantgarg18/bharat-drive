extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._resume()
	game.set_physics_process(false)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.current=true
	for view in [["classic-market.png",Vector3(-405,0.05,45)],["classic-office.png",Vector3(595,0.05,45)]]:
		var position: Vector3=view[1]
		game.car.position=position
		camera.position=position+Vector3(4,5.7,9)
		camera.look_at(position+Vector3(0,2.8,-18),Vector3.UP)
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(view[0])!=OK:
			push_error("Could not save Classic district capture")
			quit(1)
			return
	await game.close_game()
