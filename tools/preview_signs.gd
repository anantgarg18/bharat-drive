extends SceneTree
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	var scene := Node3D.new()
	root.add_child(scene)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("242a30")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.8
	scene.add_child(environment)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(6.0,0.75,0.1)
	var material := ShaderMaterial.new()
	material.shader = load("res://scripts/shop_sign.gdshader")
	material.set_shader_parameter("sign_atlas",load("res://assets/shop_signs.svg"))
	mesh.material = material
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = 4
	for i in range(4):instances.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(0,1.8-i*1.2,0)))
	var boards := MultiMeshInstance3D.new()
	boards.multimesh = instances
	scene.add_child(boards)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.0
	camera.position = Vector3(0,0,10)
	scene.add_child(camera)
	camera.current = true
	await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	if picture == null or picture.is_empty() or picture.save_png("shop-sign-preview.png") != OK:
		push_error("Shop sign render capture failed")
		quit(1)
		return
	scene.queue_free()
	await process_frame
	print("PASS: four shop board variants rendered in one MultiMesh")
	quit(0)
