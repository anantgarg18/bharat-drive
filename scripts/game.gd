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
var daylight := true

func _ready() -> void:
	Engine.max_fps = 30
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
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
	add_child(World.new())
	car = Driver.new()
	add_child(car)
	car.position = Vector3(-5.0, 0.05, 830.0)
	car.restore()
	add_child(Traffic.new())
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
	apply_quality()
	_update_camera(1.0)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(hud):
		return
	car.drive(delta, hud.held("gas") or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP), hud.held("brake") or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN), hud.held("left") or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT), hud.held("right") or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
	hud.speed = absf(car.speed) * 3.6
	hud.reverse = car.speed < -0.1
	hud.automatic = car.transmission.automatic
	hud.gear = car.transmission.gear
	hud.rpm = car.transmission.rpm
	hud.distance_km += absf(car.speed)*delta/1000.0
	hud.actual_fps = Engine.get_frames_per_second()
	hud.location = Vector2(car.position.x, car.position.z)
	hud.heading = car.rotation.y
	hud.queue_redraw()
	_update_camera(delta)
	save_elapsed += delta
	if save_elapsed >= 5.0:
		save_elapsed = 0.0
		car.save_progress()

func _update_camera(delta: float) -> void:
	var offset := Vector3(0, 2.8, 6.8) if not cockpit else Vector3(0.32, 1.50, -0.45)
	var desired: Vector3 = car.global_transform * offset
	var target: Vector3 = car.global_transform * (Vector3(0, 1.0, -7) if not cockpit else Vector3(0.30, 1.45, -30))
	if cockpit:
		camera.global_position = desired
	else:
		var origin: Vector3 = car.global_position + Vector3(0, 1.35, 0)
		var query := PhysicsRayQueryParameters3D.create(origin, desired, 1, [car.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			desired = hit.position + hit.normal * 0.25
		camera.global_position = camera.global_position.lerp(desired, minf(delta * 8.0, 1.0))
	camera.look_at(target, Vector3.UP)
	camera.fov = lerpf(camera.fov, 66.0 + minf(absf(car.speed)/83.333,1.0)*13.0, minf(delta*3.0,1.0))

func _switch_camera() -> void:
	cockpit = not cockpit
	hud.cockpit = cockpit
	car.set_cockpit(cockpit)

func _reset_car() -> void:
	car.reset_car()

func _switch_fps() -> void:
	Engine.max_fps = 60 if Engine.max_fps == 30 else 30
	hud.fps_limit = Engine.max_fps

func _switch_mode() -> void:
	car.transmission.toggle(car.speed)
	car.save_progress()

func _shift(direction: int) -> void:
	car.transmission.shift(direction,car.speed)

func apply_quality() -> void:
	# Native-resolution UI; scale the 3D buffer independently.
	var vp := get_viewport()
	vp.scaling_3d_scale = [0.68,0.85,1.0][quality]
	vp.msaa_3d = Viewport.MSAA_DISABLED if quality == 0 else Viewport.MSAA_2X
	sun.shadow_enabled = quality != 0
	sun.directional_shadow_max_distance = 85.0 if quality == 1 else 160.0
	camera.far = [550.0,800.0,1100.0][quality]
	hud.quality = quality

func _switch_quality() -> void:
	quality = (quality+1)%3
	apply_quality()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_C:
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
		if is_instance_valid(car):
			car.save_progress()
