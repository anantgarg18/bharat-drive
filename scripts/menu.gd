extends Control
const Catalog = preload("res://scripts/catalog.gd")
const Career = preload("res://scripts/career.gd")
const Art = preload("res://scripts/vehicle_art.gd")
signal resume_requested
signal atlas_requested
signal vehicle_requested(index: int,paint: int)
signal mission_requested(index: int)
signal cancel_requested
signal service_requested
signal weather_requested
signal reset_requested
signal camera_requested
signal quality_requested
signal mode_requested
signal steering_requested
signal play_mode_requested(free: bool)
signal sandbox_option_requested(key: String)
signal spawn_requested(index: int)
signal photo_requested
var career: Career
var selected := 0
var paint := 0
var tab := 0
var weather_label := "DAY"
var frame: PanelContainer
var body: VBoxContainer
var status: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025,0.04,0.065,0.94)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame = PanelContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 34
	frame.offset_right = -34
	frame.offset_top = 24
	frame.offset_bottom = -24
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("122236")
	panel_style.set_corner_radius_all(18)
	panel_style.set_border_width_all(1)
	panel_style.border_color = Color("34526a")
	panel_style.content_margin_left = 24
	panel_style.content_margin_right = 24
	panel_style.content_margin_top = 18
	panel_style.content_margin_bottom = 18
	frame.add_theme_stylebox_override("panel",panel_style)
	rebuild()

