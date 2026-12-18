extends RefCounted

# Illustrative design heights on a validated, single-direction OSM corridor.
# Build no deck if the source changes into a branch, loop, or broken chain.
const CORRIDOR := "DLF Cyber City Flyover"
const CORRIDORS := [CORRIDOR, "Mahipalpur Bypass Flyover", "Masoodpur Flyover"]
const DECK_HEIGHT := 6.0
const RAMP_LENGTH := 110.0
var segments: Array[Array] = []
var elevated_lines: Array[PackedVector2Array]=[]
var heights: Dictionary = {}
var bounds := Rect2()
var corridors: Dictionary = {}
var corridor_bounds: Dictionary = {}

func build(tiles: Dictionary, graph: AStar2D, nearest_node: Callable) -> void:
	segments.clear()
	elevated_lines.clear()
	heights.clear()
	bounds = Rect2()
	corridors.clear()
	corridor_bounds.clear()
	var groups: Dictionary = {}
	for name in CORRIDORS:groups[name]=[]
	for tile in tiles.values():
		for road in tile["r"]:
			if groups.has(road[7]):groups[road[7]].append(road)
	for name in CORRIDORS:
		build_corridor(name,groups[name],graph,nearest_node)

func build_corridor(name: String, roads: Array, graph: AStar2D, nearest_node: Callable) -> void:
	var outgoing := {}
	var incoming := {}
	for road in roads:
		var start := first(road)
		var end := last(road)
		if int(road[5]) != 1 or start == end or outgoing.has(start) or incoming.has(end):
			return
		outgoing[start] = road
		incoming[end] = true
	var starts := outgoing.keys().filter(func(point): return not incoming.has(point))
	if starts.size() != 1:
		return
	var ordered: Array[Array] = []
	var station := PackedFloat64Array([0.0])
	var point: Vector2 = starts[0]
	while outgoing.has(point):
		var road: Array = outgoing[point]
		ordered.append(road)
		outgoing.erase(point)
		station.append(station[-1] + point.distance_to(last(road)))
		point = last(road)
	if not outgoing.is_empty() or station[-1] <= 2.0 * RAMP_LENGTH:
		return
	# Ignore synthetic streaming split points. Actual interior graph nodes
	# must have one connection in each direction along the same chain.
	var actual: Array[int] = []
	for i in range(ordered.size()+1):
		var p := first(ordered[i]) if i<ordered.size() else point
		var id: int = nearest_node.call(p)
		if id >= 0 and graph.get_point_position(id).distance_squared_to(p) < 0.0001:
			if i>0 and i<ordered.size() and graph.get_point_connections(id).size()!=1:
				return
			if not actual.is_empty() and not graph.are_points_connected(actual[-1],id,false):
				return
			actual.append(id)
	if actual.size()<2:
		return
	var corridor_segments: Array[Array] = []
	var area:=Rect2(first(ordered[0]),Vector2.ZERO)
	for i in range(ordered.size()):
		var road := ordered[i]
		var a := first(road)
		var b := last(road)
		var y0 := profile(station[i],station[-1])
		var y1 := profile(station[i+1],station[-1])
		heights[a] = y0
		heights[b] = y1
		corridor_segments.append([a,b,float(road[4])*0.5,y0,y1])
		if maxf(y0,y1)>2.0:
			var scale:=1.0
			if minf(y0,y1)<2.0:
				scale=(2.0-y0)/(y1-y0)
			var start:=a.lerp(b,scale) if y0<2.0 else a
			var end:=a.lerp(b,scale) if y1<2.0 else b
			elevated_lines.append(PackedVector2Array([start,end]))
		area=area.expand(a).expand(b)
	area=area.grow(10.0)
	bounds=area if corridors.is_empty() else bounds.merge(area)
	corridors[name]=corridor_segments
	corridor_bounds[name]=area
	if name==CORRIDOR:segments=corridor_segments

func contains_point(point: Vector2) -> bool:
	for area: Rect2 in corridor_bounds.values():
		if area.has_point(point):return true
	return false

static func first(road: Array) -> Vector2:
	return Vector2(float(road[0]),float(road[1]))

static func last(road: Array) -> Vector2:
	return Vector2(float(road[2]),float(road[3]))

static func profile(distance: float,total: float) -> float:
	return DECK_HEIGHT*smoothstep(0.0,RAMP_LENGTH,minf(distance,total-distance))

func sample(point: Vector2, reference: float, max_step: float) -> float:
	var fallback := 0.0 if absf(reference) <= max_step else NAN
	if not bounds.has_point(point):
		return fallback
	var best_error := INF
	var answer := fallback
	for name in corridors:
		if not corridor_bounds[name].has_point(point):continue
		for segment in corridors[name]:
			var a: Vector2 = segment[0]
			var axis: Vector2 = segment[1]-a
			var offset := point-a
			var length_squared := axis.length_squared()
			var fraction := offset.dot(axis)/length_squared
			# Allow a short corner blend so abutting curved pieces stay drivable.
			if fraction < -0.08 or fraction > 1.08:
				continue
			var t := clampf(fraction,0.0,1.0)
			var error := offset.distance_squared_to(axis*t)
			var width: float=segment[2]+0.45
			if error > width*width or error >= best_error:
				continue
			var height:=lerpf(segment[3],segment[4],t)
			if absf(height-reference)>max_step:
				continue
			answer=height
			best_error=error
	return answer
