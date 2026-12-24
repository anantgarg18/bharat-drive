extends Node3D
const World = preload("res://scripts/world.gd")
const Driver = preload("res://scripts/driver.gd")
const HUD = preload("res://scripts/hud.gd")
const Traffic = preload("res://scripts/traffic.gd")
var car: Driver
var hud: HUD
var camera: Camera3D
var cockpit := false
var save_elapsed := 0.0
var quality := 1
var sun: DirectionalLight3D
const Career = preload("res://scripts/career.gd")
const Menu = preload("res://scripts/menu.gd")
const Catalog = preload("res://scripts/catalog.gd")
var career := Career.new()
var career_profile: Career
var free_profile := Career.new()
const SPAWNS: Array[Vector2] = [Vector2(-5,830),Vector2(-205,15),Vector2(395,15),Vector2(-5,-570),Vector2(-5,720),Vector2(840,0),Vector2(32,500)]
const SPAWN_YAWS: Array[float] = [0.0,0.0,0.0,0.0,0.0,-PI/2.0,-PI/2.0]
var world: World
var traffic: Traffic
var menu: Menu
var environment: Environment
var sky_mat: ProceduralSkyMaterial
var weather := 0
var weather_names: Array[String] = ["DAY","SUNSET","NIGHT","RAIN","FOG"]
var camera_mode := 0
var toast := ""
var toast_time := 0.0
var marker: Node3D
var lights_on := false
var save_ready := false
var photo_yaw := 0.0
var cycle_elapsed := 0.0

