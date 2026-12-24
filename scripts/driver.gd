extends CharacterBody3D
const ProfileStorage = preload("res://scripts/profile_storage.gd")

const Gearbox = preload("res://scripts/transmission.gd")
const Art = preload("res://scripts/vehicle_art.gd")
const Interior = preload("res://scripts/vehicle_interior.gd")
const INTERIOR_MODELS := [0,1,2,3,6,7,8,10,11,21,22]
const Catalog = preload("res://scripts/catalog.gd")
var transmission := Gearbox.new()
var collision_shape: BoxShape3D
var collision_node: CollisionShape3D
var model := 0
var smooth_exterior := false
var paint_index := 0
var cosmetic_style:=Vector2i.ZERO
var last_impact := 0.0
var drive_grip := 1.0
var fuel_available := true
var headlight_on := false
var body_lean := 0.0
var road_pitch:=0.0
var headlight_mount: Node3D
var lights: Array[SpotLight3D] = []
var horn_audio: AudioStreamPlayer3D
var speed := 0.0
const ROAD_Y:=0.05
var road_support := Callable()
var collision_events:=0
var last_valid_position:=Vector3(0,ROAD_Y,0)
var impact_cooldown:=0.0
var steer_smoothed := 0.0
var steering_response := 4.5
var maximum_steer := 0.52
var engine_audio: AudioStreamPlayer
var shell: Node3D
var cabin: Interior
var wheels: Array[Node3D] = []
var contact_shadow: MeshInstance3D
const Contact=preload("res://scripts/contact_shadow.gd")
const SAVE_FILE := "user://drive_v1.json"
var save_path := SAVE_FILE
var speed_cap := 300.0
var high_speed_assist:=true
var stream_speed_limit:=Callable()
var streaming_limited:=false
var world_limit := 995.0
var steering_gain := 1.0
var sound_gain := 1.0:
	set(value):
		sound_gain=clampf(value,0.0,1.5)
		if is_instance_valid(engine_audio):
			engine_audio.volume_db=-23.0+linear_to_db(maxf(sound_gain,0.001))
var horn_gain := 1.0
var indicator_mode := 0
var signal_phase := 0.0
var parking_brake := false
var signal_lamps: Array[MeshInstance3D] = []
var stop_lamps: Array[MeshInstance3D] = []
var reverse_lamps: Array[MeshInstance3D] = []

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	safe_margin=0.002
	max_slides=2
	platform_wall_layers=0
	platform_floor_layers=0
	collision_node = CollisionShape3D.new()
	collision_shape = BoxShape3D.new()
	collision_node.shape = collision_shape
	add_child(collision_node)
	shell = Node3D.new()
	add_child(shell)
	headlight_mount=Node3D.new()
	add_child(headlight_mount)
	select_vehicle(model,paint_index,cosmetic_style)
	engine_audio = AudioStreamPlayer.new()
	engine_audio.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(engine_audio)
	var sample := load("res://assets/engine.wav") as AudioStreamWAV
	if sample != null:
		sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sample.loop_begin = 0
		sample.loop_end = int(sample.get_length()*sample.mix_rate)
		engine_audio.stream = sample
		engine_audio.volume_db = -21.0
		engine_audio.play()

	horn_audio = AudioStreamPlayer3D.new()
	horn_audio.stream = load("res://assets/horn.wav") as AudioStream
	horn_audio.volume_db = -10.0
	add_child(horn_audio)

func select_vehicle(index: int, paint: int,style: Vector2i=Vector2i.ZERO) -> void:
	model = clampi(index,0,Catalog.NAMES.size()-1)
	paint_index = clampi(paint,0,Catalog.PAINTS.size()-1)
	cosmetic_style=style
	rebuild_shell()
	var interior_active:=is_instance_valid(cabin) and cabin.visible
	if is_instance_valid(cabin):
		remove_child(cabin)
		cabin.queue_free()
	cabin=null
	if interior_active:ensure_cabin()
	if is_instance_valid(contact_shadow):
		remove_child(contact_shadow)
		contact_shadow.queue_free()
	contact_shadow=Contact.make(self,Catalog.SIZES[model])
	collision_shape.size = Catalog.SIZES[model]
	collision_node.position.y = Catalog.SIZES[model].y*0.5+0.025
	for old_light in lights:
		if is_instance_valid(old_light):
			headlight_mount.remove_child(old_light)
			old_light.queue_free()
	lights.clear()
	for side in ([0.0] if model==6 else [-1.0,1.0]):
		var light := SpotLight3D.new()
		var dimensions:=Catalog.SIZES[model]
		light.position = Vector3(side*dimensions.x*0.31,clampf(dimensions.y*0.53,0.62,1.35),-dimensions.z*0.50)
		if model==6:light.position.y=0.77
		light.rotation_degrees.x = -6.0
		light.light_color = Color("e3efff")
		light.light_energy = 2.5
		light.spot_range = 65.0
		light.spot_angle = 28.0
		light.shadow_enabled = false
		headlight_mount.add_child(light)
		light.visible = headlight_on
		lights.append(light)
	transmission.speed_factor = Catalog.TOPS[model]/300.0
	var handling:=Catalog.handling(model)
	transmission.pull_scale=handling.x
	transmission.brake_scale=handling.y
	steering_response=4.5*handling.z
	maximum_steer=handling.w
	speed = 0.0
	transmission.gear = 1
	transmission.reverse_selected=false
	transmission.reverse_hold=0.0
	parking_brake=false
	update_lamps(0.0,false)

