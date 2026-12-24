extends Control
const ProfileStorage = preload("res://scripts/profile_storage.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Featured=preload("res://scripts/featured_gurugram.gd")
const RouteMap = preload("res://scripts/atlas_route_map.gd")
const Jobs=preload("res://scripts/ncr_jobs.gd")
const Parking=preload("res://scripts/parking_practice.gd")
const GarageStyles=preload("res://scripts/vehicle_style.gd")
const GarageView = preload("res://scripts/menu.gd")
var game: Node3D
var panel_open := false
var fingers: Dictionary = {}
var buttons: Dictionary = {}
var notice := ""
var spawn_search:=false
var overlay: PanelContainer
var body: VBoxContainer
var query: LineEdit
var results: VBoxContainer
var font: Font = ThemeDB.fallback_font
var selected := 0
var paint := 0
var cosmetic_preview:=Vector2i.ZERO
var rain_streaks:=PackedVector2Array()
var wheel_finger := -100
var wheel_last := 0.0
var analog_steer := 0.0
var wheel_angle := 0.0
var use_wheel := true
var right_wheel := false
var steering_response := 1
var minimap: RouteMap
var active_route_map: RouteMap
var settings_scroll: ScrollContainer
var map_heading_up:=false
var large_controls:=true
const CONTROL_OPACITY: Array[float] = [1.0,0.75,0.55]
const CONTROL_SCALE: Array[float] = [1.0,0.85,0.72]
var control_sizes:=Vector3i.ZERO
var wheel_opacity := 0
var accelerator_opacity := 0
var brake_opacity := 0
var card_styles: Dictionary = {}
var pedal_styles: Dictionary = {}
var fps_elapsed:=0.0
var cached_fps:=30
var show_diagnostics:=false
var diagnostic_traffic:=0
const PREFS := "user://atlas_controls.cfg"

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(layout)
	load_controls()
	minimap=RouteMap.new()
	minimap.game=game
	minimap.small_map=true
	minimap.heading_up=map_heading_up
	add_child(minimap)
	layout()
	if not game.loaded:open_unavailable()

func layout() -> void:
	var h := size.y
	var w := size.x
	buttons = {"wheel":Rect2(25,h-226,204,204),"left":Rect2(24,h-136,94,108),"right":Rect2(130,h-136,94,108),"gas":Rect2(w-112,h-181,84,153),"brake":Rect2(w-226,h-139,96,111),"search":Rect2(24,18,210,42),"garage":Rect2(w-122,18,44,44),"menu":Rect2(w-66,18,44,44),"camera":Rect2(w-66,76,44,44),"reset":Rect2(w-66,132,44,44),"photo":Rect2(w-122,76,44,44),"map":Rect2(24,70,154,154),"gearup":Rect2(w-112,h-239,84,46),"geardown":Rect2(w-226,h-193,96,43),"horn":Rect2(26,h-282,48,44),"lights":Rect2(84,h-282,48,44),"signalleft":Rect2(26,h-335,48,44),"signalright":Rect2(142,h-335,48,44),"hazard":Rect2(84,h-335,48,44),"parking":Rect2(w-66,h-294,44,42),"handbrake":Rect2(w-120,h-294,44,42),"direction":Rect2(w-112,h-239,84,46)}
	var driving := preload("res://scripts/touch_layout.gd").driving(size,large_controls)
	buttons.merge(driving,true)
	var gas: Rect2=buttons["gas"]
	var brake: Rect2=buttons["brake"]
	var wheel: Rect2=buttons["wheel"]
	var gear_row:=gas.position.y-64.0
	buttons["gearup"]=Rect2(gas.position.x,gear_row,gas.size.x,54)
	buttons["geardown"]=Rect2(brake.position.x,gear_row,brake.size.x,54)
	buttons["direction"]=buttons["gearup"]
	var left_edge:=wheel.position.x
	var right_edge:=gas.end.x
	buttons["parking"]=Rect2(right_edge-60,gear_row-62,60,52)
	buttons["handbrake"]=Rect2(right_edge-130,gear_row-62,60,52)
	buttons["horn"]=Rect2(left_edge,wheel.position.y-57,60,48)
	buttons["lights"]=Rect2(left_edge+72,wheel.position.y-57,60,48)
	buttons["signalleft"]=Rect2(left_edge,wheel.position.y-114,60,48)
	buttons["hazard"]=Rect2(left_edge+72,wheel.position.y-114,60,48)
	buttons["signalright"]=Rect2(left_edge+144,wheel.position.y-114,60,48)
	buttons["map"]=Rect2(20,68,190,190)
	if use_wheel:
		buttons.erase("left")
		buttons.erase("right")
	else:
		buttons.erase("wheel")
		buttons["left"]=Rect2(left_edge,wheel.end.y-108,94,108)
		buttons["right"]=Rect2(left_edge+106,wheel.end.y-108,94,108)
	if right_wheel:
		for key in ["wheel","left","right","gas","brake","gearup","geardown","direction","horn","lights","signalleft","signalright","hazard","parking","handbrake"]:
			if buttons.has(key):
				var r: Rect2=buttons[key]
				r.position.x=w-r.end.x
				buttons[key]=r
		for pair in [["signalleft","signalright"],["left","right"]]:
			if buttons.has(pair[0]):
				var left_rect: Rect2=buttons[pair[0]]
				buttons[pair[0]]=buttons[pair[1]]
				buttons[pair[1]]=left_rect
	var size_keys := ["wheel","gas","brake"]
	for index in range(size_keys.size()):
		var key: String=size_keys[index]
		if not buttons.has(key):continue
		var slot: Rect2=buttons[key]
		var dimensions:=slot.size*CONTROL_SCALE[control_sizes[index]]
		buttons[key]=Rect2(Vector2(slot.get_center().x-dimensions.x*0.5,slot.end.y-dimensions.y),dimensions)
	if is_instance_valid(minimap):
		minimap.position=buttons["map"].position
		minimap.size=buttons["map"].size
	queue_redraw()

func held(key: String) -> bool:return key in fingers.values()

func touch(index: int,pos: Vector2) -> void:
	if game.photo_mode:
		if pos.x<size.x*0.30:game.orbit_photo(-PI/9.0)
		elif pos.x>size.x*0.70:game.orbit_photo(PI/9.0)
		else:game.toggle_photo()
		return
	for k in buttons:
		if k in ["gearup","geardown"] and game.car.transmission.automatic:continue
		if k=="direction" and not game.car.transmission.explicit_direction:continue
		if not buttons[k].has_point(pos):continue
		match k:
			"wheel":
				if wheel_finger==-100:
					wheel_finger=index
					wheel_last=(pos-buttons["wheel"].get_center()).angle()
					wheel_angle=0.0
					analog_steer=0.0
			"signalleft":game.car.set_indicator(1)
			"signalright":game.car.set_indicator(2)
			"hazard":game.car.set_indicator(3)
			"parking":game.car.parking_brake=not game.car.parking_brake
			"direction":
				if not game.car.transmission.select_direction(game.car.speed):notice="Stop before changing direction"
			"horn":game.car.honk()
			"lights":game.car.set_headlights(not game.car.headlight_on)
			"search":open_search()
			"garage":open_garage()
			"menu":open_pause()
			"camera":game.toggle_camera()
			"reset":game.reset_to_road()
			"photo":game.toggle_photo()
			"map":
				open_route_map()
			"gearup":
				game.car.transmission.shift(1,game.car.speed)
				queue_redraw()
			"geardown":
				game.car.transmission.shift(-1,game.car.speed)
				queue_redraw()
			_:fingers[index]=k
		return

func load_controls() -> void:
	var cfg:=ConfigFile.new()
	if cfg.load(PREFS)!=OK:return
	use_wheel=bool(cfg.get_value("controls","wheel",true))
	right_wheel=bool(cfg.get_value("controls","right_wheel",false))
	steering_response=clampi(int(cfg.get_value("controls","response",1)),0,2)
	game.mirror_enabled=bool(cfg.get_value("controls","mirror",true))
	map_heading_up=bool(cfg.get_value("controls","heading_up",false))
	large_controls=bool(cfg.get_value("controls","large_controls",true))
	var saved_sizes: Variant=cfg.get_value("controls","sizes",Vector3i.ZERO)
	if saved_sizes is Vector3i:
		for index in range(3):control_sizes[index]=clampi(saved_sizes[index],0,2)
	wheel_opacity=clampi(int(cfg.get_value("controls","wheel_opacity",0)),0,2)
	accelerator_opacity=clampi(int(cfg.get_value("controls","accelerator_opacity",0)),0,2)
	brake_opacity=clampi(int(cfg.get_value("controls","brake_opacity",0)),0,2)

func save_controls() -> void:
	var cfg:=ConfigFile.new()
	cfg.set_value("controls","wheel",use_wheel)
	cfg.set_value("controls","right_wheel",right_wheel)
	cfg.set_value("controls","response",steering_response)
	cfg.set_value("controls","mirror",game.mirror_enabled)
	cfg.set_value("controls","heading_up",map_heading_up)
	cfg.set_value("controls","large_controls",large_controls)
	cfg.set_value("controls","sizes",control_sizes)
	cfg.set_value("controls","wheel_opacity",wheel_opacity)
	cfg.set_value("controls","accelerator_opacity",accelerator_opacity)
	cfg.set_value("controls","brake_opacity",brake_opacity)
	var status:=ProfileStorage.replace_text(PREFS,cfg.encode_to_text())
	if status!=OK:push_warning("Could not save controls: "+error_string(status))

func release(index: int) -> void:
	fingers.erase(index)
	if wheel_finger==index:
		wheel_finger=-100
		analog_steer=0.0

func drag(index: int,pos: Vector2) -> void:
	if index==wheel_finger and buttons.has("wheel"):
		var v: Vector2=pos-buttons["wheel"].get_center()
		if v.length()>15.0:
			var a:=v.angle()
			wheel_angle=clampf(wheel_angle+wrapf(a-wheel_last,-PI,PI),-1.9,1.9)
			wheel_last=a
			analog_steer=clampf(-wheel_angle/1.9*[0.75,1.0,1.3][steering_response],-1.0,1.0)
	elif fingers.has(index):
		var key: String=fingers[index]
		if buttons.has(key) and buttons[key].grow(18).has_point(pos):return
		for next in ["gas","brake","left","right","handbrake"]:
			if buttons.has(next) and buttons[next].has_point(pos):
				fingers[index]=next
				return
		fingers.erase(index)

func clear_controls() -> void:
	fingers.clear()
	wheel_finger=-100
	analog_steer=0.0
	wheel_angle=0.0

func _process(delta: float) -> void:
	if is_instance_valid(minimap):minimap.visible=game.loaded and not panel_open and not game.photo_mode
	fps_elapsed+=delta
	if fps_elapsed>0.6:
		fps_elapsed=0.0
		cached_fps=int(Engine.get_frames_per_second())
		if show_diagnostics and game.loaded:
			diagnostic_traffic=0
			for car in game.traffic.cars:
				if car.visible:diagnostic_traffic+=1
			queue_redraw()
	if wheel_finger==-100 and absf(wheel_angle)>0.001:
		wheel_angle=move_toward(wheel_angle,0.0,delta*7.0)
		queue_redraw()

func _input(event: InputEvent) -> void:
	if panel_open or not game.loaded:return
	if event is InputEventScreenTouch:
		if event.pressed:touch(event.index,event.position)
		else:release(event.index)
	elif event is InputEventScreenDrag:drag(event.index,event.position)
	elif event is InputEventMouseButton and not DisplayServer.is_touchscreen_available() and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:touch(-1,event.position)
		else:release(-1)
	elif event is InputEventMouseMotion and not DisplayServer.is_touchscreen_available() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		drag(-1,event.position)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:clear_controls()

func label_at(p: Vector2,t: String,px: int,col: Color = Color.WHITE) -> void:
	draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func card(r: Rect2,col: Color) -> void:
	var style: StyleBoxFlat = card_styles.get(col)
	if style == null:
		style = StyleBoxFlat.new()
		style.bg_color = col
		style.set_corner_radius_all(14)
		style.set_border_width_all(1)
		style.border_color = Color(1,1,1,0.15)
		card_styles[col] = style
	draw_style_box(style,r)

func _draw() -> void:
	if not game.loaded or panel_open:return
	if game.photo_mode:
		label_at(Vector2(24,32),"PHOTO  /  Tap sides to orbit, centre to exit",17,Color(1,1,1,0.8))
		return
	var rain: float=maxf(0.52 if game.weather==3 else 0.0,game.monsoon.visual_step)
	if rain>0.0:draw_rain(rain)
	if game.camera_mode==1:draw_cockpit()
	var bg := Color(0.045,0.055,0.065,0.73)
	var accent := Color("80d6fa")
	var labels := {"left":"<","right":">","search":"FIND PLACE","garage":"CAR","menu":"II","camera":"CAM","reset":"R","photo":"PIC","gearup":"G+","geardown":"G−","horn":"H","lights":"L","signalleft":"<","signalright":">","hazard":"!","parking":"P","handbrake":"HB","direction":"R" if game.car.transmission.reverse_selected else "D"}
	for key in buttons:
		if key=="map":continue
		if key in ["gearup","geardown"] and game.car.transmission.automatic:continue
		if key=="direction" and not game.car.transmission.explicit_direction:continue
		var r: Rect2=buttons[key]
		if key=="wheel":
			draw_wheel(r.get_center(),r.size.x*0.46,wheel_angle)
			continue
		if key in ["gas","brake"]:
			draw_pedal(r,key=="gas",held(key))
			continue
		var active: bool=held(key) or key=="parking" and game.car.parking_brake or key=="lights" and game.car.headlight_on
		if game.car.signal_phase<0.45:
			active=active or key=="signalleft" and game.car.indicator_mode in [1,3] or key=="signalright" and game.car.indicator_mode in [2,3] or key=="hazard" and game.car.indicator_mode==3
		card(r,Color(0.56,0.24,0.12,0.9) if active and key in ["hazard","parking"] else (Color(0.22,0.48,0.59,0.93) if active else bg))
		var title: String=labels[key]
		if key in ["menu","camera","garage","photo","reset","horn","lights"]:draw_action_icon(r.get_center(),key)
		else:center_text(r.get_center(),title,22 if key!="search" else 16,Color.WHITE)
	var gear: int=game.car.transmission.gear
	if game.camera_mode==1 and is_instance_valid(game.car.cabin):
		var gear_label: String=("D" if game.car.transmission.automatic and gear>0 else ("R" if gear<0 else ("N" if gear==0 else str(gear))))
		var indicator:=Rect2(size.x*0.5+124,size.y-70,45,34)
		card(indicator,bg)
		center_text(indicator.get_center(),gear_label,16,accent)
	else:
		var dial := Vector2(size.x*0.5,size.y-67)
		draw_circle(dial,61,Color(0.025,0.035,0.04,0.83),true,-1,true)
		draw_arc(dial,55,PI*0.75,PI*2.25,60,Color("63727b"),3,true)
		var top: float=game.car.effective_speed_cap()
		var speed_kmh:=absf(float(game.car.speed))*3.6
		draw_arc(dial,55,PI*0.75,PI*0.75+PI*1.5*maxf(0.001,clampf(speed_kmh/top,0.0,1.0)),60,accent,5,true)
		for i in range(13):
			var a:=PI*0.75+PI*1.5*float(i)/12.0
			var d:=Vector2(cos(a),sin(a))
			draw_line(dial+d*45,dial+d*51,Color("d9e2e7"),1.5,true)
		draw_arc(dial,46,PI*0.75,PI*0.75+PI*1.5*clampf(game.car.transmission.rpm/7800.0,0.03,1.0),36,Color("d9a65c"),2,true)
		center_text(dial-Vector2(0,4),str(int(speed_kmh)),32,Color.WHITE)
		center_text(dial+Vector2(0,20),"km/h",13,Color("b7c6ce"))
		center_text(dial+Vector2(0,39),("D" if game.car.transmission.automatic and gear>0 else ("R" if gear<0 else ("N" if gear==0 else str(gear)))),15,accent)
	card(Rect2(220,238,184,24),bg)
	label_at(Vector2(230,254),"TAP MAP  •  © OpenStreetMap",12,Color.WHITE)
	if show_diagnostics:
		card(Rect2(size.x-270,168,246,52),bg)
		label_at(Vector2(size.x-257,189),"%d FPS · %.1f ms/frame"%[cached_fps,1000.0/maxf(1,cached_fps)],14,Color.WHITE)
		label_at(Vector2(size.x-257,208),"%d traffic · %d chunks"%[diagnostic_traffic,game.world.chunks.size()],14,Color.WHITE)
	if game.dest_name!="":
		var r:=Rect2(size.x*0.5-177,18,354,50)
		card(r,bg)
		center_text(r.get_center()-Vector2(0,9),game.dest_name.left(34),17,Color.WHITE)
		var bay_distance: float=game.car.position.distance_to(Vector3(Parking.BAY.x,0.05,Parking.BAY.y)) if game.parking.active else INF
		var near_bay: bool=bay_distance<35.0 and game.dest_name==Parking.TITLE
		var distance_label: String="Bay · %d m"%roundi(bay_distance) if near_bay else "%.1f km"%(game.remaining()/1000.0)
		center_text(r.get_center()+Vector2(0,12),distance_label,16,accent)
		if game.maneuver_text!="" and not near_bay:
			card(Rect2(size.x*0.5-160,76,320,34),bg)
			center_text(Vector2(size.x*0.5,93),game.maneuver_text,19,Color.WHITE)
	# Small feedback line, not a full dashboard.
	if game.jobs.active():
		card(Rect2(size.x*0.5-176,116,352,30),bg)
		center_text(Vector2(size.x*0.5,131),game.jobs.status(),15,Color.WHITE)
	elif game.parking.active:
		card(Rect2(size.x*0.5-176,116,352,30),bg)
		var parking_text: String="Hold still inside the bay" if game.parking.held_time>0.0 else "Stop fully inside the marked bay"
		center_text(Vector2(size.x*0.5,131),parking_text,15,Color.WHITE)
	if game.benchmark_active:
		center_text(Vector2(size.x*0.5,155 if game.jobs.active() or game.parking.active else 124),"PERFORMANCE TEST  %.0f s"%maxf(0.0,game.benchmark_duration-game.benchmark_elapsed),16,Color("ffe294"))
	if notice!="" and game.dest_name=="":
		card(Rect2(size.x*0.5-206,74,412,30),bg)
		center_text(Vector2(size.x*0.5,89),notice.left(56),14,Color.WHITE)

func draw_rain(strength: float) -> void:
	var limit: int=[36,72,96][game.quality]
	var count:=maxi(1,ceili(limit*strength))
	rain_streaks.resize(count*2)
	var phase:=float(Time.get_ticks_msec())*0.001
	for i in range(count):
		var x:=fposmod(float(i)*193.0+phase*170.0,size.x+44.0)
		var y:=fposmod(float(i)*79.0+phase*(620.0+120.0*strength),size.y+44.0)
		rain_streaks[i*2]=Vector2(x,y)
		rain_streaks[i*2+1]=Vector2(x-8.0,y+16.0+18.0*strength)
	var tint:=Color(0.69,0.82,0.92,0.41*strength)
	draw_multiline(rain_streaks,tint,1.2,true)

func center_text(p: Vector2,value: String,px: int,tint: Color) -> void:
	var width:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	label_at(p+Vector2(-width*0.5,float(px)*0.31),value,px,tint)

func draw_cockpit() -> void:
	# Instrument fascia for all cars; not an exact manufacturer cabin.
	var w:=size.x
	var h:=size.y
	if not is_instance_valid(game.car.cabin):
		var dash_y:=h*0.83
		draw_colored_polygon(PackedVector2Array([Vector2(0,dash_y-22),Vector2(w*0.22,dash_y-45),Vector2(w*0.78,dash_y-45),Vector2(w,dash_y-22),Vector2(w,h),Vector2(0,h)]),Color(0.035,0.041,0.047,0.95))
		draw_line(Vector2(0,dash_y-21),Vector2(w,dash_y-21),Color("62696a"),3,true)
		# Keep the windshield clear; generic narrow pillars instead of clipping the imported shell.
		draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(w*0.035,0),Vector2(w*0.075,dash_y-24),Vector2(0,dash_y)]),Color(0.055,0.065,0.073,0.94))
		draw_colored_polygon(PackedVector2Array([Vector2(w,0),Vector2(w*0.965,0),Vector2(w*0.925,dash_y-24),Vector2(w,dash_y)]),Color(0.055,0.065,0.073,0.94))
		draw_line(Vector2(w*0.32,dash_y+8),Vector2(w*0.68,dash_y+8),Color("91999b"),2,true)
		var rpm_center:=Vector2(w*0.5-103,h-66)
		draw_circle(rpm_center,43,Color("101719"),true,-1,true)
		draw_arc(rpm_center,37,PI*0.75,PI*2.25,50,Color("536266"),3,true)
		var rpm_fraction:=clampf(float(game.car.transmission.rpm)/7800.0,0.0,1.0)
		draw_arc(rpm_center,37,PI*0.75,PI*0.75+maxf(0.01,rpm_fraction)*PI*1.5,50,Color("e6b165"),4,true)
		center_text(rpm_center-Vector2(0,3),"%.1f"%(float(game.car.transmission.rpm)/1000.0),22,Color.WHITE)
		center_text(rpm_center+Vector2(0,18),"RPM x1000",10,Color("c4c9cb"))
		var info:=Vector2(w*0.5+103,h-66)
		center_text(info-Vector2(0,10),"%.1f km"%float(game.trip_km),18,Color.WHITE)
		center_text(info+Vector2(0,13),"TRIP",11,Color("b8c6ca"))
	if game.mirror_enabled and is_instance_valid(game.mirror):
		var r:=Rect2(w*0.5-126,81,252,78)
		card(r.grow(5),Color("181d20"))
		draw_set_transform(r.get_center(),0.0,Vector2(-1,1))
		draw_texture_rect(game.mirror.get_texture(),Rect2(-r.size*0.5,r.size),false)
		draw_set_transform(Vector2.ZERO)
		draw_rect(r,Color("7c8587"),false,2)

