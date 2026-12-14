extends Node3D
var cars: Array[AnimatableBody3D] = []
var offsets: Array[float] = []
const SIDE := 400.0
const LOOP := SIDE*4.0

func _ready() -> void:
	for i in range(8):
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
		for x in [-0.83,0.83]:
			for z in [-1.2,1.2]:
				box(car,Vector3(0.22,0.62,0.62),Vector3(x,0.32,z),Color("222426"))
		cars.append(car)
		offsets.append(float(i)*LOOP/8.0+42.0)
		place(car,offsets[i])

func _physics_process(delta: float) -> void:
	for i in range(cars.size()):
		offsets[i] = fposmod(offsets[i]+delta*9.0,LOOP)
		place(cars[i],offsets[i])

func place(car: AnimatableBody3D,distance: float) -> void:
	var leg := int(distance/SIDE)
	var d := fposmod(distance,SIDE)
	var points := [Vector3(-200,0,-204),Vector3(204,0,-200),Vector3(200,0,204),Vector3(-204,0,200)]
	var next_point: Vector3 = points[(leg+1)%4]
	var origin: Vector3 = points[leg]
	var direction := (next_point-origin).normalized()
	car.position = origin.lerp(next_point,d/SIDE)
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
