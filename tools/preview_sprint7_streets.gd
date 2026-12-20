extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.loaded:
		push_error("NCR data required for captures")
		quit(1)
		return
	game.set_physics_process(false)
	for shot in [
		["delhi",Vector3(8681.68,1.45,-4515.62),Vector3(7.3,2.7,4.6)],
		["gurugram",Vector3(-2180.66,1.55,-700.12),Vector3(-5.4,2.8,8.6)],
		["pataudi",Vector3(-10037.5,0.12,4059),Vector3(-6,40,18)],
	]:
		var subject: Vector3=shot[1]
		game.car.teleport(Vector2(subject.x+16.0,subject.z),0.0)
		game.world.update_around(game.car.position,true)
		game.camera.position=subject+shot[2]
		game.camera.look_at(subject)
		if not await save_frame("atlas-s7-"+shot[0]+".png"):return
	game.car.stop_audio()
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	var classic=preload("res://main.tscn").instantiate()
	root.add_child(classic)
	await process_frame
	classic._resume()
	classic.set_physics_process(false)
	var camera:=Camera3D.new()
	classic.add_child(camera)
	camera.current=true
	camera.position=Vector3(-596,3.6,148)
	camera.look_at(Vector3(-586.3,1.9,137))
	if not await save_frame("atlas-s7-classic.png"):return
	await classic.close_game()

func save_frame(filename: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(filename)==OK:return true
	push_error("Screenshot could not be saved: "+filename)
	quit(1)
	return false
