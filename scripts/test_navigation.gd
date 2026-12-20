extends SceneTree
const RouteMap = preload("res://scripts/atlas_route_map.gd")
const Atlas = preload("res://scripts/atlas_data.gd")
func _initialize() -> void:
	var atlas = Atlas.new()
	atlas.graph.add_point(0, Vector2(0, 0))
	atlas.graph.add_point(1, Vector2(20, 0))
	atlas.graph.add_point(2, Vector2(20, 20))
	atlas.graph.add_point(3, Vector2(0, 20))
	atlas.graph.connect_points(0, 1, false)
	atlas.graph.connect_points(1, 2, false)
	atlas.graph.connect_points(2, 3, false)
	atlas.graph.connect_points(3, 0, false)
	atlas.ready = true
	var forward = atlas.route(Vector2.ZERO, Vector2(20, 0))
	var reverse = atlas.route(Vector2(20, 0), Vector2.ZERO)
	if forward.size()!=2 or reverse.size()!=4:
		push_error("One-way routing took an illegal shortcut")
		quit(1)
		return
	if not atlas.route(Vector2(NAN, 0), Vector2.ZERO).is_empty() or not atlas.route(Vector2.ZERO, Vector2(INF, 0)).is_empty():
		push_error("Nonfinite route endpoint was accepted")
		quit(1)
		return
	atlas.graph.disconnect_points(2, 3, false)
	if not atlas.route(Vector2(20, 0), Vector2.ZERO).is_empty():
		push_error("Disconnected destination produced a route")
		quit(1)
		return
	if RouteMap.route_paint_level(0.0,0.0)!=0 or RouteMap.route_paint_level(2.0,5.0)!=1 or RouteMap.route_paint_level(-2.0,-5.0)!=-1:
		push_error("Surface, flyover and tunnel route colours are ambiguous")
		quit(1)
		return
	var near:=RouteMap.navigation_span(20.0,40.0)
	var middle:=RouteMap.navigation_span(20.0,85.0)
	var far:=RouteMap.navigation_span(20.0,INF)
	if not near<middle or not middle<far or RouteMap.navigation_span(0.0,15.0)!=115.0:
		push_error("Minimap zoom does not transition smoothly into a turn")
		quit(1)
		return
	print("PASS: directed roads, disconnected destinations and invalid GPS endpoints")
	quit(0)
