extends Node3D
var cars: Array[AnimatableBody3D] = []
var offsets: Array[float] = []
var routes: Array[float] = []
var velocities: Array[float] = []
var current_velocity: Array[float] = []
var player: Node3D
var frozen := false
var active_count := 24
const SIDE := 400.0
const LOOP := SIDE*4.0

func _ready() -> void:
	for i in range(36):
		var car := AnimatableBody3D.new()
		car.collision_layer = 4
		car.collision_mask = 0
		car.sync_to_physics = false
		add_child(car)
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.7,1.2,3.8)
		collider.shape = shape
		collider.position.y = 0.7
		car.add_child(collider)
		var tint: Color = [Color("d0d2ce"),Color("355b70"),Color("9e7552"),Color("58615c")][i%4]
		box(car,Vector3(1.7,0.65,3.8),Vector3(0,0.6,0),tint)
		box(car,Vector3(1.50,0.55,1.9),Vector3(0,1.12,0.12),Color("34434c"))
		box(car,Vector3(1.51,0.08,1.9),Vector3(0,1.43,0.12),tint)
		for x in [-0.6,0.6]:
			box(car,Vector3(0.38,0.10,0.08),Vector3(x,0.78,1.92),Color("bd2433"))
			box(car,Vector3(0.38,0.10,0.08),Vector3(x,0.78,-1.92),Color("e9eee1"))
		for x in [-0.83,0.83]:
			for z in [-1.2,1.2]:
				box(car,Vector3(0.22,0.62,0.62),Vector3(x,0.32,z),Color("222426"))
		cars.append(car)
		var side: float = [200.0,400.0,600.0][i%3]
		routes.append(side)
		velocities.append(8.0+float(i%4)*2.0)
		current_velocity.append(velocities[i])
		offsets.append(floorf(float(i)/3.0)*side*8.0/12.0+30.0)
		place(car,offsets[i],side)

func set_density(level: int) -> void:
	active_count = [0,12,24,36][clampi(level,0,3)]
	for i in range(cars.size()):
		cars[i].visible = i<active_count
		cars[i].collision_layer = 4 if i<active_count else 0

func _physics_process(delta: float) -> void:
	if frozen: return
	for i in range(active_count):
		var desired := velocities[i]
		if is_instance_valid(player):
			var local_player := cars[i].to_local(player.global_position)
			if absf(local_player.x)<3.1 and local_player.z<0.0 and local_player.z> -21.0:
				desired = 0.0
		current_velocity[i] = move_toward(current_velocity[i],desired,delta*7.5)
		offsets[i] = fposmod(offsets[i]+delta*current_velocity[i],routes[i]*8.0)
		place(cars[i],offsets[i],routes[i])

func place(car: AnimatableBody3D,distance: float,side: float) -> void:
	var leg_length := side*2.0
	var leg := int(distance/leg_length)%4
	var d := fposmod(distance,leg_length)
	var points := [Vector3(-side-4,0,-side-4),Vector3(side+4,0,-side-4),Vector3(side+4,0,side+4),Vector3(-side-4,0,side+4)]
	var next_point: Vector3 = points[(leg+1)%4]
	var origin: Vector3 = points[leg]
	var direction := (next_point-origin).normalized()
	car.position = origin.lerp(next_point,d/leg_length)
	car.rotation.y = atan2(-direction.x,-direction.z)

func box(parent: Node3D,size: Vector3,pos: Vector3,tint: Color) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mesh.material = mat
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
