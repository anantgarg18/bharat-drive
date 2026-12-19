extends Node3D
const RADIUS := 1000.0
const BLOCK := 200
const ROAD_WIDTH := 18.0
var batches: Dictionary = {}
var meshes: Dictionary = {}
var rng := RandomNumberGenerator.new()
var obstacles: StaticBody3D
var wet_material: StandardMaterial3D
var signal_materials: Array[StandardMaterial3D] = []
var lamp_nodes: Array[OmniLight3D] = []
var classic_arcades: Array[Transform3D] = []
var arcade_detail: MultiMeshInstance3D
const RING := 845.0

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
	wet_material = material(Color.WHITE,"res://assets/asphalt.png",Vector3(4,4,1))
	register_box("road",wet_material)
	register_box("line",material(Color("e9e7d9")))
	register_box("yellow",material(Color("dfb84b")))
	register_box("walk",material(Color.WHITE,"res://assets/paving.png",Vector3(8,8,1)))
	register_box("dark",material(Color("40494d")))
	register_box("glass",material(Color("9bb9c8"),"res://assets/glass.png",Vector3(2,4,1)))
	register_box("sandstone",material(Color.WHITE,"res://assets/stone.png",Vector3(3,3,1)))
	register_box("shop",material(Color.WHITE,"res://assets/shop.png",Vector3(1,1,1)))
	register_box("white",material(Color("e9e1cb")))
	register_box("red",material(Color("9c4e39")))
	register_box("rooflight",material(Color("c7c5b8")))
	register_box("lamp",material(Color("a0b1b9")))
	register_box("sign",material(Color("214f61")))
	register_box("grass",material(Color("708e52")))
	for color in ["red","sign","rooflight"]:
		var key:String="market_vault_"+color
		meshes[key]=market_vault(meshes[color].material)
		batches[key]=[]
	for group in ["ns","ew"]:
		for color in [Color("ff3038"),Color("ffc33d"),Color("3cf080")]:
			var mat := material(color)
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 0.0
			signal_materials.append(mat)
			register_box(group+str((signal_materials.size()-1)%3),mat)
	register_box("kerb",material(Color("aaa89a")))
	register_box("building0",material(Color.WHITE,"res://assets/facade.png",Vector3(3,3,1)))
	register_box("building1",material(Color("c6b195"),"res://assets/facade.png",Vector3(3,3,1)))
	register_box("building2",material(Color("acbbc0"),"res://assets/facade.png",Vector3(3,3,1)))
	register_box("roof",material(Color("777a73")))
	register_box("trunk",material(Color("63513d")))
	var tree := SphereMesh.new()
	tree.radial_segments = 12
	tree.rings = 6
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
					if p.length()>955.0 or absf(p.length()-RING)<33.0 or (absf(p.x)<75.0 and p.y< -470.0 and p.y> -720.0) or (p.x>15.0 and p.x<90.0 and p.y>680.0 and p.y<765.0) or (p.x>25.0 and p.x<175.0 and p.y>420.0 and p.y<580.0):
						continue
					if rng.randf()<0.20 or (p.y< -300.0 and absf(p.x)<350.0 and rng.randf()<0.55):
						plant(p)
					else:
						building(p)
	district_details()
	outer_ring()
	city_details()
	street_district_furniture()
	training_area()
	bus_stops()
	for key in batches:
		flush(key)
	build_market_arcades()
	sign_at(Vector3(-19,4.0,780),"CAPITAL EXPRESSWAY  |  NCR",0.0)
	sign_at(Vector3(18,3.8,-175),"CAPITAL BOULEVARD",PI)
	sign_at(Vector3(-188,3.8,13),"OLD CITY MARKET",PI/2)
	sign_at(Vector3(420,3.8,15),"CYBER DISTRICT",0.0)
	sign_at(Vector3(-54,3.5,-590),"HERITAGE PARK",0.0)
	sign_at(Vector3(52,3.2,720),"FUEL  |  SERVICE AREA",0.0)
	sign_at(Vector3(16,4.3,-810),"OUTER RING ROAD",PI)
	sign_at(Vector3(-187,3.6,-210),"CENTRAL PLAZA",PI/2.0)
	for i in range(6):
		var lamp := OmniLight3D.new()
		lamp.omni_range = 32.0
		lamp.light_color = Color("ffd59b")
		lamp.light_energy = 1.4
		lamp.shadow_enabled = false
		lamp.visible = false
		add_child(lamp)
		lamp_nodes.append(lamp)

