extends Node3D
const Art=preload("res://scripts/vehicle_art.gd")
const Catalog=preload("res://scripts/catalog.gd")
const Atlas=preload("res://scripts/atlas_data.gd")
var atlas: Atlas
var player: Node3D
var cars: Array[Node3D]=[]
var records: Array[Dictionary]=[]
var density:=16
var rng:=RandomNumberGenerator.new()
var respawn_timer:=0.0

func _ready() -> void:
	rng.seed=20261214
	for i in range(24):
		var body:=AnimatableBody3D.new()
		body.collision_layer=4
		body.collision_mask=0
		body.sync_to_physics=false
		add_child(body)
		var color: Color=[Color("c8c9c9"),Color("354456"),Color("9a3732"),Color("837b70"),Color("d3d9d5")][i%5]
		var model: int=[1,2,3,6,8,10,11,12][i%8]
		var wheel_nodes:=Art.fleet(body,model,color,false)
		preload("res://scripts/contact_shadow.gd").make(body,Catalog.SIZES[model])
		var shape:=BoxShape3D.new()
		shape.size=Catalog.SIZES[model]
		var col:=CollisionShape3D.new()
		col.shape=shape
		col.position.y=Catalog.SIZES[model].y*0.5
		body.add_child(col)
		cars.append(body)
		records.append({"a":-1,"b":-1,"progress":0.0,"speed":8.0,"target_speed":8.0,"wheels":wheel_nodes})
		body.visible=false
		body.collision_layer=0

func set_density(count: int) -> void:
	density=clampi(count,0,cars.size())

func reset_nearby() -> void:
	for i in range(cars.size()):
		records[i]["a"]=-1
		cars[i].visible=false
		cars[i].collision_layer=0
	respawn_timer=1.0

func spawn(index: int) -> void:
	var p:=Vector2(player.position.x,player.position.z)
	var angle:=rng.randf_range(0,TAU)
	var near:=p+Vector2(cos(angle),sin(angle))*rng.randf_range(45.0,210.0)
	var a:=atlas.graph.get_closest_point(near)
	if a<0:return
	var con:=atlas.graph.get_point_connections(a)
	if con.is_empty():return
	var b:=int(con[rng.randi_range(0,con.size()-1)])
	if atlas.graph.get_point_position(a).distance_to(p)<35.0:return
	records[index]["a"]=a
	records[index]["b"]=b
	records[index]["progress"]=0.0
	records[index]["target_speed"]=rng.randf_range(6.0,13.0)
	records[index]["speed"]=float(records[index]["target_speed"])
	cars[index].visible=true
	cars[index].collision_layer=4
	place(index)

func tick(dt: float) -> void:
	if not is_instance_valid(player):return
	respawn_timer+=dt
	for i in range(cars.size()):
		var car:=cars[i]
		var r:=records[i]
		if i>=density:
			car.visible=false
			car.collision_layer=0
			r["a"]=-1
			continue
		if int(r["a"])<0 or car.position.distance_to(player.position)>400.0:
			if respawn_timer>0.5:spawn(i)
			continue
		var local_player:=car.to_local(player.global_position)
		var desired:=float(r["target_speed"])
		if absf(local_player.x)<2.8 and local_player.z<0.0 and local_player.z> -20.0:
			desired=minf(desired,maxf(0.0,(-local_player.z-6.0)*0.65))
		for j in range(density):
			if i==j or not cars[j].visible:continue
			var rel:=car.to_local(cars[j].global_position)
			if absf(rel.x)<2.3 and rel.z<0.0 and rel.z> -16.0:
				desired=minf(desired,maxf(0.0,(-rel.z-6.0)*0.70))
		r["speed"]=move_toward(float(r["speed"]),desired,dt*5.0)
		if float(r["speed"])>0.02:
			r["progress"]=float(r["progress"])+float(r["speed"])*dt
			var a:=int(r["a"])
			var b:=int(r["b"])
			var length:=atlas.graph.get_point_position(a).distance_to(atlas.graph.get_point_position(b))
			if float(r["progress"])>=maxf(0.2,length):
				var links:=atlas.graph.get_point_connections(b)
				var choices: Array[int]=[]
				for n in links:
					if int(n)!=a:choices.append(int(n))
				if choices.is_empty():
					if links.is_empty():
						r["a"]=-1
						continue
					choices.append(int(links[0]))
				r["a"]=b
				r["b"]=choices[rng.randi_range(0,choices.size()-1)]
				r["progress"]=0.0
			for wheel in r["wheels"]:wheel.rotate_x(-float(r["speed"])*dt/0.33)
		place(i)
	if respawn_timer>0.5:respawn_timer=0.0

func place(i: int) -> void:
	var r:=records[i]
	var a:=atlas.graph.get_point_position(int(r["a"]))
	var b:=atlas.graph.get_point_position(int(r["b"]))
	var dir:=(b-a).normalized()
	var p:=a.lerp(b,clampf(float(r["progress"])/maxf(0.2,a.distance_to(b)),0.0,1.0))
	p+=Vector2(dir.y,-dir.x)*1.65
	cars[i].position=Vector3(p.x,0.05,p.y)
	cars[i].rotation.y=atan2(-dir.x,-dir.y)
