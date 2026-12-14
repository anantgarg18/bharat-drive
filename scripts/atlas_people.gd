extends Node3D
# Lightweight original articulated figures. Simulated footways, not actual pedestrian data.
const Atlas=preload("res://scripts/atlas_data.gd")
var atlas: Atlas
var player: Node3D
var people: Array[Node3D]=[]
var states: Array[Dictionary]=[]
var rng:=RandomNumberGenerator.new()
var timer:=0.0
var density:=22
var spawned:=0
var walk_tick:=0.0
var candidate_tile:=Vector2i(99999,99999)
var road_candidates: Array=[]
var head_mesh:=SphereMesh.new()
var body_mesh:=CapsuleMesh.new()
var limb_mesh:=CapsuleMesh.new()
var shoe_mesh:=BoxMesh.new()
var skin: Array[StandardMaterial3D]=[]
var clothes: Array[StandardMaterial3D]=[]
var trouser: Array[StandardMaterial3D]=[]
var hair: StandardMaterial3D
var shoe: StandardMaterial3D

func material(color: Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=0.88
	return m

func part(parent: Node3D,mesh: Mesh,mat: Material,pos: Vector3,scale: Vector3) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=mat
	n.position=pos
	n.scale=scale
	parent.add_child(n)
	return n

func joint(parent: Node3D,pos: Vector3) -> Node3D:
	var n:=Node3D.new()
	n.position=pos
	parent.add_child(n)
	return n

func _ready() -> void:
	rng.seed=14122026
	head_mesh.radius=0.5
	head_mesh.height=1.0
	head_mesh.radial_segments=12
	head_mesh.rings=6
	body_mesh.radius=0.5
	body_mesh.height=1.6
	body_mesh.radial_segments=12
	body_mesh.rings=5
	limb_mesh.radius=0.5
	limb_mesh.height=1.7
	limb_mesh.radial_segments=8
	limb_mesh.rings=4
	shoe_mesh.size=Vector3.ONE
	for color in ["a57550","805239","c29b75","69432e","bd8b68"]:skin.append(material(Color(color)))
	for color in ["b9c4c4","31495a","827044","874f48","ddd2b5","466a64","776c91","6e3339"]:clothes.append(material(Color(color)))
	for color in ["30383c","50544e","334351","6b6356"]:trouser.append(material(Color(color)))
	hair=material(Color("292521"))
	shoe=material(Color("343336"))
	for i in range(32):
		var person:=Node3D.new()
		add_child(person)
		var s:=0.90+float(i%6)*0.035
		person.scale=Vector3.ONE*s
		var torso:=joint(person,Vector3(0,0.91,0))
		part(torso,body_mesh,clothes[i%clothes.size()],Vector3(0,0.27,0),Vector3(0.40,0.38,0.24))
		part(torso,body_mesh,trouser[i%trouser.size()],Vector3(0,0.015,0),Vector3(0.29,0.17,0.23))
		part(torso,head_mesh,skin[i%skin.size()],Vector3(0,0.72,0),Vector3(0.20,0.25,0.20))
		part(torso,head_mesh,hair,Vector3(0,0.79,0.015),Vector3(0.204,0.16,0.205))
		part(torso,limb_mesh,skin[i%skin.size()],Vector3(0,0.56,0),Vector3(0.10,0.10,0.10))
		var arms: Array[Node3D]=[]
		var legs: Array[Node3D]=[]
		for side in [-1.0,1.0]:
			var arm:=joint(torso,Vector3(float(side)*0.22,0.43,0))
			part(arm,limb_mesh,clothes[i%clothes.size()],Vector3(0,-0.135,0),Vector3(0.115,0.18,0.13))
			part(arm,limb_mesh,skin[i%skin.size()],Vector3(0,-0.38,0),Vector3(0.09,0.18,0.10))
			arms.append(arm)
			var leg:=joint(person,Vector3(float(side)*0.11,0.88,0))
			part(leg,limb_mesh,trouser[i%trouser.size()],Vector3(0,-0.23,0),Vector3(0.15,0.30,0.17))
			part(leg,limb_mesh,trouser[i%trouser.size()],Vector3(0,-0.61,0),Vector3(0.12,0.25,0.13))
			part(leg,shoe_mesh,shoe,Vector3(0,-0.82,-0.045),Vector3(0.125,0.11,0.23))
			legs.append(leg)
		if i%4==0:part(torso,body_mesh,shoe,Vector3(0,0.26,0.16),Vector3(0.28,0.25,0.13))
		people.append(person)
		states.append({"a":Vector2.ZERO,"b":Vector2.ZERO,"progress":0.0,"phase":float(i),"speed":1.2,"arms":arms,"legs":legs,"torso":torso})
		person.visible=false

func reset_nearby() -> void:
	for p in people:p.visible=false
	timer=0.6
	candidate_tile=Vector2i(99999,99999)

func spawn(i: int) -> bool:
	var position:=Vector2(player.position.x,player.position.z)
	var tile:=Vector2i(floori(position.x/400.0),floori(position.y/400.0))
	if candidate_tile!=tile:
		candidate_tile=tile
		road_candidates.clear()
		for x in range(tile.x-1,tile.x+2):
			for z in range(tile.y-1,tile.y+2):
				var key:="%d,%d"%[x,z]
				if not atlas.tiles.has(key):continue
				for r in atlas.tiles[key]["r"]:
					var a:=Vector2(float(r[0]),float(r[1]))
					var b:=Vector2(float(r[2]),float(r[3]))
					if (a+b).distance_to(position*2.0)>400.0:continue
					if float(r[4])<5.0 or a.distance_to(b)<12.0:continue
					var kind:=String(r[6]) if r.size()>6 else ""
					if kind.contains("motorway") or kind.contains("trunk") or kind.contains("link"):continue
					road_candidates.append(r)
	var candidates:=road_candidates
	if candidates.is_empty():return false
	for attempt in range(26):
		var r: Array=candidates[rng.randi_range(0,candidates.size()-1)]
		var a:=Vector2(float(r[0]),float(r[1]))
		var b:=Vector2(float(r[2]),float(r[3]))
		var dir:=(b-a).normalized()
		var offset:=Vector2(-dir.y,dir.x)*(float(r[4])*0.5+0.88)*(1.0 if rng.randf()>0.5 else -1.0)
		var start:=a.lerp(b,0.18)+offset
		var finish:=a.lerp(b,0.82)+offset
		if start.distance_to(finish)<5.0:continue
		var valid:=true
		for j in range(7):
			if not atlas.clear_street_point(start.lerp(finish,float(j)/6.0),0.22):
				valid=false
				break
		if not valid:continue
		if rng.randf()>0.5:
			var swap:=start
			start=finish
			finish=swap
		var rstate:=states[i]
		rstate["a"]=start
		rstate["b"]=finish
		rstate["progress"]=rng.randf_range(0.05,0.95)
		rstate["speed"]=rng.randf_range(0.9,1.55)
		people[i].visible=true
		spawned+=1
		place(i)
		return true
	return false

func place(i: int) -> void:
	var r:=states[i]
	var a: Vector2=r["a"]
	var b: Vector2=r["b"]
	var point:=a.lerp(b,float(r["progress"]))
	var dir:=(b-a).normalized()
	var person:=people[i]
	person.position=Vector3(point.x,0.15,point.y)
	person.rotation.y=atan2(-dir.x,-dir.y)
	var phase:=float(r["phase"])
	var arms: Array=r["arms"]
	var legs: Array=r["legs"]
	for k in range(2):
		var swing:=sin(phase+float(k)*PI)
		arms[k].rotation.x=swing*0.40
		legs[k].rotation.x=-swing*0.38
	var torso: Node3D=r["torso"]
	torso.position.y=0.91+absf(sin(phase))*0.026

func tick(dt: float) -> void:
	if not is_instance_valid(player):return
	timer+=dt
	walk_tick+=dt
	if walk_tick<0.05:return
	dt=walk_tick
	walk_tick=0.0
	var p:=Vector2(player.position.x,player.position.z)
	var attempts:=0
	for i in range(people.size()):
		var person:=people[i]
		var r:=states[i]
		if i>=density:
			person.visible=false
			continue
		if person.visible and Vector2(person.position.x,person.position.z).distance_to(p)>230.0:person.visible=false
		if not person.visible:
			if timer>=0.5 and attempts<3:
				attempts+=1
				spawn(i)
			continue
		var a: Vector2=r["a"]
		var b: Vector2=r["b"]
		if Vector2(person.position.x,person.position.z).distance_to(p)<2.2:continue
		r["progress"]=float(r["progress"])+float(r["speed"])*dt/maxf(1.0,a.distance_to(b))
		if float(r["progress"])>=1.0:
			r["a"]=b
			r["b"]=a
			r["progress"]=0.0
		r["phase"]=float(r["phase"])+dt*float(r["speed"])*5.5
		place(i)
	if timer>=0.5:timer=0.0