func material(tint: Color,path := "",uv_scale := Vector3.ONE) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.83
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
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
	if key in ["road","line","kerb","yellow","walk","grass"]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func road(axis: float,span: float,horizontal: bool) -> void:
	var wide := absf(axis)<0.1 and not horizontal
	var width := 30.0 if wide else ROAD_WIDTH
	var half := width/2.0
	var tile_start := -span
	while tile_start < span:
		var tile_len := minf(40.0,span-tile_start)
		var mid := tile_start+tile_len*0.5
		item("road",Vector3(mid,-0.035,axis) if horizontal else Vector3(axis,-0.045,mid),Vector3(tile_len,0.05,width) if horizontal else Vector3(width,0.05,tile_len))
		tile_start += tile_len
	for n in range(-int(span),int(span),12):
		var v := float(n)
		if absf(v-roundf(v/BLOCK)*BLOCK)<20.0:
			continue
		item("yellow",Vector3(v,0.006,axis) if horizontal else Vector3(axis,0.006,v),Vector3(7,0.012,0.17) if horizontal else Vector3(0.17,0.012,7))
		for lane in ([-10.0,-5.0,5.0,10.0] if wide else [-4.5,4.5]):
			var edge: float = axis+float(lane)
			item("line",Vector3(v,0.006,edge) if horizontal else Vector3(edge,0.006,v),Vector3(6,0.014,0.13) if horizontal else Vector3(0.13,0.014,6))
	for n in range(-int(span)+12,int(span)-12,20):
		var v := float(n)
		if absf(v-roundf(v/BLOCK)*BLOCK)<28.0:
			continue
		for side in [-1.0,1.0]:
			var edge: float = axis+float(side)*(half+1.8)
			item("walk",Vector3(v,0.00,edge) if horizontal else Vector3(edge,0.00,v),Vector3(20,0.12,3.4) if horizontal else Vector3(3.4,0.12,20))
			var kerb: float = axis+float(side)*(half+0.25)
			item("kerb",Vector3(v,0.075,kerb) if horizontal else Vector3(kerb,0.075,v),Vector3(19.9,0.15,0.28) if horizontal else Vector3(0.28,0.15,19.9))
			if n%40<20 and n%40>=0:
				item("white",Vector3(v,0.15,kerb) if horizontal else Vector3(kerb,0.15,v),Vector3(9,0.025,0.29) if horizontal else Vector3(0.29,0.025,9))
			if int(v+1000)%80<20:
				lamp_at(Vector3(v,0,edge) if horizontal else Vector3(edge,0,v),horizontal)
	for cross in range(-4,5):
		var at := float(cross*BLOCK)
		if absf(at)>span-25.0:
			continue
		for side in [-1.0,1.0]:
			for i in range(-4,5):
				var stripe := float(i)*1.7
				var v: float = at+float(side)*20.0
				item("line",Vector3(v,0.014,axis+stripe) if horizontal else Vector3(axis+stripe,0.014,v),Vector3(3.3,0.016,0.75) if horizontal else Vector3(0.75,0.016,3.3))

func lamp_at(p: Vector3,horizontal: bool) -> void:
	item("dark",p+Vector3(0,3.8,0),Vector3(0.18,7.6,0.18))
	item("lamp",p+Vector3(0,7.5,0),Vector3(1.6,0.20,0.23) if horizontal else Vector3(0.23,0.20,1.6))

