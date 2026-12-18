extends RefCounted

# Illustrative design heights on a validated, single-direction OSM corridor.
# Build no deck if the source changes into a branch, loop, or broken chain.
const CORRIDOR := "DLF Cyber City Flyover"
const CORRIDORS := [CORRIDOR, "Mahipalpur Bypass Flyover", "Masoodpur Flyover"]
const UNDERPASS := "Sikandarpur Underpass"
const TUNNEL_DEPTH := 6.0
# Ramp and cover limits on the source chains, in the direction of travel.
const TUNNEL_PORTALS := [
	[Vector2(-1958.35,415.21),Vector2(-1934.29,474.52),Vector2(-2063.45,1275.84),Vector2(-2060.81,1363.89)],
	[Vector2(-2077.11,1408.84),Vector2(-2079.19,1276.21),Vector2(-1946.41,490.67),Vector2(-1975.05,422.77)],
]
const DECK_HEIGHT := 6.0
const RAMP_LENGTH := 110.0
var segments: Array[Array] = []
var tunnel_lines: Array[PackedVector2Array]=[]
var portal_cuts := PackedVector4Array()
var portal_widths := PackedFloat32Array()
var tunnel_segments: Dictionary = {}
var tunnel_edges: Dictionary = {}
var elevated_lines: Array[PackedVector2Array]=[]
var heights: Dictionary = {}
var bounds := Rect2()
var corridors: Dictionary = {}
var corridor_bounds: Dictionary = {}

func build(tiles: Dictionary, graph: AStar2D, nearest_node: Callable) -> void:
	segments.clear()
	elevated_lines.clear()
	tunnel_lines.clear()
	portal_cuts.clear()
	portal_widths.clear()
	tunnel_segments.clear()
	tunnel_edges.clear()
	heights.clear()
	bounds = Rect2()
	corridors.clear()
	corridor_bounds.clear()
	var groups: Dictionary = {}
	for name in CORRIDORS:groups[name]=[]
	groups[UNDERPASS]=[]
	for tile in tiles.values():
		for road in tile["r"]:
			if groups.has(road[7]):groups[road[7]].append(road)
	for name in CORRIDORS:
		build_corridor(name,groups[name],graph,nearest_node)
	build_underpass(groups[UNDERPASS],graph,nearest_node)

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

func build_underpass(roads: Array, graph: AStar2D, nearest_node: Callable) -> void:
	var outgoing := {}
	for road in roads:
		var a := first(road)
		if int(road[5])!=1 or a==last(road) or outgoing.has(a):return
		outgoing[a]=road
	for portal in TUNNEL_PORTALS:
		var points := PackedVector2Array([portal[0]])
		var stations := PackedFloat32Array([0.0])
		var widths := PackedFloat32Array()
		var p: Vector2=portal[0]
		var previous_node:=-1
		while p!=portal[3]:
			if not outgoing.has(p):return
			var road: Array=outgoing[p]
			outgoing.erase(p)
			var node: int=nearest_node.call(p)
			if node>=0 and graph.get_point_position(node).distance_squared_to(p)<0.0001:
				if graph.get_point_connections(node).size()!=1:return
				if previous_node>=0 and not graph.are_points_connected(previous_node,node,false):return
				previous_node=node
			var q:=last(road)
			widths.append(float(road[4]))
			stations.append(stations[-1]+p.distance_to(q))
			points.append(q)
			p=q
		var covered_start:=points.find(portal[1])
		var covered_end:=points.find(portal[2])
		if covered_start<1 or covered_end<=covered_start or covered_end>=points.size()-1:return
		var descent:=stations[covered_start]
		var ascent:=stations[-1]-stations[covered_end]
		if minf(descent,ascent)<TUNNEL_DEPTH/0.10:return
		if portal_cuts.size()+covered_start+points.size()-1-covered_end>24:return
		add_tunnel_chain(points,stations,widths,covered_start,covered_end)

func add_tunnel_chain(points: PackedVector2Array,stations: PackedFloat32Array,widths: PackedFloat32Array,covered_start: int,covered_end: int) -> void:
	var chain: Array[Array]=[]
	var area:=Rect2(points[0],Vector2.ZERO)
	var heights_at_points:=PackedFloat32Array()
	var ascent:=stations[-1]-stations[covered_end]
	for distance in stations:
		var ratio:=minf(distance/stations[covered_start],(stations[-1]-distance)/ascent)
		heights_at_points.append(-TUNNEL_DEPTH*clampf(ratio,0.0,1.0))
	for i in range(points.size()):
		var before:=points[maxi(0,i-1)]
		var after:=points[mini(points.size()-1,i+1)]
		var incoming:=before.direction_to(points[i]).orthogonal() if i>0 else points[i].direction_to(after).orthogonal()
		var outgoing:=points[i].direction_to(after).orthogonal() if i<points.size()-1 else incoming
		var bisector:=(incoming+outgoing).normalized()
		var width:=minf(widths[mini(i,widths.size()-1)],widths[maxi(0,i-1)])
		tunnel_edges[points[i]]=bisector*(width*0.5/maxf(0.8,bisector.dot(outgoing)))
	for i in range(points.size()-1):
		var a:=points[i]
		var b:=points[i+1]
		var covered:=i>=covered_start and i<covered_end
		var segment: Array=[a,b,widths[i]*0.5,heights_at_points[i],heights_at_points[i+1],covered]
		tunnel_segments[a]=segment
		heights[a]=segment[3]
		heights[b]=segment[4]
		chain.append(segment)
		tunnel_lines.append(PackedVector2Array([a,b]))
		if not covered:
			portal_cuts.append(Vector4(a.x,a.y,b.x,b.y))
			portal_widths.append(widths[i]*0.5)
		area=area.expand(a).expand(b)
	area=area.grow(10.0)
	var name:=UNDERPASS+str(points[0])
	bounds=area if corridors.is_empty() else bounds.merge(area)
	corridors[name]=chain
	corridor_bounds[name]=area

func has_grade(road: Array) -> bool:
	if road[7]==UNDERPASS:
		var segment: Array=tunnel_segments.get(first(road),[])
		return not segment.is_empty() and segment[1]==last(road)
	return corridors.has(road[7])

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
