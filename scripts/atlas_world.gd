extends Node3D
const Atlas = preload("res://scripts/atlas_data.gd")
var atlas: Atlas
var chunks: Dictionary = {}
var road_mesh: BoxMesh
var wall_mesh: BoxMesh
var alt_wall_mesh: BoxMesh
var roof_mesh: BoxMesh
var sidewalk_mesh: BoxMesh
var foliage_mesh: SphereMesh
var bark_mesh: BoxMesh
var glass_mesh: BoxMesh
var line_mesh: BoxMesh
var ground: MeshInstance3D
var last_tile := Vector2i(99999,99999)

func _ready() -> void:
	road_mesh = make_mesh(Color("c6c6c6"),"res://assets/atlas_asphalt_4k.jpg" if ResourceLoader.exists("res://assets/atlas_asphalt_4k.jpg") else "res://assets/asphalt.png")
	wall_mesh = make_mesh(Color("b7aea1"),"res://assets/facade.png")
	alt_wall_mesh = make_mesh(Color("b2a69a"),"res://assets/atlas_concrete_4k.jpg" if ResourceLoader.exists("res://assets/atlas_concrete_4k.jpg") else "res://assets/stone.png")
	roof_mesh = make_mesh(Color("777772"),"res://assets/stone.png")
	sidewalk_mesh = make_mesh(Color("b3afa6"),"res://assets/paving.png")
	bark_mesh = make_mesh(Color("5c4a36"),"")
	glass_mesh = make_mesh(Color("455865"),"res://assets/glass.png")
	foliage_mesh = SphereMesh.new()
	foliage_mesh.radial_segments=12
	foliage_mesh.rings=6
	var foliage_mat := StandardMaterial3D.new()
	foliage_mat.albedo_color=Color("426443")
	foliage_mat.roughness=0.98
	foliage_mesh.material=foliage_mat
	line_mesh = make_mesh(Color("e7e3d0"),"")
	ground = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2600,2600)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("74765d")
	mat.albedo_texture = load("res://assets/ground.png") as Texture2D
	mat.uv1_scale=Vector3(180,180,1)
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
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
	var alt_buildings: Array[Transform3D] = []
	var roofs: Array[Transform3D] = []
	var walks: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	var trunks: Array[Transform3D] = []
	var windows: Array[Transform3D] = []
	for r in data["r"]:
		var a := Vector3(float(r[0]),0,float(r[1]))
		var b := Vector3(float(r[2]),0,float(r[3]))
		var direction := (b-a).normalized()
		var yaw := atan2(direction.x,direction.z)
		var width := float(r[4])
		var center := (a+b)*0.5
		var basis := Basis(Vector3.UP,yaw)
		roads.append(Transform3D(basis*Basis.from_scale(Vector3(width,0.07,a.distance_to(b)+0.7)),center))
		if width>=5.0:
			var side_dir := Vector3(-direction.z,0,direction.x)
			for side in [-1.0,1.0]:
				var p := center+side_dir*float(side)*(width*0.5+0.75)+Vector3(0,0.075,0)
				walks.append(Transform3D(basis*Basis.from_scale(Vector3(1.4,0.14,a.distance_to(b)+0.5)),p))
				if a.distance_to(b)>16.0 and int(absf(center.x+center.z))%5==0:
					var tree_pos := center+side_dir*float(side)*(width*0.5+2.4)
					trunks.append(Transform3D(Basis.from_scale(Vector3(0.28,3.0,0.28)),tree_pos+Vector3(0,1.5,0)))
					trees.append(Transform3D(Basis.from_scale(Vector3(3.8,3.9,3.8)),tree_pos+Vector3(0,3.5,0)))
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
		var angle := float(b[5]) if b.size()>5 else 0.0
		var basis := Basis(Vector3.UP,angle)
		var kind := posmod(int(p.x+p.z),5)
		var transform := Transform3D(basis*Basis.from_scale(size),p)
		if kind==0:alt_buildings.append(transform)
		else:buildings.append(transform)
		roofs.append(Transform3D(basis*Basis.from_scale(Vector3(size.x+0.15,0.24,size.z+0.15)),p+Vector3(0,size.y*0.5+0.12,0)))
		if size.y>6.0 and size.x>5.0 and kind==0:
			for floor in range(1,mini(10,int(size.y/3.0))):
				var y := float(floor)*3.0
				for side in [-1.0,1.0]:
					var offset := basis*Vector3(0,0,float(side)*(size.z*0.5+0.025))
					windows.append(Transform3D(basis*Basis.from_scale(Vector3(size.x*0.82,1.25,0.04)),Vector3(p.x,y,p.z)+offset))
		var shape := BoxShape3D.new()
		shape.size = size
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = p
		collider.rotation.y = angle
		obstacles.add_child(collider)
	batch(root,road_mesh,roads,false)
	batch(root,line_mesh,lines,false)
	batch(root,wall_mesh,buildings,true)
	batch(root,alt_wall_mesh,alt_buildings,true)
	batch(root,roof_mesh,roofs,true)
	batch(root,sidewalk_mesh,walks,false)
	batch(root,bark_mesh,trunks,false)
	batch(root,foliage_mesh,trees,true)
	batch(root,glass_mesh,windows,false)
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
