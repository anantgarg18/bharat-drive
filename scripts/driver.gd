extends CharacterBody3D

var speed := 0.0
var shell: Node3D
var wheels: Array[Node3D] = []
const SAVE_FILE := "user://drive_v1.json"

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.84, 1.5, 4.1)
	collision.shape = shape
	collision.position.y = 0.83
	add_child(collision)
	shell = Node3D.new()
	add_child(shell)
	var paint := Color("bac6c7")
	part(shell, Vector3(1.84, 0.55, 4.20), Vector3(0, 0.66, 0), paint)
	part(shell, Vector3(1.76, 0.35, 1.25), Vector3(0, 1.00, -1.43), paint)
	part(shell, Vector3(1.57, 0.55, 2.08), Vector3(0, 1.23, 0.15), Color("324752"))
	part(shell, Vector3(1.60, 0.10, 1.98), Vector3(0, 1.55, 0.15), paint)
	for side in [-1, 1]:
		part(shell, Vector3(0.07, 0.52, 0.12), Vector3(side * 0.80, 1.24, 0.05), paint)
		part(shell, Vector3(0.42, 0.16, 0.07), Vector3(side * 0.63, 0.86, 2.11), Color("b52b35"), true)
		part(shell, Vector3(0.45, 0.15, 0.07), Vector3(side * 0.63, 0.88, -2.11), Color("e8eee1"), true)
		part(shell, Vector3(0.20, 0.14, 0.28), Vector3(side * 1.00, 1.15, -0.45), paint)
		for z in [-1.30, 1.30]:
			var wheel := Node3D.new()
			wheel.position = Vector3(side * 0.91, 0.36, z)
			shell.add_child(wheel)
			wheel_mesh(wheel, 0.36, 0.24, Color("202326"))
			wheel_mesh(wheel, 0.22, 0.25, Color("9ca6a9"))
			wheels.append(wheel)
	part(shell, Vector3(0.55, 0.13, 0.035), Vector3(0, 0.70, 2.12), Color("ebefea"))
	var plate := Label3D.new()
	plate.text = "DL 01 BD 0001"
	plate.font_size = 32
	plate.pixel_size = 0.0024
	plate.modulate = Color("202427")
	plate.outline_size = 0
	plate.position = Vector3(0, 0.70, 2.15)
	shell.add_child(plate)

func part(parent: Node3D, size: Vector3, pos: Vector3, tint: Color, emissive := false) -> void:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.40
	if emissive:
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = 0.4
	item.material_override = mat
	item.position = pos
	parent.add_child(item)

func wheel_mesh(parent: Node3D, radius: float, width: float, tint: Color) -> void:
	var item := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = 16
	item.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	item.material_override = mat
	item.rotation.z = PI / 2.0
	parent.add_child(item)

func drive(delta: float, gas: bool, brake: bool, left: bool, right: bool) -> void:
	if gas and not brake:
		speed = move_toward(speed, 33.33, (7.0 if speed < 0.0 else 3.8) * delta)
	elif brake:
		speed = move_toward(speed, 0.0, 12.0 * delta) if speed > 0.05 else move_toward(speed, -5.0, 2.4 * delta)
	else:
		speed = move_toward(speed, 0.0, 1.6 * delta)
	var steer := (1.0 if left else 0.0) - (1.0 if right else 0.0)
	var steering_angle := steer * lerpf(0.50, 0.10, clampf(absf(speed) / 33.33, 0, 1))
	rotation.y += (speed / 2.65) * tan(steering_angle) * delta
	velocity = -global_transform.basis.z * speed
	velocity.y = 0.0
	move_and_slide()
	if get_slide_collision_count() > 0:
		speed *= 0.35
	var flat := Vector2(position.x, position.z)
	if flat.length() > 995.0:
		flat = flat.normalized() * 995.0
		position.x = flat.x
		position.z = flat.y
		speed = 0.0
	for wheel in wheels:
		wheel.rotate_x(-speed * delta / 0.36)

func set_cockpit(on: bool) -> void:
	shell.visible = not on

func reset_car() -> void:
	position = Vector3(-4.0, 0.05, 45.0)
	rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	speed = 0.0
	save_progress()

func save_progress() -> void:
	var file := FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"x": position.x, "z": position.z, "yaw": rotation.y}))

func restore() -> void:
	if not FileAccess.file_exists(SAVE_FILE):
		return
	var file := FileAccess.open(SAVE_FILE, FileAccess.READ)
	if not file:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		return
	var point := Vector2(float(data.get("x", -4)), float(data.get("z", 45)))
	if point.is_finite() and point.length() <= 995.0:
		position = Vector3(point.x, 0.05, point.y)
		var yaw := float(data.get("yaw", 0))
		if is_finite(yaw):
			rotation.y = yaw
