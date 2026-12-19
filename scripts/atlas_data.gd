extends RefCounted
var data: Dictionary = {}
var graph := AStar2D.new()
var points: Array = []
var places: Array = []
var tiles: Dictionary = {}
var ready := false
const NODE_CELL:=100.0
var node_bins: Dictionary={}
var indexed_count:=0
var signal_nodes: Dictionary = {}
var merge_nodes: Dictionary = {}
var shared_signal_nodes: Dictionary = {}
var grades = preload("res://scripts/road_grades.gd").new()

func load_map() -> bool:
	var f := FileAccess.open("res://assets/atlas.json",FileAccess.READ)
	if f==null: return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not parsed is Dictionary or not parsed.has("nodes"): return false
	data = parsed
	points = data["nodes"]
	places = data["places"]
	tiles = data["tiles"]
	graph.clear()
	clearance_cache.clear()
	graph.reserve_space(points.size())
	var usable: Array = data.get("routable",range(points.size()))
	for raw_id in usable:
		var i := int(raw_id)
		var p: Array = points[i]
		graph.add_point(i,Vector2(float(p[0]),float(p[1])))
	var inbound:=PackedByteArray()
	inbound.resize(points.size())
	for e in data["edges"]:
		var a := int(e[0])
		var b := int(e[1])
		var direction := int(e[2])
		if not graph.has_point(a) or not graph.has_point(b):continue
		if direction==-1:
			graph.connect_points(b,a,false)
			inbound[a]=mini(inbound[a]+1,255)
		else:
			graph.connect_points(a,b,direction==0)
			inbound[b]=mini(inbound[b]+1,255)
			if direction==0:inbound[a]=mini(inbound[a]+1,255)
	merge_nodes.clear()
	for raw_id in usable:
		var id:=int(raw_id)
		if inbound[id]>=2 and graph.get_point_connections(id).size()==1:merge_nodes[id]=true
	build_node_index()
	grades.build(tiles,graph,nearest_node)
	signal_nodes.clear()
	shared_signal_nodes.clear()
	for tile in tiles.values():
		for record in tile.get("street_nodes",[]):
			if record[2]!="traffic_signals" and record[3]!="traffic_signals":continue
			var point:=Vector2(float(record[0]),float(record[1]))
			var id:=nearest_level_node(point,0.0)
			if id>=0 and graph.get_point_position(id).distance_squared_to(point)<9.0 and absf(float(grades.heights.get(graph.get_point_position(id),0.0)))<0.5:
				signal_nodes[id]=true
				if inbound[id]>=2:shared_signal_nodes[id]=true
	ready = graph.get_point_count()>1000
	return ready

func search(query: String) -> Array:
	var result: Array = []
	var q := query.to_lower().strip_edges().replace("gurgaon","gurugram")
	if q.is_empty(): return result
	var tokens := q.replace(","," ").split(" ",false)
	var ranked: Array = []
	for p in places:
		var name := str(p[0]).to_lower().replace("gurgaon","gurugram")
		var hits := 0
		for token in tokens:
			if name.contains(token): hits+=1
		if hits==tokens.size():
			ranked.append([p,0 if name==q else (1 if name.begins_with(q) else 2)])
	ranked.sort_custom(func(a,b):return int(a[1])<int(b[1]))
	for i in range(mini(20,ranked.size())):result.append(ranked[i][0])
	return result

func route(from: Vector2,to: Vector2,from_height: float=0.0,to_height: float=0.0) -> PackedVector2Array:
	if not ready or not from.is_finite() or not to.is_finite():return PackedVector2Array()
	var a := nearest_level_node(from,from_height)
	var b := nearest_level_node(to,to_height)
	if a<0 or b<0:return PackedVector2Array()
	return graph.get_point_path(a,b)