func building(p: Vector2) -> void:
	var w := rng.randf_range(18,32)
	var d := rng.randf_range(16,28)
	var h := rng.randf_range(9,22)
	var kind := "building"+str(rng.randi_range(0,2))
	if p.x>200.0 and rng.randf()<0.72:
		h = rng.randf_range(25,65)
		kind = "glass"
	elif p.x< -200.0:
		h = rng.randf_range(6,13)
		kind = "sandstone" if rng.randf()<0.48 else "building1"
	var figure:=posmod(floori(p.x/10.0)*31+floori(p.y/10.0)*17,7)
	if kind=="glass" and figure!=6:
		terraced_building(p,Vector3(w,h,d),figure,true)
		return
	if p.x < -200.0:
		if figure in [1,3,5]:
			terraced_building(p,Vector3(w,h,d),figure,false)
		else:
			courtyard_building(p,Vector3(w,h,d),figure)
		return
	var s := Vector3(w,h,d)
	var center := Vector3(p.x,h/2.0,p.y)
	item(kind,center,s)
	item("roof",Vector3(p.x,h+0.18,p.y),Vector3(w+0.6,0.38,d+0.6))
	item("rooflight",Vector3(p.x+0.5,h+1.0,p.y),Vector3(w*0.25,1.6,d*0.26))
	if kind == "glass":
		for level in range(1,int(h/6.0)):
			item("dark",Vector3(p.x,level*6.0,p.y),Vector3(w+0.15,0.22,d+0.15))
		item("glass",Vector3(p.x,h*0.44,p.y-d*0.43),Vector3(w*0.36,h*0.88,d*0.24))
	else:
		for floor in range(1,int(h/3.4)):
			item("white",Vector3(p.x,float(floor)*3.4,p.y),Vector3(w+0.3,0.22,d+0.3))
		if p.x< -100.0:
			for side in [-1.0,1.0]:
				item("shop",Vector3(p.x,1.75,p.y+side*(d*0.5+0.06)),Vector3(w*0.94,3.1,0.13))
				item("red",Vector3(p.x,3.3,p.y+side*(d*0.5+0.50)),Vector3(w*0.94,0.19,1.7))
			item("red",Vector3(p.x,h+0.62,p.y),Vector3(w+0.3,0.45,d+0.3))
	collider(center,s+Vector3(0.3,0.0,0.3))

func terraced_building(p: Vector2,size: Vector3,figure: int,office: bool) -> void:
	var plinth_height:=size.y*(0.30 if office else 0.62)
	var base_height:=plinth_height*0.5
	var plinth_center:=Vector3(p.x,base_height,p.y)
	var plinth_size:=Vector3(size.x,plinth_height,size.z)
	item("sandstone" if office else "building1",plinth_center,plinth_size)
	collider(plinth_center,plinth_size)
	var setback:=0.58+0.06*float(figure%3)
	var offset:=size.x*0.10*(1.0 if figure<3 else -1.0)
	var tower_height:=size.y-plinth_height
	var center:=Vector3(p.x+offset,plinth_height+tower_height*0.5,p.y)
	var upper:=Vector3(size.x*setback,tower_height,size.z*0.74)
	item("glass" if office else "building2",center,upper)
	collider(center,upper)
	item("roof",Vector3(center.x,size.y+0.12,center.z),Vector3(upper.x+0.25,0.24,upper.z+0.25))
	var facade:=center.z-upper.z*0.5
	if office:
		for band in range(1,5):
			var height:=plinth_height+tower_height*float(band)/5.0
			item("dark",Vector3(center.x,height,center.z),Vector3(upper.x+0.10,0.19,upper.z+0.10))
		item("glass",Vector3(center.x,size.y+1.3,center.z),Vector3(upper.x*0.37,2.6,upper.z*0.53))
		item("walk",Vector3(p.x,plinth_height+0.12,p.y),Vector3(size.x,0.23,size.z))
		# Glazed lobby bands on both axes keep the office streets active even
		# when the player approaches from the other side of the block.
		var lobby_height:=minf(4.3,plinth_height*0.6)
		for side in [-1.0,1.0]:
			var front_z:=p.y+float(side)*(size.z*0.5+0.11)
			var front_x:=p.x+float(side)*(size.x*0.5+0.11)
			item("glass",Vector3(p.x,lobby_height*0.64,front_z),Vector3(size.x*0.88,lobby_height,0.22))
			item("glass",Vector3(front_x,lobby_height*0.64,p.y),Vector3(0.22,lobby_height,size.z*0.88))
			for n in range(5):
				var fraction:=float(n-2)/5.0
				item("dark",Vector3(p.x+size.x*fraction,lobby_height*0.64,front_z),Vector3(0.13,lobby_height,0.27))
				item("dark",Vector3(front_x,lobby_height*0.64,p.y+size.z*fraction),Vector3(0.27,lobby_height,0.13))
			item("sign",Vector3(p.x,lobby_height*1.16,front_z+float(side)*0.35),Vector3(size.x*0.64,0.24,0.75))
			item("sign",Vector3(front_x+float(side)*0.35,lobby_height*1.16,p.y),Vector3(0.75,0.24,size.z*0.64))
	else:
		item("shop",Vector3(p.x,1.62,p.y-size.z*0.5-0.06),Vector3(size.x*0.92,2.8,0.12))
		item("red",Vector3(p.x,3.06,p.y-size.z*0.5-0.52),Vector3(size.x*0.94,0.16,1.28))
		for side in [-1.0,1.0]:
			var x:=center.x+upper.x*float(side)*0.25
			item("white",Vector3(x,plinth_height+0.18,facade-0.50),Vector3(upper.x*0.37,0.28,1.10))
			item("kerb",Vector3(x,plinth_height+0.60,facade-0.96),Vector3(upper.x*0.37,0.62,0.12))
		item("dark",Vector3(center.x+upper.x*0.20,size.y+0.47,center.z),Vector3(1.35,0.90,1.35))

