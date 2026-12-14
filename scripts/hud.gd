extends Control
signal camera_requested
signal reset_requested
signal fps_requested
signal mode_requested
signal shift_requested(direction: int)
signal quality_requested
var automatic := true
var gear := 1
var rpm := 900.0
var quality := 1
var actual_fps := 0.0
var distance_km := 0.0
var speed := 0.0
var reverse := false
var cockpit := false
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
		"left":Rect2(28,h-144,112,112),"right":Rect2(153,h-144,112,112),
		"brake":Rect2(w-270,h-142,108,110),"gas":Rect2(w-148,h-181,118,149),
		"camera":Rect2(w-156,22,130,48),"reset":Rect2(w-156,76,130,45),
		"fps":Rect2(w-156,127,130,44),"quality":Rect2(w-156,177,130,44),
		"mode":Rect2(w-310,h-240,142,48),
		"down":Rect2(w-310,h-188,68,42),"up":Rect2(w-236,h-188,68,42)
	}
	queue_redraw()

func held(action: String) -> bool:
	return action in fingers.values()

func hit(point: Vector2) -> String:
	for key in areas:
		if areas[key].has_point(point):
			return key
	return ""

func start_touch(index: int, point: Vector2) -> void:
	var key := hit(point)
	if key == "camera":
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
	if event is InputEventScreenTouch:
		if event.pressed:
			start_touch(event.index, event.position)
		else:
			fingers.erase(event.index)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var key := hit(event.position)
		fingers[event.index] = key if key in ["gas","brake","left","right"] else ""
	elif event is InputEventMouseButton and not DisplayServer.is_touchscreen_available() and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			start_touch(-1,event.position)
		else:
			fingers.erase(-1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		fingers.clear()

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
	var dark := Color(0.035,0.065,0.10,0.84)
	var light := Color("c9d8e6")
	var accent := Color("65c7ff")
	var gold := Color("ffcc82")
	if cockpit:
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
	for n in range(-4,5):
		var off := float(n)*radius/5.0
		var extent := sqrt(radius*radius-off*off)
		draw_line(center+Vector2(off,-extent),center+Vector2(off,extent),Color("68828d"),2.0 if n==0 else 1.0,true)
		draw_line(center+Vector2(-extent,off),center+Vector2(extent,off),Color("68828d"),1.0,true)
	var marker := center+location/1000.0*radius
	var tip := Vector2(-sin(heading),-cos(heading))*9.0
	draw_colored_polygon(PackedVector2Array([marker+tip,marker-tip*0.5+tip.orthogonal()*0.55,marker-tip*0.5-tip.orthogonal()*0.55]),gold)
	text_at(Vector2(39,202),"NCR  |  FREE DRIVE",12,light)
	var cx := size.x/2.0
	var meter := Rect2(cx-140,size.y-132,280,110)
	panel(meter,dark)
	var ratio := clampf(speed/300.0,0.0,1.0)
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
	var names := ["LOW 68%","BALANCED 85%","HIGH 100%"]
	var labels := {"left":"<","right":">","brake":"BRAKE" if not automatic else "BRAKE / R","gas":"ACCEL","camera":"CHASE" if cockpit else "COCKPIT","reset":"RESET","fps":"%d / %d FPS"%[int(actual_fps),fps_limit],"quality":names[quality],"mode":"AUTO" if automatic else "MANUAL","down":"G-","up":"G+"}
	for key in areas:
		var r: Rect2 = areas[key]
		var tint := dark
		if held(key): tint = Color(0.12,0.39,0.59,0.94)
		if key == "gas": tint = Color(0.08,0.29,0.36,0.89) if not held(key) else Color(0.14,0.60,0.70,0.96)
		if key == "brake": tint = Color(0.32,0.15,0.17,0.88) if not held(key) else Color(0.65,0.22,0.25,0.96)
		if key in ["up","down"] and automatic: tint = Color(0.06,0.09,0.12,0.55)
		panel(r,tint)
		var s: String = labels[key]
		var px := 33 if key in ["left","right"] else (18 if key in ["gas","brake"] else 14)
		var width := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		text_at(r.get_center()+Vector2(-width/2.0,px*0.32),s,px,light if key in ["up","down"] and automatic else Color.WHITE)