func nearest_level_node(point: Vector2,height: float) -> int:
	var closest := nearest_node(point)
	if closest<0:return -1
	if not grades.contains_point(point):
		return closest if absf(height)<=2.0 else -1
	var closest_point:=graph.get_point_position(closest)
	if absf(float(grades.heights.get(closest_point,0.0))-height)<=2.0:
		return closest
	var center:=Vector2i(floori(point.x/NODE_CELL),floori(point.y/NODE_CELL))
	var best:=INF
	var result:=-1
	for x in range(-2,3):
		for y in range(-2,3):
			for id in node_bins.get(center+Vector2i(x,y),[]):
				if graph.is_point_disabled(id):continue
				var p:=graph.get_point_position(id)
				if absf(float(grades.heights.get(p,0.0))-height)>2.0:continue
				var distance:=point.distance_squared_to(p)
				if distance<best or (distance==best and id<result):
					best=distance
					result=id
	return result if result>=0 or absf(height)>2.0 else closest

func nearest(point: Vector2) -> Vector2:
	var id := nearest_node(point)
	return graph.get_point_position(id) if id>=0 else Vector2.ZERO

# Select a connected road segment near the real destination with mapped urban density.
func scenic_spawn(point: Vector2,radius: float) -> Vector2:
	var best:=point
	var score:=-1.0
	var local_buildings: Array=[]
	var tile:=Vector2i(floori(point.x/400),floori(point.y/400))
	for x in range(tile.x-2,tile.x+3):
		for z in range(tile.y-2,tile.y+3):
			var key:="%d,%d"%[x,z]
			if tiles.has(key):local_buildings.append_array(tiles[key]["b"])
	for x in range(tile.x-2,tile.x+3):
		for z in range(tile.y-2,tile.y+3):
			var key:="%d,%d"%[x,z]
			if not tiles.has(key):continue
			for r in tiles[key]["r"]:
				var p:=Vector2((float(r[0])+float(r[2]))*0.5,(float(r[1])+float(r[3]))*0.5)
				if p.distance_to(point)>radius or float(r[4])<5.0:continue
				if Vector2(float(r[0]),float(r[1])).distance_to(Vector2(float(r[2]),float(r[3])))<9.0:continue
				var count:=0
				for b in local_buildings:
					var bp:=Vector2(float(b[0]),float(b[1]))
					if bp.distance_squared_to(p)<6400.0:count+=1
				var value:=float(count)-p.distance_to(point)*0.008
				if value>score:
					var id:=nearest_node(p)
					if id>=0 and not graph.get_point_connections(id).is_empty():
						score=value
						best=graph.get_point_position(id)
	return best