func draw_action_icon(c: Vector2,key: String) -> void:
	var ink:=Color("edf1f1")
	match key:
		"menu":
			for x in [-5.0,5.0]:draw_rect(Rect2(c+Vector2(x-2,-9),Vector2(4,18)),ink)
		"camera","photo":
			draw_rect(Rect2(c-Vector2(13,8),Vector2(26,17)),ink,false,2)
			draw_circle(c,5,ink,false,2,true)
			draw_rect(Rect2(c+Vector2(-8,-12),Vector2(9,4)),ink)
		"garage":
			draw_rect(Rect2(c+Vector2(-12,-3),Vector2(24,12)),ink,false,2)
			draw_polyline(PackedVector2Array([c+Vector2(-10,-3),c+Vector2(-6,-10),c+Vector2(6,-10),c+Vector2(10,-3)]),ink,2,true)
			for x in [-8.0,8.0]:draw_circle(c+Vector2(x,8),3,ink)
		"reset":
			draw_arc(c,10,-PI*0.3,PI*1.45,32,ink,2.5,true)
			draw_colored_polygon(PackedVector2Array([c+Vector2(-8,-10),c+Vector2(-12,-2),c+Vector2(-2,-4)]),ink)
		"horn":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-12,-4),c+Vector2(-5,-4),c+Vector2(4,-10),c+Vector2(4,10),c+Vector2(-5,4),c+Vector2(-12,4)]),ink)
			draw_arc(c+Vector2(1,0),11,-0.8,0.8,20,ink,2,true)
		"lights":
			draw_arc(c+Vector2(-5,0),9,PI*0.5,PI*1.5,24,ink,2,true)
			draw_line(c+Vector2(-5,-9),c+Vector2(-5,9),ink,2,true)
			for y in [-7.0,0.0,7.0]:draw_line(c+Vector2(0,y),c+Vector2(12,y+2),ink,2,true)