func _ready() -> void:
	get_tree().auto_accept_quit = false
	Engine.max_fps = 30
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("6398ca")
	sky_mat.sky_horizon_color = Color("dce6e8")
	sky_mat.ground_bottom_color = Color("6d7661")
	sky_mat.ground_horizon_color = Color("c2beaa")
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d0d9dd")
	environment.ambient_light_energy = 0.48
	environment.fog_enabled = true
	environment.fog_light_color = Color("c4c8bf")
	environment.fog_density = 0.00085
	var we := WorldEnvironment.new()
	we.environment = environment
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_color = Color("fff0d7")
	sun.light_energy = 1.28
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 135.0
	add_child(sun)
	world = World.new()
	add_child(world)
	car = Driver.new()
	add_child(car)
	car.position = Vector3(-5.0, 0.05, 830.0)
	car.restore()
	career.restore()
	career_profile = career
	free_profile.sandbox = true
	free_profile.restore()
	quality = career.quality
	Engine.max_fps = career.fps_cap
	car.select_vehicle(career.vehicle,career.paint)
	traffic = Traffic.new()
	traffic.player = car
	add_child(traffic)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 70
	camera.far = 1000
	add_child(camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = HUD.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.camera_requested.connect(_switch_camera)
	hud.reset_requested.connect(_reset_car)
	hud.fps_requested.connect(_switch_fps)
	hud.mode_requested.connect(_switch_mode)
	hud.shift_requested.connect(_shift)
	hud.quality_requested.connect(_switch_quality)
	hud.menu_requested.connect(_open_menu)
	hud.horn_requested.connect(car.honk)
	hud.light_requested.connect(_toggle_lights)
	hud.map_requested.connect(_toggle_map)
	hud.photo_requested.connect(_photo_mode)
	hud.orbit_requested.connect(_orbit_photo)
	hud.destination_requested.connect(_set_destination)
	menu = Menu.new()
	menu.career = career
	menu.selected = career.vehicle
	menu.paint = career.paint
	layer.add_child(menu)
	menu.resume_requested.connect(_resume)
	menu.atlas_requested.connect(_open_atlas)
	menu.atlas_panel_requested.connect(_open_atlas)
	menu.vehicle_requested.connect(_select_vehicle)
	menu.mission_requested.connect(_start_mission)
	menu.cancel_requested.connect(_cancel_mission)
	menu.service_requested.connect(_service)
	menu.weather_requested.connect(_cycle_weather)
	menu.reset_requested.connect(_reset_car)
	menu.camera_requested.connect(_switch_camera)
	menu.quality_requested.connect(_switch_quality)
	menu.mode_requested.connect(_switch_mode)
	menu.steering_requested.connect(_switch_steering)
	menu.play_mode_requested.connect(_set_play_mode)
	menu.sandbox_option_requested.connect(_sandbox_option)
	menu.spawn_requested.connect(_spawn_at)
	menu.photo_requested.connect(_photo_mode)
	hud.wheel_mode = career.wheel_control
	hud.fps_limit = career.fps_cap
	hud.layout()
	marker = make_marker()
	add_child(marker)
	apply_quality()
	apply_sandbox()
	weather = posmod(career.weather-1,5)
	_cycle_weather()
	_update_camera(1.0)
	_open_menu()
	save_ready = true
	if "--preview-shot" in OS.get_cmdline_user_args():
		call_deferred("capture_preview")

func _physics_process(delta: float) -> void:
	if not is_instance_valid(hud) or not is_instance_valid(menu):
		return
	traffic.frozen = menu.visible or hud.expanded_map or hud.photo_mode
	world.update_signals(traffic.signal_time)
	if traffic.frozen:
		return
	car.fuel_available = (career.sandbox and not career.fuel_sim or career.fuel>0.0) and (career.sandbox and not career.damage_sim or career.health>0.0)
	car.drive_grip = 0.78 if weather==3 else 1.0
	car.drive(delta, hud.held("gas") or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP), hud.held("brake") or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN), hud.held("left") or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT), hud.held("right") or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT),hud.analog_steer,hud.held("handbrake") or Input.is_physical_key_pressed(KEY_SPACE))
	if car.last_impact>0.2:
		career.impact(car.last_impact)
		if car.last_impact>2.0 and (not career.sandbox or career.damage_sim):
			announce("Collision! Condition %d%%"%int(career.health))
	var position_2d := Vector2(car.position.x,car.position.z)
	if career.sandbox and career.auto_cycle:
		cycle_elapsed += delta
		if cycle_elapsed>=120.0:
			cycle_elapsed = 0.0
			weather = 4 if weather not in [0,1,2] else (weather if weather!=2 else 4)
			_cycle_weather()
	if career.sandbox and career.has_destination and position_2d.distance_to(career.free_destination)<22.0:
		career.has_destination = false
		announce("Destination reached")
	var msg := career.advance(position_2d,car.speed,delta)
	if msg != "":
		announce(msg)
	if not car.fuel_available:
		if toast_time<=0.0: announce("Vehicle unavailable - use Menu > Settings > Service")
	update_marker()
	world.update_night_lamps(car.position,weather==2)
	hud.free_mode = career.sandbox
	hud.cash = career.cash
	hud.fuel = career.fuel
	hud.health = career.health
	hud.vehicle_name = Catalog.name_for(career.vehicle)
	hud.max_speed = car.effective_speed_cap()
	hud.has_target = career.has_destination if career.sandbox else career.mission>=0
	hud.target = career.free_destination if career.sandbox else career.target()
	hud.job_title = ("CUSTOM DESTINATION" if career.has_destination else "") if career.sandbox else ("" if career.mission<0 else Career.TITLES[career.mission])
	hud.job_progress = "" if career.mission<0 else "%d/%d"%[career.stage+1,career.route(career.mission).size()]
	hud.job_detail = "Free navigation - no timer" if career.sandbox and career.has_destination else ""
	if career.mission>=0 and not career.sandbox:
		hud.job_detail = career.job_type(career.mission)
		if career.mission%3==2:
			hud.job_detail += "  |  %.0fs bonus timer"%maxf(0.0,career.time_goal(career.mission)-career.elapsed)
		elif career.mission%3==1 and career.stage==career.route(career.mission).size()-1:
			hud.job_detail = "Stop inside final checkpoint"
	hud.weather = weather
	hud.rain_phase += delta
	toast_time = maxf(0.0,toast_time-delta)
	hud.notice = toast if toast_time>0.0 else ""
	hud.speed = absf(car.speed) * 3.6
	hud.reverse = car.speed < -0.1
	hud.automatic = car.transmission.automatic
	hud.gear = car.transmission.gear
	hud.rpm = car.transmission.rpm
	hud.distance_km += absf(car.speed)*delta/1000.0
	hud.physical_cockpit = is_instance_valid(car.cabin) and car.cabin.visible
	hud.actual_fps = Engine.get_frames_per_second()
	hud.location = Vector2(car.position.x, car.position.z)
	hud.heading = car.rotation.y
	hud.queue_redraw()
	_update_camera(delta)
	save_elapsed += delta
	if save_elapsed >= 5.0:
		save_elapsed = 0.0
		car.save_progress()
		career.save()

