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
var trim_mesh: BoxMesh
var metal_mesh: BoxMesh
var ground: MeshInstance3D
var last_tile := Vector2i(99999,99999)
var tree_scene: PackedScene
var lamp_scene: PackedScene
var tree_parts: Array = []
var lamp_parts: Array = []
var shop_parts: Array = []
var cart_parts: Array = []
var details := true
var rendered_buildings := 0
var rendered_land := 0
var grass_mesh: BoxMesh
var water_mesh: BoxMesh
var brick_mesh: BoxMesh
var plaster_mesh: BoxMesh
var facade_colors: Array[Material]=[]
var road_instances: Array[Transform3D]=[]
var awning_mesh: BoxMesh
var ac_mesh: BoxMesh
var sign_mesh: BoxMesh
var warm_window_mesh: BoxMesh
var night_materials: Array[StandardMaterial3D]=[]
var active_weather:=0

func _ready() -> void:
	road_mesh = make_mesh(Color("969897"),"res://assets/atlas_asphalt_4k.jpg","road",4.0)
	wall_mesh = make_mesh(Color("ada79b"),"res://assets/atlas_concrete_4k.jpg","concrete",4.0)
	alt_wall_mesh = make_mesh(Color("a99c87"),"res://assets/atlas_concrete_4k.jpg","concrete",3.0)
	roof_mesh = make_mesh(Color("82786e"),"res://assets/stone.png","",5.0)
	sidewalk_mesh = make_mesh(Color("b5afa5"),"res://assets/realism/paving_color.jpg" if ResourceLoader.exists("res://assets/realism/paving_color.jpg") else "res://assets/paving.png","paving",2.0)
	bark_mesh = make_mesh(Color("675341"),"","",1)
	glass_mesh = make_mesh(Color("394c55"),"","",1)
	awning_mesh=make_mesh(Color("824d37"),"","",1)
	ac_mesh=make_mesh(Color("858986"),"","",1)
	sign_mesh=make_mesh(Color("284d55"),"","",1)
	warm_window_mesh=make_mesh(Color("574f41"),"","",1)
	var wm:=warm_window_mesh.material as StandardMaterial3D
	wm.emission_enabled=true
	wm.emission=Color("ffc97d")
	wm.emission_energy_multiplier=0.0
	night_materials.append(wm)
	var gm := glass_mesh.material as StandardMaterial3D
	gm.roughness=0.18
	gm.metallic=0.45
	trim_mesh=make_mesh(Color("d4c7b5"),"","",1)
	metal_mesh=make_mesh(Color("676967"),"","",1)
	(metal_mesh.material as StandardMaterial3D).metallic=0.35
	line_mesh = make_mesh(Color("d9d4c6"),"","",1)
	grass_mesh=make_mesh(Color("6d8252"),"res://assets/ground.png","",5.0)
	water_mesh=make_mesh(Color("466e76"),"","",1)
	(water_mesh.material as StandardMaterial3D).roughness=0.28
	brick_mesh=make_mesh(Color("a99783"),"res://assets/realism/brick_color.jpg","brick",3.0)
	plaster_mesh=make_mesh(Color("b7ad9b"),"res://assets/realism/plaster_color.jpg","plaster",3.0)
	for m in [wall_mesh.material,alt_wall_mesh.material,brick_mesh.material,plaster_mesh.material]:facade_colors.append(m)
	foliage_mesh = SphereMesh.new()
	foliage_mesh.radial_segments=20
	foliage_mesh.rings=10
	var foliage_mat := StandardMaterial3D.new()
	foliage_mat.albedo_color=Color("486b34")
	foliage_mat.roughness=0.98
	foliage_mesh.material=foliage_mat
	tree_parts=load_parts("res://assets/realism/tree.glb",5.5)
	lamp_parts=load_parts("res://assets/realism/lamp.glb",6.8)
	shop_parts=load_parts("res://assets/realism/shopfront.glb",3.0)
	cart_parts=load_parts("res://assets/realism/foodcart.glb",2.35)
	ground=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2600,2600)
	ground.mesh=plane
	ground.material_override=make_mesh(Color("8d846d"),"res://assets/realism/ground_color.jpg" if ResourceLoader.exists("res://assets/realism/ground_color.jpg") else "res://assets/ground.png","",12.0).material
	ground.position.y=-0.12
	add_child(ground)

