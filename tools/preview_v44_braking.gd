extends SceneTree

const Expressway=preload("res://tools/benchmark_featured_expressway.gd")

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.screen.hide()
	game.traffic.set_density(0)
	game.traffic.reset_nearby()
	game.car.select_vehicle(2,0)
	var heading:=Expressway.DIRECTION
	var start:=Expressway.START+heading*14.0
	game.car.teleport(start,atan2(-heading.x,-heading.y))
	game.world.update_around(game.car.position,true)
	game.car.transmission.automatic=false
	game.car.transmission.gear=2
	game.car.speed=60.0/3.6
	var origin: Vector3=game.car.position
	for step in range(300):
		game.car.drive(1.0/60.0,false,true,false,false)
		if is_zero_approx(game.car.speed):break
	var travelled: float=origin.distance_to(game.car.position)
	var side:=Vector3(heading.y,0,-heading.x)
	var forward:=Vector3(heading.x,0,heading.y)
	var mark:=MeshInstance3D.new()
	var stripe:=BoxMesh.new()
	stripe.size=Vector3(2.8,0.018,0.14)
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=Color("e2aa31")
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	stripe.material=paint
	mark.mesh=stripe
	mark.position=origin
	mark.rotation.y=game.car.rotation.y
	game.add_child(mark)
	game.camera.position=origin+forward*1.0-side*12.0+Vector3.UP*9.0
	game.camera.look_at(origin+forward*12.0)
	var caption:=Label.new()
	caption.text="Executive Sedan · 60 km/h dry stop · %.2f m"%travelled
	caption.position=Vector2(30,26)
	caption.add_theme_font_size_override("font_size",26)
	caption.add_theme_color_override("font_color",Color.WHITE)
	caption.add_theme_color_override("font_outline_color",Color.BLACK)
	caption.add_theme_constant_override("outline_size",8)
	game.get_child(0).add_child(caption)
	await process_frame
	await RenderingServer.frame_post_draw
	var dir:=OS.get_environment("BHARAT_CAPTURE_DIR")
	if dir.is_empty():dir=ProjectSettings.globalize_path("res://")
	if root.get_texture().get_image().save_png(dir.path_join("atlas-v44-braking.png"))!=OK:
		push_error("Could not save the braking screenshot")
	await game.close_game()
