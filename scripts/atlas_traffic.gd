extends Node3D
const Signals=preload("res://scripts/atlas_signals.gd")
var signal_time:=0.0
const Art=preload("res://scripts/vehicle_art.gd")
const Catalog=preload("res://scripts/catalog.gd")
const Atlas=preload("res://scripts/atlas_data.gd")
const Proxy=preload("res://scripts/traffic_proxy.gd")
const Featured=preload("res://scripts/featured_gurugram.gd")
# Existing pool slots. Favour distinct vehicle types only when selecting
# an empty slot, so a driver's vehicle and safety dimensions stay fixed.
const SPAWN_PRIORITIES := [
	[0,2,8,5,1,9,7,4,3,6,10,11], # Corporate
	[4,1,7,3,0,2,6,8,5,9,10,11], # Residential
	[3,5,4,8,1,0,7,9,2,6,10,11], # Mixed-use
	[3,5,7,4,8,1,0,9,2,6,10,11], # Market
	[9,10,0,2,8,6,5,1,4,11,7,3], # Arterial
]
# Reserve before reaching the line, then hold until the rear clears the junction.
const JUNCTION_APPROACH:=27.0
const JUNCTION_CLEARANCE:=5.0
var junction_owners: Dictionary={}
var junction_candidates: Dictionary={}
var junction_distances: Dictionary={}
var atlas: Atlas
var player: Node3D
var cars: Array[Node3D]=[]
var records: Array[Dictionary]=[]
var density:=16
var demand_target:=-1
var rng:=RandomNumberGenerator.new()
var respawn_timer:=0.0
var populated:=0
var detailed_count:=0
var active_budget:=16
var wheel_tick:=0.0
var avoidance_blocks:=0
var detail_budget:=3
var detail_distance:=52.0
var lod_elapsed:=0.0
var visible_detail_count:=0
var proxy_count:=0
var max_step_metres:=0.0
var avoided_jumps:=0
var recycled_blocked:=0
var lanes: Dictionary={}
var lane_tile:=Vector2i(99999,99999)
var lane_offsets: Dictionary={}
const MAX_CACHED_LANE_EDGES:=1024
var detail_loaded:=false

func _ready() -> void:
	rng.seed=20261214
	for i in range(24):
		var body:=AnimatableBody3D.new()
		body.collision_layer=4
		body.collision_mask=0
		body.sync_to_physics=false
		add_child(body)
		var color: Color=[Color("c8c9c9"),Color("354456"),Color("9a3732"),Color("837b70"),Color("d3d9d5")][i%5]
		var model: int=[2,11,22,6,1,8,3,10,7,4,5,12][i%12]
		var low:=Proxy.make(model,color)
		body.add_child(low)
		proxy_count+=1
		preload("res://scripts/contact_shadow.gd").make(body,Catalog.SIZES[model])
		var shape:=BoxShape3D.new()
		shape.size=Catalog.SIZES[model]
		var col:=CollisionShape3D.new()
		col.shape=shape
		col.position.y=Catalog.SIZES[model].y*0.5
		body.add_child(col)
		cars.append(body)
		records.append({"a":-1,"b":-1,"progress":0.0,"speed":8.0,"target_speed":8.0,"wheels":[],"size":Catalog.SIZES[model],"proxy":low,"detail":null,"model":model,"paint":color})
		body.visible=false
		body.collision_layer=0

func configure_detail(enabled: bool) -> void:
	if detail_loaded==enabled:return
	detail_loaded=enabled
	detailed_count=0
	for i in range(mini(6,records.size())):
		var r:=records[i]
		if enabled:
			var rig:=Node3D.new()
			rig.name="NearDetail"
			rig.hide()
			cars[i].add_child(rig)
			r["detail"]=rig
			r["wheels"]=Art.fleet(rig,r["model"],r["paint"],i<3)
			if rig.has_node("ImportedDailyVehicle"):detailed_count+=1
		else:
			var rig: Node3D=r["detail"]
			r["detail"]=null
			r["wheels"]=[]
			r["proxy"].show()
			if is_instance_valid(rig):
				cars[i].remove_child(rig)
				rig.queue_free()
	if not enabled:visible_detail_count=0

