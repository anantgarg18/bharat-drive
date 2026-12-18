extends SceneTree
const Driver = preload("res://scripts/driver.gd")
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	for cycle in range(4):
		var car = Driver.new()
		root.add_child(car)
		if car.engine_audio.stream == null or not car.engine_audio.playing:
			push_error("Engine loop did not start")
			quit(1)
			return
		await create_timer(0.1).timeout
		car.honk()
		car.stop_audio()
		if car.engine_audio.playing or car.horn_audio.playing or car.engine_audio.stream != null:
			push_error("Vehicle audio did not stop")
			quit(1)
			return
		await create_timer(0.15).timeout
		car.queue_free()
		await process_frame
	print("PASS: four engine and horn playback teardown cycles")
	quit(0)