# Leave the rear court open and frame separate bays along the shopping street.
# Components reuse the Classic material batches and stay inside the plot.
func courtyard_building(p: Vector2,size: Vector3,variant: int) -> void:
	var main_depth:=size.z*0.48
	var main_height:=size.y*0.81
	var front:=p.y-size.z*0.5
	var plinth:=Vector3(p.x,main_height*0.5,front+main_depth*0.5)
	var plinth_size:=Vector3(size.x,main_height,main_depth)
	item("sandstone",plinth,plinth_size)
	collider(plinth,plinth_size)
	var wing_width:=size.x*(0.32 if variant%2==0 else 0.42)
	var rear_depth:=size.z-main_depth
	for side in [-1.0,1.0]:
		var wing_height:=size.y*(0.68 if side<0.0 else 1.0)
		var wing:=Vector3(p.x+float(side)*(size.x-wing_width)*0.5,wing_height*0.5,
			front+main_depth+rear_depth*0.5)
		var wing_size:=Vector3(wing_width,wing_height,rear_depth)
		item("building1" if side<0.0 else "building2",wing,wing_size)
		collider(wing,wing_size)
		item("roof",Vector3(wing.x,wing_height+0.20,wing.z),Vector3(wing_width,0.36,rear_depth))
		item("dark",Vector3(wing.x,wing_height+0.52,wing.z),Vector3(1.4,0.95,1.4))
	var bay_width:=size.x/3.0
	if p.x>=-580.0 and p.x<=-420.0 and absf(p.y)<=180.0:
		var facing:=Basis(Vector3.UP,PI)*Basis.from_scale(Vector3(minf(1.55,bay_width/4.4),1.0,1.0))
		for bay in range(3):
			classic_arcades.append(Transform3D(facing,Vector3(p.x+float(bay-1)*bay_width,0.0,front-0.18)))
	for bay in range(3):
		var x:=p.x+float(bay-1)*bay_width
		item("shop",Vector3(x,1.58,front-0.08),Vector3(bay_width*0.88,2.65,0.13))
		item("red" if (bay+variant)%2==0 else "sign",
			Vector3(x,3.1,front-0.88),Vector3(bay_width*0.95,0.24,1.54))
		for side in [-1.0,1.0]:
			item("sandstone",Vector3(x+float(side)*bay_width*0.46,1.48,front-1.46),Vector3(0.21,2.96,0.24))
		item("walk",Vector3(x,0.05,front-0.76),Vector3(bay_width*0.94,0.08,1.55))
		if main_height>5.8:
			item("glass",Vector3(x,4.8,front-0.07),Vector3(bay_width*0.54,1.35,0.12))
			item("white",Vector3(x,4.0,front-0.37),Vector3(bay_width*0.64,0.22,0.74))
	item("white",Vector3(p.x,main_height+0.20,front),Vector3(size.x,0.4,0.24))

