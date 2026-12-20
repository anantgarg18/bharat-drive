extends SceneTree
const Catalog = preload("res://scripts/catalog.gd")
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
	var sequence := Gearbox.new()
	sequence.toggle(0.0)
	sequence.shift(1,0.0)
	var expected_gears := [1,0,-1,0,1,2]
	for i in range(expected_gears.size()):
		var expected: int = expected_gears[i]
		sequence.shift(-1 if i<3 else 1,0.0)
		if sequence.gear != expected:
			push_error("Manual sequential shift failed")
			quit(1)
			return
	sequence.gear = 0
	sequence.shift(-1,12.0)
	if sequence.gear != 0 or sequence.step(0.0,0.1,true,false) != 0.0:
		push_error("Neutral propelled or selected reverse at speed")
		quit(1)
		return
	auto = Gearbox.new()
	v = 12.0
	var stopped_frames := 0
	for frame in range(120):
		v = auto.step(v,1.0/60.0,false,true)
		if v == 0.0:stopped_frames += 1
		if v < 0.0:break
	if stopped_frames < 12 or v >= 0.0 or auto.gear != -1:
		push_error("Automatic brake did not stop and hold before reversing")
		quit(1)
		return
	v = -4.0
	var crossed_zero := false
	for frame in range(90):
		v = auto.step(v,1.0/60.0,true,false)
		if v == 0.0:crossed_zero = true
		if v > 0.0:break
	if not crossed_zero or v <= 0.0 or auto.gear != 1:
		push_error("Automatic accelerator did not stop reverse before driving forward")
		quit(1)
		return
	var bus:=Gearbox.new()
	var handling:=Catalog.handling(4)
	bus.speed_factor=Catalog.TOPS[4]/300.0
	bus.pull_scale=handling.x
	bus.brake_scale=handling.y
	if bus.step(0.0,1.0,true,false)>=auto.step(0.0,1.0,true,false) or bus.step(20.0,0.5,false,true)<=auto.step(20.0,0.5,false,true):
		push_error("Heavy vehicle did not pull and brake more gradually")
		quit(1)
		return
	v=12.0
	stopped_frames=0
	for frame in range(180):
		v=bus.step(v,1.0/60.0,false,true)
		if v==0.0:stopped_frames+=1
		if v<0.0:break
	if stopped_frames<12 or v>=0.0 or bus.gear!=-1:
		push_error("Heavy vehicle reversed before the automatic stop-and-hold")
		quit(1)
		return
	print("PASS: automatic 300 km/h, manual six gears, gear limit, braking, reverse")
	quit(0)