func refresh_lanes() -> void:
	var tile:=Vector2i(floori(player.position.x/400.0),floori(player.position.z/400.0))
	if tile==lane_tile:return
	lane_tile=tile
	lanes.clear()
	lane_offsets.clear()
	for x in range(tile.x-1,tile.x+2):
		for z in range(tile.y-1,tile.y+2):
			var key:="%d,%d"%[x,z]
			if not atlas.tiles.has(key):continue
			for r in atlas.tiles[key]["r"]:
				var a:=Vector2(float(r[0]),float(r[1]))
				var b:=Vector2(float(r[2]),float(r[3]))
				var mid:=(a+b)*0.5
				var cell:=Vector2i(floori(mid.x/40.0),floori(mid.y/40.0))
				if not lanes.has(cell):lanes[cell]=[]
				lanes[cell].append(r)

func lane_offset(a: Vector2,b: Vector2) -> float:
	var edge:=Vector4(a.x,a.y,b.x,b.y)
	var cached: Variant=lane_offsets.get(edge)
	if cached!=null:return cached
	var direction:=(b-a).normalized()
	var p:=(a+b)*0.5
	var cell:=Vector2i(floori(p.x/40.0),floori(p.y/40.0))
	var width:=5.5
	var one_way:=0
	var score:=INF
	for x in range(-1,2):
		for z in range(-1,2):
			for r in lanes.get(cell+Vector2i(x,z),[]):
				var c:=Vector2(float(r[0]),float(r[1]))
				var d:=Vector2(float(r[2]),float(r[3]))
				var value:=p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,c,d))
				value+=4.0*(1.0-absf(direction.dot((d-c).normalized())))
				if value<score:
					score=value
					width=float(r[4])
					one_way=int(r[5]) if r.size()>5 else 0
	var offset:=0.0 if one_way!=0 else clampf(width*0.21,0.7,2.3)
	if lane_offsets.size()<MAX_CACHED_LANE_EDGES:lane_offsets[edge]=offset
	return offset

func set_density(count: int) -> void:
	density=clampi(count,0,cars.size())

func reset_nearby() -> void:
	junction_owners.clear()
	for i in range(cars.size()):
		records[i]["a"]=-1
		cars[i].visible=false
		cars[i].collision_layer=0
	respawn_timer=1.0

