extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var classic=preload("res://main.tscn").instantiate()
	root.add_child(classic)
	classic._resume()
	classic.set_physics_process(false)
	classic.quality=1
	classic.apply_quality()
	classic.hud.hide()
	var camera:=Camera3D.new()
	classic.add_child(camera)
	camera.current=true
	camera.position=Vector3(-584.0,2.65,-95.0)
	camera.look_at(Vector3(-570.0,2.15,-80.1))
	if not await save_view("classic-v36-market.png"):
		quit(1)
		return
	classic.car.stop_audio()
	await create_timer(0.15).timeout
	classic.queue_free()
	await process_frame

	var ncr=preload("res://atlas.tscn").instantiate()
	root.add_child(ncr)
	await process_frame
	if not ncr.loaded:
		push_error("The offline atlas is required for the New Colony capture")
		quit(1)
		return
	ncr.set_physics_process(false)
	ncr.screen.hide()
	ncr.quality=1
	ncr.apply_quality()
	var road:=Vector3(-9919.385,0.05,2638.054)
	ncr.car.position=road
	ncr.world.update_around(road,true)
	ncr.camera.position=Vector3(-9914.52,1.95,2629.68)
	ncr.camera.look_at(Vector3(-9904.57,4.05,2633.86))
	if not await save_view("atlas-v36-new-colony.png"):
		quit(1)
		return
	await ncr.close_game()

func save_view(filename: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(filename)==OK:return true
	push_error("Could not save "+filename)
	return false