func make_mesh(tint: Color,tex: String,kind: String,metres: float) -> BoxMesh:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.roughness=0.86
	if kind in ["concrete","brick","plaster"]: mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	if tex!="" and ResourceLoader.exists(tex):
		mat.albedo_texture=load(tex) as Texture2D
		mat.uv1_triplanar=true
		mat.uv1_world_triplanar=true
		mat.uv1_scale=Vector3.ONE/metres
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var normal: String="res://assets/realism/"+kind+"_normal.jpg"
		var rough: String="res://assets/realism/"+kind+"_rough.jpg"
		if kind!="" and ResourceLoader.exists(normal):
			mat.normal_enabled=true
			mat.normal_texture=load(normal) as Texture2D
			mat.normal_scale=0.28
		if kind!="" and ResourceLoader.exists(rough):
			mat.roughness_texture=load(rough) as Texture2D
	var m:=BoxMesh.new()
	m.size=Vector3.ONE
	m.material=mat
	return m

func collect_parts(node: Node3D,parent_transform: Transform3D,out: Array) -> void:
	var t:=parent_transform*node.transform
	if node is MeshInstance3D and node.mesh!=null:
		out.append([node.mesh,t,node.material_override])
	for child in node.get_children():
		if child is Node3D:collect_parts(child,t,out)

func load_parts(path: String,height: float) -> Array:
	var out: Array=[]
	if not ResourceLoader.exists(path):return out
	var packed:=load(path) as PackedScene
	if packed==null:return out
	var inst:=packed.instantiate() as Node3D
	if inst==null:return out
	collect_parts(inst,Transform3D.IDENTITY,out)
	inst.free()
	var bounds:=AABB()
	var first:=true
	for part in out:
		var t: Transform3D=part[1]
		var m: Mesh=part[0]
		var b: AABB=t*m.get_aabb()
		bounds=b if first else bounds.merge(b)
		first=false
	if bounds.size.y<=0.01:return []
	var scale:=height/bounds.size.y
	var offset:=Vector3(-bounds.get_center().x,-bounds.position.y,-bounds.get_center().z)
	for part in out:
		var t: Transform3D=part[1]
		part[1]=Transform3D(Basis.from_scale(Vector3.ONE*scale),offset*scale)*t
	print("REALISM IMPORTED MODEL ",path," mesh parts ",out.size())
	return out

func update_around(pos: Vector3) -> void:
	ground.position=Vector3(pos.x,-0.12,pos.z)
	var tile:=Vector2i(floori(pos.x/400),floori(pos.z/400))
	if tile==last_tile:return
	last_tile=tile
	var needed: Dictionary={}
	for x in range(tile.x-1,tile.x+2):
		for z in range(tile.y-1,tile.y+2):
			var key:="%d,%d"%[x,z]
			if not atlas.tiles.has(key):continue
			needed[key]=true
			if not chunks.has(key):chunks[key]=create_chunk(atlas.tiles[key],pos)
	for key in chunks.keys():
		if not needed.has(key):
			chunks[key].queue_free()
			chunks.erase(key)

func add_quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,normal: Vector3) -> void:
	for p in [a,b,c,a,c,d]:
		st.set_normal(normal)
		st.add_vertex(p)

func footprint(st: SurfaceTool,roof: SurfaceTool,b: Array,p: Vector3,h: float) -> bool:
	if b.size()<7 or b[6].size()<3:return false
	var ring:=PackedVector2Array()
	for a in b[6]:
		var v:=Vector2(float(a[0])+p.x,float(a[1])+p.z)
		if ring.is_empty() or v.distance_to(ring[ring.size()-1])>0.08:ring.append(v)
	if ring.size()>2 and ring[0].distance_to(ring[ring.size()-1])<0.08:ring.remove_at(ring.size()-1)
	if ring.size()<3:return false
	if Geometry2D.is_polygon_clockwise(ring):ring.reverse()
	var indices:=Geometry2D.triangulate_polygon(ring)
	if indices.is_empty():return false
	for i in range(ring.size()):
		var a:=ring[i]
		var c:=ring[(i+1)%ring.size()]
		var normal:=Vector3(c.y-a.y,0,a.x-c.x).normalized()
		add_quad(st,Vector3(a.x,0,a.y),Vector3(c.x,0,c.y),Vector3(c.x,h,c.y),Vector3(a.x,h,a.y),normal)
	for i in range(0,indices.size(),3):
		for n in [indices[i],indices[i+1],indices[i+2]]:
			roof.set_normal(Vector3.UP)
			roof.add_vertex(Vector3(ring[n].x,h,ring[n].y))
	return true

