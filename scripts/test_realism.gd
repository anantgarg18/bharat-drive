extends SceneTree
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.loaded:
		push_error("Real NCR database unavailable")
		quit(1)
		return
	if game.world.rendered_buildings<1 or game.world.chunks.is_empty():
		push_error("Real footprint meshes were not generated")
		quit(1)
		return
	var hits: Array=game.atlas.search("New Colony Gurugram")
	if hits.is_empty():
		quit(1)
		return
	game.set_destination(hits[0])
	if game.route.is_empty():
		quit(1)
		return
	game.screen.close_panel()
	game.screen.use_wheel=true
	game.screen.right_wheel=false
	game.screen.steering_response=1
	game.screen.layout()
	var wheel: Rect2=game.screen.buttons["wheel"]
	var center:=wheel.get_center()
	game.screen.touch(7,center+Vector2(0,-80))
	game.screen.drag(7,center+Vector2(80,0))
	if absf(game.screen.analog_steer)<0.5:
		push_error("Wheel rotation input failed")
		quit(1)
		return
	var pedal: Rect2=game.screen.buttons["gas"]
	game.screen.touch(8,pedal.get_center())
	if not game.screen.held("gas"):
		push_error("Simultaneous accelerator input failed")
		quit(1)
		return
	game.screen.release(7)
	game.screen.release(8)
	if game.screen.analog_steer!=0.0 or game.screen.held("gas"):
		quit(1)
		return
	game.screen.right_wheel=true
	game.screen.layout()
	var mirrored: Rect2=game.screen.buttons["wheel"]
	if mirrored.position.x<=wheel.position.x:
		push_error("Mirrored steering failed")
		quit(1)
		return
	game.screen.right_wheel=false
	game.screen.layout()
	game.screen.open_pause()
	if not game.screen.panel_open:
		quit(1)
		return
	game.screen.open_settings()
	game.screen.open_garage()
	await process_frame
	game.screen.close_panel()
	print("PASS: game-style wheel, simultaneous pedal and garage UI")
	game.traffic.tick(0.6)
	if game.traffic.cars.size()!=24:
		quit(1)
		return
	for i in range(4):game.cycle_weather()
	for i in range(4):game.toggle_camera()
	game.toggle_photo()
	game.orbit_photo(0.3)
	game.toggle_photo()
	print("PASS: real footprint rendering and atlas scene, ",game.world.rendered_buildings," buildings in loaded chunks")
	print("ASSET CHECK: tree=",game.world.tree_parts.size()," lamp=",game.world.lamp_parts.size()," shop=",game.world.shop_parts.size()," cart=",game.world.cart_parts.size()," car=",ResourceLoader.exists("res://assets/realism/CarConcept.glb"))
	game.queue_free()
	await process_frame
	quit(0)
