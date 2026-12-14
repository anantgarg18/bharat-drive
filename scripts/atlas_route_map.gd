extends Control
var game: Node3D
var font: Font=ThemeDB.fallback_font

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	if not is_instance_valid(game) or game.route.is_empty():return
	draw_rect(Rect2(Vector2.ZERO,size),Color("192d38"))
	var lo: Vector2=game.route[0]
	var hi: Vector2=lo
	for p in game.route:
		lo=lo.min(p)
		hi=hi.max(p)
	var mid := (lo+hi)*0.5
	var extent := hi-lo+Vector2(2600,2600)
	var scale := minf((size.x-70)/maxf(1.0,extent.x),(size.y-70)/maxf(1.0,extent.y))
	var center := size*0.5
	for key in game.atlas.tiles:
		var tile: Dictionary=game.atlas.tiles[key]
		for r in tile["r"]:
			var a := Vector2(float(r[0]),float(r[1]))
			var b := Vector2(float(r[2]),float(r[3]))
			if absf(a.x-mid.x)>extent.x*0.65 or absf(a.y-mid.y)>extent.y*0.65:continue
			if float(r[4])<8.0:continue
			draw_line(center+(a-mid)*scale,center+(b-mid)*scale,Color("3f5662"),1.2,true)
	for i in range(game.route.size()-1):
		var a: Vector2=center+(game.route[i]-mid)*scale
		var b: Vector2=center+(game.route[i+1]-mid)*scale
		draw_line(a,b,Color("081721"),7,true)
		draw_line(a,b,Color("63c7ff"),4,true)
	var first: Vector2=center+(game.route[0]-mid)*scale
	var last: Vector2=center+(game.route[game.route.size()-1]-mid)*scale
	draw_circle(first,8.0,Color("c0f2cc"))
	draw_circle(last,9.0,Color("ffcd81"))
	draw_string(font,first+Vector2(10,-10),"START",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("c0f2cc"))
	draw_string(font,last+Vector2(10,-10),"DESTINATION",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("ffcd81"))
	draw_string(font,Vector2(16,size.y-18),"© OpenStreetMap contributors",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("d3dfe2"))