func draw_wheel(c: Vector2,r: float,angle: float) -> void:
	var opacity := CONTROL_OPACITY[wheel_opacity]
	draw_circle(c,r+3,Color(0,0,0,0.23*opacity),true,-1,true)
	draw_arc(c,r-12,0,TAU,80,Color(0.10,0.12,0.13,0.87*opacity),24,true)
	draw_arc(c,r-19,0,TAU,80,Color(0.66,0.70,0.71,0.73*opacity),2,true)
	draw_arc(c,r-4,PI*1.08,PI*1.92,48,Color(1,1,1,0.21*opacity),3,true)
	for a0 in [PI*0.08,PI*0.92,PI*0.50]:
		var a: float=float(a0)+angle
		var d:=Vector2(cos(a),sin(a))
		draw_line(c+d*17,c+d*(r-19),Color(0.13,0.15,0.16,0.92*opacity),20,true)
		draw_line(c+d*20,c+d*(r-25),Color(0.53,0.56,0.57,0.82*opacity),4,true)
	draw_circle(c,28,Color(0.09,0.10,0.11,0.95*opacity),true,-1,true)
	draw_arc(c,27,0,TAU,48,Color(Color("8b969b"),opacity),2,true)
	var tip:=Vector2(0,-1).rotated(angle)
	draw_line(c+tip*(r-24),c+tip*(r-6),Color(Color("e8a744"),opacity),5,true)
	center_text(c,"BD",18,Color(Color("e8edee"),opacity))

