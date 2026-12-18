extends Control
signal camera_requested
signal reset_requested
signal fps_requested
signal mode_requested
signal shift_requested(direction: int)
signal quality_requested
signal menu_requested
signal horn_requested
signal light_requested
signal map_requested
signal photo_requested
signal orbit_requested(amount: float)
signal destination_requested(point: Vector2)
var free_mode := false
var photo_mode := false
var camera_name := "CHASE"
var cash := 2500
var fuel := 100.0
var health := 100.0
var max_speed := 300.0
var vehicle_name := "Apex GT"
var job_title := ""
var job_progress := ""
var has_target := false
var target := Vector2.ZERO
var weather := 0
var rain_phase := 0.0
var lights_on := false
var notice := ""
var expanded_map := false
var wheel_mode := true
var analog_steer := 0.0
var wheel_finger := -100
var wheel_start := Vector2.ZERO
var job_detail := ""
var automatic := true
var gear := 1
var rpm := 900.0
var quality := 1
var actual_fps := 0.0
var distance_km := 0.0
var speed := 0.0
var reverse := false
var cockpit := false
var physical_cockpit := false
var fps_limit := 30
var location := Vector2.ZERO
var heading := 0.0
var fingers: Dictionary = {}
var areas: Dictionary = {}
var font: Font = ThemeDB.fallback_font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(layout)
	layout()

func layout() -> void:
	var h := size.y
	var w := size.x
	areas = {
		"menu":Rect2(254,22,125,48),"photo":Rect2(392,22,125,48),"horn":Rect2(28,h-209,112,52),"lights":Rect2(153,h-209,112,52),
		"left":Rect2(28,h-144,112,112),"right":Rect2(153,h-144,112,112),
		"brake":Rect2(w-300,h-182,142,150),"gas":Rect2(w-144,h-222,118,190),
		"camera":Rect2(w-156,22,130,48),"reset":Rect2(w-156,76,130,45),
		"fps":Rect2(w-156,127,130,44),"quality":Rect2(w-156,177,130,44),
		"mode":Rect2(w-300,h-310,142,56),"handbrake":Rect2(w-144,h-286,118,54),
		"down":Rect2(w-300,h-244,67,54),"up":Rect2(w-225,h-244,67,54)
	}
	var driving := preload("res://scripts/touch_layout.gd").driving(size,true)
	areas.merge(driving,true)
	var gas: Rect2=areas["gas"]
	var brake: Rect2=areas["brake"]
	var gear_y:=gas.position.y-64.0
	var gear_w:=(brake.size.x-10.0)*0.5
	areas["down"]=Rect2(brake.position.x,gear_y,gear_w,54)
	areas["up"]=Rect2(brake.position.x+gear_w+10,gear_y,gear_w,54)
	areas["handbrake"]=Rect2(gas.position.x,gear_y,gas.size.x,54)
	areas["mode"]=Rect2(brake.position.x,gear_y-62,brake.size.x,52)
	if wheel_mode:
		areas.erase("left")
		areas.erase("right")
		var wheel: Rect2=areas["wheel"]
		areas["horn"]=Rect2(22,wheel.position.y-58,66,48)
		areas["lights"]=Rect2(100,wheel.position.y-58,90,48)
	else:
		areas.erase("wheel")
	queue_redraw()

func held(action: String) -> bool:
	return action in fingers.values()

func hit(point: Vector2) -> String:
	for key in areas:
		if areas[key].has_point(point):
			return key
	return ""