func spawn(index: int) -> void:
	var p:=Vector2(player.position.x,player.position.z)
	var heading:=Vector2(-player.global_transform.basis.z.x,-player.global_transform.basis.z.z).normalized()
	if heading.length_squared()<0.1:heading=Vector2(0,-1)
	for attempt in range(12):
		var angle:=rng.randf_range(-0.4,0.4) if index<8 else rng.randf_range(-PI,PI)
		var distance:=float(32+index*13)+rng.randf_range(-4.0,12.0) if index<8 else rng.randf_range(40.0,230.0)
		var near:=p+heading.rotated(angle)*distance
		var a:=atlas.nearest_level_node(near,player.position.y-0.05)
		if a<0:continue
		var links:=atlas.graph.get_point_connections(a)
		if links.is_empty():continue
		var b:=int(links[rng.randi_range(0,links.size()-1)])
		var start:=atlas.graph.get_point_position(a)
		var end:=atlas.graph.get_point_position(b)
		var length:=start.distance_to(end)
		if length<0.8:continue
		var progress:=rng.randf_range(0.2,0.8)*length
		var size: Vector3=records[index]["size"]
		var signalised:=atlas.signal_nodes.has(b)
		# Spawns must enter controlled junctions through the same yield line as
		# moving traffic and leave enough room for a vehicle already crossing.
		if (signalised or atlas.merge_nodes.has(b)) and junction_stop(b,end-start,progress,size.z)<=0.0:continue
		if (atlas.signal_nodes.has(a) or atlas.merge_nodes.has(a)) and progress<JUNCTION_CLEARANCE+size.z*0.5:continue
		var direction:=(end-start).normalized()
		var offset:=lane_offset(start,end)
		var q:=start+direction*progress+Vector2(direction.y,-direction.x)*offset
		var distance_squared:=q.distance_squared_to(p)
		if distance_squared<27.0*27.0 or distance_squared>300.0*300.0:continue
		var elevation:=edge_height(start,end,q,progress/length)
		var yaw:=atan2(-direction.x,-direction.y)
		if not spawn_clear(index,Vector3(q.x,0.05+elevation,q.y),yaw):continue
		var r:=records[index]
		r["a"]=a
		r["b"]=b
		r["offset"]=offset
		r["progress"]=progress
		r["target_speed"]=rng.randf_range(6.0,13.0)
		r["speed"]=float(r["target_speed"])
		r["blocked_seconds"]=0.0
		r["plan_a"]=-1
		r["incarnation"]=int(r.get("incarnation",0))+1
		cars[index].visible=true
		cars[index].collision_layer=4
		place(index)
		populated+=1
		return
	cars[index].visible=false
	cars[index].collision_layer=0
	records[index]["a"]=-1

func spawn_clear(index: int,point: Vector3,yaw: float=0.0) -> bool:
	var size: Vector3=records[index]["size"]
	for j in range(cars.size()):
		if j==index or not cars[j].visible:continue
		var other:=cars[j].position
		var other_size: Vector3=records[j]["size"]
		if not vertical_overlap(other.y-point.y,size.y,other_size.y):continue
		var squared:=Vector2(other.x-point.x,other.z-point.z).length_squared()
		if squared<8.5*8.5:return false
		# Long angled vehicles can overlap beyond the ordinary spawn gap.
		if squared<100.0 and rectangles_overlap(point,yaw,size,other,cars[j].rotation.y,other_size):return false
	return true

func edge_height(a: Vector2,b: Vector2,point: Vector2,fraction: float) -> float:
	var heights: Dictionary=atlas.grades.heights
	var height:=lerpf(float(heights.get(a,0.0)),float(heights.get(b,0.0)),fraction)
	if heights.has(a) and heights.has(b):
		var sampled: float=atlas.grades.sample(point,height,0.9)
		if is_finite(sampled):return sampled
	return height

# Plan each exit once, so a driver can brake before changing direction.
func plan_turn(r: Dictionary, a: int, b: int, vehicle_length: float) -> void:
	if int(r.get("plan_a",-1))==a and int(r.get("plan_b",-1))==b:return
	var start:=atlas.graph.get_point_position(a)
	var corner:=atlas.graph.get_point_position(b)
	var links:=atlas.graph.get_point_connections(b)
	var exits:=PackedInt32Array()
	for node in links:
		if node!=a:exits.append(node)
	var next:=-1
	if not exits.is_empty():next=exits[rng.randi_range(0,exits.size()-1)]
	elif not links.is_empty():next=links[0]
	r["plan_a"]=a
	r["plan_b"]=b
	r["next"]=next
	r["edge_length"]=start.distance_to(corner)
	r["corner_speed"]=turn_speed(corner-start,atlas.graph.get_point_position(next)-corner,vehicle_length) if next>=0 else INF

static func turn_speed(approach: Vector2, exit: Vector2, vehicle_length: float) -> float:
	var alignment:=approach.normalized().dot(exit.normalized())
	if alignment>=0.96:return INF
	var turn:=sqrt(clampf((1.0-alignment)*0.5,0.0,1.0))
	var speed:=lerpf(13.0,3.8,turn)
	return speed if vehicle_length<6.0 else speed*0.78

