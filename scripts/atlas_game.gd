extends Node3D
const Atlas = preload("res://scripts/atlas_data.gd")
const World = preload("res://scripts/atlas_world.gd")
const Driver = preload("res://scripts/driver.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Screen = preload("res://scripts/atlas_screen.gd")
var atlas := Atlas.new()
var car: Driver
var world: World
var screen: Screen
var camera: Camera3D
var route := PackedVector2Array()
var cursor := 0
var dest_name := ""
var camera_mode := 0
var loaded := false
var quality := 1
var light: DirectionalLight3D

func _ready() -> void:
	Engine.max_fps = 30
	loaded = atlas.load_map()
	var layer := CanvasLayer.new()
	add_child(layer)
	if loaded:
		var env := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_SKY
		var sky := Sky.new()
		var material := ProceduralSkyMaterial.new()
		material.sky_top_color = Color("426eab")
		material.sky_horizon_color = Color("d9d5bf")
		material.sky_curve=0.14
		sky.sky_material = material
		if ResourceLoader.exists("res://assets/realism/sky.hdr"):
			var panorama:=PanoramaSkyMaterial.new()
			panorama.panorama=load("res://assets/realism/sky.hdr") as Texture2D
			sky.sky_material=panorama
		e.sky = sky
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_energy = 0.58
		e.ambient_light_color = Color("c4d4ed")
		e.reflected_light_source=Environment.REFLECTED_SOURCE_SKY
		e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
		e.adjustment_enabled=true
		e.adjustment_saturation=0.88
		e.adjustment_contrast=1.08
		e.fog_enabled = true
		e.fog_light_color = Color("c4ced3")
		e.fog_density = 0.00048
		env.environment = e
		add_child(env)
		light = DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-32,-55,0)
		light.light_color=Color("fff0d4")
		light.light_energy = 1.20
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 145.0
		light.shadow_bias=0.035
		light.shadow_normal_bias=0.65
		add_child(light)
		world = World.new()
		world.atlas = atlas
		add_child(world)
		car = Driver.new()
		car.world_limit = 20000.0
		car.save_path = "user://atlas_drive_v5.json"
		add_child(car)
		car.select_vehicle(19,2)
		var hits := atlas.search("Malviya Nagar Metro Station")
		var start := Vector2(8600,-4200)
		if not hits.is_empty():start = Vector2(float(hits[0][1]),float(hits[0][2]))
		var near := atlas.nearest(start)
		var first_id := atlas.graph.get_closest_point(near)
		var connected := atlas.graph.get_point_connections(first_id)
		if not connected.is_empty():
			var direction := atlas.graph.get_point_position(connected[0])-near
			car.rotation.y = atan2(-direction.x,-direction.y)
		car.position = Vector3(near.x,0.05,near.y)
		camera = Camera3D.new()
		camera.current = true
		camera.far = 900.0
		camera.fov = 62.0
		get_viewport().scaling_3d_scale=1.0
		get_viewport().msaa_3d=Viewport.MSAA_4X
		add_child(camera)
		world.update_around(car.position)
		update_camera(1.0)
	screen = Screen.new()
	screen.game = self
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if "--atlas-preview" in OS.get_cmdline_user_args():
		call_deferred("capture")

func _physics_process(delta: float) -> void:
	if not loaded or not is_instance_valid(screen):return
	if screen.panel_open:return
	car.drive(delta,screen.held("gas"),screen.held("brake"),screen.held("left"),screen.held("right"))
	world.update_around(car.position)
	if cursor<route.size():
		var pos := Vector2(car.position.x,car.position.z)
		while cursor<route.size() and pos.distance_to(route[cursor])<25.0:
			cursor+=1
		if cursor>=route.size():
			screen.notice = "Destination reached"
	update_camera(delta)
	screen.queue_redraw()

func set_destination(p: Array) -> void:
	if not loaded:return
	var start := Vector2(car.position.x,car.position.z)
	var target := Vector2(float(p[1]),float(p[2]))
	route = atlas.route(start,target)
	cursor = 0
	dest_name = str(p[0])
	screen.notice = "No connected road route in this extract" if route.is_empty() else "Route set: "+dest_name
	if route.is_empty():screen.close_panel()
	else:screen.open_route_map()

func remaining() -> float:
	if route.is_empty() or cursor>=route.size():return 0.0
	var distance := Vector2(car.position.x,car.position.z).distance_to(route[cursor])
	for i in range(cursor,route.size()-1):distance+=route[i].distance_to(route[i+1])
	return distance

func update_camera(delta: float) -> void:
	var dimensions := Catalog.SIZES[car.model]
	var offset := Vector3(0,dimensions.y+1.35,dimensions.z+1.8) if camera_mode==0 else Vector3(0.28,dimensions.y*0.95,-dimensions.z*0.2)
	camera.global_position = camera.global_position.lerp(car.global_transform*offset,minf(delta*8.0,1.0))
	camera.look_at(car.global_transform*Vector3(0,dimensions.y*0.55,-9),Vector3.UP)

func toggle_camera() -> void:
	camera_mode = 1-camera_mode
	car.set_cockpit(camera_mode==1)
	update_camera(1.0)

func reset_to_road() -> void:
	var p := atlas.nearest(Vector2(car.position.x,car.position.z))
	car.teleport(p,car.rotation.y)
	update_camera(1.0)

func choose_vehicle(index: int,paint: int) -> void:
	car.select_vehicle(index,paint)
	car.set_cockpit(camera_mode==1)
	update_camera(1.0)

func toggle_quality() -> void:
	quality = (quality+1)%3
	get_viewport().scaling_3d_scale = [0.65,0.85,1.0][quality]
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if quality==0 else Viewport.MSAA_2X
	light.shadow_enabled = quality!=0

func leave() -> void:
	get_tree().change_scene_to_file("res://main.tscn")

func capture() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("atlas-home.png")
	if loaded:
		screen.open_search()
		screen.query.text = "New Colony"
		screen.refresh_search("New Colony")
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-search.png")
		var hits := atlas.search("New Colony Gurugram")
		if not hits.is_empty():set_destination(hits[0])
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-route.png")
		screen.close_panel()
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-driving.png")
		choose_vehicle(19,3)
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("atlas-supercar.png")
	get_tree().quit()
