extends SceneTree
# Fixed poses measured from the offline road graph for matched render comparisons.
const SHOTS := [
	["cyber-city",Vector2(-2298.95,-757.17),Vector2(0.806927,0.590651)],
	["sector-4",Vector2(-10279.03,1696.521),Vector2(-0.556697,-0.830716)],
	["sector-7",Vector2(-10481.13,2766.213),Vector2(0.887715,-0.460394)],
	["new-colony",Vector2(-9919.385,2638.054),Vector2(-0.135228,0.990814)],
]

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.loaded:
		push_error("NCR data required for Gurugram capture")
		quit(1)
		return
	game.set_physics_process(false)
	game.car.select_vehicle(1,1)
	for shot in SHOTS:
		var start: Vector2=shot[1]
		var heading: Vector2=shot[2]
		var forward:=Vector3(heading.x,0.0,heading.y)
		var side:=forward.cross(Vector3.UP)
		game.car.teleport(start,atan2(-heading.x,-heading.y))
		game.weather=3
		game.cycle_weather()
		game.world.update_around(game.car.position,true)
		game.screen.queue_redraw()
		var origin: Vector3=game.car.position
		game.camera.position=origin-forward*8.0+side*2.7+Vector3.UP*1.68
		game.camera.look_at(origin+forward*22.0+Vector3.UP*2.0)
		if not await save_frame(shot[0],"street"):return
		game.camera_mode=1
		game.car.set_cockpit(true)
		game.update_camera(1.0)
		game.screen.queue_redraw()
		if not await save_frame(shot[0],"cockpit"):return
		game.car.set_cockpit(false)
		game.camera_mode=0
		game.camera.position=origin-forward*9.0+Vector3.UP*5.4
		game.camera.look_at(origin+forward*13.0+Vector3.UP)
		game.screen.queue_redraw()
		if not await save_frame(shot[0],"chase"):return
		game.camera.position=origin-forward*22.0+side*22.0+Vector3.UP*27.0
		game.camera.look_at(origin+forward*19.0+Vector3.UP*6.0)
		if not await save_frame(shot[0],"overview"):return
		game.weather=1
		game.cycle_weather()
		game.camera.position=origin-forward*9.0+Vector3.UP*5.4
		game.camera.look_at(origin+forward*13.0+Vector3.UP)
		game.screen.queue_redraw()
		if not await save_frame(shot[0],"night"):return
	game.weather=3
	game.cycle_weather()
	var pose: Vector2=SHOTS[0][1]
	game.car.teleport(pose,0.65)
	game.world.update_around(game.car.position,true)
	if game.car.has_method("set_smooth_exterior"):game.car.set_smooth_exterior(true)
	game.car.select_vehicle(0,3)
	for view in [["apex-front",Vector3(4,2.8,-5.3)],["apex-rear",Vector3(-4,2.7,5.4)]]:
		game.camera.position=game.car.position+view[1]
		game.camera.look_at(game.car.position+Vector3.UP*0.55)
		game.screen.queue_redraw()
		if not await save_frame("fleet",view[0]):return
	game.car.select_vehicle(11,2)
	for view in [["swiftback-front",Vector3(4,2.8,-5.3)],["swiftback-rear",Vector3(-4,2.7,5.4)]]:
		game.camera.position=game.car.position+view[1]
		game.camera.look_at(game.car.position+Vector3.UP*0.60)
		game.screen.queue_redraw()
		if not await save_frame("fleet",view[0]):return
	var landmark:=Vector3(-2525,10,-899)
	game.car.teleport(Vector2(landmark.x,landmark.z),0.0)
	game.world.update_around(game.car.position,true)
	game.camera.position=landmark+Vector3(-35,-4,13)
	game.camera.look_at(landmark)
	if not await save_frame("cyber-city","station"):return
	await game.close_game()

func save_frame(place: String, view: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("atlas-featured-"+place+"-"+view+".png")==OK:return true
	push_error("Could not save rendered Gurugram capture")
	quit(1)
	return false