func set_smooth_exterior(enabled: bool) -> void:
	if smooth_exterior==enabled:return
	smooth_exterior=enabled
	if Art.has_smooth_variant(model):rebuild_shell()

func rebuild_shell() -> void:
	for child in shell.get_children():
		shell.remove_child(child)
		child.queue_free()
	wheels=Art.fleet(shell,model,Catalog.PAINTS[paint_index],not (smooth_exterior and Art.has_smooth_variant(model)))
	Art.apply_cosmetics(shell,model,cosmetic_style)
	build_signal_lamps()

func set_driving_experience(unlimited: bool, limit: int, assist: bool=true) -> void:
	transmission.unlimited_limit=float(limit) if unlimited and limit in Gearbox.FREE_LIMITS else 0.0
	high_speed_assist=assist

func effective_speed_cap() -> float:
	if transmission.unlimited_limit>0.0:return transmission.unlimited_limit
	return minf(speed_cap,Catalog.TOPS[model])

func lamp_at(point: Vector3,dimensions: Vector3,tint: Color) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=dimensions
	node.mesh=mesh
	var material:=StandardMaterial3D.new()
	material.albedo_color=tint.darkened(0.55)
	material.emission_enabled=true
	material.emission=tint
	material.emission_energy_multiplier=0.0
	node.material_override=material
	node.position=point
	shell.add_child(node)
	return node

func build_signal_lamps() -> void:
	signal_lamps.clear()
	stop_lamps.clear()
	reverse_lamps.clear()
	var dims:=Catalog.SIZES[model]
	var y:=1.20 if model==7 else dims.y*0.46
	var width:=minf(0.22,dims.x*0.15)
	for side in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			signal_lamps.append(lamp_at(Vector3(float(side)*dims.x*0.38,y,float(z)*(dims.z*0.5+0.035)),Vector3(width,0.065,0.045),Color("ffae22")))
		stop_lamps.append(lamp_at(Vector3(float(side)*(0.48 if model==6 else (0.86 if model==7 else dims.x*0.23)),y+(0.01 if model in [6,7] else 0.085),dims.z*0.5+0.041),Vector3(width,0.055,0.045),Color("ff2535")))
		reverse_lamps.append(lamp_at(Vector3(float(side)*dims.x*0.16,y-0.018,dims.z*0.5+0.042),Vector3(width*0.56,0.045,0.038),Color("dcecff")))

func set_indicator(mode: int) -> void:
	indicator_mode=0 if indicator_mode==mode else clampi(mode,0,3)
	signal_phase=0.0
	update_lamps(0.0,false)

func update_lamps(dt: float,brake: bool) -> void:
	signal_phase=fposmod(signal_phase+dt,0.9)
	var flash:=signal_phase<0.45
	for i in range(signal_lamps.size()):
		var material:=signal_lamps[i].material_override as StandardMaterial3D
		var on:=flash and (indicator_mode==3 or indicator_mode==1 and i<2 or indicator_mode==2 and i>=2)
		material.emission_energy_multiplier=2.5 if on else 0.0
	for lamp in stop_lamps:
		var material:=lamp.material_override as StandardMaterial3D
		material.emission_energy_multiplier=2.0 if brake or parking_brake else (0.3 if headlight_on else 0.0)
	for lamp in reverse_lamps:
		var material:=lamp.material_override as StandardMaterial3D
		material.emission_energy_multiplier=1.5 if transmission.gear<0 else 0.0

func set_headlights(on: bool) -> void:
	headlight_on = on
	for light in lights:
		if is_instance_valid(light):
			light.visible = on

func honk() -> void:
	if is_instance_valid(horn_audio) and horn_gain>0.0:
		horn_audio.volume_db=-10.0+linear_to_db(horn_gain)
		horn_audio.play()