func draw_pedal(r: Rect2,accelerator: bool,pressed: bool) -> void:
	var level := accelerator_opacity if accelerator else brake_opacity
	var opacity := CONTROL_OPACITY[level]
	var key := Vector2i(level, int(pressed))
	var plate: StyleBoxFlat=pedal_styles.get(key)
	if plate==null:
		plate=StyleBoxFlat.new()
		plate.bg_color=Color(0.58,0.70,0.72,0.92*opacity) if pressed else Color(0.19,0.22,0.24,0.80*opacity)
		plate.border_color=Color(0.76,0.79,0.80,0.77*opacity)
		plate.set_border_width_all(2)
		plate.set_corner_radius_all(9)
		pedal_styles[key]=plate
	draw_style_box(plate,r)
	for i in range(5 if accelerator else 4):
		var y:=r.position.y+15+float(i)*((r.size.y-43)/float(5 if accelerator else 4))
		draw_line(Vector2(r.position.x+13,y),Vector2(r.end.x-13,y),Color(0.82,0.85,0.86,0.62*opacity),3,true)
	center_text(Vector2(r.get_center().x,r.end.y-15),"GAS" if accelerator else "BRAKE",17,Color.WHITE)

func make_label(t: String,px: int) -> Label:
	var l := Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",px)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func add_button(parent: Control,t: String,callback: Callable) -> Button:
	var b := Button.new()
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("343a3d")
	style.set_corner_radius_all(5)
	style.set_border_width_all(1)
	style.border_color=Color("687174")
	b.add_theme_stylebox_override("normal",style)
	var hover:=style.duplicate() as StyleBoxFlat
	hover.bg_color=Color("4b626b")
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("pressed",hover)
	b.text=t
	b.custom_minimum_size=Vector2(0,48)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",18)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func begin_panel(title: String) -> void:
	close_panel()
	panel_open=true
	clear_controls()
	if game.loaded:game.update_mirror()
	if game.loaded:
		game.car.speed=0.0
		game.car.velocity=Vector3.ZERO
		game.save_profile()
	overlay=PanelContainer.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	overlay.offset_left=34
	overlay.offset_top=24
	overlay.offset_right=-34
	overlay.offset_bottom=-24
	var st := StyleBoxFlat.new()
	st.bg_color=Color("141c24")
	st.set_border_width_all(1)
	st.border_color=Color("384754")
	st.set_corner_radius_all(7)
	st.content_margin_left=24
	st.content_margin_top=18
	st.content_margin_right=24
	st.content_margin_bottom=18
	overlay.add_theme_stylebox_override("panel",st)
	body=VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	overlay.add_child(body)
	var top := HBoxContainer.new()
	body.add_child(top)
	var l:=make_label(title,30)
	l.add_theme_color_override("font_color",Color("f1ddbb"))
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(l)
	add_button(top,"BACK",func():
		if game.loaded: close_panel()
		else: game.leave()).size_flags_horizontal=Control.SIZE_SHRINK_END
	queue_redraw()