func start_touch(index: int, point: Vector2) -> void:
	if not visible: return
	if photo_mode:
		if point.x<size.x*0.30: orbit_requested.emit(-PI/8.0)
		elif point.x>size.x*0.70: orbit_requested.emit(PI/8.0)
		else: photo_requested.emit()
		return
	if expanded_map:
		if free_mode:
			var center := size*0.5
			var radius := minf(size.y*0.40,size.x*0.35)
			if point.distance_to(center)<=radius:
				destination_requested.emit((point-center)/radius*1000.0)
				return
		map_requested.emit()
		return
	if Rect2(24,22,210,188).has_point(point):
		map_requested.emit()
		return
	var key := hit(point)
	if key == "wheel":
		wheel_finger = index
		wheel_start = point
		analog_steer = 0.0
	elif key == "photo":
		if free_mode: photo_requested.emit()
	elif key == "menu":
		menu_requested.emit()
	elif key == "horn":
		horn_requested.emit()
	elif key == "lights":
		light_requested.emit()
	elif key == "camera":
		camera_requested.emit()
	elif key == "reset":
		reset_requested.emit()
	elif key == "fps":
		fps_requested.emit()
	elif key == "quality":
		quality_requested.emit()
	elif key == "mode":
		mode_requested.emit()
	elif key == "up":
		shift_requested.emit(1)
	elif key == "down":
		shift_requested.emit(-1)
	elif key != "":
		fingers[index] = key

