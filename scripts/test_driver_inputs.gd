extends SceneTree
const Driver = preload("res://scripts/driver.gd")

func _initialize() -> void:
	var car = Driver.new()
	car.speed = 12.0
	car.position = Vector3(2.0, 0.05, 3.0)
	for interval in [0.0, -1.0, INF, NAN]:
		car.drive(interval, true, false, true, false)
		if car.speed != 12.0 or car.position != Vector3(2.0, 0.05, 3.0):
			push_error("Invalid time step changed vehicle state")
			car.free()
			quit(1)
			return
	car.free()
	print("PASS: invalid physics intervals preserve vehicle state")
	quit(0)