# Place the car on the mapped road segment itself, aligned to its direction.
# Lane positions are estimated from available road width, not surveyed lane geometry.
func road_spawn(point: Vector2,radius: float=500.0,prefer_wide: bool=false,reference_height: float=0.0,vehicle_length: float=0.0) -> Dictionary:
	if not point.is_finite() or not is_finite(reference_height) or not is_finite(radius) or radius<=0.0:return {}
	var best: Dictionary={}
	var score:=-INF
	var tile:=Vector2i(floori(point.x/400),floori(point.y/400))
	var span:=ceili(radius/400.0)+1
	var density_bins: Dictionary={}
	if prefer_wide:
		for x in range(tile.x-span,tile.x+span+1):
			for z in range(tile.y-span,tile.y+span+1):
				var key:="%d,%d"%[x,z]
				if not tiles.has(key):continue
				for b in tiles[key]["b"]:
					var cell:=Vector2i(floori(float(b[0])/50.0),floori(float(b[1])/50.0))
					density_bins[cell]=int(density_bins.get(cell,0))+1
	for x in range(tile.x-span,tile.x+span+1):
		for z in range(tile.y-span,tile.y+span+1):
			var key:="%d,%d"%[x,z]
			if not tiles.has(key):continue
			for r in tiles[key]["r"]:
				var a:=Vector2(float(r[0]),float(r[1]))
				var b:=Vector2(float(r[2]),float(r[3]))
				var width:=float(r[4])
				var length:=a.distance_to(b)
				if length<maxf(6.5,vehicle_length+3.0) or width<(5.5 if vehicle_length>0.0 else 3.6):continue
				if prefer_wide and width<7.5:continue
				var mid:=(a+b)*0.5
				var distance:=mid.distance_to(point)
				if distance>radius:continue
				var elevation:=0.0
				if grades.has_grade(r) and grades.heights.has(a) and grades.heights.has(b):
					elevation=lerpf(grades.heights[a],grades.heights[b],0.5)
				if absf(elevation-reference_height)>1.75:continue
				if vehicle_length>0.0 and (grades.has_grade(r) or (r.size()>14 and int(r[14])!=0)):continue
				var dir:=(b-a).normalized()
				var one_way:=int(r[5]) if r.size()>5 else 0
				if one_way==-1:dir=-dir
				var lane_offset:=minf(width*0.20,2.1) if one_way==0 else 0.0
				var position:=mid+Vector2(dir.y,-dir.x)*lane_offset
				var value:=-distance+minf(length,45.0)*0.7+width*(8.0 if prefer_wide else 1.0)
				if prefer_wide:
					var ahead:=district_density(mid+dir*55.0,density_bins)
					var behind:=district_density(mid-dir*55.0,density_bins)
					if one_way==0 and behind>ahead:
						dir=-dir
						ahead=behind
						position=mid+Vector2(dir.y,-dir.x)*lane_offset
					value+=minf(80.0,float(ahead))*7.5+minf(100.0,float(district_density(mid,density_bins)))*4.0
				if value>score:
					if vehicle_length>0.0 and not featured_spawn_clear(position,dir,vehicle_length):continue
					var id:=nearest_level_node(mid,elevation)
					if id<0 or graph.get_point_connections(id).is_empty():continue
					score=value
					best={"position":position,"yaw":atan2(-dir.x,-dir.y),"width":width,"height":elevation,"road":r[7]}
	if not best.is_empty():return best
	if prefer_wide:return road_spawn(point,radius,false,reference_height,vehicle_length)
	if vehicle_length>0.0:return {}
	var id:=nearest_level_node(point,reference_height)
	if id<0:return {}
	var start:=graph.get_point_position(id)
	var elevation:=float(grades.heights.get(start,0.0))
	if absf(elevation-reference_height)>1.75:return {}
	var links:=graph.get_point_connections(id)
	var direction:=start.direction_to(graph.get_point_position(links[0])) if not links.is_empty() else Vector2.UP
	return {"position":start,"yaw":atan2(-direction.x,-direction.y),"width":0.0,"height":elevation}

func featured_spawn_clear(position: Vector2, direction: Vector2, length: float) -> bool:
	for station in [-0.5,0.0,0.5]:
		if not clear_street_point(position+direction*length*float(station),1.4,"",true):return false
	return true

func district_density(point: Vector2,bins: Dictionary) -> int:
	var key:=Vector2i(floori(point.x/50.0),floori(point.y/50.0))
	var count:=0
	for x in range(-1,2):
		for z in range(-1,2):count+=int(bins.get(key+Vector2i(x,z),0))
	return count

# Spatial clearance index for decorative greenery and simulated sidewalk pedestrians.
# Cached per tile; capped to bound mobile memory during long journeys.
var clearance_cache: Dictionary={}

func clearance_tile(tile: Vector2i) -> Dictionary:
	if clearance_cache.has(tile):return clearance_cache[tile]
	if clearance_cache.size()>=30:clearance_cache.erase(clearance_cache.keys()[0])
	var bins: Dictionary={}
	for x in range(tile.x-1,tile.x+2):
		for z in range(tile.y-1,tile.y+2):
			var key:="%d,%d"%[x,z]
			if not tiles.has(key):continue
			for b in tiles[key]["b"]:
				var pos:=Vector2(float(b[0]),float(b[1]))
				var extent:=Vector2(float(b[2]),float(b[3])).length()*0.5+2.0
				index_clearance(bins,pos-Vector2.ONE*extent,pos+Vector2.ONE*extent,[0,b],tile)
			for r in tiles[key]["r"]:
				var a:=Vector2(float(r[0]),float(r[1]))
				var c:=Vector2(float(r[2]),float(r[3]))
				var pad:=Vector2.ONE*(float(r[4])*0.5+1.0)
				index_clearance(bins,a.min(c)-pad,a.max(c)+pad,[1,r],tile)
	clearance_cache[tile]=bins
	return bins