func instance_parts(root: Node3D,parts: Array,transforms: Array[Transform3D]) -> void:
	for part in parts:
		var combined: Array[Transform3D]=[]
		for t in transforms:combined.append(t*part[1])
		batch(root,part[0],combined,true,part[2])

func create_chunk(data: Dictionary,origin: Vector3) -> Node3D:
	var root:=Node3D.new()
	add_child(root)
	var roads: Array[Transform3D]=[]
	var lines: Array[Transform3D]=[]
	var walks: Array[Transform3D]=[]
	var trees: Array[Transform3D]=[]
	var trunks: Array[Transform3D]=[]
	var scanned_trees: Array[Transform3D]=[]
	var lamps: Array[Transform3D]=[]
	var shops: Array[Transform3D]=[]
	var carts: Array[Transform3D]=[]
	var windows: Array[Transform3D]=[]
	var warm_windows: Array[Transform3D]=[]
	var awnings: Array[Transform3D]=[]
	var conditioners: Array[Transform3D]=[]
	var named_roads: Dictionary={}
	var curb_breaks: Array[Transform3D]=[]
	var frames: Array[Transform3D]=[]
	var trims: Array[Transform3D]=[]
	var masses: Array[Transform3D]=[]
	var wall_groups: Array[SurfaceTool]=[]
	var wall_counts: Array[int]=[0,0,0,0]
	for i in range(4):
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		wall_groups.append(surface)
	var roofs:=SurfaceTool.new()
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	land_surfaces(root,data)
	var has_geometry:=false
	for r in data["r"]:
		var a:=Vector3(float(r[0]),0,float(r[1]))
		var b:=Vector3(float(r[2]),0,float(r[3]))
		var direction:=(b-a).normalized()
		var length:=a.distance_to(b)
		if length<0.2:continue
		var yaw:=atan2(direction.x,direction.z)
		var width:=float(r[4])
		var road_type:=String(r[6]) if r.size()>6 else ""
		var road_name:=String(r[7]) if r.size()>7 else ""
		var lanes:=clampi(int(r[8]),1,8) if r.size()>8 else 2
		var center:=(a+b)*0.5
		var basis:=Basis(Vector3.UP,yaw)
		roads.append(Transform3D(basis*Basis.from_scale(Vector3(width,0.06,length+0.35)),center))
		var side_dir:=Vector3(-direction.z,0,direction.x)
		if width>=5.0 and not road_type.contains("motorway") and not road_type.contains("link"):
			for side in [-1.0,1.0]:
				var sign_side:=float(side)
				var p:=center+side_dir*sign_side*(width*0.5+0.8)+Vector3(0,0.07,0)
				walks.append(Transform3D(basis*Basis.from_scale(Vector3(1.6,0.14,length+0.2)),p))
				var kerb:=p-side_dir*sign_side*0.74+Vector3(0,0.065,0)
				trims.append(Transform3D(basis*Basis.from_scale(Vector3(0.16,0.12,length+0.2)),kerb))
				if length>10.0 and posmod(int(center.x+center.z),4)==0:
					var tree_pos:=center+side_dir*sign_side*(width*0.5+2.3)
					var s:=0.8+float(posmod(int(tree_pos.x+tree_pos.z),5))*0.1
					if not tree_parts.is_empty() and scanned_trees.size()<32 and tree_pos.distance_to(origin)<330.0:
						scanned_trees.append(Transform3D(Basis(Vector3.UP,float(posmod(int(center.x),17)))*Basis.from_scale(Vector3.ONE*s),tree_pos))
					else:
						trunks.append(Transform3D(Basis.from_scale(Vector3(0.24,3.0,0.24)*s),tree_pos+Vector3(0,1.5*s,0)))
						for j in range(7):
							var angle:=TAU*float(j)/7.0
							var off:=Vector3(cos(angle)*1.15,2.9+float(j%3)*0.36,sin(angle)*1.15)*s
							trees.append(Transform3D(Basis.from_scale(Vector3(2.4,2.1,2.4)*s),tree_pos+off))
				if length>18.0 and width>=8.0 and center.distance_to(origin)<140.0 and carts.size()<4 and posmod(int(center.x+center.z),23)==0:
					var cp:=center+side_dir*sign_side*(width*0.5+2.1)
					carts.append(Transform3D(Basis(Vector3.UP,yaw),cp))
				if width>=8.0 and length>18.0 and posmod(int(center.x+center.z),11)==0:
					var lp:=center+side_dir*sign_side*(width*0.5+1.35)
					if not lamp_parts.is_empty() and lamps.size()<10 and lp.distance_to(origin)<200.0:
						lamps.append(Transform3D(Basis(Vector3.UP,yaw),lp))
					else:
						frames.append(Transform3D(Basis.from_scale(Vector3(0.12,6.2,0.12)),lp+Vector3(0,3.1,0)))
						frames.append(Transform3D(basis*Basis.from_scale(Vector3(1.5,0.13,0.22)),lp+Vector3(0,6.1,0)))
		if width>=8.0:
			var count:=maxi(1,int(length/8.0))
			for i in range(count):
				var p:=a.lerp(b,(float(i)+0.5)/float(count))
				for lane in range(1,lanes):
					var lane_offset:=width*float(lane)/float(lanes)-width*0.5
					lines.append(Transform3D(basis*Basis.from_scale(Vector3(0.12,0.008,minf(3.0,length*0.5))),p+side_dir*lane_offset+Vector3(0,0.036,0)))
			for side in [-1.0,1.0]:
				lines.append(Transform3D(basis*Basis.from_scale(Vector3(0.10,0.008,length)),center+side_dir*float(side)*(width*0.5-0.35)+Vector3(0,0.037,0)))
		if road_name!="" and not named_roads.has(road_name) and named_roads.size()<8 and length>12.0 and center.distance_to(origin)<200.0:
			named_roads[road_name]=true
			var sign_pos:=center+side_dir*(width*0.5+1.5)
			make_road_sign(root,road_name,sign_pos,yaw)
	var obstacles:=StaticBody3D.new()
	obstacles.collision_layer=1
	obstacles.collision_mask=0
	root.add_child(obstacles)
	for b in data["b"]:
		var size:=Vector3(float(b[2]),float(b[4]),float(b[3]))
		var p:=Vector3(float(b[0]),size.y*0.5,float(b[1]))
		var angle:=float(b[5]) if b.size()>5 else 0.0
		var basis:=Basis(Vector3.UP,angle)
		var group:=posmod(int(p.x+p.z),4)
		if b.size()>8 and String(b[8]).contains("brick"):group=2
		if footprint(wall_groups[group],roofs,b,p,size.y):
			has_geometry=true
			wall_counts[group]+=1
		else:
			masses.append(Transform3D(basis*Basis.from_scale(size),p))
		# Approximate windows and balconies only on near geometry, not surveyed facade details.
		if p.distance_to(origin)<230.0 and size.x>4.5 and size.z>4.5:
			if size.x>6.0 and size.y>6.0 and shops.size()<12 and posmod(int(p.x+p.z),7)==0:
				var base:=Vector3(p.x,0,p.z)+basis*Vector3(0,0,size.z*0.5+0.6)
				shops.append(Transform3D(basis,base))
			var columns:=clampi(int(size.x/2.6),1,12)
			var floors:=clampi(int(size.y/3.0),1,10)
			for floor in range(floors):
				var y:=1.65+float(floor)*3.0
				if y+0.7>size.y:continue
				for side in [-1.0,1.0]:
					for col in range(columns):
						var x:=(float(col)+0.5)*size.x/float(columns)-size.x*0.5
						var local:=Vector3(x,0,float(side)*(size.z*0.5+0.035))
						var base:=Vector3(p.x,y,p.z)+basis*local
						var wt:=Transform3D(basis*Basis.from_scale(Vector3(minf(1.45,size.x/float(columns)*0.65),1.25,0.055)),base)
						if posmod(int(base.x+base.z)+floor+col,5)==0:warm_windows.append(wt)
						else:windows.append(wt)
						if floor>0 and posmod(int(base.x+base.z)+col,4)==0:
							conditioners.append(Transform3D(basis*Basis.from_scale(Vector3(0.72,0.46,0.32)),base+basis*Vector3(0,-0.42,float(side)*0.25)))
						trims.append(Transform3D(basis*Basis.from_scale(Vector3(1.65,0.12,0.25)),base+Vector3(0,-0.73,0)))
				if floor==0 and size.x>5.0 and posmod(int(p.x+p.z),3)==0:
					var front:=basis*Vector3(0,0,size.z*0.5+0.62)
					awnings.append(Transform3D(basis*Basis.from_scale(Vector3(size.x*0.75,0.16,1.25)),Vector3(p.x,2.65,p.z)+front))
				if floor>0 and posmod(int(p.x),3)==0:
					var offset:=basis*Vector3(0,0,size.z*0.5+0.55)
					trims.append(Transform3D(basis*Basis.from_scale(Vector3(size.x*0.82,0.18,1.15)),Vector3(p.x,y-0.85,p.z)+offset))
		# Preserve collision for nearby structures; oriented bounding boxes approximate irregular footprints.
		if p.distance_to(origin)<570.0:
			var shape:=BoxShape3D.new()
			shape.size=size
			var collider:=CollisionShape3D.new()
			collider.shape=shape
			collider.position=p
			collider.rotation.y=angle
			obstacles.add_child(collider)
	if has_geometry:
		for i in range(4):
			if wall_counts[i]>0:commit_surface(root,wall_groups[i],facade_colors[i])
		commit_surface(root,roofs,roof_mesh.material)
		rendered_buildings+=data["b"].size()
	batch(root,road_mesh,roads,false)
	batch(root,line_mesh,lines,false)
	batch(root,wall_mesh,masses,true)
	batch(root,sidewalk_mesh,walks,false)
	batch(root,bark_mesh,trunks,false)
	batch(root,foliage_mesh,trees,true)
	batch(root,glass_mesh,windows,false)
	batch(root,warm_window_mesh,warm_windows,false)
	batch(root,awning_mesh,awnings,true)
	batch(root,ac_mesh,conditioners,true)
	batch(root,trim_mesh,trims,true)
	batch(root,metal_mesh,frames,true)
	for t in data.get("trees",[]):
		var tp:=Vector3(float(t[0]),0,float(t[1]))
		if not tree_parts.is_empty() and scanned_trees.size()<60:
			scanned_trees.append(Transform3D(Basis(Vector3.UP,float(posmod(int(tp.x),19))),tp))
	instance_parts(root,tree_parts,scanned_trees)
	instance_parts(root,lamp_parts,lamps)
	instance_parts(root,shop_parts,shops)
	instance_parts(root,cart_parts,carts)
	return root

