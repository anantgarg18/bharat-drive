extends SceneTree
const Career = preload("res://scripts/career.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Gearbox = preload("res://scripts/transmission.gd")

func _initialize() -> void:
	var c := Career.new()
	for i in range(Career.TITLES.size()):
		c.start(i)
		var stops := c.route(i)
		for p in stops:
			c.advance(p,0.0,0.1)
		if c.mission != -1 or not c.completed.has(i):
			push_error("Career progression failed")
			quit(1)
			return
	if c.completed.size()!=50 or c.cash<=2500:
		quit(1)
		return
	c.impact(80)
	if c.health!=20.0:
		quit(1)
		return
	c.service()
	if c.health!=100.0 or c.fuel!=100.0:
		quit(1)
		return
	for i in range(Catalog.TOPS.size()):
		var box := Gearbox.new()
		box.speed_factor = Catalog.TOPS[i]/300.0
		var v := 0.0
		for n in range(3600):
			v = box.step(v,1.0/60.0,true,false)
		if absf(v*3.6-Catalog.TOPS[i])>0.02:
			push_error("Vehicle speed test failed")
			quit(1)
			return
	print("PASS: 50 jobs and twenty-four vehicles")
	quit(0)