func drive(delta: float, gas: bool, brake: bool, left: bool, right: bool, analog: float = 0.0, handbrake: bool = false) -> void:
	# Reject invalid simulation intervals before touching drivetrain or transforms.
	if not is_finite(delta) or delta <= 0.0:
		return
	if not is_finite(analog):
		analog = 0.0
	last_impact = 0.0
	impact_cooldown=maxf(0.0,impact_cooldown-delta)
	if not position.is_finite():
		position=last_valid_position
		speed=0.0
		velocity=Vector3.ZERO
	if not is_finite(speed):speed=0.0
	if not is_finite(rotation.y):rotation.y=0.0
	var previous_speed := absf(speed)
	transmission.brake_grip=clampf(drive_grip,0.55,1.0)
	speed = transmission.step(speed,delta,gas and fuel_available and not parking_brake,brake and not parking_brake and not handbrake)
	if parking_brake:
		speed=move_toward(speed,0.0,24.0*delta)
	var reverse_power:=transmission.automatic and transmission.gear<0 and speed<0.0
	update_lamps(delta,(brake and not reverse_power) or handbrake)
	if transmission.unlimited_limit==0.0 and speed_cap<Catalog.TOPS[model] and speed>speed_cap/3.6:
		speed=move_toward(speed,speed_cap/3.6,delta*20.0)
	var steer := clampf((1.0 if left else 0.0) - (1.0 if right else 0.0)+analog,-1.0,1.0)
	if handbrake:
		speed = move_toward(speed,0.0,24.0*delta)
	steer_smoothed = move_toward(steer_smoothed,steer,delta*steering_response)
	var steering_angle := steer_smoothed * lerpf(maximum_steer,0.022,pow(clampf(absf(speed)/Gearbox.TOP_SPEED,0.0,1.0),0.65))
	if absf(speed)>Gearbox.TOP_SPEED:
		var weighting:=Gearbox.TOP_SPEED/absf(speed)
		steering_angle*=weighting*weighting if high_speed_assist else weighting
	var prior_yaw:=rotation.y
	var max_speed:=maxf(previous_speed,absf(speed))
	var high_speed_weight:=smoothstep(95.0/3.6,120.0/3.6,max_speed)
	var yaw_limit:=lerpf(PI,deg_to_rad(3.0),high_speed_weight)
	var yaw_step:=(speed/(Catalog.SIZES[model].z*0.62))*tan(steering_angle)*delta*drive_grip*steering_gain
	rotation.y+=clampf(yaw_step,-yaw_limit,yaw_limit)
	body_lean = lerpf(body_lean,steer_smoothed*minf(absf(speed)/45.0,1.0)*(0.30 if model==9 else 0.075),minf(delta*5.0,1.0))
	shell.rotation.z = body_lean
	if is_instance_valid(engine_audio):
		engine_audio.pitch_scale = (0.65 + transmission.rpm/7800.0*1.8)*([1.05,0.94,0.88,0.82][model%4])
		engine_audio.volume_db = (-23.0 if not gas else -15.0)+linear_to_db(maxf(sound_gain,0.001))
	if not road_support.is_valid():
		position.y=ROAD_Y
	rotation.x=0.0
	rotation.z=0.0
	var before:=position
	var forward:=-global_transform.basis.z
	forward.y=0.0
	streaming_limited=false
	if stream_speed_limit.is_valid() and transmission.unlimited_limit>0.0 and absf(speed)>0.05:
		var projected_heading:=forward.normalized()*signf(speed)
		var safe_speed: float=stream_speed_limit.call(position,projected_heading,absf(speed),delta)
		if safe_speed<absf(speed):
			speed=signf(speed)*safe_speed
			streaming_limited=true
	var travel:=forward.normalized()*speed*delta
	var support:=ROAD_Y
	if road_support.is_valid():
		var reference:=position.y-ROAD_Y
		var next:=Vector2(position.x+travel.x,position.z+travel.z)
		var height: float=road_support.call(next,reference,0.18+travel.length()*0.16)
		if not is_finite(height):
			# Staying on the support plane prevents driving off a deck edge
			# into a different road level or through the terrain.
			speed=0.0
			travel=Vector3.ZERO
			support=before.y
		else:
			support=ROAD_Y+height
	travel.y=support-before.y
	velocity=travel/delta
	# Recovery from a shallow initial contact must allow a separating sweep.
	# Counting that recovery as another impact can pin a long vehicle on a ramp.
	var collision:=move_and_collide(travel,false,0.002,false)
	var invalid_motion:=not position.is_finite() or absf(position.y-before.y)>absf(travel.y)+0.025 or position.distance_to(before)>travel.length()+0.25
	if invalid_motion:
		position=before
		rotation.y=prior_yaw
	if collision!=null:
		collision_events+=1
		if impact_cooldown<=0.0 and previous_speed>2.0:
			last_impact=maxf(0.0,previous_speed-2.0)*0.45
			impact_cooldown=0.30
	if collision!=null or invalid_motion:
		speed=0.0
		velocity=Vector3.ZERO
	var corrected:=position.distance_squared_to(before+travel)>0.000004
	if corrected and road_support.is_valid():
		var height: float=road_support.call(Vector2(position.x,position.z),before.y-ROAD_Y,0.25+absf(travel.y))
		position.y=ROAD_Y+height if is_finite(height) else before.y
	else:
		position.y=ROAD_Y if not road_support.is_valid() else (before.y if invalid_motion else support)

	var horizontal_motion:=Vector2(position.x-before.x,position.z-before.z).length()
	var desired_pitch:=0.0
	if horizontal_motion>0.01:
		desired_pitch=atan2(position.y-before.y,horizontal_motion)*signf(travel.dot(forward))
	elif road_support.is_valid():
		desired_pitch=road_pitch
	road_pitch=lerpf(road_pitch,clampf(desired_pitch,-0.12,0.12),minf(delta*9.0,1.0))
	var longitudinal_load:=clampf((absf(speed)-previous_speed)/delta,-12.0,8.0)
	var travel_direction:=signf(travel.dot(forward))
	var weight_transfer:=longitudinal_load*travel_direction*0.0035 if collision==null else 0.0
	shell.rotation.x=lerpf(shell.rotation.x,road_pitch+weight_transfer,minf(delta*10.0,1.0))
	headlight_mount.rotation.x=road_pitch
	velocity.y=0.0
	var flat := Vector2(position.x, position.z)
	if flat.length() > world_limit:
		flat = flat.normalized() * world_limit
		position.x = flat.x
		position.z = flat.y
		speed = 0.0
	last_valid_position=position
	if is_instance_valid(cabin) and cabin.visible:
		cabin.rotation.x=road_pitch
		cabin.update_instruments(speed,steer_smoothed,transmission.rpm,transmission.gear,transmission.automatic,effective_speed_cap())
	for wheel in wheels:
		Art.animate_wheel(wheel,speed,delta,steering_angle)

