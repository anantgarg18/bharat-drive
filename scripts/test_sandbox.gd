extends SceneTree
func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var game = preload("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.career.cash = 777
	game.career.start(4)
	game.career.stage = 1
	game.career.health = 33.0
	game._set_play_mode(true)
	if not game.career.sandbox or game.career.mission != -1:
		quit(1)
		return
	game.career.cash = 0
	game.career.impact(100)
	game.career.advance(Vector2.ZERO,40,100)
	if game.career.fuel != 100.0 or game.career.health != 100.0:
		quit(1)
		return
	game.career.service()
	if game.career.cash != 0: 
		quit(1)
		return
	game.career.traffic_density = 0
	game.apply_sandbox()
	if game.traffic.active_count != 0:
		quit(1)
		return
	game._sandbox_option("ghost")
	if game.car.collision_mask != 1:
		quit(1)
		return
	game._spawn_at(3)
	if absf(game.car.position.z+570.0)>0.1:
		quit(1)
		return
	game._spawn_at(6)
	if absf(game.car.position.z-500.0)>0.1:
		quit(1)
		return
	game.menu.open_page(1)
	game.menu.choose(9)
	game.menu.choose_paint(11)
	await process_frame
	game._set_destination(Vector2(125,406))
	if not game.career.has_destination or not game.marker.visible or game.career.free_destination.y!=400.0:
		quit(1)
		return
	game._resume()
	game._photo_mode()
	game._orbit_photo(0.3)
	if not game.hud.photo_mode:
		quit(1)
		return
	game._photo_mode()
	game._open_menu()
	game.set_physics_process(false)
	game._select_vehicle(0,0)
	game.career.ghost=false
	game.career.unlimited_drive=true
	game.career.unlimited_preset=5
	game.apply_sandbox()
	game.car.teleport(Vector2(-5,820),0)
	await physics_frame
	var measured:=0.0
	for frame in range(1600):
		var before: Vector3=game.car.position
		game.car.drive(1.0/60.0,true,false,false,false)
		measured=maxf(measured,game.car.position.distance_to(before)*216.0)
		if measured>=499.97 or game.car.collision_events>0:break
	if absf(measured-500.0)>0.08 or game.hud.max_speed!=500.0 or game.car.collision_events>0:
		push_error("Classic Free Drive did not safely reach 500 km/h on the boulevard")
		quit(1)
		return
	game.career.save()
	var restored=game.career.get_script().new()
	restored.sandbox=true
	restored.restore()
	if not restored.unlimited_drive or restored.unlimited_preset!=5:
		push_error("Unlimited Free Drive settings did not survive profile reload")
		quit(1)
		return
	print("PASS: Classic central boulevard %.3f km/h measured by displacement and speed limit saved"%measured)
	game._set_play_mode(false)
	if game.career.cash!=777 or game.career.mission!=4 or game.career.stage!=1 or game.career.health!=33.0:
		push_error("Career profile was modified by sandbox")
		quit(1)
		return
	if game.car.collision_mask!=5 or game.traffic.active_count!=24:
		quit(1)
		return
	game.car.stop_audio()
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame
	await create_timer(0.15).timeout
	print("PASS: sandbox isolated, unlimited service, settings, spawn and traffic")
	quit(0)
