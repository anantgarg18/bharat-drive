extends SceneTree
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for frame in range(120):
		await physics_frame
	game.car.stop_audio()
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame
	print("PASS: main scene smoke and audio teardown")
	quit(0)
