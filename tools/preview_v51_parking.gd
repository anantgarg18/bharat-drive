extends SceneTree

const Parking=preload("res://scripts/parking_practice.gd")

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.weather=3
	game.cycle_weather()
	game.car.select_vehicle(1,4)
	game.car.teleport(Parking.APPROACH.lerp(Parking.BAY,0.62),Parking.YAW)
	game.world.update_around(game.car.position,true)
	game.screen.open_jobs()
	var okay:=await screenshot("jobs")
	game.start_parking()
	game.camera.position=game.car.global_transform*Vector3(3.6,4.2,6.0)
	game.camera.look_at(Vector3(Parking.BAY.x,0.35,Parking.BAY.y))
	okay=await screenshot("approach") and okay
	game.screen.open_route_map()
	okay=await screenshot("map") and okay
	if not okay:push_error("Parking gameplay preview failed")
	await game.close_game()

func screenshot(view: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	return root.get_texture().get_image().save_png(dir.path_join("atlas-v51-parking-%s.png"%view))==OK