func close_panel() -> void:
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
	overlay=null
	settings_scroll=null
	panel_open=false
	clear_controls()
	if game.loaded:game.update_mirror()
	queue_redraw()

func open_unavailable() -> void:
	begin_panel("Real NCR / Map data unavailable")
	body.add_child(make_label("The external map-data download was unavailable for this build. No invented map has been substituted. Career and Free Mode remain available.",21))
	add_button(body,"RETURN TO BHARAT DRIVE",game.leave)

func open_search() -> void:
	begin_panel("Find a destination")
	query=LineEdit.new()
	query.placeholder_text="Search a station, road or neighbourhood"
	query.custom_minimum_size=Vector2(0,56)
	query.add_theme_font_size_override("font_size",22)
	body.add_child(query)
	var row:=HBoxContainer.new()
	body.add_child(row)
	add_button(row,"Malviya Nagar Metro",func():quick_search("Malviya Nagar Metro"))
	add_button(row,"Pataudi Road West",func():quick_search("Pataudi Road West"))
	add_button(row,"DRIVING JOBS",open_jobs)
	add_button(row,"DRIVING SETTINGS",open_settings)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	results=VBoxContainer.new()
	results.add_theme_constant_override("separation",10)
	results.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(results)
	query.text_changed.connect(refresh_search)
	body.add_child(make_label("© OpenStreetMap contributors · ODbL 1.0 · openstreetmap.org/copyright",13))
	refresh_search("")

func quick_search(value: String) -> void:
	query.text=value
	refresh_search(value)

