extends SceneTree

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game = load("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.loaded or game.atlas.grades.segments.is_empty():
		push_error("Flyover preview requires the pilot corridor")
		quit(1)
		return
	var deck := Vector2(-1894.48,581.81)
	game.car.position=Vector3(deck.x+4.6,6.05,deck.y+7.0)
	game.car.rotation.y=0.63
	game.world.update_around(game.car.position,true)
	game.traffic.reset_nearby()
	game.set_physics_process(false)
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.position=Vector3(deck.x+32,20,deck.y-5)
	camera.look_at(Vector3(deck.x,3,deck.y),Vector3.UP)
	camera.current=true
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("atlas-flyover-crossing.png")!=OK:
		push_error("Could not save flyover capture")
		quit(1)
		return
	camera.position=game.car.position+Vector3(5,3.9,8)
	camera.look_at(game.car.position+Vector3(-8,0,-12),Vector3.UP)
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("atlas-flyover-deck.png")!=OK:
		push_error("Could not save flyover deck capture")
		quit(1)
		return
	game.choose_vehicle(6,5)
	camera.position=game.car.position+Vector3(4.5,2.3,-2.9)
	camera.look_at(game.car.position+Vector3(0,0.75,0),Vector3.UP)
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("atlas-city-auto.png")!=OK:
		push_error("Could not save City Auto capture")
		quit(1)
		return
	await game.close_game()
