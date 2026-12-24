extends Control
const Parking=preload("res://scripts/parking_practice.gd")
var game: Node3D
var font: Font=ThemeDB.fallback_font
var small_map:=false
var heading_up:=false
var follow:=true
var world_center:=Vector2.ZERO
var span:=220.0
var automatic_zoom:=true
var refresh_elapsed:=0.0
var cached_bounds:=Rect2i()
var cached_level:=-1
var minor: Array[PackedVector2Array]=[]
var major: Array[PackedVector2Array]=[]
var touches: Dictionary={}
var drag_mouse:=false
var last_draw_pos:=Vector2(INF,INF)
var last_draw_heading:=Vector2.ZERO
var last_draw_span:=-1.0
var last_draw_cursor:=-1
var last_draw_route_size:=-1
var last_draw_route_revision:=-1
var route_paint_revision:=-1
var route_paint_cursor:=-1
var route_paint_surface: Array[PackedVector2Array]=[]
var route_paint_elevated: Array[PackedVector2Array]=[]
var route_paint_tunnel: Array[PackedVector2Array]=[]

func _ready() -> void:
	mouse_filter=MOUSE_FILTER_IGNORE if small_map else MOUSE_FILTER_STOP
	clip_contents=not small_map
	resized.connect(queue_redraw)
	if is_instance_valid(game) and game.loaded:world_center=vehicle_position()

func vehicle_position() -> Vector2:
	return Vector2(game.car.position.x,game.car.position.z)

func vehicle_heading() -> Vector2:
	var z: Vector3=game.car.global_transform.basis.z
	return Vector2(-z.x,-z.z).normalized()