func signal_stop(approach: Vector2,remaining: float,speed: float) -> bool:
	if remaining<0.0:return false
	var lamp:=Signals.lamp(Signals.approach_axis(approach),signal_time)
	return lamp==Signals.Lamp.RED or (lamp==Signals.Lamp.AMBER and remaining>=speed*speed/9.0)

func junction_stop(node: int,approach: Vector2,progress: float,length: float) -> float:
	if atlas.shared_signal_nodes.has(node):
		# Give long vehicles room to swing through a crossing while the
		# conflicting approaches hold outside the swept turning area.
		return approach.length()-minf(8.5+length*0.5,approach.length()*0.6)-progress
	if atlas.signal_nodes.has(node):return Signals.stop_remaining(approach.length(),progress,length)
	return approach.length()-minf(JUNCTION_CLEARANCE+length*0.5,approach.length()*0.6)-progress

func reserve_junctions(active_count: int,player_point: Vector3) -> void:
	for node in junction_owners.keys():
		var owner: Vector2i=junction_owners[node]
		var r:=records[owner.x]
		if owner.x>=active_count or not cars[owner.x].visible or int(r.get("incarnation",0))!=owner.y:
			junction_owners.erase(node)
			continue
		var corner:=atlas.graph.get_point_position(node)
		var size: Vector3=r["size"]
		var pose:=cars[owner.x].position
		if int(r["b"])==node:
			var approach:=corner-atlas.graph.get_point_position(int(r["a"]))
			var line:=junction_stop(node,approach,float(r["progress"]),size.z)
			if pose.distance_squared_to(player_point)>90000.0 or (atlas.signal_nodes.has(node) and signal_stop(approach,line,float(r["speed"]))):
				junction_owners.erase(node)
		else:
			var clearance:=JUNCTION_CLEARANCE+size.z*0.5
			if Vector2(pose.x,pose.z).distance_squared_to(corner)>clearance*clearance or pose.distance_squared_to(player_point)>90000.0:
				junction_owners.erase(node)

	junction_candidates.clear()
	junction_distances.clear()
	for slot in range(active_count):
		var r:=records[slot]
		var node: int=r["b"]
		var signalised:=atlas.signal_nodes.has(node)
		if not signalised and not atlas.merge_nodes.has(node):continue
		if junction_owners.has(node) or int(r["a"])<0 or not cars[slot].visible:continue
		if cars[slot].position.distance_squared_to(player_point)>90000.0:continue
		var approach:=atlas.graph.get_point_position(node)-atlas.graph.get_point_position(int(r["a"]))
		var size: Vector3=r["size"]
		var distance:=junction_stop(node,approach,float(r["progress"]),size.z)
		if distance>JUNCTION_APPROACH or (signalised and signal_stop(approach,distance,float(r["speed"]))):continue
		# Select before moving any traffic, so processing order cannot let
		# two competing front bumpers enter on the same frame.
		if distance<float(junction_distances.get(node,INF)):
			junction_candidates[node]=slot
			junction_distances[node]=distance
	for node in junction_candidates:
		var slot: int=junction_candidates[node]
		junction_owners[node]=Vector2i(slot,int(records[slot].get("incarnation",0)))

func spawn_with_demand(capacity: int,player_point: Vector3) -> void:
	var population:=0
	for i in range(capacity):
		if cars[i].visible and records[i]["a"]>=0 and cars[i].position.distance_squared_to(player_point)<=90000.0:
			population+=1
	if population>=demand_target:return
	var priority:=district_priority(Vector2(player_point.x,player_point.z))
	var attempts:=0
	for slot in range(capacity if priority<0 else cars.size()):
		var i:=slot
		if priority>=0:i=SPAWN_PRIORITIES[priority][slot%12]+(12 if slot>=12 else 0)
		if i>=capacity or cars[i].visible:continue
		spawn(i)
		attempts+=1
		if cars[i].visible:population+=1
		if attempts==2 or population>=demand_target:return