func _input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventScreenTouch:
		if event.pressed:
			start_touch(event.index, event.position)
		else:
			fingers.erase(event.index)
			if event.index==wheel_finger:
				wheel_finger = -100
				analog_steer = 0.0
	elif event is InputEventScreenDrag and event.index==wheel_finger:
		analog_steer = clampf((wheel_start.x-event.position.x)/75.0,-1.0,1.0)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var key := hit(event.position)
		fingers[event.index] = key if key in ["gas","brake","left","right","handbrake"] else ""
	elif event is InputEventMouseButton and not DisplayServer.is_touchscreen_available() and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			start_touch(-1,event.position)
		else:
			fingers.erase(-1)
			if wheel_finger==-1:
				wheel_finger=-100
				analog_steer=0.0
	elif event is InputEventMouseMotion and wheel_finger==-1:
		analog_steer=clampf((wheel_start.x-event.position.x)/75.0,-1.0,1.0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		fingers.clear()
		analog_steer = 0.0
		wheel_finger = -100

func panel(rect: Rect2, tint: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(14)
	style.set_border_width_all(1)
	style.border_color = Color(1,1,1,0.18)
	draw_style_box(style, rect)

func text_at(pos: Vector2, value: String, px: int, tint := Color.WHITE) -> void:
	draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func _draw() -> void:
	if areas.is_empty():
		return
	if photo_mode:
		text_at(Vector2(30,40),"PHOTO VIEW  |  Tap left/right to orbit; middle to exit",18,Color(1,1,1,0.65))
		return
	var dark := Color(0.045,0.055,0.065,0.73)
	var light := Color("c9d8e6")
	var accent := Color("65c7ff")
	var gold := Color("ffcc82")
	if weather==3:
		for i in range(85):
			var x := fposmod(float(i)*173.0+rain_phase*330.0,size.x+80.0)-40.0
			var y := fposmod(float(i)*79.0+rain_phase*780.0,size.y+60.0)-30.0
			draw_line(Vector2(x,y),Vector2(x-9,y+24),Color(0.72,0.83,0.92,0.24),1.2,true)
	if expanded_map:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.025,0.05,0.08,0.96))
		var map_center := size*0.5
		var map_radius := minf(size.y*0.40,size.x*0.35)
		draw_circle(map_center,map_radius,Color("28413f"))
		draw_arc(map_center,map_radius*0.845,0,TAU,96,Color("a2b3bc"),3.0,true)
		for i in range(-4,5):
			var dist := float(i)*map_radius/5.0
			var length := sqrt(map_radius*map_radius-dist*dist)
			draw_line(map_center+Vector2(dist,-length),map_center+Vector2(dist,length),Color("7f9ba6"),4.0 if i==0 else 2.0,true)
			draw_line(map_center+Vector2(-length,dist),map_center+Vector2(length,dist),Color("7f9ba6"),2.0,true)
		text_at(map_center+Vector2(-map_radius*0.83,15),"MARKET",17,light)
		text_at(map_center+Vector2(map_radius*0.43,15),"CYBER",17,light)
		text_at(map_center+Vector2(-65,-map_radius*0.74),"PARK",17,light)
		var player := map_center+location/1000.0*map_radius
		draw_circle(player,8.0,gold)
		if has_target:
			var dest := map_center+target/1000.0*map_radius
			draw_line(player,dest,accent,2.0,true)
			draw_circle(dest,9.0,accent)
		text_at(Vector2(35,48),"NCR  /  WORLD MAP",26,accent)
		text_at(Vector2(35,80),("Tap a road to set destination; outside map to return" if free_mode else "Tap anywhere to return"),18,light)
		return
	if cockpit and not physical_cockpit:
		var dash_y := size.y*0.79
		draw_colored_polygon(PackedVector2Array([Vector2(0,size.y),Vector2(0,dash_y+20),Vector2(size.x*0.22,dash_y-18),Vector2(size.x*0.78,dash_y-18),Vector2(size.x,dash_y+20),Vector2(size.x,size.y)]),Color("19222b"))
		draw_arc(Vector2(size.x*0.65,size.y*0.97),95,0,TAU,48,Color("090f17"),17,true)
		draw_arc(Vector2(size.x*0.65,size.y*0.97),95,0,TAU,48,Color("52616a"),2,true)
	panel(Rect2(24,22,210,188),dark)
	text_at(Vector2(39,47),"BHARAT DRIVE",18,accent)
	var district := "CAPITAL BOULEVARD"
	if location.x>200.0: district = "CYBER DISTRICT"
	elif location.x< -200.0: district = "OLD CITY MARKET"
	elif location.y< -300.0: district = "GREEN PARK"
	text_at(Vector2(39,66),district,12,light)
	var center := Vector2(128,137)
	var radius := 62.0
	draw_circle(center,radius,Color("253e43"),true,-1,true)
	draw_arc(center,radius*0.845,0,TAU,48,Color("8ca4ae"),1.3,true)
	for n in range(-4,5):
		var off := float(n)*radius/5.0
		var extent := sqrt(radius*radius-off*off)
		draw_line(center+Vector2(off,-extent),center+Vector2(off,extent),Color("68828d"),2.0 if n==0 else 1.0,true)
		draw_line(center+Vector2(-extent,off),center+Vector2(extent,off),Color("68828d"),1.0,true)
	var marker := center+location/1000.0*radius
	var tip := Vector2(-sin(heading),-cos(heading))*9.0
	draw_colored_polygon(PackedVector2Array([marker+tip,marker-tip*0.5+tip.orthogonal()*0.55,marker-tip*0.5-tip.orthogonal()*0.55]),gold)
	if has_target:
		var destination := center+target/1000.0*radius
		draw_line(marker,destination,accent,1.6,true)
		draw_circle(destination,4.0,accent)
	text_at(Vector2(39,202),"NCR  |  MAP +",12,light)
	panel(Rect2(254,78,330,79),Color(0.045,0.055,0.065,0.48))
	text_at(Vector2(267,101),vehicle_name+("  |  FREE MODE" if free_mode else "  |  Rs %d"%cash),16,gold)
	text_at(Vector2(267,123),"FUEL  %d%%     CONDITION  %d%%"%[int(fuel),int(health)],14,light)
	var weather_names := ["DAY","SUNSET","NIGHT","RAIN","FOG"]
	text_at(Vector2(267,144),weather_names[weather]+"   |   OFFLINE",13,accent)
	if has_target:
		panel(Rect2(size.x/2.0-185,174,370,88),dark)
		text_at(Vector2(size.x/2.0-171,198),job_title+"   "+job_progress,17,accent)
		text_at(Vector2(size.x/2.0-171,220),"Waypoint %.0f m"%location.distance_to(target),15,light)
		text_at(Vector2(size.x/2.0-171,243),job_detail,13,gold)
	if notice!="":
		panel(Rect2(size.x/2.0-210,size.y*0.34,420,46),dark)
		text_at(Vector2(size.x/2.0-196,size.y*0.34+28),notice,15,gold)
	var cx := size.x/2.0
	var meter := Rect2(cx-140,size.y-132,280,110)
	panel(meter,dark)
	var ratio := clampf(speed/max_speed,0.0,1.0)
	var dial := meter.position+Vector2(55,62)
	draw_arc(dial,40,PI*0.73,PI*2.27,48,Color("344451"),6,true)
	draw_arc(dial,40,PI*0.73,PI*0.73+PI*1.54*maxf(ratio,0.001),48,accent if ratio<0.87 else gold,6,true)
	text_at(meter.position+Vector2(22,68),"%03d"%int(roundf(speed)),28)
	text_at(meter.position+Vector2(32,84),"km/h",11,light)
	var gear_text := "R" if gear < 0 else ("N" if gear == 0 else str(gear))
	text_at(meter.position+Vector2(115,29),("AUTO" if automatic else "MANUAL")+"  /  "+gear_text,17,gold)
	text_at(meter.position+Vector2(115,52),"%04d RPM"%int(rpm),14,light)
	draw_rect(Rect2(meter.position+Vector2(115,60),Vector2(145,6)),Color("344451"))
	draw_rect(Rect2(meter.position+Vector2(115,60),Vector2(145*clampf(rpm/7800.0,0.0,1.0),6)),accent)
	text_at(meter.position+Vector2(115,89),"TRIP %.2f km"%distance_km,13,light)
	var names := ["SMOOTH 58%","BALANCED 72%","HIGH 100%"]
	var labels := {"left":"<","right":">","brake":"BRAKE" if not automatic else "BRAKE / R","gas":"GAS","camera":camera_name,"menu":"MENU","photo":"PHOTO VIEW","horn":"HORN","lights":"LIGHT ON" if lights_on else "LIGHT OFF","reset":"RESET","fps":"%d / %d FPS"%[int(actual_fps),fps_limit],"quality":names[quality],"mode":"AUTO" if automatic else "MANUAL","down":"G-","up":"G+","handbrake":"HANDBRAKE","wheel":"STEER"}
	for key in areas:
		if key=="photo" and not free_mode: continue
		var r: Rect2 = areas[key]
		if key=="wheel":
			var wheel_center := r.get_center()
			var wheel_scale := r.size.x / 192.0
			draw_circle(wheel_center,94.0*wheel_scale,Color(0,0,0,0.20),true,-1,true)
			draw_arc(wheel_center,81.0*wheel_scale,0,TAU,80,Color(0.11,0.13,0.14,0.91),24*wheel_scale,true)
			draw_arc(wheel_center,72.0*wheel_scale,0,TAU,80,Color("9ca4a7"),2,true)
			for spoke in range(3):
				var a := TAU*float(spoke)/3.0-PI/2.0-analog_steer*1.4
				draw_line(wheel_center,wheel_center+Vector2(cos(a),sin(a))*72.0*wheel_scale,Color("747b7e"),15.0*wheel_scale,true)
			draw_circle(wheel_center,27.0*wheel_scale,Color("202528"),true,-1,true)
			text_at(wheel_center+Vector2(-13,6),"BD",18)
			continue
		var tint := dark
		if held(key): tint = Color(0.12,0.39,0.59,0.94)
		if key == "gas": tint = Color(0.20,0.23,0.24,0.84) if not held(key) else Color(0.54,0.64,0.65,0.95)
		if key == "brake": tint = Color(0.20,0.23,0.24,0.84) if not held(key) else Color(0.54,0.64,0.65,0.95)
		if key in ["up","down"] and automatic: tint = Color(0.06,0.09,0.12,0.55)
		panel(r,tint)
		if key in ["gas","brake"]:
			for i in range(4):
				var y:=r.position.y+12+float(i)*(r.size.y-43)/4.0
				draw_line(Vector2(r.position.x+13,y),Vector2(r.end.x-13,y),Color(0.82,0.85,0.86,0.55),3,true)
		var s: String = labels[key]
		var px := 33 if key in ["left","right"] else (18 if key in ["gas","brake"] else 14)
		var width := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		text_at(r.get_center()+Vector2(-width/2.0,px*0.32),s,px,light if key in ["up","down"] and automatic else Color.WHITE)