func refresh_search(value: String) -> void:
	for child in results.get_children():
		results.remove_child(child)
		child.queue_free()
	if value.strip_edges().is_empty():
		results.add_child(make_label("FEATURED GURUGRAM LOCATIONS",18))
		for place in Featured.PLACES:add_featured_location(place)
		return
	var hits: Array=game.atlas.search(value)
	var featured_names: Dictionary={}
	for place in Featured.PLACES:
		var name:=String(place[0]).to_lower()
		if value.strip_edges().to_lower().replace("gurgaon","gurugram") in name:
			add_featured_location(place)
			featured_names[name]=true
	if hits.is_empty() and featured_names.is_empty():
		results.add_child(make_label("Search a mapped place. Unmapped destinations are not available.",18))
	for p in hits:
		if featured_names.has(String(p[0]).to_lower()):continue
		var row:=HBoxContainer.new()
		results.add_child(row)
		var route_button:=add_button(row,str(p[0]),func():game.set_destination(p))
		route_button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		route_button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		route_button.tooltip_text=str(p[0])
		var spawn:=add_button(row,"START HERE",func():game.spawn_place(p))
		spawn.size_flags_horizontal=Control.SIZE_SHRINK_END

func add_featured_location(place: Array) -> void:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	results.add_child(row)
	var preview_path:="res://assets/featured/%s.jpg"%place[5]
	if ResourceLoader.exists(preview_path):
		var preview:=TextureRect.new()
		preview.texture=load(preview_path)
		preview.custom_minimum_size=Vector2(184,104)
		preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(preview)
	var detail:=VBoxContainer.new()
	detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(detail)
	detail.add_child(make_label(place[0],21))
	var description:=make_label(place[4],15)
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(description)
	var actions:=HBoxContainer.new()
	detail.add_child(actions)
	add_button(actions,"START HERE",func():game.spawn_place(place))
	var route_button:=add_button(actions,"SET DESTINATION",func():game.set_destination(place))
	route_button.add_theme_color_override("font_color",Color("9be0fb"))

func open_route_map() -> void:
	begin_panel("Navigation map")
	body.add_child(make_label(("No destination selected" if game.dest_name=="" else game.dest_name+"  /  %.1f km"%(game.remaining()/1000.0)),20))
	var map_view:=RouteMap.new()
	active_route_map=map_view
	map_view.game=game
	map_view.custom_minimum_size=Vector2(0,220)
	map_view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(map_view)
	var row:=HBoxContainer.new()
	body.add_child(row)
	add_button(row,"ZOOM +",func():map_view.zoom(0.65))
	add_button(row,"ZOOM −",func():map_view.zoom(1.55))
	add_button(row,"RECENTER",map_view.recenter)
	add_button(row,"FULL ROUTE",map_view.fit_route)
	add_button(row,"SET PIN",func():set_map_pin(map_view))
	add_button(row,"FIND PLACE",open_search)
	add_button(row,"DRIVE",close_panel)
	body.add_child(make_label("Pan the crosshair to a road and tap SET PIN • Pinch or +/− to zoom",15))

func set_map_pin(map_view: RouteMap) -> void:
	var point:=map_view.center_point()
	var node: int=game.atlas.nearest_level_node(point,0.0)
	if node<0 or game.atlas.graph.get_point_position(node).distance_squared_to(point)>100.0*100.0:
		notice="Move the pin within 100 m of a surface road"
		close_panel()
		return
	var target: Vector2=game.atlas.graph.get_point_position(node)
	game.set_destination(["Map pin",target.x,target.y])

func open_garage() -> void:
	selected=game.car.model
	paint=game.car.paint_index
	cosmetic_preview=game.garage_style(selected)
	show_garage()

func show_garage() -> void:
	begin_panel("Garage")
	var row:=HBoxContainer.new()
	body.add_child(row)
	var previous:=add_button(row,"<",func():
		selected=posmod(selected-1,Catalog.NAMES.size())
		cosmetic_preview=game.garage_style(selected)
		show_garage())
	previous.size_flags_horizontal=Control.SIZE_SHRINK_END
	previous.custom_minimum_size.x=54.0
	var title:=make_label("%s     %02d / %02d"%[Catalog.NAMES[selected],selected+1,Catalog.NAMES.size()],27)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(title)
	var next:=add_button(row,">",func():
		selected=posmod(selected+1,Catalog.NAMES.size())
		cosmetic_preview=game.garage_style(selected)
		show_garage())
	next.size_flags_horizontal=Control.SIZE_SHRINK_END
	next.custom_minimum_size.x=54.0
	var preview:=GarageView.new()
	preview.selected=selected
	preview.paint=paint
	preview.garage_preview(body,cosmetic_preview,232.0,game.quality==0)
	preview.free()
	var colors:=HBoxContainer.new()
	body.add_child(colors)
	for i in range(Catalog.PAINTS.size()):
		var btn:=add_button(colors,"",func():
			paint=i
			show_garage())
		var swatch:=StyleBoxFlat.new()
		swatch.bg_color=Catalog.PAINTS[i]
		swatch.set_corner_radius_all(4)
		swatch.set_border_width_all(3 if paint==i else 1)
		swatch.border_color=Color.WHITE
		btn.add_theme_stylebox_override("normal",swatch)
	var cosmetics:=HBoxContainer.new()
	cosmetics.add_theme_constant_override("separation",10)
	body.add_child(cosmetics)
	add_button(cosmetics,"Finish · "+GarageStyles.FINISHES[cosmetic_preview.x],func():
		cosmetic_preview.x=(cosmetic_preview.x+1)%game.progression.style_limits().x
		show_garage())
	add_button(cosmetics,"Plate · "+GarageStyles.PLATES[cosmetic_preview.y],func():
		cosmetic_preview.y=(cosmetic_preview.y+1)%game.progression.style_limits().y
		show_garage())
	add_button(cosmetics,"RESET COSMETICS",func():
		cosmetic_preview=Vector2i.ZERO
		show_garage())
	body.add_child(make_label("Top speed   %d km/h   •   No purchase required"%int(Catalog.TOPS[selected]),20))
	add_button(body,"DRIVE >",func():
		game.choose_vehicle(selected,paint,cosmetic_preview)
		close_panel())

