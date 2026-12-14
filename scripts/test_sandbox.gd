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
	game._set_play_mode(false)
	if game.career.cash!=777 or game.career.mission!=4 or game.career.stage!=1 or game.career.health!=33.0:
		push_error("Career profile was modified by sandbox")
		quit(1)
		return
	if game.car.collision_mask!=5 or game.traffic.active_count!=24:
		quit(1)
		return
	game.queue_free()
	await process_frame
	print("PASS: sandbox isolated, unlimited service, settings, spawn and traffic")
	quit(0)