func district_priority(point: Vector2) -> int:
	var district:=Featured.area(point)
	if district>=0:return district
	var cell:=Vector2i(floori(point.x/40.0),floori(point.y/40.0))
	for x in range(-1,2):
		for z in range(-1,2):
			for strip in lanes.get(cell+Vector2i(x,z),[]):
				if strip[6] not in ["motorway","trunk","primary"]:continue
				var a:=Vector2(strip[0],strip[1])
				var b:=Vector2(strip[2],strip[3])
				if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point,a,b))<35.0*35.0:return 4
	return -1

func tick(dt: float) -> void:
	if not is_finite(dt) or dt<=0.0:return
	if not is_instance_valid(player):return
	refresh_lanes()
	signal_time=fposmod(signal_time+dt,Signals.PERIOD)
	respawn_timer+=dt
	wheel_tick+=dt
	var animate:=wheel_tick>=0.08
	var spin_dt:=wheel_tick
	var spawn_attempts:=0
	var player_point:=player.global_position
	var active_count:=mini(density,active_budget)
	if demand_target>=0 and respawn_timer>0.5:spawn_with_demand(active_count,player_point)
	reserve_junctions(active_count,player_point)
	for i in range(cars.size()):
		var car:=cars[i]
		var r:=records[i]
		if i>=active_count:
			car.visible=false
			car.collision_layer=0
			r["a"]=-1
			continue
		if int(r["a"])<0 or car.position.distance_to(player.position)>300.0:
			car.visible=false
			car.collision_layer=0
			r["a"]=-1
			if demand_target<0 and respawn_timer>0.5 and spawn_attempts<2:
				spawn_attempts+=1
				spawn(i)
			continue
		var old_a: int=r["a"]
		var old_b: int=r["b"]
		var old_progress: float=r["progress"]
		var old_offset: float=r.get("offset",1.0)
		var old_position:=car.position
		var old_rotation:=car.rotation
		var car_transform:=car.global_transform
		var world_to_car:=car_transform.affine_inverse()
		var size: Vector3=r["size"]
		var desired:=float(r["target_speed"])
		plan_turn(r,old_a,old_b,size.z)
		var edge_length:=float(r["edge_length"])
		var corner_speed:=float(r["corner_speed"])
		if is_finite(corner_speed):
			var room:=maxf(0.0,edge_length-old_progress-size.z*0.5)
			desired=minf(desired,sqrt(corner_speed*corner_speed+7.0*room))
		var stop_distance:=INF
		var signalised:=atlas.signal_nodes.has(old_b)
		if signalised or atlas.merge_nodes.has(old_b):
			var approach:=atlas.graph.get_point_position(old_b)-atlas.graph.get_point_position(old_a)
			var remaining:=junction_stop(old_b,approach,old_progress,size.z)
			var owner: Vector2i=junction_owners.get(old_b,Vector2i(-1,-1))
			var must_yield:=owner.x!=i
			# A designated driver past the line finishes crossing even after
			# the phase changes. Everyone else stays behind the line.
			if must_yield or (signalised and signal_stop(approach,remaining,float(r["speed"]))):
				stop_distance=maxf(0.0,remaining)
				desired=minf(desired,sqrt(8.0*stop_distance))

		# The spheres fully contain the previous oriented look-ahead boxes.
		# Avoid transforming vehicles that cannot affect braking.
		if car_transform.origin.distance_squared_to(player_point)<441.0:
			var local_player:=world_to_car*player_point
			if absf(local_player.x)<2.8 and local_player.z<0.0 and local_player.z>-20.0:
				var player_size: Vector3=Catalog.SIZES[int(player.model)]
				if vertical_overlap(local_player.y,size.y,player_size.y,0.25):
					desired=minf(desired,following_speed(-local_player.z,size.z,player_size.z,0.65))
		for j in range(active_count):
			if i==j or not cars[j].visible:continue
			var other:=cars[j].global_position
			if car_transform.origin.distance_squared_to(other)>=289.0:continue
			var rel:=world_to_car*other
			if absf(rel.x)<2.3 and rel.z<0.0 and rel.z>-16.0:
				var other_size: Vector3=records[j]["size"]
				if vertical_overlap(rel.y,size.y,other_size.y,0.25):
					var alignment:=car_transform.basis.z.dot(cars[j].global_basis.z)
					var leader_speed:=float(records[j]["speed"]) if alignment>0.85 else 0.0
					desired=minf(desired,following_speed(-rel.z,size.z,other_size.z,0.70,leader_speed))
		r["speed"]=move_toward(float(r["speed"]),desired,dt*5.0)
		if float(r["speed"])>0.02:
			r["progress"]=float(r["progress"])+minf(stop_distance,float(r["speed"])*dt)
			if float(r["progress"])>=maxf(0.2,edge_length):
				var next:=int(r["next"])
				if next<0:
					r["a"]=-1
					car.visible=false
					car.collision_layer=0
					continue
				var corner:=atlas.graph.get_point_position(old_b)
				var exit:=atlas.graph.get_point_position(next)
				r["a"]=old_b
				r["b"]=next
				r["progress"]=clampf(float(r["progress"])-edge_length,0.0,corner.distance_to(exit))
				r["offset"]=lane_offset(corner,exit)
			place(i,dt)
		# Never move a kinematic traffic collider into the player or another car.
		# The candidate pose is rejected, not pushed through the road.
		if overlaps_player(i) or overlaps_traffic(i):
			r["a"]=old_a
			r["b"]=old_b
			r["progress"]=old_progress
			r["offset"]=old_offset
			r["speed"]=0.0
			car.position=old_position
			car.rotation=old_rotation
			avoidance_blocks+=1
		if float(r["speed"])<0.1 and float(r["target_speed"])>2.0:
			r["blocked_seconds"]=float(r.get("blocked_seconds",0.0))+dt
		else:
			r["blocked_seconds"]=0.0
		# Recycle only long-stalled cars far behind the player. Nearby queues
		# keep their colliders and never jump to a different road to escape.
		var behind: float=(car.position-player.position).dot(-player.global_basis.z)
		if float(r["blocked_seconds"])>=25.0 and car.position.distance_squared_to(player.position)>180.0*180.0 and behind < -60.0:
			r["a"]=-1
			car.visible=false
			car.collision_layer=0
			recycled_blocked+=1
			continue
		max_step_metres=maxf(max_step_metres,old_position.distance_to(car.position))
		if animate and is_instance_valid(r["detail"]) and r["detail"].visible:
			for wheel in r["wheels"]:Art.animate_wheel(wheel,float(r["speed"]),spin_dt,0.0)
	lod_elapsed+=dt
	if lod_elapsed>=0.25:
		lod_elapsed=0.0
		update_lod()
	if animate:wheel_tick=0.0
	if respawn_timer>0.5:respawn_timer=0.0