func open_pause() -> void:
	begin_panel("PAUSED")
	body.add_child(make_label(Catalog.name_for(game.car.model)+"   •   REAL NCR",20))
	var spacer:=Control.new()
	spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(spacer)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	body.add_child(row)
	add_button(row,"RESUME DRIVE",close_panel)
	add_button(row,"GARAGE",open_garage)
	add_button(row,"FIND PLACE",open_search)
	add_button(row,"DRIVING JOBS",open_jobs)
	add_button(row,"SETTINGS",open_settings)
	add_button(body,"DRIVING RECORD",open_progression)
	add_button(body,"RETURN TO MAIN MENU",game.leave)
	var bottom:=Control.new()
	bottom.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(bottom)

func open_jobs() -> void:
	begin_panel("NCR driving jobs")
	var job_warning:=make_label("",16)
	if game.jobs.stage!=Jobs.Stage.IDLE:
		body.add_child(make_label(game.jobs.status(),20))
	if game.jobs.active():
		var actions:=HBoxContainer.new()
		actions.add_theme_constant_override("separation",10)
		body.add_child(actions)
		add_button(actions,"TRACK CURRENT JOB",func():
			game.route_job_waypoint()
			close_panel())
		add_button(actions,"CANCEL JOB",func():
			game.end_job()
			open_jobs())
	for index in range(Jobs.JOBS.size()):
		var details: Array=Jobs.JOBS[index]
		body.add_child(make_label(details[0],23))
		body.add_child(make_label(details[1],16))
		var previous: bool=game.jobs.type==index and game.jobs.stage!=Jobs.Stage.IDLE
		var action:="RESTART" if previous else "START"
		add_button(body,"%s  ·  %d completed"%[action,game.jobs.completed[index]],func():
			if not game.begin_job(index):job_warning.text=notice)
	body.add_child(make_label("Cyber City parking practice",23))
	body.add_child(make_label("Approach the marked bay, align the vehicle and stop inside for one second.",16))
	if game.parking.active:
		add_button(body,"CANCEL PARKING PRACTICE",func():
			game.end_parking()
			open_jobs())
	else:
		add_button(body,"PARKING PRACTICE  ·  %d completed"%game.parking.completed,func():
			if game.jobs.active():job_warning.text="Finish or cancel the active job first."
			elif not game.parking.fits(game.car.collision_shape.size):job_warning.text="Choose a smaller vehicle for this bay."
			elif not game.start_parking():job_warning.text="There is no connected route to the parking bay here.")
	body.add_child(job_warning)
	add_button(body,"DRIVING RECORD",open_progression)

func open_progression() -> void:
	begin_panel("Driving record")
	var stats:=settings_group(body,"NCR totals")
	for value in ["Distance  %.1f km"%game.trip_km,"Best speed  %.0f km/h"%game.progression.best_kmh,
		"Passenger trips  %d"%game.jobs.completed[0],"Cargo deliveries  %d"%game.jobs.completed[1],
		"Parking practices  %d"%game.parking.completed]:
		add_record_metric(stats,value,21)
	var rewards:=settings_group(body,"Garage rewards")
	var flags: int=game.progression.rewards
	add_record_metric(rewards,"Pearl body finish",21)
	add_record_metric(rewards,"Unlocked" if (flags & 1)!=0 else "Complete a passenger trip",17)
	add_record_metric(rewards,"Teal number plate",21)
	add_record_metric(rewards,"Unlocked" if (flags & 2)!=0 else "Complete a cargo delivery",17)
	var links:=HBoxContainer.new()
	body.add_child(links)
	add_button(links,"DRIVING JOBS",open_jobs)
	add_button(links,"GARAGE",open_garage)

func add_record_metric(grid: GridContainer, value: String, font_size: int) -> void:
	var metric:=make_label(value,font_size)
	metric.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	metric.custom_minimum_size.y=40.0
	grid.add_child(metric)

func settings_group(content: VBoxContainer, title: String) -> GridContainer:
	var heading:=make_label(title,21)
	heading.add_theme_color_override("font_color",Color("efd4a9"))
	content.add_child(heading)
	var grid:=GridContainer.new()
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.columns=2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",9)
	content.add_child(grid)
	return grid

func reset_driving_controls() -> void:
	use_wheel=true
	right_wheel=false
	steering_response=1
	large_controls=true
	control_sizes=Vector3i.ZERO
	wheel_opacity=0
	accelerator_opacity=0
	brake_opacity=0
	clear_controls()
	save_controls()
	layout()