func district_details() -> void:
	# A fictional sandstone monument and a landscaped park west of the boulevard.
	var p := Vector3(-51,0,-600)
	item("walk",p+Vector3(0,0.04,0),Vector3(40,0.18,38))
	for side in [-1.0,1.0]:
		var pier := p+Vector3(side*7.0,7.0,0)
		item("sandstone",pier,Vector3(6.0,14.0,7.0))
		collider(pier,Vector3(6.0,14.0,7.0))
		item("red",pier+Vector3(0,6.5,0),Vector3(6.6,0.5,7.6))
	item("sandstone",p+Vector3(0,15.0,0),Vector3(20.0,3.0,7.5))
	item("sandstone",p+Vector3(0,18.0,0),Vector3(13.0,3.0,6.0))
	item("red",p+Vector3(0,19.6,0),Vector3(14.0,0.55,7.0))
	item("walk",Vector3(-49,0.04,-665),Vector3(46,0.15,42))
	item("grass",Vector3(-49,0.15,-665),Vector3(35,0.15,32))
	for i in range(6):
		plant(Vector2(-67.0+float(i)*6.8,-681.0))
	# Fuel forecourt, accessible from the southbound boulevard.
	var f := Vector3(48,0,720)
	item("walk",f,Vector3(38,0.13,38))
	for x in [-10.0,10.0]:
		for z in [-8.0,8.0]:
			item("white",f+Vector3(x,2.6,z),Vector3(0.48,5.2,0.48))
			item("red",f+Vector3(x,0.65,z+3),Vector3(0.9,1.3,0.7))
	item("red",f+Vector3(0,5.2,0),Vector3(27,0.36,23))
	item("white",f+Vector3(0,5.5,0),Vector3(25,0.20,21))
	# Signal heads and median-side direction signs at main junctions.
	for junction in range(-4,5):
		var z := float(junction*BLOCK)
		for side in [-1.0,1.0]:
			var q := Vector3(side*17.5,0,z+side*16.0)
			item("dark",q+Vector3(0,2.7,0),Vector3(0.18,5.4,0.18))
			item("dark",q+Vector3(0,5.0,0),Vector3(0.46,1.1,0.32))
			for i in range(3):
				item("ns"+str(i),q+Vector3(0,5.30-float(i)*0.29,-float(side)*0.18),Vector3(0.20,0.20,0.06))
			var cross := Vector3(float(side)*23.0,0,z-float(side)*12.0)
			item("dark",cross+Vector3(0,2.7,0),Vector3(0.18,5.4,0.18))
			item("dark",cross+Vector3(0,5.0,0),Vector3(0.32,1.1,0.46))
			for i in range(3):
				item("ew"+str(i),cross+Vector3(float(side)*0.18,5.30-float(i)*0.29,0),Vector3(0.06,0.20,0.20))

func plant(p: Vector2) -> void:
	item("trunk",Vector3(p.x,1.7,p.y),Vector3(0.50,3.4,0.50))
	item("foliage",Vector3(p.x,4.3,p.y),Vector3(5.4,5.0,5.4))
	item("foliage",Vector3(p.x-1.2,5.0,p.y+0.8),Vector3(3.6,3.5,3.7))
	item("foliage",Vector3(p.x+1.1,4.7,p.y-0.9),Vector3(3.9,3.6,3.8))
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

func angled_item(key: String,pos: Vector3,scale: Vector3,yaw: float) -> void:
	var b := Basis(Vector3.UP,yaw)*Basis.from_scale(scale)
	batches[key].append(Transform3D(b,pos))

func outer_ring() -> void:
	var segments := 128
	for i in range(segments):
		var a := TAU*float(i)/float(segments)
		var b := TAU*float(i+1)/float(segments)
		var p := Vector3(cos(a)*RING,0,sin(a)*RING)
		var q := Vector3(cos(b)*RING,0,sin(b)*RING)
		var middle := (p+q)*0.5
		var dir := (q-p).normalized()
		var yaw := atan2(-dir.x,-dir.z)
		var length := p.distance_to(q)+1.0
		angled_item("road",middle+Vector3(0,-0.025,0),Vector3(22.0,0.05,length),yaw)
		var side_vec := Vector3(-dir.z,0,dir.x)
		angled_item("yellow",middle+Vector3(0,0.008,0),Vector3(0.18,0.014,10.0),yaw)
		for side in [-1.0,1.0]:
			var edge := middle+side_vec*float(side)*10.6
			angled_item("line",edge+Vector3(0,0.01,0),Vector3(0.17,0.014,length),yaw)
			angled_item("kerb",edge+side_vec*float(side)*0.6+Vector3(0,0.07,0),Vector3(0.3,0.14,length),yaw)
		if i%4==0:
			lamp_at(middle+side_vec*13.0,false)

