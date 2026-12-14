extends SceneTree
const Gearbox = preload("res://scripts/transmission.gd")

func _initialize() -> void:
	var auto := Gearbox.new()
	var v := 0.0
	for i in range(3600):
		v = auto.step(v,1.0/60.0,true,false)
	if absf(v*3.6-300.0)>0.01 or auto.gear != 6:
		push_error("Automatic gearbox failed to achieve 300 km/h")
		quit(1)
		return
	var manual := Gearbox.new()
	manual.toggle(0.0)
	v = 0.0
	for i in range(1200):
		v = manual.step(v,1.0/60.0,true,false)
	if absf(v*3.6-65.0)>0.01 or manual.gear != 1:
		push_error("Manual first gear limiter failed")
		quit(1)
		return
	for i in range(5):
		manual.shift(1,v)
	for i in range(3600):
		v = manual.step(v,1.0/60.0,true,false)
	if absf(v*3.6-300.0)>0.01 or manual.gear != 6:
		push_error("Manual sixth gear failed to achieve 300 km/h")
		quit(1)
		return
	for i in range(600):
		v = manual.step(v,1.0/60.0,false,true)
	if absf(v)>0.01:
		push_error("Brakes failed")
		quit(1)
		return
	for i in range(7):
		manual.shift(-1,v)
	for i in range(120):
		v = manual.step(v,1.0/60.0,true,false)
	if manual.gear != -1 or v >= 0.0:
		push_error("Manual reverse failed")
		quit(1)
		return
	print("PASS: automatic 300 km/h, manual six gears, gear limit, braking, reverse")
	quit(0)
