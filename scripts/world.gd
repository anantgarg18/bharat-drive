extends Node3D
const RADIUS := 1000.0
const BLOCK := 200
const ROAD_WIDTH := 18.0
var batches: Dictionary = {}
var meshes: Dictionary = {}
var rng := RandomNumberGenerator.new()
var obstacles: StaticBody3D

func _ready() -> void:
	rng.seed = 20261214
	obstacles = StaticBody3D.new()
	obstacles.collision_layer = 1
	obstacles.collision_mask = 0
	add_child(obstacles)
	var ground := MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.top_radius = RADIUS
	disk.bottom_radius = RADIUS
	disk.height = 0.2
	disk.radial_segments = 128
	ground.mesh = disk
	ground.position.y = -0.17
	ground.material_override = material(Color.WHITE,"res://assets/ground.png",Vector3(160,160,1))
	add_child(ground)
	register_box("road",material(Color.WHITE,"res://assets/asphalt.png",Vector3(12,12,1)))
	register_box("line",material(Color("e1ded0")))
	register_box("kerb",material(Color("aaa89a")))
	register_box("building0",material(Color.WHITE,"res://assets/facade.png",Vector3(3,3,1)))
	register_box("building1",material(Color("c6b195"),"res://assets/facade.png",Vector3(3,3,1)))
	register_box("building2",material(Color("acbbc0"),"res://assets/facade.png",Vector3(3,3,1)))
	register_box("roof",material(Color("777a73")))
	register_box("trunk",material(Color("63513d")))
	var tree := SphereMesh.new()
	tree.radial_segments = 8
	tree.rings = 4
	tree.material = material(Color("536e42"))
	meshes["foliage"] = tree
	batches["foliage"] = []
	for i in range(-4,5):
		var axis := float(i*BLOCK)
		var span := sqrt(pow(RADIUS-12.0,2)-axis*axis)
		road(axis,span,false)
		road(axis,span,true)
	for x in range(-4,4):
		for z in range(-4,4):
			for dx in [30,80,130,170]:
				for dz in [30,80,130,170]:
					var p := Vector2(x*BLOCK+dx,z*BLOCK+dz)
					if p.length()>955.0:
						continue
					if rng.randf()<0.30:
						plant(p)
					else:
						building(p)
	for key in batches:
		flush(key)
	sign_at(Vector3(-13,2.8,12),"BHARAT DRIVE | CENTRAL DELHI",0.0)
	sign_at(Vector3(13,2.8,-175),"NCR EXPRESSWAY",PI)
	sign_at(Vector3(-188,2.8,8),"MARKET DISTRICT",PI/2)

func material(tint: Color,path := "",uv_scale := Vector3.ONE) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.94
	if path != "":
		mat.albedo_texture = load(path) as Texture2D
		mat.uv1_scale = uv_scale
	return mat

func register_box(key: String,mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	mesh.material = mat
	meshes[key] = mesh
	batches[key] = []

func item(key: String,pos: Vector3,scale: Vector3) -> void:
	batches[key].append(Transform3D(Basis.from_scale(scale),pos))

func flush(key: String) -> void:
	var transforms: Array = batches[key]
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = meshes[key]
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i,transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	if key in ["road","line","kerb"]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func road(axis: float,span: float,horizontal: bool) -> void:
	item("road",Vector3(0,-0.035,axis) if horizontal else Vector3(axis,-0.045,0),Vector3(span*2,0.05,ROAD_WIDTH) if horizontal else Vector3(ROAD_WIDTH,0.05,span*2))
	for n in range(-int(span),int(span),12):
		var v := float(n)
		if absf(v-roundf(v/BLOCK)*BLOCK)<15.0:
			continue
		item("line",Vector3(v,0.005,axis) if horizontal else Vector3(axis,0.005,v),Vector3(5,0.014,0.16) if horizontal else Vector3(0.16,0.014,5))
	for n in range(-int(span)+10,int(span)-10,20):
		var v := float(n)
		if absf(v-roundf(v/BLOCK)*BLOCK)<22.0:
			continue
		for side in [-1,1]:
			var edge: float = axis+side*9.4
			item("kerb",Vector3(v,0.02,edge) if horizontal else Vector3(edge,0.02,v),Vector3(18,0.08,0.35) if horizontal else Vector3(0.35,0.08,18))

func building(p: Vector2) -> void:
	var w := rng.randf_range(14,24)
	var d := rng.randf_range(14,24)
	var h := rng.randf_range(7,23)
	if p.x>300 and rng.randf()<0.23:
		h = rng.randf_range(24,50)
	var s := Vector3(w,h,d)
	var center := Vector3(p.x,h/2.0,p.y)
	item("building"+str(rng.randi_range(0,2)),center,s)
	item("roof",Vector3(p.x,h+0.16,p.y),Vector3(w+0.4,0.32,d+0.4))
	collider(center,s)

func plant(p: Vector2) -> void:
	item("trunk",Vector3(p.x,1.7,p.y),Vector3(0.50,3.4,0.50))
	item("foliage",Vector3(p.x,4.3,p.y),Vector3(5.6,5.5,5.6))
	collider(Vector3(p.x,1.7,p.y),Vector3(0.6,3.4,0.6))

func collider(center: Vector3,size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = center
	obstacles.add_child(node)

func sign_at(pos: Vector3,title: String,yaw: float) -> void:
	var sign := Node3D.new()
	sign.position = pos
	sign.rotation.y = yaw
	add_child(sign)
	var board := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(7.0,1.0,0.12)
	mesh.material = material(Color("285a45"))
	board.mesh = mesh
	sign.add_child(board)
	var label := Label3D.new()
	label.text = title
	label.font_size = 48
	label.pixel_size = 0.009
	label.position.z = 0.08
	label.outline_size = 2
	sign.add_child(label)
