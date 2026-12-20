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
	var args:=OS.get_cmdline_user_args()
	if args.has("--bus") or args.has("--truck"):
		var truck:=args.has("--truck")
		game._select_vehicle(5 if truck else 4,2)
		var position:=Vector3(-405,0.05,45)
		game.car.position=position
		game.car.rotation.y=0.0
		game._physics_process(1.0/60.0)
		camera.position=position+Vector3(-9,4,-10)
		camera.look_at(position+Vector3(0,1.7,0))
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("atlas-s4-truck.png" if truck else "atlas-s3-bus.png")!=OK:
			push_error("Could not save fleet capture")
			quit(1)
			return
		await game.close_game()
		return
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
