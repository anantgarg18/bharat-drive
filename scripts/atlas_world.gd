extends Node3D
const Atlas = preload("res://scripts/atlas_data.gd")
var atlas: Atlas
var chunks: Dictionary = {}
var road_mesh: BoxMesh
var wall_mesh: BoxMesh
var line_mesh: BoxMesh
var ground: MeshInstance3D
var last_tile := Vector2i(99999,99999)

func _ready() -> void:
	road_mesh = make_mesh(Color("c6c6c6"),"res://assets/atlas_asphalt_4k.jpg" if ResourceLoader.exists("res://assets/atlas_asphalt_4k.jpg") else "res://assets/asphalt.png")
	wall_mesh = make_mesh(Color("c5b9a4"),"res://assets/facade.png")
	line_mesh = make_mesh(Color("e7e3d0"),"")
	ground = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2600,2600)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8e9674")
	mat.roughness = 1.0
	ground.material_override = mat
	ground.position.y = -0.10
	add_child(ground)

func make_mesh(tint: Color,tex: String) -> BoxMesh:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.88
	if tex!="":
		mat.albedo_texture = load(tex) as Texture2D
		mat.uv1_scale = Vector3(3,3,1)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var m := BoxMesh.new()
	m.size = Vector3.ONE
	m.material = mat
	return m

func update_around(pos: Vector3) -> void:
	ground.position = Vector3(pos.x,-0.10,pos.z)
	var tile := Vector2i(floori(pos.x/400),floori(pos.z/400))
	if tile==last_tile:return
	last_tile = tile
	var needed: Dictionary = {}
	for x in range(tile.x-2,tile.x+3):
		for z in range(tile.y-2,tile.y+3):
			var key := "%d,%d"%[x,z]
			if not atlas.tiles.has(key):continue
			needed[key]=true
			if not chunks.has(key):
				chunks[key]=create_chunk(atlas.tiles[key])
	for key in chunks.keys():
		if not needed.has(key):
			chunks[key].queue_free()
			chunks.erase(key)

func create_chunk(data: Dictionary) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var roads: Array[Transform3D] = []
	var lines: Array[Transform3D] = []
	var buildings: Array[Transform3D] = []
	for r in data["r"]:
		var a := Vector3(float(r[0]),0,float(r[1]))
		var b := Vector3(float(r[2]),0,float(r[3]))
		var direction := (b-a).normalized()
		var yaw := atan2(direction.x,direction.z)
		var width := float(r[4])
		var center := (a+b)*0.5
		var basis := Basis(Vector3.UP,yaw)
		roads.append(Transform3D(basis*Basis.from_scale(Vector3(width,0.07,a.distance_to(b)+0.7)),center))
		if width>=8.0:
			for i in range(maxi(1,int(a.distance_to(b)/12.0))):
				var p := a.lerp(b,(float(i)+0.5)/float(maxi(1,int(a.distance_to(b)/12.0))))
				lines.append(Transform3D(basis*Basis.from_scale(Vector3(0.14,0.012,minf(4.0,a.distance_to(b)*0.6))),p+Vector3(0,0.044,0)))
	var obstacles := StaticBody3D.new()
	obstacles.collision_layer=1
	obstacles.collision_mask=0
	root.add_child(obstacles)
	for b in data["b"]:
		var size := Vector3(float(b[2]),float(b[4]),float(b[3]))
		var p := Vector3(float(b[0]),size.y/2.0,float(b[1]))
		buildings.append(Transform3D(Basis.from_scale(size),p))
		var shape := BoxShape3D.new()
		shape.size = size
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = p
		obstacles.add_child(collider)
	batch(root,road_mesh,roads,false)
	batch(root,line_mesh,lines,false)
	batch(root,wall_mesh,buildings,true)
	return root

func batch(root: Node3D,mesh: Mesh,transforms: Array[Transform3D],shadow: bool) -> void:
	if transforms.is_empty():return
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = mesh
	m.instance_count = transforms.size()
	for i in range(transforms.size()):m.set_instance_transform(i,transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = m
	if not shadow:node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