func open_settings() -> void:
	var previous:=settings_scroll.scroll_vertical if is_instance_valid(settings_scroll) and panel_open else 0
	begin_panel("Driving settings")
	settings_scroll=ScrollContainer.new()
	settings_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	settings_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(settings_scroll)
	var content:=VBoxContainer.new()
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",14)
	settings_scroll.add_child(content)
	settings_scroll.set_deferred("scroll_vertical",previous)
	var grid:=settings_group(content,"Driving")
	add_button(grid,"Driving Experience / "+("Unlimited Free Drive" if game.unlimited_drive else "Realistic"),func():
		game.unlimited_drive=not game.unlimited_drive
		game.apply_driving_experience()
		game.save_profile()
		open_settings())
	if game.unlimited_drive:
		var limits:=preload("res://scripts/transmission.gd").FREE_LIMITS
		add_button(grid,"Speed limit / %d km/h"%limits[game.unlimited_preset],func():
			game.unlimited_preset=(game.unlimited_preset+1)%limits.size()
			game.apply_driving_experience()
			game.save_profile()
			open_settings())
		add_button(grid,"High-speed assist / "+("ON" if game.high_speed_assist else "OFF"),func():
			game.high_speed_assist=not game.high_speed_assist
			game.apply_driving_experience()
			game.save_profile()
			open_settings())
	add_button(grid,"Transmission / "+("Automatic" if game.car.transmission.automatic else "Manual"),func():
		game.car.transmission.toggle(game.car.speed)
		open_settings())
	grid=settings_group(content,"Touch controls")
	add_button(grid,"Reset driving controls",func():
		reset_driving_controls()
		open_settings())
	add_button(grid,"Steering / "+("WHEEL" if use_wheel else "ARROWS"),func():
		use_wheel=not use_wheel
		save_controls()
		layout()
		open_settings())
	add_button(grid,"Wheel side / "+("RIGHT" if right_wheel else "LEFT"),func():
		right_wheel=not right_wheel
		save_controls()
		layout()
		open_settings())
	add_button(grid,"Steering response / "+["SOFT","NORMAL","QUICK"][steering_response],func():
		steering_response=(steering_response+1)%3
		save_controls()
		open_settings())
	add_button(grid,"Controls / "+("LARGE" if large_controls else "STANDARD"),func():
		large_controls=not large_controls
		save_controls()
		layout()
		open_settings())
	for index in range(3):
		var title: String=["Wheel","Accelerator","Brake"][index]
		add_button(grid,"%s size / %d%%"%[title,int(CONTROL_SCALE[control_sizes[index]]*100)],func():
			control_sizes[index]=(control_sizes[index]+1)%CONTROL_SCALE.size()
			layout()
			save_controls()
			open_settings())
	add_button(grid,"Wheel opacity / %d%%"%int(CONTROL_OPACITY[wheel_opacity]*100),func():
		wheel_opacity=(wheel_opacity+1)%CONTROL_OPACITY.size()
		save_controls()
		open_settings())
	add_button(grid,"Gas opacity / %d%%"%int(CONTROL_OPACITY[accelerator_opacity]*100),func():
		accelerator_opacity=(accelerator_opacity+1)%CONTROL_OPACITY.size()
		save_controls()
		open_settings())
	add_button(grid,"Brake opacity / %d%%"%int(CONTROL_OPACITY[brake_opacity]*100),func():
		brake_opacity=(brake_opacity+1)%CONTROL_OPACITY.size()
		save_controls()
		open_settings())
	grid=settings_group(content,"Graphics and traffic")
	add_button(grid,"Graphics / "+["SMOOTH","BALANCED","HIGH"][game.quality],func():
		game.toggle_quality()
		open_settings())
	add_button(grid,"Traffic / "+["OFF","NORMAL","BUSY","LIGHT"][game.traffic_level],func():
		game.toggle_traffic()
		open_settings())
	add_button(grid,"Traffic schedule / "+game.traffic_schedule.display(),func():
		game.toggle_traffic_schedule()
		open_settings())
	add_button(grid,"Weather / "+["DAY","SUNSET","NIGHT","RAIN"][game.weather],func():
		game.cycle_weather()
		open_settings())
	add_button(grid,"End monsoon shower" if game.monsoon.remaining>0.0 else "Start monsoon shower",func():
		game.toggle_monsoon()
		close_panel())
	add_button(grid,"FPS / "+str(game.target_fps),func():
		game.target_fps=60 if game.target_fps==30 else 30
		Engine.max_fps=game.target_fps
		game.save_profile()
		open_settings())
	add_button(grid,"Adaptive graphics / "+("ON" if game.adaptive_graphics else "OFF"),func():
		game.adaptive_graphics=not game.adaptive_graphics
		game.save_profile()
		open_settings())
	grid=settings_group(content,"Camera and navigation")
	add_button(grid,"Rear-view mirror / "+("ON" if game.mirror_enabled else "OFF"),func():
		game.mirror_enabled=not game.mirror_enabled
		save_controls()
		game.update_mirror()
		open_settings())
	add_button(grid,"Map / "+("HEADING UP" if map_heading_up else "NORTH UP"),func():
		map_heading_up=not map_heading_up
		minimap.heading_up=map_heading_up
		save_controls()
		open_settings())
	add_button(grid,"Clear navigation",func():
		game.route.clear()
		game.cursor=0
		game.prepare_route()
		game.dest_name=""
		close_panel())
	add_button(grid,"Camera / "+["CHASE","COCKPIT","BONNET","ORBIT"][game.camera_mode],func():
		game.toggle_camera()
		open_settings())
	grid=settings_group(content,"Audio")
	add_button(grid,"Engine audio / "+["NORMAL","LOW","OFF"][game.engine_volume],func():
		game.engine_volume=(game.engine_volume+1)%game.AUDIO_LEVELS.size()
		game.apply_audio_settings()
		game.save_profile()
		open_settings())
	add_button(grid,"Horn audio / "+["NORMAL","LOW","OFF"][game.horn_volume],func():
		game.horn_volume=(game.horn_volume+1)%game.AUDIO_LEVELS.size()
		game.apply_audio_settings()
		game.save_profile()
		open_settings())
	grid=settings_group(content,"Diagnostics")
	add_button(grid,"Live diagnostics / "+("ON" if show_diagnostics else "OFF"),func():
		show_diagnostics=not show_diagnostics
		open_settings())
	add_button(grid,"15-second performance test",func():
		close_panel()
		game.start_benchmark())
	add_button(grid,"20-minute performance log",func():
		close_panel()
		game.start_benchmark(1200.0))
	add_button(grid,"Back to pause menu",open_pause)
	if not game.benchmark_result.is_empty():
		content.add_child(make_label("Last device test: %.1f FPS average | %.1f ms p95 | %d slow frames"%[game.benchmark_result["mean_fps"],game.benchmark_result["p95_ms"],game.benchmark_result["hitches"]],14))
	content.add_child(make_label("Performance: %d FPS · Render scale %.0f%% · %d draw calls · %d primitives"%[cached_fps,game.live_scale*100.0,game.last_draw_calls,game.last_triangles],14))
	content.add_child(make_label("Hold the brake after stopping to reverse in Automatic. Where D/R is available, select a direction at rest. P applies the parking brake.\nOpenStreetMap geometry. Concept car: Eric Chadwick / Darmstadt Graphics Group GmbH, CC BY 4.0 (adapted). Poly Haven and tevy CC0 assets. Collect Cars by drcollect, CC BY 4.0 (adapted), github.com/drcollect/collect-cars. Daily-use car models by vinish.dev, CC BY 4.0 (adapted), vinish.dev/free-3d-models/realistic-cars. No affiliation with GTA or vehicle manufacturers.",14))
