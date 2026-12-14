extends Node3D
var cars: Array[AnimatableBody3D] = []
var offsets: Array[float] = []
var routes: Array = []
var lengths: Array[float] = []
var velocities: Array[float] = []
var current_velocity: Array[float] = []
var player: Node3D
var frozen := false
var active_count := 24
var signal_time := 0.0

func _ready() -> void:
	for i in range(36):
		var car := AnimatableBody3D.new()
		car.collision_layer = 4
		car.collision_mask = 0
		car.sync_to_physics = false
		add_child(car)
		var type := i%9
		var length := 7.8 if type==0 else (6.5 if type==1 else (2.8 if type==2 else 4.1))
		var width := 2.35 if type in [0,1] else (1.45 if type==2 else 1.82)
		var height := 3.0 if type in [0,1] else (1.75 if type==2 else 1.48)
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(width,height,length)
		collider.shape = shape
		collider.position.y = height*0.5
		car.add_child(collider)
		var tint: Color = [Color("d0d2ce"),Color("355b70"),Color("9e7552"),Color("58615c"),Color("b26c58"),Color("263a43")][i%6]
		box(car,Vector3(width,0.65,length),Vector3(0,0.6,0),tint)
		if type==0:
			box(car,Vector3(width*0.96,2.18,length*0.64),Vector3(0,1.65,length*0.14),tint)
			box(car,Vector3(width*0.91,1.72,length*0.28),Vector3(0,1.40,-length*0.35),tint)
			box(car,Vector3(width*0.80,0.7,0.04),Vector3(0,1.77,-length*0.495),Color("30414c"))
		elif type==1:
			box(car,Vector3(width,1.95,length*0.96),Vector3(0,1.82,0),tint)
			for side in [-1.0,1.0]:
				for n in range(5):
					box(car,Vector3(0.03,0.82,0.85),Vector3(side*(width*0.50+0.012),2.04,-length*0.35+float(n)*length*0.175),Color("30414c"))
			box(car,Vector3(width*0.80,0.88,0.04),Vector3(0,2.10,-length*0.484),Color("30414c"))
		elif type==2:
			box(car,Vector3(width,0.74,length*0.78),Vector3(0,0.74,0.20),Color("357a4b"))
			box(car,Vector3(width*0.96,0.62,length*0.70),Vector3(0,1.44,0.16),Color("e2b344"))
			box(car,Vector3(width*0.76,0.35,0.035),Vector3(0,1.39,-length*0.19),Color("30414c"))
		else:
			box(car,Vector3(width*0.81,0.55,length*0.48),Vector3(0,1.12,0.12),Color("34434c"))
			box(car,Vector3(width*0.83,0.08,length*0.48),Vector3(0,1.43,0.12),tint)
		for side in [-1.0,1.0]:
			box(car,Vector3(width*0.22,0.10,0.08),Vector3(side*width*0.32,0.78,length*0.50),Color("bd2433"))
			box(car,Vector3(width*0.22,0.10,0.08),Vector3(side*width*0.32,0.78,-length*0.50),Color("e9eee1"))
			for z in [-0.32,0.32]:
				box(car,Vector3(0.22,0.64,0.64),Vector3(side*width*0.50,0.32,length*z),Color("222426"))
		cars.append(car)
		var route_id := i%6
		var points: Array[Vector3] = []
		if route_id==5:
			for n in range(96):
				var a := TAU*float(n)/96.0
				points.append(Vector3(cos(a)*840.0,0,sin(a)*840.0))
		elif route_id==0:
			points = [Vector3(-5,0,804),Vector3(-5,0,-804),Vector3(204,0,-804),Vector3(204,0,804)]
		elif route_id==1:
			points = [Vector3(-204,0,-404),Vector3(5,0,-404),Vector3(5,0,404),Vector3(-204,0,404)]
		else:
			var extent := float(route_id-1)*200.0
			points = [Vector3(-extent-4,0,-extent-4),Vector3(extent+4,0,-extent-4),Vector3(extent+4,0,extent+4),Vector3(-extent-4,0,extent+4)]
		routes.append(points)
		var total := 0.0
		for n in range(points.size()):
			total += points[n].distance_to(points[(n+1)%points.size()])
		lengths.append(total)
		var target_speed := 8.0+float(i%5)*1.5
		if route_id==5: target_speed += 5.0
		if type in [0,1,2]: target_speed *= 0.85
		velocities.append(target_speed)
		current_velocity.append(target_speed)
		offsets.append(fposmod(floorf(float(i)/6.0)*total/6.0+45.0,total))
		place(i)

func set_density(level: int) -> void:
	active_count = [0,12,24,36][clampi(level,0,3)]
	for i in range(cars.size()):
		cars[i].visible = i<active_count
		cars[i].collision_layer = 4 if i<active_count else 0

func _physics_process(delta: float) -> void:
	if frozen: return
	signal_time = fposmod(signal_time+delta,36.0)
	for i in range(active_count):
		var desired := velocities[i]
		if is_instance_valid(player):
			var local_player := cars[i].to_local(player.global_position)
			if absf(local_player.x)<3.1 and local_player.z<0.0 and local_player.z> -26.0:
				desired = 0.0
		for j in range(active_count):
			if i==j: continue
			var local_other := cars[i].to_local(cars[j].global_position)
			if absf(local_other.x)<2.6 and local_other.z< -0.1 and local_other.z> -17.0:
				desired = minf(desired,maxf(0.0,(-local_other.z-8.0)*0.8))
		if i%6!=5 and should_stop(cars[i]):
			desired = 0.0
		current_velocity[i] = move_toward(current_velocity[i],desired,delta*7.5)
		offsets[i] = fposmod(offsets[i]+delta*current_velocity[i],lengths[i])
		place(i)

func should_stop(car: AnimatableBody3D) -> bool:
	var forward := -car.global_transform.basis.z
	var p := car.position
	var vertical := absf(forward.z)>0.75
	var phase := signal_time
	var ns_red := phase>=15.0
	var ew_red := phase<18.0 or phase>=33.0
	if vertical and absf(p.x)<9.0 and ns_red:
		var crossing := (floorf(p.z/200.0)+1.0)*200.0 if forward.z>0.0 else floorf(p.z/200.0)*200.0
		var dist := absf(crossing-p.z)
		return dist>12.0 and dist<28.0
	if not vertical and absf(p.z-roundf(p.z/200.0)*200.0)<9.0 and ew_red:
		var dist := -p.x*signf(forward.x)
		return dist>14.0 and dist<30.0
	return false

func place(index: int) -> void:
	var points: Array = routes[index]
	var d := offsets[index]
	for n in range(points.size()):
		var a: Vector3 = points[n]
		var b: Vector3 = points[(n+1)%points.size()]
		var length := a.distance_to(b)
		if d<=length or n==points.size()-1:
			var dir := (b-a).normalized()
			cars[index].position = a.lerp(b,clampf(d/length,0.0,1.0))
			cars[index].rotation.y = atan2(-dir.x,-dir.z)
			return
		d -= length

func box(parent: Node3D,size: Vector3,pos: Vector3,tint: Color) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.48
	mesh.material = mat
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