func city_details() -> void:
	# Colonnaded plaza and additional roadside furniture.
	for n in range(7):
		var z := -176.0+float(n)*7.0
		item("white",Vector3(-183.5,2.9,z),Vector3(1.05,5.8,1.05))
		item("white",Vector3(-183.5,0.3,z),Vector3(1.55,0.6,1.55))
	item("white",Vector3(-183.5,6.05,-155.0),Vector3(5.5,0.60,51.0))
	item("walk",Vector3(-181.0,0.04,-154.0),Vector3(10.0,0.14,51.0))
	for i in range(8):
		var z := -648.0-float(i%4)*8.0
		var x := -68.0+floorf(float(i)/4.0)*36.0
		item("red",Vector3(x,0.48,z),Vector3(2.1,0.18,0.55))
		item("dark",Vector3(x-0.75,0.26,z),Vector3(0.18,0.52,0.48))
		item("dark",Vector3(x+0.75,0.26,z),Vector3(0.18,0.52,0.48))
		item("grass",Vector3(x,0.33,z+2.5),Vector3(2.2,0.6,1.0))
	var m := Vector3(219,0,-26)
	item("walk",m,Vector3(10,0.12,22))
	item("glass",m+Vector3(0,1.45,0),Vector3(6.4,2.9,12))
	item("sign",m+Vector3(0,3.1,0),Vector3(7.0,0.42,13.0))
	item("white",m+Vector3(0,3.42,0),Vector3(7.3,0.18,13.2))
	collider(m+Vector3(0,1.45,0),Vector3(6.4,2.9,12))
	for i in range(-17,18):
		var z := float(i)*50.0+25.0
		if absf(z-roundf(z/200.0)*200.0)<26.0: continue
		for side in [-1.0,1.0]:
			var x: float = float(side)*18.6
			item("dark",Vector3(x,0.45,z),Vector3(0.22,0.90,0.22))
			item("white",Vector3(x,0.74,z),Vector3(0.25,0.18,0.25))
			item("sandstone",Vector3(x+float(side)*2.0,0.30,z+3.0),Vector3(2.0,0.60,3.0))
			item("grass",Vector3(x+float(side)*2.0,0.72,z+3.0),Vector3(1.65,0.58,2.65))

# A single batch for each existing material. Keep fixtures beyond the
# sidewalk and pause the run at each intersection and at the outer ring.
func street_district_furniture() -> void:
	for avenue in [-600.0,-400.0,400.0,600.0]:
		for block in range(-3,3):
			for step_index in range(3):
				var z:=float(block*BLOCK)+55.0+float(step_index)*40.0
				var x:=float(avenue)+13.7
				if Vector2(x,z).length()>780.0:continue
				if avenue<0.0:
					var cloth: String=["red","sign","rooflight"][posmod(block+step_index,3)]
					var origin:=Vector3(x,0.0,z)
					item("walk",origin+Vector3(0,0.03,0),Vector3(1.5,0.11,8.2))
					for side in [-1.0,1.0]:
						item("dark",origin+Vector3(0,1.33,float(side)*3.7),Vector3(0.075,2.66,0.075))
					item("market_vault_"+cloth,origin+Vector3(0,2.66,0),Vector3(1.75,0.55,7.9))
					for bar in [-3.4,0.0,3.4]:
						item("dark",origin+Vector3(0,2.68,float(bar)),Vector3(1.7,0.075,0.065))
				else:
					var origin:=Vector3(x,0.0,z)
					item("sandstone",origin+Vector3(0,0.26,0),Vector3(1.6,0.52,7.1))
					item("grass",origin+Vector3(0,0.54,0),Vector3(1.5,0.19,6.9))
					for side in [-1.0,1.0]:
						item("foliage",origin+Vector3(0,1.08,float(side)*2.15),Vector3(1.24,1.13,2.2))
					item("lamp",origin+Vector3(0,0.65,0),Vector3(1.7,0.12,0.18))

# A two-sided cloth barrel vault, one surface per colour.
func market_vault(source: StandardMaterial3D) -> ArrayMesh:
	var cloth:=source.duplicate() as StandardMaterial3D
	cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(cloth)
	for panel in range(8):
		var left:=float(panel)/8.0
		var right:=float(panel+1)/8.0
		var a:=Vector3(left-0.5,sin(left*PI),-0.5)
		var b:=Vector3(right-0.5,sin(right*PI),-0.5)
		var c:=b+Vector3.BACK
		var d:=a+Vector3.BACK
		for vertex in [a,c,b,a,d,c]:surface.add_vertex(vertex)
	surface.generate_normals()
	return surface.commit()