static func vertical_overlap(offset: float,height: float,other_height: float,margin: float=0.0) -> bool:
	return offset<height+margin and offset+other_height>-margin

static func following_speed(distance: float,length: float,other_length: float,response: float,leader_speed: float=0.0) -> float:
	var standstill_distance:=maxf(6.0,(length+other_length)*0.5+1.5)
	var clear_gap:=maxf(0.0,distance-standstill_distance)
	# Match a moving leader when there is time headway, but brake
	# progressively inside its preferred gap and stop at the minimum.
	var pace:=leader_speed+(clear_gap-leader_speed*0.7)*response
	return clampf(pace,0.0,clear_gap/0.45)

func overlaps_player(i: int) -> bool:
	var car:=cars[i]
	var dims: Vector3=records[i]["size"]
	var other: Vector3=Catalog.SIZES[int(player.model)]
	return rectangles_overlap(car.position,car.rotation.y,dims,player.position,player.rotation.y,other)

func overlaps_traffic(i: int) -> bool:
	var car:=cars[i]
	var dims: Vector3=records[i]["size"]
	for j in range(mini(density,active_budget)):
		if j==i or not cars[j].visible:continue
		if car.position.distance_squared_to(cars[j].position)>100.0:continue
		if rectangles_overlap(car.position,car.rotation.y,dims,cars[j].position,cars[j].rotation.y,records[j]["size"]):return true
	return false