func make_label(value: String,px: int,tint: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",tint)
	return l

func button(parent: Control,title: String,callback: Callable,primary: bool = false) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(0,52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",18)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("276c9d") if primary else Color("233a50")
	st.set_corner_radius_all(10)
	st.set_border_width_all(1)
	st.border_color = Color("43718e")
	b.add_theme_stylebox_override("normal",st)
	var hover := st.duplicate() as StyleBoxFlat
	hover.bg_color = Color("347da9")
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("pressed",hover)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func open_page(index: int) -> void:
	tab = index
	rebuild()

func rebuild() -> void:
	if not is_instance_valid(frame):
		return
	for n in frame.get_children():
		frame.remove_child(n)
		n.queue_free()
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	frame.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var title := make_label("BHARAT DRIVE  /  NCR",29,Color("9edcff"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	button(header,"DRIVE  >",func(): resume_requested.emit(),true).size_flags_horizontal = Control.SIZE_SHRINK_END
	status = make_label("",16,Color("e9c986"))
	body.add_child(status)
	refresh_status()
	var nav := HBoxContainer.new()
	body.add_child(nav)
	button(nav,"HOME",func():open_page(0),tab==0)
	button(nav,"GARAGE",func():open_page(1),tab==1)
	button(nav,"CAREER",func():
		play_mode_requested.emit(false)
		open_page(2),tab==2)
	button(nav,"FREE MODE",func():
		play_mode_requested.emit(true)
		open_page(4),tab==4)
	button(nav,"SETTINGS",func():open_page(3),tab==3)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",9)
	scroll.add_child(content)
	if tab==0:
		content.add_child(make_label("Your city. Your route.",38))
		content.add_child(make_label("Explore the open world, choose a vehicle or run a delivery job.",20,Color("b8cbdc")))
		button(content,"REAL NCR  /  Map search and driving",func():atlas_requested.emit(),true)
		button(content,"FREE MODE  /  Unlimited sandbox",func():
			play_mode_requested.emit(true)
			open_page(4),true)
		button(content,"CAREER MODE  /  Earn rewards and progress",func():
			play_mode_requested.emit(false)
			open_page(2))
		button(content,"GARAGE  /  24 vehicle classes",func():open_page(1))
		button(content,"CONTINUE CURRENT MODE",func():resume_requested.emit())
		button(content,"RECOVERY  /  return to starting point",func():
			reset_requested.emit()
			resume_requested.emit())
		content.add_child(make_label("No Internet required. Progress is saved locally.",16,Color("b8cbdc")))
	elif tab==1:
		content.add_child(make_label("Select vehicle and finish  /  24 models, 12 colours",27))
		garage_preview(content)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation",10)
		grid.add_theme_constant_override("v_separation",9)
		content.add_child(grid)
		for i in range(Catalog.NAMES.size()):
			button(grid,"%s   |   %d km/h"%[Catalog.NAMES[i],int(Catalog.TOPS[i])],func(): choose(i),selected==i)
		var colors := GridContainer.new()
		colors.columns = 6
		content.add_child(colors)
		var names := ["BLUE","WHITE","RED","BLACK","GOLD","GREEN","COPPER","VIOLET","SKY","SILVER","ORANGE","BROWN"]
		for i in range(names.size()):
			button(colors,names[i],func(): choose_paint(i),paint==i)
		button(content,"DRIVE "+Catalog.NAMES[selected],func():
			vehicle_requested.emit(selected,paint)
			resume_requested.emit(),true)
	elif tab==2:
		content.add_child(make_label("Route jobs  /  %d of %d completed"%[career.completed.size(),Career.TITLES.size()],27))
		if career.mission>=0:
			button(content,"RESUME ACTIVE JOB",func():resume_requested.emit(),true)
			button(content,"CANCEL JOB",func():
				cancel_requested.emit()
				rebuild())
		for i in range(Career.TITLES.size()):
			var suffix := "  DONE" if career.completed.has(i) else ""
			button(content,"%02d  %s  |  %s  |  Rs %d%s"%[i+1,Career.TITLES[i],career.job_type(i),350+i*65,suffix],func():
				mission_requested.emit(i)
				resume_requested.emit())
	elif tab==4:
		content.add_child(make_label("FREE MODE / Configure your world",28,Color("9edcff")))
		content.add_child(make_label("All vehicles, colours and service are free. Career saves remain separate.",18,Color("b8cbdc")))
		button(content,"START FREE DRIVE",func():resume_requested.emit(),true)
		button(content,"VEHICLE & PAINT  /  "+Catalog.name_for(career.vehicle),func():open_page(1))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation",10)
		content.add_child(grid)
		button(grid,"TRAFFIC  /  "+["OFF","LIGHT","NORMAL","BUSY"][career.traffic_density],func():option("traffic"))
		button(grid,"FUEL USE  /  "+("ON" if career.fuel_sim else "OFF"),func():option("fuel"))
		button(grid,"DAMAGE  /  "+("ON" if career.damage_sim else "OFF"),func():option("damage"))
		button(grid,"TRAFFIC COLLISIONS  /  "+("OFF" if career.ghost else "ON"),func():option("ghost"))
		button(grid,"SPEED CAP  /  "+["VEHICLE MAX","60 KM/H","120 KM/H","180 KM/H"][career.cruise_limit],func():option("cap"))
		button(grid,"STEERING RESPONSE  /  "+["SOFT","NORMAL","QUICK"][career.handling],func():option("handling"))
		button(grid,"ENGINE AUDIO  /  "+["OFF","LOW","NORMAL","HIGH"][career.engine_volume],func():option("sound"))
		button(grid,"WEATHER  /  "+weather_label,func():
			weather_requested.emit()
			rebuild())
		button(grid,"AUTO DAY CYCLE  /  "+("ON" if career.auto_cycle else "OFF"),func():option("cycle"))
		button(grid,"CLEAR CUSTOM DESTINATION",func():option("destination"))
		button(content,"FREE REPAIR & REFUEL",func():
			service_requested.emit()
			refresh_status())
		content.add_child(make_label("Choose starting point",22))
		var locations := GridContainer.new()
		locations.columns = 2
		content.add_child(locations)
		var names := ["CAPITAL BOULEVARD","OLD CITY","CYBER DISTRICT","HERITAGE PARK","SERVICE AREA","OUTER RING","DRIVING ACADEMY"]
		for i in range(names.size()):
			button(locations,names[i],func():
				spawn_requested.emit(i)
				rebuild(),career.spawn_index==i)
		button(content,"DRIVING CONTROLS AND GRAPHICS",func():open_page(3))
	else:
		content.add_child(make_label("Driving preferences",27))
		button(content,"WEATHER  /  "+weather_label,func():
			weather_requested.emit()
			rebuild())
		button(content,"CYCLE CAMERA",func():camera_requested.emit())
		button(content,"CYCLE GRAPHICS  /  Low, Balanced, High",func():quality_requested.emit())
		button(content,"TOGGLE MANUAL / AUTOMATIC",func():mode_requested.emit())
		button(content,"STEERING  /  "+("WHEEL" if career.wheel_control else "ARROWS"),func():
			steering_requested.emit()
			rebuild())
		button(content,"FREE REPAIR & REFUEL" if career.sandbox else "ROADSIDE SERVICE  /  Rs 100",func():
			service_requested.emit()
			refresh_status())
		content.add_child(make_label("Touch arrows to steer. Accelerator and brake on the right. Manual: G-/G+. Tap the map to expand it.",17,Color("b8cbdc")))

func option(key: String) -> void:
	sandbox_option_requested.emit(key)
	rebuild()

func choose(index: int) -> void:
	selected = index
	rebuild()

func choose_paint(index: int) -> void:
	paint = index
	rebuild()

func refresh_status() -> void:
	if is_instance_valid(status) and career != null:
		status.text = ("FREE MODE  |  UNLIMITED" if career.sandbox else "CAREER  |  Rs %d"%career.cash)+"   |   Fuel %d%%   |   Condition %d%%   |   %.1f km   |   Best %.0f km/h"%[int(career.fuel),int(career.health),career.odometer,career.best_speed]

func garage_preview(parent: Control) -> void:
	var container := SubViewportContainer.new()
	container.custom_minimum_size = Vector2(0,230)
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(container)
	var vp := SubViewport.new()
	vp.size = Vector2i(900,230)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vp.msaa_3d = Viewport.MSAA_2X
	container.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("1a2c3e")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("dbeaff")
	environment.ambient_light_energy = 0.75
	var env_node := WorldEnvironment.new()
	env_node.environment = environment
	root.add_child(env_node)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45,-38,0)
	light.light_energy = 1.4
	root.add_child(light)
	var dimensions := Catalog.SIZES[selected]
	var platform := CylinderMesh.new()
	platform.top_radius = maxf(2.4,dimensions.z*0.65)
	platform.bottom_radius = platform.top_radius
	platform.height = 0.12
	var pl := MeshInstance3D.new()
	pl.mesh = platform
	pl.material_override = Art.mat(Color("364b5c"),0.65)
	pl.position.y = -0.07
	root.add_child(pl)
	var car := Node3D.new()
	root.add_child(car)
	Art.fleet(car,selected,Catalog.PAINTS[paint])
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(dimensions.z*1.12,dimensions.y+dimensions.z*0.26,dimensions.z*1.27)
	cam.look_at(Vector3(0,dimensions.y*0.44,0),Vector3.UP)
	cam.fov = 37.0
	cam.current = true