func build_market_arcades() -> void:
	var scene := load("res://assets/architecture/classic_arcade.glb") as PackedScene
	if scene==null or classic_arcades.is_empty():return
	var model:=scene.instantiate()
	var mesh_node:=model.get_child(0) as MeshInstance3D
	var multimesh:=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=mesh_node.mesh
	multimesh.instance_count=classic_arcades.size()
	for i in range(classic_arcades.size()):
		multimesh.set_instance_transform(i,classic_arcades[i]*mesh_node.transform)
	model.free()
	arcade_detail=MultiMeshInstance3D.new()
	arcade_detail.name="MarketArcades"
	arcade_detail.multimesh=multimesh
	arcade_detail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(arcade_detail)

func set_streetscape_detail(quality_level: int) -> void:
	if is_instance_valid(arcade_detail):arcade_detail.visible=quality_level>0

func set_wet(on: bool) -> void:
	if wet_material!=null:
		wet_material.albedo_color = Color("a8b8bd") if on else Color.WHITE
		wet_material.roughness = 0.32 if on else 0.83
		wet_material.metallic = 0.12 if on else 0.0

func update_night_lamps(at: Vector3,on: bool) -> void:
	var axis := roundf(at.x/200.0)*200.0
	var center := roundf(at.z/80.0)*80.0
	for i in range(lamp_nodes.size()):
		var lamp := lamp_nodes[i]
		lamp.visible = on
		if on:
			var side := -1.0 if i%2==0 else 1.0
			var offset := 16.8 if absf(axis)<0.1 else 10.8
			lamp.position = Vector3(axis+side*offset,7.25,center+(floorf(float(i)/2.0)-1.0)*80.0)

func update_signals(phase: float) -> void:
	var ns := 2 if phase<15.0 else (1 if phase<18.0 else 0)
	var ew := 0 if phase<18.0 else (2 if phase<33.0 else 1)
	for i in range(signal_materials.size()):
		var on := i%3==(ns if i<3 else ew)
		signal_materials[i].emission_energy_multiplier = 1.8 if on else 0.0
		var color := signal_materials[i].emission
		signal_materials[i].albedo_color = color if on else color.darkened(0.82)

func training_area() -> void:
	# Open test ground beside the central boulevard; painted parking and slalom.
	var p := Vector3(96,0,500)
	item("road",p+Vector3(0,-0.03,0),Vector3(136,0.08,145))
	item("road",Vector3(24,-0.03,500),Vector3(45,0.08,15))
	for i in range(10):
		var x := 40.0+float(i)*11.0
		item("line",Vector3(x,0.025,440),Vector3(0.16,0.015,10))
		item("line",Vector3(x,0.025,560),Vector3(0.16,0.015,10))
	item("line",Vector3(90,0.025,435),Vector3(110,0.015,0.16))
	item("line",Vector3(90,0.025,565),Vector3(110,0.015,0.16))
	for i in range(8):
		var pos := Vector3(77+float(i%2)*8,0.28,458+float(i)*11.0)
		item("red",pos,Vector3(0.34,0.56,0.34))
		item("white",pos+Vector3(0,0.06,0),Vector3(0.36,0.12,0.36))
	sign_at(Vector3(43,3.4,482),"DRIVING ACADEMY  |  PRACTICE",PI/2.0)

func bus_stops() -> void:
	for z in [-720.0,-320.0,320.0,680.0]:
		for side in [-1.0,1.0]:
			var p := Vector3(float(side)*20.5,0,float(z))
			item("walk",p,Vector3(5.6,0.14,16))
			item("glass",p+Vector3(float(side)*1.65,1.45,0),Vector3(0.14,2.75,8))
			item("sign",p+Vector3(0,2.95,0),Vector3(4.5,0.22,9))
			item("dark",p+Vector3(float(side)*1.25,0.5,0),Vector3(0.50,0.16,5.5))
			for offset in [-4.0,4.0]:
				item("dark",p+Vector3(-float(side)*1.65,1.48,float(offset)),Vector3(0.15,2.96,0.15))