func index_clearance(bins: Dictionary,low: Vector2,high: Vector2,record: Array,tile: Vector2i) -> void:
	var x0:=maxi(tile.x*20,floori(low.x/20.0))
	var x1:=mini(tile.x*20+19,floori(high.x/20.0))
	var z0:=maxi(tile.y*20,floori(low.y/20.0))
	var z1:=mini(tile.y*20+19,floori(high.y/20.0))
	for x in range(x0,x1+1):
		for z in range(z0,z1+1):
			var key:=Vector2i(x,z)
			if not bins.has(key):bins[key]=[]
			bins[key].append(record)

func clear_street_point(p: Vector2,margin: float=0.25,ignored_road: String="",buildings_only: bool=false) -> bool:
	var tile:=Vector2i(floori(p.x/400.0),floori(p.y/400.0))
	var cell:=Vector2i(floori(p.x/20.0),floori(p.y/20.0))
	var bins:=clearance_tile(tile)
	for entry in bins.get(cell,[]):
		var r: Array=entry[1]
		if int(entry[0])==1:
			if buildings_only:continue
			if not ignored_road.is_empty() and String(r[7])==ignored_road:continue
			var a:=Vector2(float(r[0]),float(r[1]))
			var b:=Vector2(float(r[2]),float(r[3]))
			if Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p)<float(r[4])*0.5+margin:return false
		else:
			var center:=Vector2(float(r[0]),float(r[1]))
			var size:=Vector2(float(r[2]),float(r[3]))
			if center.distance_to(p)>size.length()*0.5+margin:continue
			if r.size()>6 and r[6].size()>=3:
				var polygon:=PackedVector2Array()
				for v in r[6]:polygon.append(center+Vector2(float(v[0]),float(v[1])))
				if Geometry2D.is_point_in_polygon(p,polygon):return false
				for i in range(polygon.size()):
					if Geometry2D.get_closest_point_to_segment(p,polygon[i],polygon[(i+1)%polygon.size()]).distance_to(p)<margin:return false
			else:
				var local: Vector2=(p-center).rotated(float(r[5]) if r.size()>5 else 0.0)
				if absf(local.x)<size.x*0.5+margin and absf(local.y)<size.y*0.5+margin:return false
	return true

# Exact nearest-node search in an expanding square of 100-metre cells.
# Stop only when the distance to every unsearched cell exceeds the best
# candidate distance; outside the mapped area fall back to Godot's graph.
func build_node_index() -> void:
	node_bins.clear()
	for id in graph.get_point_ids():
		var pos:=graph.get_point_position(id)
		var cell:=Vector2i(floori(pos.x/NODE_CELL),floori(pos.y/NODE_CELL))
		if not node_bins.has(cell):node_bins[cell]=[]
		node_bins[cell].append(id)
	indexed_count=graph.get_point_count()

func nearest_node(point: Vector2) -> int:
	if not point.is_finite() or graph.get_point_count()==0:return -1
	if indexed_count!=graph.get_point_count() or node_bins.is_empty():
		return graph.get_closest_point(point)
	# Very remote or malformed coordinates should not overflow cell conversion.
	if absf(point.x)>1000000.0 or absf(point.y)>1000000.0:return graph.get_closest_point(point)
	var center:=Vector2i(floori(point.x/NODE_CELL),floori(point.y/NODE_CELL))
	var best:=-1
	var best_dist:=INF
	for ring in range(5):
		for x in range(-ring,ring+1):
			for y in range(-ring,ring+1):
				if maxi(absi(x),absi(y))!=ring:continue
				for raw_id in node_bins.get(center+Vector2i(x,y),[]):
					var id:=int(raw_id)
					if not graph.has_point(id) or graph.is_point_disabled(id):continue
					var distance:=graph.get_point_position(id).distance_squared_to(point)
					if distance<best_dist or (distance==best_dist and (best<0 or id<best)):
						best_dist=distance
						best=id
		var low:=Vector2(center-Vector2i.ONE*ring)*NODE_CELL
		var high:=Vector2(center+Vector2i.ONE*(ring+1))*NODE_CELL
		var boundary:=minf(minf(point.x-low.x,high.x-point.x),minf(point.y-low.y,high.y-point.y))
		if best>=0 and best_dist<boundary*boundary:return best
	return graph.get_closest_point(point)
