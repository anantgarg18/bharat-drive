extends Control
const Catalog = preload("res://scripts/catalog.gd")
const RouteMap = preload("res://scripts/atlas_route_map.gd")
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

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(layout)
	layout()
	if not game.loaded:open_unavailable()

func layout() -> void:
	var h := size.y
	var w := size.x
	buttons = {"left":Rect2(24,h-138,108,110),"right":Rect2(144,h-138,108,110),"gas":Rect2(w-141,h-165,112,137),"brake":Rect2(w-264,h-138,110,110),"search":Rect2(24,22,260,54),"garage":Rect2(w-300,22,130,54),"menu":Rect2(w-157,22,130,54),"camera":Rect2(w-157,88,130,46),"reset":Rect2(w-157,146,130,46),"photo":Rect2(w-157,204,130,46),"map":Rect2(24,284,180,43),"gearup":Rect2(w-141,h-224,112,46),"geardown":Rect2(w-264,h-224,110,46)}
	queue_redraw()

func held(key: String) -> bool:return key in fingers.values()

func touch(index: int,pos: Vector2) -> void:
	if game.photo_mode:
		if pos.x<size.x*0.30:game.orbit_photo(-PI/9.0)
		elif pos.x>size.x*0.70:game.orbit_photo(PI/9.0)
		else:game.toggle_photo()
		return
	for k in buttons:
		if not buttons[k].has_point(pos):continue
		match k:
			"search":open_search()
			"garage":open_garage()
			"menu":open_settings()
			"camera":game.toggle_camera()
			"reset":game.reset_to_road()
			"photo":game.toggle_photo()
			"map":
				if game.route.is_empty():open_search()
				else:open_route_map()
			"gearup":game.car.transmission.shift(1,game.car.speed)
			"geardown":game.car.transmission.shift(-1,game.car.speed)
			_:fingers[index]=k
		return

func _input(event: InputEvent) -> void:
	if panel_open or not game.loaded:return
	if event is InputEventScreenTouch:
		if event.pressed:touch(event.index,event.position)
		else:fingers.erase(event.index)
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var key: String = fingers[event.index]
		if not buttons[key].has_point(event.position):fingers.erase(event.index)
	elif event is InputEventMouseButton and not DisplayServer.is_touchscreen_available() and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:touch(-1,event.position)
		else:fingers.erase(-1)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:fingers.clear()

