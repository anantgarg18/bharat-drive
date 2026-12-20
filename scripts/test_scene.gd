extends SceneTree
func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var game = preload("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.menu.visible:
		push_error("Main menu not visible")
		quit(1)
		return
	game._resume()
	game.car.reset_car()
	game.car.transmission.automatic = true
	game.career.health = 100.0
	game.career.fuel = 100.0
	game.hud.fingers[99] = "gas"
	for i in range(60):
		await physics_frame
	game.hud.fingers.clear()
	if game.car.speed<2.0:
		push_error("Scene driving integration failed")
		quit(1)
		return
	game._open_menu()
	for i in range(24):
		game._select_vehicle(i,i%12)
		if game.car.model!=i or game.car.wheels.is_empty():
			push_error("Garage vehicle selection failed")
			quit(1)
			return
		if i==6:
			var front_wheels:=0
			for wheel in game.car.wheels:
				if wheel.get_meta("front",false):front_wheels+=1
			if game.car.wheels.size()!=3 or front_wheels!=1:
				push_error("City Auto lost its three wheels or front steering pivot")
				quit(1)
				return
	for i in range(5):
		game._cycle_weather()
	for i in range(4):
		game._switch_camera()
	game._start_mission(0)
	if not game.marker.visible:
		push_error("Mission waypoint is missing")
		quit(1)
		return
	game._cancel_mission()
	game._resume()
	game._toggle_map()
	if not game.hud.expanded_map:
		quit(1)
		return
	game._toggle_map()
	game.car.stop_audio()
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame
	# Let the audio mixer consume queued stop commands before engine shutdown.
	await create_timer(0.15).timeout
	print("PASS: scene, garage, weather, driving, map and waypoint")
	quit(0)