# Separating-axis test for oriented ground-plane vehicle rectangles.
func rectangles_overlap(a: Vector3,ay: float,ad: Vector3,b: Vector3,by: float,bd: Vector3) -> bool:
	if not vertical_overlap(b.y-a.y,ad.y,bd.y):return false
	var delta:=Vector2(b.x-a.x,b.z-a.z)
	var radius:=(ad.z+bd.z+ad.x+bd.x)*0.5
	if delta.length_squared()>radius*radius:return false
	var local:=delta.rotated(ay)
	var relative:=by-ay
	var cosine:=cos(relative)
	var sine:=sin(relative)
	var ax:=ad.x*0.5
	var az:=ad.z*0.5
	var bx:=bd.x*0.5
	var bz:=bd.z*0.5
	var parallel:=absf(cosine)
	var cross:=absf(sine)
	if absf(local.x)>=ax+parallel*bx+cross*bz+0.12:return false
	if absf(local.y)>=az+cross*bx+parallel*bz+0.12:return false
	return (absf(local.x*cosine-local.y*sine)<bx+parallel*ax+cross*az+0.12
		and absf(local.x*sine+local.y*cosine)<bz+cross*ax+parallel*az+0.12)

func place(i: int,dt: float=0.0) -> void:
	var r:=records[i]
	var a:=atlas.graph.get_point_position(int(r["a"]))
	var b:=atlas.graph.get_point_position(int(r["b"]))
	var axis:=b-a
	var length:=axis.length()
	var dir:=axis/maxf(0.001,length)
	var fraction:=clampf(float(r["progress"])/maxf(0.2,length),0.0,1.0)
	var p:=a.lerp(b,fraction)+Vector2(dir.y,-dir.x)*float(r.get("offset",1.0))
	var height:=edge_height(a,b,p,fraction)
	var target:=Vector3(p.x,0.05+height,p.y)
	var yaw:=atan2(-dir.x,-dir.y)
	if dt<=0.0:
		cars[i].position=target
		cars[i].rotation.y=yaw
		return
	# Road graph corners can jump across a lane when the segment changes.
	# Bound actual travel and blend heading, so no visible/collision teleport.
	var limit:=maxf(0.0,float(r["speed"]))*dt
	if cars[i].position.distance_to(target)>limit+0.05:avoided_jumps+=1
	cars[i].position=cars[i].position.move_toward(target,limit)
	cars[i].rotation.y=lerp_angle(cars[i].rotation.y,yaw,clampf(dt*5.0,0.0,1.0))

func update_lod() -> void:
	var candidates: Array[int]=[]
	for i in range(cars.size()):
		var r:=records[i]
		var detail: Node3D=r["detail"]
		if not is_instance_valid(detail):continue
		var proxy: MeshInstance3D=r["proxy"]
		detail.visible=false
		proxy.visible=true
		if cars[i].visible and cars[i].position.distance_to(player.position)<detail_distance:
			candidates.append(i)
	candidates.sort_custom(func(a: int,b: int):return cars[a].position.distance_squared_to(player.position)<cars[b].position.distance_squared_to(player.position))
	visible_detail_count=mini(detail_budget,candidates.size())
	for n in range(visible_detail_count):
		var r:=records[candidates[n]]
		r["detail"].visible=true
		r["proxy"].visible=false