func label_at(p: Vector2,t: String,px: int,col: Color = Color.WHITE) -> void:
	draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func card(r: Rect2,col: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(14)
	s.set_border_width_all(1)
	s.border_color = Color(1,1,1,0.15)
	draw_style_box(s,r)

func _draw() -> void:
	if not game.loaded or panel_open:return
	if game.photo_mode:
		label_at(Vector2(24,32),"PHOTO  /  Tap sides to orbit, centre to exit",17,Color(1,1,1,0.8))
		return
	if game.weather==3:
		for i in range(70):
			var phase:=float(Time.get_ticks_msec())*0.001
			var x:=fposmod(float(i)*193.0+phase*145.0,size.x+40.0)
			var y:=fposmod(float(i)*79.0+phase*620.0,size.y+40.0)
			draw_line(Vector2(x,y),Vector2(x-8,y+22),Color(0.72,0.81,0.89,0.26),1.1,true)
	var bg := Color(0.035,0.065,0.09,0.90)
	var accent := Color("8ed7ff")
	var text := {"left":"<","right":">","gas":"ACCEL","brake":"BRAKE","search":"Search real places","garage":"GARAGE","menu":"MENU","camera":"CAMERA","reset":"RECOVER","photo":"PHOTO","map":"ROUTE MAP","gearup":"G+","geardown":"G-"}
	for key in buttons:
		if key in ["gearup","geardown"] and game.car.transmission.automatic:continue
		var r: Rect2=buttons[key]
		card(r,Color("28799e") if held(key) else bg)
		var s: String=text[key]
		var px := 30 if key in ["left","right"] else 17
		var width := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		label_at(r.get_center()+Vector2(-width/2,px*0.3),s,px)
	card(Rect2(size.x/2-125,size.y-116,250,92),bg)
	label_at(Vector2(size.x/2-105,size.y-67),"%03d km/h"%int(absf(game.car.speed)*3.6),36)
	label_at(Vector2(size.x/2-105,size.y-39),Catalog.name_for(game.car.model)+"  /  "+("AUTO" if game.car.transmission.automatic else "GEAR "+str(game.car.transmission.gear)),14,accent)
	var center := Vector2(116,174)
	var radius := 80.0
	draw_circle(center,radius,bg)
	var pos := Vector2(game.car.position.x,game.car.position.z)
	var scale := radius/430.0
	var tile := Vector2i(floori(pos.x/400),floori(pos.y/400))
	for x in range(tile.x-1,tile.x+2):
		for y in range(tile.y-1,tile.y+2):
			var key := "%d,%d"%[x,y]
			if not game.atlas.tiles.has(key):continue
			for r in game.atlas.tiles[key]["r"]:
				var a := center+(Vector2(float(r[0]),float(r[1]))-pos)*scale
				var b := center+(Vector2(float(r[2]),float(r[3]))-pos)*scale
				if a.distance_to(center)<radius and b.distance_to(center)<radius:draw_line(a,b,Color("607d8e"),1.3,true)
	if not game.route.is_empty():
		for i in range(maxi(0,game.cursor-1),game.route.size()-1):
			var a: Vector2=center+(game.route[i]-pos)*scale
			var b: Vector2=center+(game.route[i+1]-pos)*scale
			if a.distance_to(center)<radius and b.distance_to(center)<radius:draw_line(a,b,accent,4,true)
		var next_index: int=mini(game.cursor,game.route.size()-1)
		var dir: Vector2=(game.route[next_index]-pos).normalized()
		draw_line(center,center+dir*58,accent,3,true)
	draw_circle(center,5,Color("ffe19c"))
	card(Rect2(24,255,200,25),bg)
	label_at(Vector2(30,272),"© OpenStreetMap contributors",11,accent)
	if game.dest_name!="":
		card(Rect2(size.x/2-200,22,400,64),bg)
		label_at(Vector2(size.x/2-184,46),game.dest_name.left(36),17,accent)
		label_at(Vector2(size.x/2-184,70),"%.1f km remaining  |  Follow blue route"% (game.remaining()/1000.0),15)
	if notice!="":
		card(Rect2(24,335,330,31),bg)
		label_at(Vector2(32,355),notice.left(46),14,accent)

func make_label(t: String,px: int) -> Label:
	var l := Label.new()
	l.text=t
	l.add_theme_font_size_override("font_size",px)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func add_button(parent: Control,t: String,callback: Callable) -> Button:
	var b := Button.new()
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
	fingers.clear()
	if game.loaded:
		game.car.speed=0.0
		game.car.velocity=Vector3.ZERO
	overlay=PanelContainer.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	overlay.offset_left=34
	overlay.offset_top=24
	overlay.offset_right=-34
	overlay.offset_bottom=-24
	var st := StyleBoxFlat.new()
	st.bg_color=Color("122437")
	st.set_corner_radius_all(18)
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
	panel_open=false
	fingers.clear()
	queue_redraw()

func open_unavailable() -> void:
	begin_panel("Real NCR / Map data unavailable")
	body.add_child(make_label("The external map-data download was unavailable for this build. No invented map has been substituted. Career and Free Mode remain available.",21))
	add_button(body,"RETURN TO BHARAT DRIVE",game.leave)

func open_search() -> void:
	begin_panel("Search Delhi NCR")
	body.add_child(make_label("Offline road and place index · South Delhi–Gurugram corridor",16))
	query=LineEdit.new()
	query.placeholder_text="Search a station, road or neighbourhood"
	query.custom_minimum_size=Vector2(0,56)
	query.add_theme_font_size_override("font_size",22)
	body.add_child(query)
	var row:=HBoxContainer.new()
	body.add_child(row)
	add_button(row,"Malviya Nagar Metro",func():quick_search("Malviya Nagar Metro"))
	add_button(row,"New Colony Gurugram",func():quick_search("New Colony Gurugram"))
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	results=VBoxContainer.new()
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
	var hits: Array=game.atlas.search(value)
	if hits.is_empty():
		results.add_child(make_label("Search a mapped place. Unmapped destinations are not available.",18))
	for p in hits:
		var row:=HBoxContainer.new()
		results.add_child(row)
		add_button(row,str(p[0])+"  /  "+str(p[3]),func():game.set_destination(p))
		var spawn:=add_button(row,"START HERE",func():game.spawn_place(p))
		spawn.size_flags_horizontal=Control.SIZE_SHRINK_END

func open_route_map() -> void:
	begin_panel("Your route")
	body.add_child(make_label(game.dest_name+"  /  %.1f km"% (game.remaining()/1000.0),24))
	var map_view := RouteMap.new()
	map_view.game=game
	map_view.custom_minimum_size=Vector2(0,340)
	map_view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(map_view)
	add_button(body,"START DRIVING",close_panel)
	body.add_child(make_label("Blue line follows connected mapped roads. Offline game navigation, not live road guidance.",15))

func open_garage() -> void:
	begin_panel("Garage / All vehicles free")
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var grid:=GridContainer.new()
	grid.columns=2
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for i in range(Catalog.NAMES.size()):
		add_button(grid,Catalog.NAMES[i]+"  /  %d km/h"%int(Catalog.TOPS[i]),func():
			game.choose_vehicle(i,paint)
			close_panel())
	add_button(body,"Cycle paint colour",func():
		paint=(paint+1)%Catalog.PAINTS.size()
		game.choose_vehicle(game.car.model,paint))

func open_settings() -> void:
	begin_panel("Real NCR / Settings")
	add_button(body,"Transmission / "+("Automatic" if game.car.transmission.automatic else "Manual"),func():
		game.car.transmission.toggle(0.0)
		open_settings())
	add_button(body,"Gear up",func():game.car.transmission.shift(1,0.0))
	add_button(body,"Gear down",func():game.car.transmission.shift(-1,0.0))
	add_button(body,"Graphics / "+["LOW","BALANCED","HIGH"][game.quality],func():
		game.toggle_quality()
		open_settings())
	add_button(body,"Traffic / "+["OFF","NORMAL","BUSY","LIGHT"][game.traffic_level],func():
		game.toggle_traffic()
		open_settings())
	add_button(body,"Weather / "+["DAY","SUNSET","NIGHT","RAIN"][game.weather],func():
		game.cycle_weather()
		open_settings())
	add_button(body,"Clear navigation",func():
		game.route.clear()
		game.dest_name=""
		close_panel())
	add_button(body,"Return to Career / Sandbox",game.leave)
	body.add_child(make_label("OpenStreetMap geometry. Concept car: Eric Chadwick / Darmstadt Graphics Group GmbH, CC BY 4.0 (adapted). Poly Haven and tevy CC0 assets. No affiliation with GTA or vehicle manufacturers.",14))