func _process(dt: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(game) or not game.loaded:return
	if small_map:
		refresh_elapsed+=dt
		if refresh_elapsed<0.12:return
		refresh_elapsed=0.0
		if automatic_zoom:
			var distance: float=game.maneuver_distance if game.cursor<game.route.size()-1 else INF
			span=lerpf(span,navigation_span(game.car.speed,distance),0.45)
		var p:=vehicle_position()
		var heading:=vehicle_heading()
		if p.distance_to(last_draw_pos)>1.0 or heading.distance_to(last_draw_heading)>0.025 or absf(span-last_draw_span)>1.0 or last_draw_cursor!=game.cursor or last_draw_route_size!=game.route.size() or last_draw_route_revision!=game.route_revision:
			queue_redraw()

static func navigation_span(speed: float, turn_distance: float) -> float:
	var pace:=absf(speed)
	var normal:=clampf(115.0+pace*6.0,115.0,420.0)
	var lookahead:=clampf(pace*6.0,115.0,220.0)
	var advance:=smoothstep(40.0,lookahead,turn_distance)
	return lerpf(minf(normal,132.0),normal,advance)

static func route_paint_level(a_height: float,b_height: float) -> int:
	var midpoint:=(a_height+b_height)*0.5
	if midpoint>=1.5:return 1
	if midpoint<=-1.5:return -1
	return 0

func rebuild_route_paint() -> void:
	if route_paint_revision==game.route_revision and route_paint_cursor==game.cursor:return
	route_paint_revision=game.route_revision
	route_paint_cursor=game.cursor
	route_paint_surface.clear()
	route_paint_elevated.clear()
	route_paint_tunnel.clear()
	var start:=maxi(0,game.cursor-1)
	var stop: int=mini(start+120,game.route.size()-1) if small_map else game.route.size()-1
	var heights: Dictionary=game.atlas.grades.heights
	for i in range(start,stop):
		var a: Vector2=game.route[i]
		var b: Vector2=game.route[i+1]
		var segment:=PackedVector2Array([a,b])
		match route_paint_level(heights.get(a,0.0),heights.get(b,0.0)):
			1: route_paint_elevated.append(segment)
			-1: route_paint_tunnel.append(segment)
			_: route_paint_surface.append(segment)

func zoom(factor: float) -> void:
	if not is_finite(factor) or factor<=0.0:return
	span=clampf(span*factor,45.0,24000.0)
	automatic_zoom=false
	queue_redraw()

func zoom_at(factor: float,pixel: Vector2) -> void:
	if not is_finite(factor) or factor<=0.0:return
	if follow:world_center=vehicle_position()
	follow=false
	var angle:=vehicle_heading().angle()+PI*0.5 if heading_up else 0.0
	var offset:=(pixel-size*0.5).rotated(angle)
	var before:=offset/pixels_per_metre()
	zoom(factor)
	world_center=(world_center+before-offset/pixels_per_metre()).clamp(Vector2(-24000,-24000),Vector2(24000,24000))

func center_point() -> Vector2:
	return vehicle_position() if follow else world_center

func recenter() -> void:
	follow=true
	world_center=vehicle_position()
	queue_redraw()

func fit_route() -> void:
	if game.route.is_empty():
		recenter()
		return
	var low:=vehicle_position()
	var high:=low
	for p in game.route:
		low=low.min(p)
		high=high.max(p)
	world_center=(low+high)*0.5
	heading_up=false
	span=fit_span(high-low,size)
	follow=false
	queue_redraw()

func pixels_per_metre() -> float:
	return maxf(1.0,minf(size.x,size.y))*0.5/maxf(1.0,span)

func pan(delta: Vector2) -> void:
	if follow:world_center=vehicle_position()
	follow=false
	var angle:=vehicle_heading().angle()+PI*0.5 if heading_up else 0.0
	world_center-=delta.rotated(angle)/pixels_per_metre()
	world_center=world_center.clamp(Vector2(-24000,-24000),Vector2(24000,24000))
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if small_map:return
	if event is InputEventScreenTouch:
		if event.pressed:touches[event.index]=event.position
		else:touches.erase(event.index)
		accept_event()
	elif event is InputEventScreenDrag:
		var old: Vector2=touches.get(event.index,event.position)
		touches[event.index]=event.position
		if touches.size()==2:
			for key in touches:
				if key==event.index:continue
				var other: Vector2=touches[key]
				var before:=maxf(10.0,old.distance_to(other))
				var after:=maxf(10.0,event.position.distance_to(other))
				zoom_at(before/after,(old+other)*0.5)
				pan((event.position-old)*0.5)
		else:pan(event.relative)
		accept_event()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:zoom_at(0.75,event.position)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom_at(1.33,event.position)
		elif event.button_index==MOUSE_BUTTON_LEFT:drag_mouse=event.pressed
		accept_event()
	elif event is InputEventMouseMotion and drag_mouse:
		pan(event.relative)
		accept_event()

func rebuild(mid: Vector2,extent: Vector2,level: int) -> void:
	var low:=Vector2i(floori((mid.x-extent.x)/400.0),floori((mid.y-extent.y)/400.0))
	var high:=Vector2i(floori((mid.x+extent.x)/400.0),floori((mid.y+extent.y)/400.0))
	var bounds:=Rect2i(low,high-low+Vector2i.ONE)
	if bounds==cached_bounds and cached_level==level:return
	cached_bounds=bounds
	cached_level=level
	minor.clear()
	major.clear()
	for x in range(low.x,high.x+1):
		for z in range(low.y,high.y+1):
			var key:="%d,%d"%[x,z]
			if not game.atlas.tiles.has(key):continue
			for r in game.atlas.tiles[key]["r"]:
				var width:=float(r[4])
				if level==2 and width<8.0:continue
				if level==1 and width<5.0:continue
				var line:=PackedVector2Array([Vector2(float(r[0]),float(r[1])),Vector2(float(r[2]),float(r[3]))])
				if width>=8.0:major.append(line)
				else:minor.append(line)

func clip_circle(a: Vector2,b: Vector2,radius: float) -> PackedVector2Array:
	var d:=b-a
	var len2:=d.length_squared()
	if len2<0.00001:return PackedVector2Array()
	var t:=-a.dot(d)/len2
	var distance2:=(a+d*t).length_squared()
	if distance2>radius*radius:return PackedVector2Array()
	var half:=sqrt(maxf(0.0,(radius*radius-distance2)/len2))
	var start:=maxf(0.0,t-half)
	var finish:=minf(1.0,t+half)
	if start>=finish:return PackedVector2Array()
	return PackedVector2Array([a+d*start,a+d*finish])

func point(p: Vector2,mid: Vector2,angle: float,scale_value: float) -> Vector2:
	return (p-mid).rotated(-angle)*scale_value

func draw_roads(lines: Array[PackedVector2Array],mid: Vector2,angle: float,scale_value: float,center: Vector2,radius: float,color: Color,width: float) -> void:
	var points:=project_roads(lines,mid,angle,scale_value,center,radius)
	if points.size()>1:draw_multiline(points,color,width,true)

func project_roads(lines: Array[PackedVector2Array],mid: Vector2,angle: float,scale_value: float,center: Vector2,radius: float) -> PackedVector2Array:
	var points:=PackedVector2Array()
	var circle_radius:=radius-3.0
	var circle_limit:=circle_radius*circle_radius
	var half:=center+Vector2.ONE*4.0
	var box:=Rect2(-half,half*2.0)
	# Transform each endpoint once. The common visible case needs no
	# intermediate clipped pair, while straddling lines still use the exact tests.
	var transform:=Transform2D(-angle,Vector2.ZERO).scaled(Vector2.ONE*scale_value)
	for segment in lines:
		var a:=transform*(segment[0]-mid)
		var b:=transform*(segment[1]-mid)
		if small_map:
			if a.distance_squared_to(b)<0.00001:continue
			if a.length_squared()>circle_limit or b.length_squared()>circle_limit:
				var clipped:=clip_circle(a,b,circle_radius)
				if clipped.size()!=2:continue
				a=clipped[0]
				b=clipped[1]
		elif not box.has_point(a) or not box.has_point(b):
			var clipped:=clip_rect(a,b,half)
			if clipped.size()!=2:continue
			a=clipped[0]
			b=clipped[1]
		points.append(center+a)
		points.append(center+b)
	return points

func _draw() -> void:
	if not is_instance_valid(game) or not game.loaded or size.x<10.0 or size.y<10.0:return
	last_draw_pos=vehicle_position()
	last_draw_heading=vehicle_heading()
	last_draw_span=span
	last_draw_cursor=game.cursor
	last_draw_route_size=game.route.size()
	last_draw_route_revision=game.route_revision
	var center:=size*0.5
	var radius:=minf(center.x,center.y)
	var scale_value:=pixels_per_metre()
	var mid:=vehicle_position() if follow or small_map else world_center
	var heading:=vehicle_heading()
	var angle:=heading.angle()+PI*0.5 if heading_up else 0.0
	if small_map:draw_circle(center,radius,Color("182b35"),true,-1,true)
	else:draw_rect(Rect2(Vector2.ZERO,size),Color("182b35"))
	var extent:=Vector2(span,span) if small_map else Vector2(center.x/scale_value,center.y/scale_value)
	if heading_up:extent=Vector2.ONE*extent.length()
	var level:=2 if span>3000.0 else (1 if span>700.0 else 0)
	rebuild(mid,extent+Vector2.ONE*60.0,level)
	draw_roads(minor,mid,angle,scale_value,center,radius,Color("566a72"),1.2 if small_map else 1.8)
	draw_roads(major,mid,angle,scale_value,center,radius,Color("899ca1"),2.0 if small_map else 2.6)
	var grades = game.atlas.grades
	if Rect2(mid-extent,extent*2.0).intersects(grades.bounds):
		draw_roads(grades.elevated_lines,mid,angle,scale_value,center,radius,Color("e2b778"),3.0)
		draw_roads(grades.tunnel_lines,mid,angle,scale_value,center,radius,Color("9b86d1"),3.0)
	rebuild_route_paint()
	for paint in [[route_paint_surface,Color("58c7ff")],[route_paint_elevated,Color("ffd187")],[route_paint_tunnel,Color("c6afff")]]:
		var lines: Array[PackedVector2Array]=paint[0]
		if lines.is_empty():continue
		var projected:=project_roads(lines,mid,angle,scale_value,center,radius)
		if projected.size()>1:
			draw_multiline(projected,Color("10222d"),7.0,true)
			draw_multiline(projected,paint[1],4.0,true)
	if not game.route.is_empty():
		var destination:=point(game.route[-1],mid,angle,scale_value)
		if not small_map or destination.length()<radius-10.0:draw_circle(center+destination,7,Color("ffc15f"),true,-1,true)
	if game.parking.active:
		var bay_offset:=point(Parking.BAY,mid,angle,scale_value)
		if not small_map or bay_offset.length()<radius-12.0:
			var mark:=center+bay_offset
			draw_circle(mark,10,Color("124a5c"),true,-1,true)
			draw_circle(mark,10,Color("b7eef2"),false,2,true)
			draw_string(font,mark+Vector2(-4,5),"P",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color.WHITE)
	var car_point:=point(vehicle_position(),mid,angle,scale_value)
	var direction:=heading.rotated(-angle)
	var tip:=center+car_point
	if not small_map or car_point.length()<radius-12.0:
		var side:=Vector2(-direction.y,direction.x)
		draw_circle(tip,15.0,Color("10222d"),true,-1,true)
		draw_colored_polygon(PackedVector2Array([tip+direction*15,tip-direction*9+side*9,tip-direction*5,tip-direction*9-side*9]),Color("ffe294"))
	var north:=Vector2(0,-1).rotated(-angle)
	if small_map:
		draw_arc(center,radius-1,0,TAU,48,Color("9aadb5"),2,true)
		var n:=center+north*(radius-11)
		draw_string(font,n+Vector2(-4,4),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	else:
		draw_line(center-Vector2(12,0),center+Vector2(12,0),Color("fff3c0"),1.5,true)
		draw_line(center-Vector2(0,12),center+Vector2(0,12),Color("fff3c0"),1.5,true)
		draw_string(font,Vector2(14,22),"N ↑  •  Yellow: heading  •  Blue: surface route  •  Amber: elevated  •  Violet: tunnel",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("d6e1e5"))
		draw_string(font,Vector2(14,size.y-14),"%.0f m  |  © OpenStreetMap contributors"%(span*2.0),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("d6e1e5"))

# Liang-Barsky-style slab clipping. Preserve roads that cross the entire map,
# even when both endpoints are outside its visible rectangle.
func clip_rect(a: Vector2,b: Vector2,half: Vector2) -> PackedVector2Array:
	var d:=b-a
	var lo:=0.0
	var hi:=1.0
	for axis in range(2):
		if absf(d[axis])<0.00001:
			if absf(a[axis])>half[axis]:return PackedVector2Array()
			continue
		var t0:=(-half[axis]-a[axis])/d[axis]
		var t1:=(half[axis]-a[axis])/d[axis]
		lo=maxf(lo,minf(t0,t1))
		hi=minf(hi,maxf(t0,t1))
		if lo>hi:return PackedVector2Array()
	return PackedVector2Array([a+d*lo,a+d*hi])

# span is half of the *shorter* viewport dimension, not always height.
static func fit_span(extent: Vector2,viewport_size: Vector2) -> float:
	var w:=maxf(1.0,viewport_size.x)
	var h:=maxf(1.0,viewport_size.y)
	var short_side:=minf(w,h)
	return clampf(maxf(extent.x*short_side/w,extent.y*short_side/h)*0.60+180.0,100.0,24000.0)