func ensure_cabin() -> void:
	if is_instance_valid(cabin) or model not in INTERIOR_MODELS:return
	cabin=Interior.new()
	cabin.build(Catalog.SIZES[model],model)
	add_child(cabin)
	cabin.rotation.x=road_pitch
	cabin.show()

func set_cockpit(on: bool,show_interior: bool=true) -> void:
	shell.visible = not on
	if on and show_interior:ensure_cabin()
	if is_instance_valid(cabin):
		cabin.visible=on and show_interior
		if cabin.visible:cabin.update_instruments(speed,steer_smoothed,transmission.rpm,transmission.gear,transmission.automatic,effective_speed_cap())

func reset_car() -> void:
	teleport(Vector2(-5.0,830.0),0.0)

func teleport(point: Vector2,yaw: float,height: float=0.0) -> void:
	position = Vector3(point.x,ROAD_Y+height,point.y)
	last_valid_position=position
	impact_cooldown=0.0
	rotation = Vector3(0,yaw,0)
	velocity = Vector3.ZERO
	speed = 0.0
	steer_smoothed=0.0
	body_lean=0.0
	road_pitch=0.0
	if is_instance_valid(headlight_mount):headlight_mount.rotation.x=0.0
	if is_instance_valid(cabin):cabin.rotation.x=0.0
	if is_instance_valid(shell):shell.rotation=Vector3.ZERO
	parking_brake=false
	transmission.reverse_selected=false
	transmission.reverse_hold=0.0
	transmission.gear = 1
	save_progress()

func save_progress() -> void:
	var status:=ProfileStorage.replace_text(save_path,JSON.stringify({"x": position.x, "height": position.y-ROAD_Y, "z": position.z, "yaw": rotation.y, "automatic": transmission.automatic}))
	if status!=OK:push_warning("Could not save vehicle position: "+error_string(status))

func restore() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var file := FileAccess.open(save_path, FileAccess.READ)
	if not file:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		return
	var point := Vector2(float(data.get("x", -5)), float(data.get("z", 830)))
	transmission.automatic = bool(data.get("automatic",true))
	if point.is_finite() and point.length() <= world_limit:
		var elevation:=0.0
		if road_support.is_valid():
			var saved_height:=float(data.get("height",0.0))
			var current: float=road_support.call(point,saved_height,0.35)
			if is_finite(current):elevation=current
		position = Vector3(point.x, ROAD_Y+elevation, point.y)
		last_valid_position=position
		var yaw := float(data.get("yaw", 0))
		if is_finite(yaw):
			rotation.y = yaw

func stop_audio() -> void:
	# Call while still in the tree so the mixer can consume pending playback.
	if is_instance_valid(engine_audio):
		engine_audio.stop()
		engine_audio.stream = null
	if is_instance_valid(horn_audio):
		horn_audio.stop()
		horn_audio.stream = null

func _exit_tree() -> void:
	stop_audio()
