extends CharacterBody3D

const Gearbox = preload("res://scripts/transmission.gd")
const Art = preload("res://scripts/vehicle_art.gd")
const Catalog = preload("res://scripts/catalog.gd")
var transmission := Gearbox.new()
var collision_shape: BoxShape3D
var collision_node: CollisionShape3D
var model := 0
var paint_index := 0
var last_impact := 0.0
var drive_grip := 1.0
var fuel_available := true
var headlight_on := false
var body_lean := 0.0
var lights: Array[SpotLight3D] = []
var horn_audio: AudioStreamPlayer3D
var speed := 0.0
var steer_smoothed := 0.0
var engine_audio: AudioStreamPlayer3D
var shell: Node3D
var wheels: Array[Node3D] = []
const SAVE_FILE := "user://drive_v1.json"
var save_path := SAVE_FILE
var speed_cap := 300.0
var world_limit := 995.0
var steering_gain := 1.0
var sound_gain := 1.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_node = CollisionShape3D.new()
	collision_shape = BoxShape3D.new()
	collision_node.shape = collision_shape
	add_child(collision_node)
	shell = Node3D.new()
	add_child(shell)
	select_vehicle(0,0)
	engine_audio = AudioStreamPlayer3D.new()
	var sample := load("res://assets/engine.wav") as AudioStreamWAV
	if sample != null:
		sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sample.loop_begin = 0
		sample.loop_end = int(sample.get_length()*sample.mix_rate)
		engine_audio.stream = sample
		engine_audio.volume_db = -21.0
		engine_audio.max_distance = 45.0
		add_child(engine_audio)
		engine_audio.play()

	horn_audio = AudioStreamPlayer3D.new()
	horn_audio.stream = load("res://assets/horn.wav") as AudioStream
	horn_audio.volume_db = -10.0
	add_child(horn_audio)

func select_vehicle(index: int, paint: int) -> void:
	model = clampi(index,0,Catalog.NAMES.size()-1)
	paint_index = clampi(paint,0,Catalog.PAINTS.size()-1)
	for child in shell.get_children():
		shell.remove_child(child)
		child.queue_free()
	wheels = Art.fleet(shell,model,Catalog.PAINTS[paint_index])
	collision_shape.size = Catalog.SIZES[model]
	collision_node.position.y = Catalog.SIZES[model].y*0.5+0.025
	for old_light in lights:
		if is_instance_valid(old_light):
			remove_child(old_light)
			old_light.queue_free()
	lights.clear()
	for side in [-1.0,1.0]:
		var light := SpotLight3D.new()
		light.position = Vector3(side*Catalog.SIZES[model].x*0.31,0.9,-Catalog.SIZES[model].z*0.50)
		light.rotation_degrees.x = -6.0
		light.light_color = Color("e3efff")
		light.light_energy = 2.5
		light.spot_range = 65.0
		light.spot_angle = 28.0
		light.shadow_enabled = false
		add_child(light)
		light.visible = headlight_on
		lights.append(light)
	transmission.speed_factor = Catalog.TOPS[model]/300.0
	speed = 0.0
	transmission.gear = 1

func set_headlights(on: bool) -> void:
	headlight_on = on
	for light in lights:
		if is_instance_valid(light):
			light.visible = on

func honk() -> void:
	if is_instance_valid(horn_audio):
		horn_audio.play()

func drive(delta: float, gas: bool, brake: bool, left: bool, right: bool, analog: float = 0.0, handbrake: bool = false) -> void:
	last_impact = 0.0
	var previous_speed := absf(speed)
	speed = transmission.step(speed,delta,gas and fuel_available,brake)
	if speed>speed_cap/3.6: speed = move_toward(speed,speed_cap/3.6,delta*20.0)
	var steer := clampf((1.0 if left else 0.0) - (1.0 if right else 0.0)+analog,-1.0,1.0)
	if handbrake:
		speed = move_toward(speed,0.0,24.0*delta)
	steer_smoothed = move_toward(steer_smoothed,steer,delta*4.5)
	var steering_angle := steer_smoothed * lerpf(0.52,0.022,pow(clampf(absf(speed)/Gearbox.TOP_SPEED,0.0,1.0),0.65))
	rotation.y += (speed / (Catalog.SIZES[model].z*0.62)) * tan(steering_angle) * delta * drive_grip * steering_gain
	body_lean = lerpf(body_lean,steer_smoothed*minf(absf(speed)/45.0,1.0)*(0.30 if model==9 else 0.075),minf(delta*5.0,1.0))
	shell.rotation.z = body_lean
	if is_instance_valid(engine_audio):
		engine_audio.pitch_scale = 0.65 + transmission.rpm/7800.0*1.8
		engine_audio.volume_db = (-23.0 if not gas else -15.0)+linear_to_db(maxf(sound_gain,0.001))
	velocity = -global_transform.basis.z * speed
	velocity.y = 0.0
	move_and_slide()
	if get_slide_collision_count() > 0:
		last_impact = maxf(0.0,previous_speed-2.0)*0.45
		speed *= 0.35
	var flat := Vector2(position.x, position.z)
	if flat.length() > world_limit:
		flat = flat.normalized() * world_limit
		position.x = flat.x
		position.z = flat.y
		speed = 0.0
	for wheel in wheels:
		wheel.rotate_x(-speed * delta / 0.36)

func set_cockpit(on: bool) -> void:
	shell.visible = not on

func reset_car() -> void:
	teleport(Vector2(-5.0,830.0),0.0)

func teleport(point: Vector2,yaw: float) -> void:
	position = Vector3(point.x,0.05,point.y)
	rotation = Vector3(0,yaw,0)
	velocity = Vector3.ZERO
	speed = 0.0
	transmission.gear = 1
	save_progress()

func save_progress() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"x": position.x, "z": position.z, "yaw": rotation.y, "automatic": transmission.automatic}))

func restore() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var file := FileAccess.open(SAVE_FILE, FileAccess.READ)
	if not file:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		return
	var point := Vector2(float(data.get("x", -5)), float(data.get("z", 830)))
	transmission.automatic = bool(data.get("automatic",true))
	if point.is_finite() and point.length() <= world_limit:
		position = Vector3(point.x, 0.05, point.y)
		var yaw := float(data.get("yaw", 0))
		if is_finite(yaw):
			rotation.y = yaw
