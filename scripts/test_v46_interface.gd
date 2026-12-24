extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	root.content_scale_size=Vector2i.ZERO
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	var ok:=true
	for frame_size in [Vector2i(1280,720),Vector2i(1600,720)]:
		root.size=frame_size
		await process_frame
		await process_frame
		ok=await exercise(game) and ok
		print("INTERFACE viewport ",game.screen.size," requested ",frame_size)
		ok=ok and game.screen.size.is_equal_approx(Vector2(frame_size))
	game.car.stop_audio()
	await create_timer(0.18).timeout
	game.queue_free()
	await process_frame
	if not ok:push_error("A destination, recenter, graphics setting or touch reset failed at a landscape size")
	else:print("PASS: destination, map recenter, graphics and touch reset at 16:9 and 20:9")
	quit(0 if ok else 1)

func exercise(game: Node) -> bool:
	var screen: Control=game.screen
	screen.open_search()
	screen.quick_search("Malviya Nagar Metro Station, Delhi")
	await process_frame
	var destination:=find_button(screen.body,"Malviya Nagar Metro Station, Delhi")
	if not visible_in(destination,screen.get_global_rect()):return false
	destination.pressed.emit()
	await process_frame
	var map: Control=screen.active_route_map
	if game.route.is_empty() or not is_instance_valid(map):return false
	map.follow=false
	map.world_center=Vector2(900,550)
	var recenter:=find_button(screen.body,"RECENTER")
	if not visible_in(recenter,screen.get_global_rect()):return false
	recenter.pressed.emit()
	var driver_position:=Vector2(game.car.position.x,game.car.position.z)
	if not map.center_point().is_equal_approx(driver_position):return false
	for button in screen.body.find_children("*","Button",true,false):
		if not visible_in(button,screen.get_global_rect()):return false

	screen.open_settings()
	await process_frame
	var graphics:=find_button(screen.body,"Graphics /")
	if graphics==null:return false
	screen.settings_scroll.ensure_control_visible(graphics)
	await process_frame
	if not visible_in(graphics,screen.settings_scroll.get_global_rect()):return false
	var old_quality: int=game.quality
	graphics.pressed.emit()
	await process_frame
	if game.quality!=(old_quality+1)%3:return false

	screen.use_wheel=false
	screen.right_wheel=true
	screen.large_controls=false
	screen.steering_response=2
	screen.control_sizes=Vector3i(2,1,2)
	screen.wheel_opacity=2
	screen.accelerator_opacity=1
	screen.brake_opacity=2
	screen.layout()
	var reset:=find_button(screen.body,"Reset driving controls")
	if reset==null:return false
	screen.settings_scroll.ensure_control_visible(reset)
	await process_frame
	if not visible_in(reset,screen.settings_scroll.get_global_rect()):return false
	reset.pressed.emit()
	if not screen.use_wheel or screen.right_wheel or not screen.large_controls or screen.control_sizes!=Vector3i.ZERO or screen.steering_response!=1:return false
	if screen.wheel_opacity!=0 or screen.accelerator_opacity!=0 or screen.brake_opacity!=0:return false
	var prefs:=ConfigFile.new()
	if prefs.load(screen.PREFS)!=OK or prefs.get_value("controls","sizes")!=Vector3i.ZERO:return false
	var area:=screen.get_global_rect()
	for key in ["wheel","gas","brake"]:
		if not area.encloses(screen.buttons[key]):return false
	return not screen.buttons["gas"].intersects(screen.buttons["brake"])

func find_button(parent: Node,title: String) -> Button:
	for button in parent.find_children("*","Button",true,false):
		if button.text.begins_with(title):return button
	return null

func visible_in(button: Button,area: Rect2) -> bool:
	return is_instance_valid(button) and button.is_visible_in_tree() and button.size.y>=44.0 and area.grow(1.0).encloses(button.get_global_rect())