func batch(root: Node3D,mesh: Mesh,transforms: Array[Transform3D],shadow: bool,material: Material=null) -> void:
	if transforms.is_empty():return
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=mesh
	m.instance_count=transforms.size()
	for i in range(transforms.size()):m.set_instance_transform(i,transforms[i])
	var node:=MultiMeshInstance3D.new()
	node.multimesh=m
	if material!=null:node.material_override=material
	if not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

func commit_surface(root: Node3D,st: SurfaceTool,material: Material) -> void:
	st.set_material(material)
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	root.add_child(node)

func land_surfaces(root: Node3D,data: Dictionary) -> void:
	for area in data.get("land",[]):
		var ring:=PackedVector2Array()
		for p in area[1]:ring.append(Vector2(float(p[0]),float(p[1])))
		if ring.size()<3:continue
		if Geometry2D.is_polygon_clockwise(ring):ring.reverse()
		var idx:=Geometry2D.triangulate_polygon(ring)
		if idx.is_empty():continue
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in idx:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(ring[i].x,-0.035,ring[i].y))
		var mat: Material=grass_mesh.material if int(area[0])==0 else (road_mesh.material if int(area[0])==1 else water_mesh.material)
		commit_surface(root,st,mat)
		rendered_land+=1

func make_road_sign(root: Node3D,name: String,point: Vector3,yaw: float) -> void:
	var pole:=MeshInstance3D.new()
	var cylinder:=CylinderMesh.new()
	cylinder.top_radius=0.065
	cylinder.bottom_radius=0.065
	cylinder.height=2.6
	cylinder.radial_segments=8
	pole.mesh=cylinder
	pole.material_override=metal_mesh.material
	pole.position=point+Vector3(0,1.3,0)
	root.add_child(pole)
	var board:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(2.2,0.46,0.10)
	board.mesh=mesh
	board.material_override=sign_mesh.material
	board.position=point+Vector3(0,2.56,0)
	board.rotation.y=yaw
	root.add_child(board)
	var label:=Label3D.new()
	label.text=name.left(35)
	label.font_size=44
	label.pixel_size=0.0038
	label.outline_size=0
	label.modulate=Color("eaf0e7")
	label.position=Vector3(0,0,0.056)
	board.add_child(label)

func apply_weather(index: int) -> void:
	active_weather=index
	for mat in night_materials:mat.emission_energy_multiplier=1.25 if index==2 else (0.15 if index==1 else 0.0)
