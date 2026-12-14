extends Control
signal camera_requested
signal reset_requested
signal fps_requested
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
	areas = {"left":Rect2(24,h-150,110,120),"right":Rect2(146,h-150,110,120),"brake":Rect2(w-270,h-143,115,113),"gas":Rect2(w-143,h-180,115,150),"camera":Rect2(w-174,24,150,54),"reset":Rect2(w-174,90,150,50),"fps":Rect2(w-174,152,150,50)}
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
	else:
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
	var dark := Color(0.05,0.10,0.12,0.82)
	var light := Color("e8e9df")
	if cockpit:
		draw_colored_polygon(PackedVector2Array([Vector2(size.x*0.28,size.y),Vector2(size.x*0.36,size.y*0.84),Vector2(size.x*0.64,size.y*0.84),Vector2(size.x*0.72,size.y)]),Color(0.08,0.12,0.14,0.70))
	panel(Rect2(24,24,240,210),dark)
	text_at(Vector2(38,51),"BHARAT DRIVE",20,Color("f2ce7f"))
	text_at(Vector2(38,71),"DELHI NCR / FREE ROAM",12,light)
	var center := Vector2(144,150)
	var radius := 66.0
	draw_circle(center,radius,Color("354b43"))
	for n in range(-4,5):
		var d := n*radius/5.0
		var extent := sqrt(radius*radius-d*d)
		draw_line(center+Vector2(d,-extent),center+Vector2(d,extent),Color("789086"),1.7)
		draw_line(center+Vector2(-extent,d),center+Vector2(extent,d),Color("789086"),1.7)
	var marker := center+location/1000.0*radius
	var tip := Vector2(-sin(heading),-cos(heading))*10.0
	draw_colored_polygon(PackedVector2Array([marker+tip,marker-tip*0.5+tip.orthogonal()*0.5,marker-tip*0.5-tip.orthogonal()*0.5]),Color("ffd783"))
	text_at(Vector2(38,224),"1 KM RADIUS / OFFLINE",12,light)
	var meter := Rect2(size.x/2-88,size.y-120,176,92)
	panel(meter,dark)
	text_at(meter.position+Vector2(17,51),"%03d"%int(speed),43)
	text_at(meter.position+Vector2(115,43),"km/h",13,light)
	text_at(meter.position+Vector2(20,77),("R" if reverse else "D")+" | AUTO",15,Color("f2ce7f"))
	var labels := {"left":"LEFT","right":"RIGHT","brake":"BRAKE / R","gas":"ACCEL","camera":"CHASE" if cockpit else "COCKPIT","reset":"RESET CAR","fps":"FPS: %d"%fps_limit}
	for key in areas:
		var r: Rect2 = areas[key]
		panel(r,Color(0.32,0.49,0.40,0.90) if held(key) else dark)
		var s: String = labels[key]
		var px := 18 if key in ["gas","brake","left","right"] else 15
		var width := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		text_at(r.get_center()+Vector2(-width/2,6),s,px)