func _update_camera(delta: float) -> void:
	var dimensions := Catalog.SIZES[career.vehicle]
	var offset := Vector3(0,dimensions.y+1.25,dimensions.z+2.3)
	if camera_mode==1:
		offset = car.cabin.eye if is_instance_valid(car.cabin) else Vector3(0.0 if career.vehicle==9 else 0.32,dimensions.y*0.96,-dimensions.z*0.22)
	elif camera_mode==2:
		offset = Vector3(0,dimensions.y*0.67,-dimensions.z*0.50)
	elif camera_mode==3:
		offset = Vector3(0,dimensions.y+6.0,dimensions.z+6.0)
	var camera_frame: Transform3D=car.cabin.global_transform if camera_mode==1 and is_instance_valid(car.cabin) else car.global_transform
	var desired: Vector3 = camera_frame * offset
	var target: Vector3 = camera_frame * (Vector3(0,dimensions.y*0.65,-7) if camera_mode in [0,3] else Vector3(offset.x,offset.y-0.05,-35))
	if camera_mode in [1,2]:
		camera.global_position = desired
	else:
		var origin: Vector3 = car.global_position + Vector3(0, 1.35, 0)
		var query := PhysicsRayQueryParameters3D.create(origin, desired, 1, [car.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			desired = hit.position + hit.normal * 0.25
		camera.global_position = camera.global_position.lerp(desired, minf(delta * 8.0, 1.0))
	camera.look_at(target, Vector3.UP)
	var widened:=absf(car.speed)/Driver.Gearbox.TOP_SPEED
	var fov:=66.0+13.0*minf(widened,1.0)
	if car.transmission.unlimited_limit>0.0:fov+=3.0*clampf((widened-1.0)*1.5,0.0,1.0)
	camera.fov=lerpf(camera.fov,fov,minf(delta*3.0,1.0))

func _switch_camera() -> void:
	camera_mode = (camera_mode+1)%4
	cockpit = camera_mode==1
	hud.cockpit = cockpit
	hud.camera_name = ["CHASE","COCKPIT","BUMPER","HIGH VIEW"][camera_mode]
	car.set_cockpit(camera_mode in [1,2],camera_mode==1)

func _reset_car() -> void:
	if career.sandbox:
		_spawn_at(career.spawn_index)
	else:
		car.reset_car()
	announce("Recovered to Capital Boulevard")

func _switch_fps() -> void:
	Engine.max_fps = 60 if Engine.max_fps == 30 else 30
	hud.fps_limit = Engine.max_fps
	career.fps_cap = Engine.max_fps
	career.save()

func _switch_mode() -> void:
	car.transmission.toggle(car.speed)
	car.save_progress()

func _shift(direction: int) -> void:
	car.transmission.shift(direction,car.speed)
	hud.gear = car.transmission.gear
	hud.queue_redraw()

func apply_quality() -> void:
	world.set_streetscape_detail(quality)
	car.set_smooth_exterior(quality==0)
	# Native-resolution UI; scale the 3D buffer independently.
	var vp := get_viewport()
	vp.scaling_3d_scale = [0.58,0.72,1.0][quality]
	vp.msaa_3d = Viewport.MSAA_DISABLED if quality < 2 else Viewport.MSAA_2X
	sun.shadow_enabled = quality != 0
	sun.directional_shadow_max_distance = 65.0 if quality == 1 else 125.0
	camera.far = [420.0,650.0,900.0][quality]
	hud.quality = quality

func _switch_quality() -> void:
	quality = (quality+1)%3
	career.quality = quality
	apply_quality()
	career.save()

var changing_scene := false
func _open_atlas(panel: String="") -> void:
	if changing_scene or closing:return
	changing_scene = true
	if not panel.is_empty():get_tree().set_meta("ncr_start_panel",panel)
	career.save()
	car.save_progress()
	car.stop_audio()
	await get_tree().create_timer(0.15).timeout
	get_tree().change_scene_to_file("res://atlas.tscn")

func _open_menu() -> void:
	if not is_instance_valid(menu): return
	car.speed = 0.0
	car.velocity = Vector3.ZERO
	hud.fingers.clear()
	hud.analog_steer = 0.0
	hud.wheel_finger = -100
	hud.expanded_map = false
	hud.photo_mode = false
	hud.visible = false
	menu.visible = true
	menu.refresh_status()
	menu.rebuild()
	career.save()
	car.save_progress()

func _resume() -> void:
	menu.visible = false
	hud.visible = true
	hud.fingers.clear()
	hud.analog_steer = 0.0
	hud.wheel_finger = -100
	update_marker()
	_update_camera(1.0)

func _set_play_mode(free: bool) -> void:
	if career.sandbox == free:
		return
	career.save()
	car.save_progress()
	career = free_profile if free else career_profile
	menu.career = career
	menu.selected = career.vehicle
	menu.paint = career.paint
	car.save_path = "user://sandbox_position_v4.json" if free else car.SAVE_FILE
	car.select_vehicle(career.vehicle,career.paint)
	if FileAccess.file_exists(car.save_path):
		car.restore()
	else:
		car.transmission.automatic = true
		car.reset_car()
	car.set_cockpit(camera_mode in [1,2],camera_mode==1)
	quality = career.quality
	Engine.max_fps = career.fps_cap
	hud.fps_limit = career.fps_cap
	hud.free_mode = free
	hud.wheel_mode = career.wheel_control
	hud.layout()
	hud.distance_km = 0.0
	weather = posmod(career.weather-1,5)
	_cycle_weather()
	apply_quality()
	apply_sandbox()
	update_marker()
	_update_camera(1.0)
	menu.rebuild()

func apply_sandbox() -> void:
	var free := career.sandbox
	car.collision_mask = 1 if free and career.ghost else 5
	car.speed_cap = [300.0,60.0,120.0,180.0][career.cruise_limit] if free else 300.0
	car.set_driving_experience(free and career.unlimited_drive,Driver.Gearbox.FREE_LIMITS[career.unlimited_preset],career.high_speed_assist)
	hud.max_speed=car.effective_speed_cap()
	car.steering_gain = [0.75,1.0,1.25][career.handling] if free else 1.0
	car.sound_gain = [0.0,0.4,1.0,1.5][career.engine_volume] if free else 1.0
	traffic.set_density(career.traffic_density if free else 2)
	if free and not career.damage_sim: career.health = 100.0
	if free and not career.fuel_sim: career.fuel = 100.0

func _sandbox_option(key: String) -> void:
	if not career.sandbox: return
	match key:
		"fuel": career.fuel_sim = not career.fuel_sim
		"damage": career.damage_sim = not career.damage_sim
		"traffic": career.traffic_density = (career.traffic_density+1)%4
		"ghost": career.ghost = not career.ghost
		"experience": career.unlimited_drive=not career.unlimited_drive
		"assist": career.high_speed_assist=not career.high_speed_assist
		"cap":
			if career.unlimited_drive:career.unlimited_preset=(career.unlimited_preset+1)%Driver.Gearbox.FREE_LIMITS.size()
			else:career.cruise_limit=(career.cruise_limit+1)%4
		"handling": career.handling = (career.handling+1)%3
		"sound": career.engine_volume = (career.engine_volume+1)%4
		"cycle":
			career.auto_cycle = not career.auto_cycle
			cycle_elapsed = 0.0
		"destination": career.has_destination = false
	apply_sandbox()
	update_marker()
	career.save()

func _spawn_at(index: int) -> void:
	if not career.sandbox: return
	career.spawn_index = clampi(index,0,SPAWNS.size()-1)
	car.teleport(SPAWNS[career.spawn_index],SPAWN_YAWS[career.spawn_index])
	_update_camera(1.0)
	career.save()
	announce("New starting location")

func _photo_mode() -> void:
	if not career.sandbox or menu.visible: return
	hud.photo_mode = not hud.photo_mode
	car.set_cockpit(false if hud.photo_mode else camera_mode in [1,2],camera_mode==1)
	photo_yaw = 0.0
	if hud.photo_mode: _orbit_photo(0.0)
	else: _update_camera(1.0)
	hud.fingers.clear()
	hud.analog_steer = 0.0
	hud.wheel_finger = -100
	hud.queue_redraw()

func _set_destination(point: Vector2) -> void:
	if not career.sandbox or not point.is_finite(): return
	# Snap the pin to the nearest grid road, or the outer ring near its edge.
	if point.length()>810.0:
		point = point.normalized()*840.0
	elif absf(point.x-roundf(point.x/200.0)*200.0)<absf(point.y-roundf(point.y/200.0)*200.0):
		point.x = roundf(point.x/200.0)*200.0
	else:
		point.y = roundf(point.y/200.0)*200.0
	career.free_destination = point
	career.has_destination = true
	career.save()
	update_marker()
	if hud.expanded_map: _toggle_map()
	announce("Custom destination set")

func _orbit_photo(amount: float) -> void:
	if not hud.photo_mode: return
	photo_yaw += amount
	var extent := Catalog.SIZES[career.vehicle].z
	var radius := maxf(5.5,extent*1.25)
	var heading := car.rotation.y+photo_yaw
	camera.global_position = car.global_position+Vector3(sin(heading)*radius,2.7+extent*0.15,cos(heading)*radius)
	camera.look_at(car.global_position+Vector3(0,0.9,0),Vector3.UP)
	camera.fov = 58.0

func _select_vehicle(index: int,paint: int) -> void:
	career.vehicle = index
	career.paint = paint
	car.select_vehicle(index,paint)
	car.set_cockpit(camera_mode in [1,2],camera_mode==1)
	# Spawn on a clear part of the wide boulevard when changing vehicle.
	if career.sandbox:
		_spawn_at(career.spawn_index)
	else:
		car.reset_car()
	apply_sandbox()
	career.save()
	announce("Driving "+Catalog.name_for(index))

func _start_mission(index: int) -> void:
	if career.sandbox: _set_play_mode(false)
	career.start(index)
	announce(Career.TITLES[index]+" - follow the waypoint")
	update_marker()

func _cancel_mission() -> void:
	career.cancel()
	update_marker()

func _service() -> void:
	announce(career.service())
	menu.refresh_status()

func announce(value: String) -> void:
	toast = value
	toast_time = 5.0

func _switch_steering() -> void:
	career.wheel_control = not career.wheel_control
	hud.wheel_mode = career.wheel_control
	hud.analog_steer = 0.0
	hud.wheel_finger = -100
	hud.layout()
	career.save()

func _toggle_lights() -> void:
	lights_on = not lights_on
	car.set_headlights(lights_on)
	hud.lights_on = lights_on

func _toggle_map() -> void:
	hud.expanded_map = not hud.expanded_map
	hud.queue_redraw()
	hud.fingers.clear()
	hud.analog_steer = 0.0
	hud.wheel_finger = -100
	car.speed = 0.0
	car.velocity = Vector3.ZERO

func _cycle_weather() -> void:
	weather = (weather+1)%weather_names.size()
	career.weather = weather
	menu.weather_label = weather_names[weather]
	hud.weather = weather
	var sky_colors: Array[Color] = [Color("6398ca"),Color("c38379"),Color("111d39"),Color("657b87"),Color("b6c3c6")]
	var horizon_colors: Array[Color] = [Color("dce6e8"),Color("ffbe83"),Color("3c4964"),Color("a2b4b9"),Color("d0d8d7")]
	var energy: Array[float] = [1.28,0.95,0.16,0.48,0.66]
	var ambient: Array[float] = [0.48,0.47,0.26,0.60,0.68]
	var fog: Array[float] = [0.00085,0.0012,0.0014,0.003,0.010]
	sky_mat.sky_top_color = sky_colors[weather]
	sky_mat.sky_horizon_color = horizon_colors[weather]
	sky_mat.ground_horizon_color = horizon_colors[weather]
	sun.light_energy = energy[weather]
	sun.light_color = Color("ffb67e") if weather==1 else (Color("9eb9f0") if weather==2 else Color("fff0d7"))
	sun.rotation_degrees.x = -14.0 if weather==1 else -42.0
	environment.ambient_light_energy = ambient[weather]
	environment.fog_light_color = horizon_colors[weather]
	environment.fog_density = fog[weather]
	world.set_wet(weather==3)
	world.update_night_lamps(car.position,weather==2)
	lights_on = weather in [2,3,4]
	car.set_headlights(lights_on)
	hud.lights_on = lights_on

func make_marker() -> Node3D:
	var root := Node3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.28
	mesh.bottom_radius = 0.28
	mesh.height = 9.0
	mesh.radial_segments = 12
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18,0.8,1.0,0.52)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	instance.material_override = material
	instance.position.y = 4.5
	root.add_child(instance)
	var sign := Label3D.new()
	sign.text = "CHECKPOINT"
	sign.font_size = 48
	sign.pixel_size = 0.024
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = Color("8cecff")
	sign.position.y = 10.0
	root.add_child(sign)
	root.visible = false
	return root

func update_marker() -> void:
	if not is_instance_valid(marker): return
	marker.visible = career.has_destination if career.sandbox else career.mission>=0
	if marker.visible:
		var point := career.free_destination if career.sandbox else career.target()
		marker.position = Vector3(point.x,0.1,point.y)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			if menu.visible: _resume()
			else: _open_menu()
		elif event.physical_keycode == KEY_C:
			_switch_camera()
		elif event.physical_keycode == KEY_R:
			_reset_car()
		elif event.physical_keycode == KEY_M:
			_switch_mode()
		elif event.physical_keycode == KEY_E:
			_shift(1)
		elif event.physical_keycode == KEY_Q:
			_shift(-1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(car) and save_ready:
			car.save_progress()
			career.save()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		await close_game()

var closing := false
func close_game() -> void:
	if closing:return
	closing = true
	if is_instance_valid(car):car.stop_audio()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

func capture_preview() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("menu-preview.png")
	_set_play_mode(true)
	menu.open_page(4)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("sandbox-preview.png")
	menu.open_page(1)
	menu.choose(19)
	await get_tree().create_timer(1.2).timeout
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("garage-preview.png")
	_spawn_at(6)
	_resume()
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("drive-preview.png")
	await close_game()
