extends Node3D
const Featured=preload("res://scripts/featured_gurugram.gd")
const Signals=preload("res://scripts/atlas_signals.gd")
const Parking=preload("res://scripts/parking_practice.gd")
const FRONTAGE_CELL:=40.0
var signal_materials: Array[Array]=[]
var displayed_signal_phase:=-1
const Atlas = preload("res://scripts/atlas_data.gd")
var atlas: Atlas
var chunks: Dictionary = {}
var road_mesh: BoxMesh
var concrete_road_mesh: BoxMesh
var earth_road_mesh: BoxMesh
var source_surface_count:=0
var source_sidewalk_count:=0
var named_building_count:=0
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
var tree_low_parts: Array=[]
var tree_lod_groups: Array[Node3D]=[]
var lod_elapsed:=0.0
var stream_peak_ms:=0.0
var sample_stream_peak_ms:=0.0
var stream_total_ms:=0.0
var stream_count:=0
var stream_interval:=0.12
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
var quality_level:=1
var balcony_parts: Array=[]
var cage_parts: Array=[]
var service_parts: Array=[]
var module_count:=0
var pending_chunks: Array[String]=[]
var stream_elapsed:=0.0
var last_prefetch:=Vector2i(99999,99999)
var prefetch_count:=0
var land_batches:=0
var pitched_roofs:=0
var terrace_count:=0
var facade_count:=0
var road_join_count:=0
var railing_mesh: BoxMesh
var door_mesh: BoxMesh
var ledge_mesh: BoxMesh
var night_lights: Array[OmniLight3D]=[]
var previous_light_pos:=Vector3(INF,INF,INF)
var stream_player_pos:=Vector3.ZERO
var facade_shaders: Array[ShaderMaterial]=[]
var collision_face_count:=0
var rail_segment_count:=0
var rail_mesh: BoxMesh
var rail_pillar_mesh: BoxMesh
var entrance_mesh: BoxMesh
var landscaped_trees:=0
var street_detail_count:=0
var commercial_fronts:=0
var facade_style_counts: Array[int]=[0,0,0,0,0,0,0]
var tunnel_lamp_mesh: BoxMesh
var signal_housing: BoxMesh
var signal_red: BoxMesh
var signal_amber: BoxMesh
var signal_green: BoxMesh
var crossing_material: BoxMesh
var shrub_mesh: SphereMesh
var verge_mesh: BoxMesh
var vegetation_count:=0
var roof_detail_count:=0
var street_furniture_count:=0
var tank_mesh: CylinderMesh
var tank_lid_mesh: CylinderMesh
var grass_tuft_mesh: ArrayMesh
var utility_mesh: BoxMesh
var shutter_mesh: BoxMesh
var shop_sign_mesh: BoxMesh
var entrance_step_mesh: BoxMesh
var frontage_count:=0
var delhi_entry_parts: Array=[]
var gurugram_entry_parts: Array=[]
var featured_front_parts: Array=[]
var cyber_station_parts: Array=[]
var malviya_gate_parts: Array=[]
var colony_lattice_parts: Array=[]

func _ready() -> void:
	shutter_mesh=make_mesh(Color("777d79"),"","",1.0)
	shop_sign_mesh=make_mesh(Color("a38258"),"","",1.0)
	var sign_material := ShaderMaterial.new()
	sign_material.shader = preload("res://scripts/shop_sign.gdshader")
	sign_material.set_shader_parameter("sign_atlas", preload("res://assets/shop_signs.svg"))
	shop_sign_mesh.material = sign_material
	entrance_step_mesh=make_mesh(Color("b4aca0"),"res://assets/atlas_concrete_4k.jpg","concrete",2.0)
	road_mesh = make_mesh(Color("969897"),"res://assets/atlas_asphalt_4k.jpg" if ResourceLoader.exists("res://assets/atlas_asphalt_4k.jpg") else "res://assets/asphalt.png","road",7.0)
	(road_mesh.material as StandardMaterial3D).normal_scale=0.18
	concrete_road_mesh=make_mesh(Color("b1a99a"),"res://assets/atlas_concrete_4k.jpg","concrete",4.0)
	earth_road_mesh=make_mesh(Color("ab9477"),"res://assets/realism/ground_color.jpg" if ResourceLoader.exists("res://assets/realism/ground_color.jpg") else "res://assets/ground.png","",3.0)
	wall_mesh = make_mesh(Color("ada79b"),"res://assets/atlas_concrete_4k.jpg","concrete",4.0)
	alt_wall_mesh = make_mesh(Color("a99c87"),"res://assets/atlas_concrete_4k.jpg","concrete",3.0)
	roof_mesh = make_mesh(Color("82786e"),"res://assets/stone.png","",5.0)
	(roof_mesh.material as StandardMaterial3D).cull_mode=BaseMaterial3D.CULL_DISABLED
	sidewalk_mesh = make_mesh(Color("b5afa5"),"res://assets/realism/paving_color.jpg" if ResourceLoader.exists("res://assets/realism/paving_color.jpg") else "res://assets/paving.png","paving",2.0)
	bark_mesh = make_mesh(Color("675341"),"","",1)
	glass_mesh = make_mesh(Color("394c55"),"","",1)
	awning_mesh=make_mesh(Color("824d37"),"","",1)
	ac_mesh=make_mesh(Color("858986"),"","",1)
	sign_mesh=make_mesh(Color("284d55"),"","",1)
	railing_mesh=make_mesh(Color("444b4d"),"","",1)
	door_mesh=make_mesh(Color("4a4942"),"","",1)
	ledge_mesh=make_mesh(Color("c4baa8"),"","",1)
	warm_window_mesh=make_mesh(Color("574f41"),"","",1)
	var wm:=warm_window_mesh.material as StandardMaterial3D
	wm.emission_enabled=true
	wm.emission=Color("ffc97d")
	wm.emission_energy_multiplier=0.0
	night_materials.append(wm)
	var gm := glass_mesh.material as StandardMaterial3D
	gm.roughness=0.18
	gm.metallic=0.16
	gm.roughness=0.32
	trim_mesh=make_mesh(Color("d4c7b5"),"","",1)
	metal_mesh=make_mesh(Color("676967"),"","",1)
	(metal_mesh.material as StandardMaterial3D).metallic=0.35
	line_mesh = make_mesh(Color("d9d4c6"),"","",1)
	grass_mesh=make_mesh(Color("a0ad85"),"res://assets/realism/grass_color.jpg" if ResourceLoader.exists("res://assets/realism/grass_color.jpg") else "res://assets/ground.png","grass",3.0)
	water_mesh=make_mesh(Color("466e76"),"","",1)
	(water_mesh.material as StandardMaterial3D).roughness=0.28
	brick_mesh=make_mesh(Color("a99783"),"res://assets/realism/brick_color.jpg","brick",3.0)
	plaster_mesh=make_mesh(Color("b7ad9b"),"res://assets/realism/plaster_color.jpg","plaster",3.0)
	for m in [wall_mesh.material,alt_wall_mesh.material,brick_mesh.material,plaster_mesh.material]:
		var source:=m as StandardMaterial3D
		var facade:=ShaderMaterial.new()
		facade.shader=preload("res://scripts/facade.gdshader")
		facade.set_shader_parameter("wall_tint",source.albedo_color)
		var tex:=source.albedo_texture
		if tex==null:tex=load("res://assets/facade.png") as Texture2D
		facade.set_shader_parameter("surface_tex",tex)
		facade_colors.append(facade)
		facade_shaders.append(facade)
	for style in range(1,4):
		var extra:=facade_shaders[style-1].duplicate() as ShaderMaterial
		extra.set_shader_parameter("architecture",float(style))
		if style==1:
			extra.set_shader_parameter("wall_tint",Color("879caa"))
			extra.set_shader_parameter("glass_tint",Color("263e50"))
		elif style==2:extra.set_shader_parameter("wall_tint",Color("d2c5b0"))
		else:extra.set_shader_parameter("wall_tint",Color("a3a19a"))
		facade_shaders.append(extra)
		facade_colors.append(extra)
	rail_mesh=make_mesh(Color("aaa9a0"),"res://assets/atlas_concrete_4k.jpg","concrete",4.0)
	rail_pillar_mesh=make_mesh(Color("96958c"),"res://assets/atlas_concrete_4k.jpg","concrete",3.0)
	entrance_mesh=make_mesh(Color("34626a"),"","",1)
	tunnel_lamp_mesh=make_mesh(Color("ffe9ba"),"","",1.0)
	(tunnel_lamp_mesh.material as StandardMaterial3D).emission_enabled=true
	(tunnel_lamp_mesh.material as StandardMaterial3D).emission=Color("ffe9ba")
	signal_housing=make_mesh(Color("252b2b"),"","",1)
	signal_red=make_mesh(Color("e53424"),"","",1)
	signal_amber=make_mesh(Color("e9aa2b"),"","",1)
	signal_green=make_mesh(Color("39af65"),"","",1)
	crossing_material=make_mesh(Color("ded8c8"),"","",1)
	for axis in range(2):
		var materials: Array[StandardMaterial3D]=[]
		for mesh in [signal_red,signal_amber,signal_green]:
			var m: StandardMaterial3D=mesh.material.duplicate()
			m.emission_enabled=true
			m.emission=m.albedo_color
			m.albedo_color=m.emission.darkened(0.85)
			materials.append(m)
		signal_materials.append(materials)
	update_signals(0.0)
	foliage_mesh = SphereMesh.new()
	foliage_mesh.radial_segments=20
	foliage_mesh.rings=10
	var foliage_mat := StandardMaterial3D.new()
	foliage_mat.albedo_color=Color("486b34")
	foliage_mat.roughness=0.98
	foliage_mesh.material=foliage_mat
	shrub_mesh=SphereMesh.new()
	shrub_mesh.radial_segments=10
	shrub_mesh.rings=5
	var shrub_mat:=StandardMaterial3D.new()
	shrub_mat.albedo_color=Color("567b36")
	shrub_mat.roughness=0.98
	shrub_mesh.material=shrub_mat
	verge_mesh=make_mesh(Color("9ba97b"),"res://assets/realism/grass_color.jpg" if ResourceLoader.exists("res://assets/realism/grass_color.jpg") else "res://assets/ground.png","grass",2.5)
	tank_mesh=CylinderMesh.new()
	tank_mesh.top_radius=0.58
	tank_mesh.bottom_radius=0.58
	tank_mesh.height=0.93
	tank_mesh.radial_segments=16
	var tank_mat:=StandardMaterial3D.new()
	tank_mat.albedo_color=Color("303837")
	tank_mat.roughness=0.87
	tank_mesh.material=tank_mat
	tank_lid_mesh=CylinderMesh.new()
	tank_lid_mesh.top_radius=0.60
	tank_lid_mesh.bottom_radius=0.60
	tank_lid_mesh.height=0.10
	tank_lid_mesh.radial_segments=16
	tank_lid_mesh.material=tank_mat
	utility_mesh=make_mesh(Color("73776c"),"","",1.0)
	grass_tuft_mesh=make_grass_tuft()
	tree_parts=load_parts("res://assets/realism/tree.glb",5.5)
	tree_low_parts=load_parts("res://assets/realism/tree_low.glb",5.5)
	lamp_parts=load_parts("res://assets/realism/lamp.glb",6.8)
	shop_parts=load_parts("res://assets/realism/shopfront.glb",3.0)
	cart_parts=load_parts("res://assets/realism/foodcart.glb",2.35)
	balcony_parts=load_parts("res://assets/realism/facade_balcony.glb",3.0)
	cage_parts=load_parts("res://assets/realism/facade_cage.glb",3.0)
	service_parts=load_parts("res://assets/realism/facade_services.glb",3.0)
	delhi_entry_parts=load_parts("res://assets/architecture/delhi_portal.glb",2.75)
	gurugram_entry_parts=load_parts("res://assets/architecture/gurugram_entry.glb",3.14)
	featured_front_parts=[
		load_parts("res://assets/architecture/sector_four.glb",1.76),
		load_parts("res://assets/architecture/sector_seven.glb",2.74),
		load_parts("res://assets/architecture/new_colony.glb",3.28)]
	cyber_station_parts=load_parts("res://assets/architecture/cyber_station.glb",4.3)
	malviya_gate_parts=load_parts("res://assets/architecture/malviya_metro_gate.glb",3.6)
	colony_lattice_parts=load_parts("res://assets/architecture/colony_lattice.glb",1.95)
	ground=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2600,2600)
	ground.mesh=plane
	var ground_material:=ShaderMaterial.new()
	ground_material.shader=preload("res://scripts/ground_blend.gdshader")
	ground_material.set_shader_parameter("soil_tex",load("res://assets/realism/ground_color.jpg" if ResourceLoader.exists("res://assets/realism/ground_color.jpg") else "res://assets/ground.png"))
	ground_material.set_shader_parameter("grass_tex",load("res://assets/realism/grass_color.jpg" if ResourceLoader.exists("res://assets/realism/grass_color.jpg") else "res://assets/ground.png"))
	var cuts: PackedVector4Array=atlas.grades.portal_cuts.duplicate()
	var widths: PackedFloat32Array=atlas.grades.portal_widths.duplicate()
	ground_material.set_shader_parameter("cut_count",cuts.size())
	cuts.resize(24)
	widths.resize(24)
	ground_material.set_shader_parameter("cuts",cuts)
	ground_material.set_shader_parameter("cut_widths",widths)
	ground.material_override=ground_material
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

# Keep the current neighbourhood resident and prefetch one neighbouring strip
# before crossing a tile boundary. No simultaneous construction of a whole strip.
func update_around(pos: Vector3,immediate: bool=false,motion: Vector3=Vector3.ZERO) -> void:
	stream_player_pos=pos
	lod_elapsed+=get_physics_process_delta_time()
	if immediate or lod_elapsed>=0.35:
		lod_elapsed=0.0
		refresh_tree_lod(pos)
	ground.position=Vector3(pos.x,-0.12,pos.z)
	var tile:=Vector2i(floori(pos.x/400),floori(pos.z/400))
	var ahead:=tile
	# Retain a previously prefetched strip when braking or standing still.
	if not immediate and tile==last_tile and abs(last_prefetch.x-tile.x)+abs(last_prefetch.y-tile.y)<=1:
		ahead=last_prefetch
	if not immediate and motion.length()>3.0:
		var horizon:=clampf(motion.length()*3.0,40.0,315.0 if motion.length()>85.0 else 105.0)
		var predict:=pos+motion.normalized()*horizon
		var future:=Vector2i(floori(predict.x/400),floori(predict.z/400))
		# Limit speculative work to a single cardinal neighbour.
		if future.x!=tile.x and (future.y==tile.y or absf(motion.x)>=absf(motion.z)):
			ahead=tile
			ahead.x=tile.x+signi(future.x-tile.x)
		elif future.y!=tile.y:
			ahead=tile
			ahead.y=tile.y+signi(future.y-tile.y)
	if tile!=last_tile or ahead!=last_prefetch or immediate:
		last_tile=tile
		last_prefetch=ahead
		var needed: Dictionary={}
		var radius:=2 if quality_level==2 else 1
		for center in [tile,ahead]:
			for x in range(center.x-radius,center.x+radius+1):
				for z in range(center.y-radius,center.y+radius+1):
					var key:="%d,%d"%[x,z]
					if atlas.tiles.has(key):needed[key]=true
		pending_chunks.clear()
		for key in needed:
			if not chunks.has(key):pending_chunks.append(key)
		for key in chunks.keys():
			if not needed.has(key):
				facade_count=maxi(0,facade_count-int(chunks[key].get_meta("facades",0)))
				chunks[key].queue_free()
				chunks.erase(key)
		pending_chunks.sort_custom(func(a: String,b: String):return tile_distance(a,pos)<tile_distance(b,pos))
		if ahead!=tile:prefetch_count+=1
		if immediate:
			while not pending_chunks.is_empty():load_next_chunk(pos)
			refresh_night_lights(pos)
			return
	if not pending_chunks.is_empty():
		stream_elapsed+=get_physics_process_delta_time()
		if stream_elapsed>=stream_interval:
			stream_elapsed=0.0
			load_next_chunk(pos)
			if pending_chunks.is_empty():refresh_night_lights(pos)
	if (pos.y<-2.0)!=(previous_light_pos.y<-2.0) or ((pos.y<-2.0 or active_weather==2) and pos.distance_squared_to(previous_light_pos)>24.0*24.0):
		refresh_night_lights(pos)

# Grid traversal finds the first missing chunk, including a short diagonal
# crossing. The braking envelope leaves room for the front of the longest car.
func resident_distance(position: Vector2, heading: Vector2, reach: float) -> float:
	var tile:=Vector2i(floori(position.x/400.0),floori(position.y/400.0))
	var step:=Vector2i(int(signf(heading.x)),int(signf(heading.y)))
	var next_x:=INF
	var next_y:=INF
	if not is_zero_approx(heading.x):
		next_x=(400.0*(tile.x+(1 if step.x>0 else 0))-position.x)/heading.x
	if not is_zero_approx(heading.y):
		next_y=(400.0*(tile.y+(1 if step.y>0 else 0))-position.y)/heading.y
	var stride_x:=400.0/absf(heading.x) if step.x!=0 else INF
	var stride_y:=400.0/absf(heading.y) if step.y!=0 else INF
	var distance:=0.0
	while distance<reach:
		if not chunks.has("%d,%d"%[tile.x,tile.y]):return distance
		distance=minf(next_x,next_y)
		if next_x<next_y:
			tile.x+=step.x
			next_x+=stride_x
		else:
			tile.y+=step.y
			next_y+=stride_y
	return reach

func resident_speed_limit(position: Vector3, heading: Vector3, speed: float, dt: float) -> float:
	var forward:=Vector2(heading.x,heading.z)
	var start:=Vector2(position.x,position.z)
	var side:=Vector2(-forward.y,forward.x)*1.30
	var reach:=minf(425.0,speed*speed/50.0+10.0)
	var clear:=minf(resident_distance(start-side,forward,reach),resident_distance(start+side,forward,reach))
	var room:=maxf(0.0,clear-6.0)
	return minf(speed,minf(sqrt(room*50.0),room/dt))

func tile_distance(key: String,pos: Vector3) -> float:
	var values:=key.split(",")
	return Vector2(float(values[0])*400.0+200.0,float(values[1])*400.0+200.0).distance_squared_to(Vector2(pos.x,pos.z))

func load_next_chunk(pos: Vector3) -> void:
	var key: String=pending_chunks.pop_front()
	if atlas.tiles.has(key) and not chunks.has(key):
		var started:=Time.get_ticks_usec()
		chunks[key]=create_chunk(atlas.tiles[key],pos,key)
		var elapsed:=float(Time.get_ticks_usec()-started)/1000.0
		stream_peak_ms=maxf(stream_peak_ms,elapsed)
		sample_stream_peak_ms=maxf(sample_stream_peak_ms,elapsed)
		stream_total_ms+=elapsed
		stream_count+=1
		stream_interval=clampf(elapsed/1000.0*3.0,0.12,0.35)

func add_quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,normal: Vector3) -> void:
	for p in [a,b,c,a,c,d]:
		st.set_normal(normal)
		st.add_vertex(p)

func footprint(st: SurfaceTool,roof: SurfaceTool,b: Array,p: Vector3,h: float,collision: PackedVector3Array, terrace: bool=false, cyber_tower: bool=false) -> bool:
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
	var style:=roof_style(b,ring,Vector2(p.x,p.z))
	var eave:=h
	if style!=0:
		eave=h-minf(h*0.26,clampf(minf(float(b[2]),float(b[3]))*0.20,0.6,2.2))
	var facade_tint:=building_tint(b,p)
	facade_tint.a=float(facade_pattern(b,Vector2(p.x,p.z)))/4.0
	if terrace and style==0 and ring.size()==4 and Geometry2D.convex_hull(ring).size()==5:
		var seed:=posmod(floori(p.x*3.0)+floori(p.z*7.0),12)
		var center:=(ring[0]+ring[1]+ring[2]+ring[3])*0.25
		var corner:=ring[seed%4]
		var upper:=PackedVector2Array()
		var tower:=h>21.0
		var inset:=0.62 if tower else 0.80
		for vertex in ring:
			upper.append(center.lerp(vertex,inset)+(corner-center)*(1.0-inset)*0.55)
		if not tower and seed%2==0:
			var a:=upper[1]
			var c:=upper[2]
			var inner_a:=a.lerp(upper[0],0.36)
			var inner_c:=c.lerp(upper[3],0.36)
			upper=PackedVector2Array([upper[0],a,a.lerp(c,0.31),
				inner_a.lerp(inner_c,0.31),inner_a.lerp(inner_c,0.69),
				a.lerp(c,0.69),c,upper[3]])
		if tower and cyber_tower:
			# Cut corners inward so the curved mass remains within its mapped plot.
			var chamfer:=PackedVector2Array()
			var inset_corner:=0.20 if seed%2==0 else 0.34
			for i in range(upper.size()):
				var a:=upper[i]
				var b_corner:=upper[(i+1)%upper.size()]
				chamfer.append(a.lerp(b_corner,inset_corner))
				chamfer.append(a.lerp(b_corner,1.0-inset_corner))
			upper=chamfer
		var upper_indices:=Geometry2D.triangulate_polygon(upper)
		if not upper_indices.is_empty():
			var lower_height:=minf(h*0.28,9.0) if tower else h*0.55
			append_wall_ring(st,ring,0.0,lower_height,facade_tint,collision)
			append_wall_ring(st,upper,lower_height,h,facade_tint,collision)
			append_flat_roof(roof,ring,indices,lower_height)
			append_flat_roof(roof,upper,upper_indices,h)
			terrace_count+=1
			return true
	append_wall_ring(st,ring,0.0,eave,facade_tint,collision)
	if style!=0:
		build_tagged_roof(roof,ring,eave,h,style)
		pitched_roofs+=1
	else:
		append_flat_roof(roof,ring,indices,h)
	return true

func append_wall_ring(st: SurfaceTool,ring: PackedVector2Array,base: float,top: float,tint: Color,collision: PackedVector3Array) -> void:
	var floors:=clampi(int(round((top-base)/3.0)),1,12)
	for i in range(ring.size()):
		var a:=ring[i]
		var c:=ring[(i+1)%ring.size()]
		var normal:=Vector3(c.y-a.y,0,a.x-c.x).normalized()
		var length:=a.distance_to(c)
		if length<0.08:continue
		var bays:=clampi(int(length/2.75),1,14)
		var corners: Array[Vector3]=[Vector3(a.x,base,a.y),Vector3(c.x,base,c.y),Vector3(c.x,top,c.y),Vector3(a.x,top,a.y)]
		var uv: Array[Vector2]=[Vector2.ZERO,Vector2(bays,0),Vector2(bays,floors),Vector2(0,floors)]
		var uv2: Array[Vector2]=[Vector2(0,base),Vector2(length,base),Vector2(length,top),Vector2(0,top)]
		for n in [0,1,2,0,2,3]:
			st.set_normal(normal)
			st.set_color(tint)
			st.set_uv(uv[n])
			st.set_uv2(uv2[n])
			st.add_vertex(corners[n])
			collision.append(corners[n])

func append_flat_roof(st: SurfaceTool,ring: PackedVector2Array,indices: PackedInt32Array,height: float) -> void:
	for vertex in indices:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(ring[vertex].x,height,ring[vertex].y))

func instance_parts(root: Node3D,parts: Array,transforms: Array[Transform3D]) -> void:
	for part in parts:
		var combined: Array[Transform3D]=[]
		for t in transforms:combined.append(t*part[1])
		batch(root,part[0],combined,quality_level>0,part[2])

# Match the centimetre precision of the map extract. Half-metre snapping
# could invent a junction between unrelated lanes or nearby road endpoints.
static func road_endpoint_key(point: Vector2, layer: int = 0) -> Vector3i:
	return Vector3i(roundi(point.x*100.0),roundi(point.y*100.0),layer)

# Approximate district envelopes for illustrative architecture. Tagged
# use and measured heights still take precedence over procedural defaults.
# Patterns use the wall vertex colour alpha channel as a material selector.
# This keeps the same wall batches and preserves the original footprint.
static func facade_pattern(building: Array, point: Vector2) -> int:
	var kind:=String(building[7]) if building.size()>7 else ""
	if kind in ["industrial","warehouse","garage","shed","factory"]:return 4
	if kind in ["retail","supermarket","marketplace"]:return 3
	if kind in ["school","college","university","hospital","civic","public","government"]:return 2
	var district:=district_profile(point)
	if district==2:return 1
	if district==1:
		var seed_value:=posmod(floori(point.x*3.0)+floori(point.y*7.0),13)
		return 3 if seed_value<4 and float(building[4])<14.0 else 1
	return 0

static func district_profile(point: Vector2) -> int:
	if point.distance_squared_to(Vector2(-2270,-814)) < 1150.0*1150.0:
		return 2
	if point.x < -4500.0 and point.y > 1000.0:
		return 1
	return 0

# Simple right-angle junctions can use a joined surface with trimmed arms.
# Keep the existing fallback for skewed, very short or mixed-width roads.
static func junction_boundary(point: Vector2, arms: Array, width: float) -> PackedVector2Array:
	if arms.size()<3 or arms.size()>4:return PackedVector2Array()
	var corners := PackedVector2Array()
	for i in range(arms.size()):
		var arm: Array=arms[i]
		var heading: Vector2=arm[0]
		var approach_width:=float(arm[2])
		if float(arm[1])<width*2.0 or approach_width<2.6 or approach_width>width+0.12:
			return PackedVector2Array()
		for j in range(i):
			var alignment:=heading.dot(arms[j][0])
			if alignment > 0.12 or (alignment < -0.12 and alignment > -0.99):
				return PackedVector2Array()
		var edge := point+heading*width*0.5
		var offset := Vector2(-heading.y,heading.x)*approach_width*0.5
		corners.append(edge+offset)
		corners.append(edge-offset)
	var outline:=Geometry2D.convex_hull(corners)
	if outline.size()>1 and outline[0]==outline[-1]:outline.remove_at(outline.size()-1)
	return outline

# Clip inferred kerbs and markings to the exposed parts of a reviewed fork.
static func fork_visible_spans(start: Vector2, end: Vector2, road: Array, branches: Array, clearance := 0.0) -> Array[Vector2]:
	var visible: Array[Vector2] = [Vector2(0,1)]
	var direction := Vector2(road[2]-road[0],road[3]-road[1]).normalized()*float(road[5])
	for other in branches:
		if other==road or other[5]==0 or other[14]!=road[14]:continue
		var branch_start := Vector2(other[0],other[1])
		var axis := Vector2(other[2],other[3])-branch_start
		var length := axis.length()
		if length<0.5:continue
		var heading := axis/length
		if direction.dot(heading*float(other[5]))<0.975:continue
		var normal := Vector2(-heading.y,heading.x)
		var offset := start-branch_start
		var delta := end-start
		var local_start := Vector2(offset.dot(heading),offset.dot(normal))
		var local_delta := Vector2(delta.dot(heading),delta.dot(normal))
		var minus := float(other[16]) if other.size()>17 else 0.0
		var plus := float(other[17]) if other.size()>17 else 0.0
		var half := float(other[4])*0.5-0.12+clearance
		var lower := Vector2(-clearance,-half+minus)
		var upper := Vector2(length+clearance,half-plus)
		if lower.y>=upper.y:continue
		var hidden := Vector2(0,1)
		for i in range(2):
			if is_zero_approx(local_delta[i]):
				if local_start[i]<lower[i] or local_start[i]>upper[i]:
					hidden=Vector2.ZERO
					break
				continue
			var enter := (lower[i]-local_start[i])/local_delta[i]
			var leave := (upper[i]-local_start[i])/local_delta[i]
			hidden.x=maxf(hidden.x,minf(enter,leave))
			hidden.y=minf(hidden.y,maxf(enter,leave))
		if hidden.x>=hidden.y:continue
		var remaining: Array[Vector2]=[]
		for span in visible:
			if span.y<=hidden.x or span.x>=hidden.y:
				remaining.append(span)
				continue
			if span.x<hidden.x:remaining.append(Vector2(span.x,hidden.x))
			if span.y>hidden.y:remaining.append(Vector2(hidden.y,span.y))
		visible=remaining
		if visible.is_empty():break
	return visible

static func fork_strip_spans(center: Vector3, direction: Vector3, length: float, road: Array, branches: Array, clearance: float) -> Array[Vector2]:
	var point := Vector2(center.x,center.z)
	var offset := Vector2(direction.x,direction.z)*length*0.5
	return fork_visible_spans(point-offset,point+offset,road,branches,clearance)

func create_chunk(data: Dictionary,origin: Vector3,tile_key: String="") -> Node3D:
	var root:=Node3D.new()
	add_child(root)
	var roads: Array[Transform3D]=[]
	var concrete_roads: Array[Transform3D]=[]
	var earth_roads: Array[Transform3D]=[]
	var lines: Array[Transform3D]=[]
	var walks: Array[Transform3D]=[]
	var trees: Array[Transform3D]=[]
	var trunks: Array[Transform3D]=[]
	var scanned_trees: Array[Transform3D]=[]
	var balcony_modules: Array[Transform3D]=[]
	var cage_modules: Array[Transform3D]=[]
	var service_modules: Array[Transform3D]=[]
	var shrubs: Array[Transform3D]=[]
	var verges: Array[Transform3D]=[]
	var vegetation_bins: Dictionary={}
	var tufts: Array[Transform3D]=[]
	var tanks: Array[Transform3D]=[]
	var tank_lids: Array[Transform3D]=[]
	var roof_units: Array[Transform3D]=[]
	var furniture: Array[Transform3D]=[]
	var utility_boxes: Array[Transform3D]=[]
	var fence_posts: Array[Transform3D]=[]
	var fence_rails: Array[Transform3D]=[]
	var lamps: Array[Transform3D]=[]
	var shops: Array[Transform3D]=[]
	var shutter_bays: Array[Transform3D]=[]
	var shutter_slats: Array[Transform3D]=[]
	var shop_boards: Array[Transform3D]=[]
	var entrance_steps: Array[Transform3D]=[]
	var carts: Array[Transform3D]=[]
	var windows: Array[Transform3D]=[]
	var window_frames: Array[Transform3D]=[]
	var doors: Array[Transform3D]=[]
	var balcony_rails: Array[Transform3D]=[]
	var parapets: Array[Transform3D]=[]
	var joins: Array[Transform3D]=[]
	var concrete_joins: Array[Transform3D]=[]
	var earth_joins: Array[Transform3D]=[]
	var road_endpoints: Dictionary={}
	var junction_trims: Dictionary={}
	var joined_surfaces: Array[SurfaceTool] = []
	for surface_index in range(3):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		joined_surfaces.append(surface)
	var joined_counts := [0,0,0]
	var streetlight_positions: Array[Vector3]=[]
	var warm_windows: Array[Transform3D]=[]
	var awnings: Array[Transform3D]=[]
	var conditioners: Array[Transform3D]=[]
	var named_roads: Dictionary={}
	var local_named_buildings:=0
	var curb_breaks: Array[Transform3D]=[]
	var frames: Array[Transform3D]=[]
	var trims: Array[Transform3D]=[]
	var masses: Array[Transform3D]=[]
	var wall_groups: Array[SurfaceTool]=[]
	var wall_counts: Array[int]=[0,0,0,0,0,0,0]
	for i in range(facade_colors.size()):
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		wall_groups.append(surface)
	var business_crowns := 0
	var terraces_before:=terrace_count
	var roofs:=SurfaceTool.new()
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var collision:=PackedVector3Array()
	land_surfaces(root,data)
	if tile_key=="-7,-2":build_parking_outline(root,data.get("land",[]))
	var cropped_nodes: Dictionary={}
	for road in data["r"]:
		if road.size()<=17:continue
		for point in [Vector2(road[0],road[1]),Vector2(road[2],road[3])]:
			cropped_nodes[road_endpoint_key(point,int(road[14]))]=PackedVector2Array()
	for r in data["r"]:
		if atlas.grades.has_grade(r):continue
		var start := Vector2(float(r[0]),float(r[1]))
		var end := Vector2(float(r[2]),float(r[3]))
		for p in [start,end]:
			var key:=road_endpoint_key(p,int(r[14]) if r.size()>14 else 0)
			var e: Array=road_endpoints.get(key,[0,0.0,p,0,[]])
			var heading:=(end-start).normalized()
			e[4].append([heading if p==start else -heading,start.distance_to(end),float(r[4])])
			if cropped_nodes.has(key):
				var lateral:=Vector2(-heading.y,heading.x)
				var minus:=float(r[16]) if r.size()>17 else 0.0
				var plus:=float(r[17]) if r.size()>17 else 0.0
				var edges: PackedVector2Array=cropped_nodes[key]
				edges.append(p-lateral*(float(r[4])*0.5-minus))
				edges.append(p+lateral*(float(r[4])*0.5-plus))
				cropped_nodes[key]=edges
			e[0]=int(e[0])+1
			if float(r[4])>=float(e[1]):
				e[1]=float(r[4])
				e[3]=road_surface_class(String(r[9]) if r.size()>9 else "")
			road_endpoints[key]=e
	for key in road_endpoints:
		var e: Array = road_endpoints[key]
		if int(e[0])<2:continue
		if int(e[0])==2 and e[4][0][0].dot(e[4][1][0]) < -0.9999 and not cropped_nodes.has(key):continue
		var p: Vector2=e[2]
		var width:=float(e[1])
		var asymmetric:=cropped_nodes.has(key)
		var outline:=junction_boundary(p,e[4],width) if key.z==0 and not asymmetric else PackedVector2Array()
		if asymmetric:
			outline=Geometry2D.convex_hull(cropped_nodes[key])
			if outline.size()>1 and outline[0]==outline[-1]:outline.remove_at(outline.size()-1)
		var triangles:=Geometry2D.triangulate_polygon(outline) if outline.size()>=3 else PackedInt32Array()
		if not triangles.is_empty():
			if not asymmetric:junction_trims[key]=width*0.5
			var kind:=int(e[3])
			var surface:=joined_surfaces[kind]
			for i in range(0,triangles.size(),3):
				for index in [triangles[i],triangles[i+1],triangles[i+2]]:
					var vertex:=outline[index]
					surface.set_normal(Vector3.UP)
					surface.set_uv(vertex/7.0)
					surface.add_vertex(Vector3(vertex.x,0.030,vertex.y))
			joined_counts[kind]+=1
			continue

		if asymmetric:continue
		var patch:=Transform3D(Basis.from_scale(Vector3(width,0.060,width)),Vector3(p.x,0.005,p.y))
		match int(e[3]):
			1:concrete_joins.append(patch)
			2:earth_joins.append(patch)
			_:joins.append(patch)
	road_join_count+=joins.size()+concrete_joins.size()+earth_joins.size()
	var junction_materials := [road_mesh.material,concrete_road_mesh.material,earth_road_mesh.material]
	for i in range(3):
		if joined_counts[i]>0:
			commit_surface(root,joined_surfaces[i],junction_materials[i])
			road_join_count+=joined_counts[i]
	var has_geometry:=false
	var office_entries: Array[Transform3D]=[]
	var colony_entries: Array[Transform3D]=[]
	var sector_four: Array[Transform3D]=[]
	var sector_seven: Array[Transform3D]=[]
	var new_colony: Array[Transform3D]=[]
	var featured_fronts: Array=[sector_four,sector_seven,new_colony]
	var colony_lattices: Array[Transform3D]=[]
	var office_entry_count:=0
	var courtyard_props: Array[Vector2]=[]
	var flyover_piers: Array[Transform3D]=[]
	var tunnel_walls: Array[Transform3D]=[]
	var tunnel_surface:=SurfaceTool.new()
	tunnel_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_tunnel_surface:=false
	var tunnel_lamps: Array[Transform3D]=[]
	var tunnel_markers: Array[Transform3D]=[]
	var nelson_branches: Array=[]
	for road in data["r"]:
		if road[7]=="Nelson Mandela Marg" and int(road[14])==0 and int(road[5])!=0:
			nelson_branches.append(road)
	for r in data["r"]:
		var a:=Vector3(float(r[0]),0,float(r[1]))
		var b:=Vector3(float(r[2]),0,float(r[3]))
		var direction:=(b-a).normalized()
		var length:=a.distance_to(b)
		if length<0.2:continue
		var yaw:=atan2(direction.x,direction.z)
		var width:=float(r[4])
		var layer:=int(r[14]) if r.size()>14 else 0
		var road_type:=String(r[6]) if r.size()>6 else ""
		var road_name:=String(r[7]) if r.size()>7 else ""
		var lanes:=clampi(int(r[8]),1,8) if r.size()>8 else 2
		var center:=(a+b)*0.5
		var basis:=Basis(Vector3.UP,yaw)
		var road_tag:=String(r[9]) if r.size()>9 else ""
		var surface_class:=road_surface_class(road_tag)
		if atlas.grades.has_grade(r):
			var low:=Vector2(a.x,a.z)
			var high:=Vector2(b.x,b.z)
			a.y=float(atlas.grades.heights[low])
			b.y=float(atlas.grades.heights[high])
			var sloped:=Basis.looking_at(b-a,Vector3.UP,true)
			var span:=a.distance_to(b)
			var midpoint:=(a+b)*0.5
			var tunnel: Array=atlas.grades.tunnel_segments.get(low,[])
			if not tunnel.is_empty() and road_name==atlas.grades.UNDERPASS:
				var edge_a: Vector2=atlas.grades.tunnel_edges[low]
				var edge_b: Vector2=atlas.grades.tunnel_edges[high]
				var left:=Vector3(edge_a.x,0.0,edge_a.y)
				var right:=Vector3(edge_b.x,0.0,edge_b.y)
				var lift:=Vector3.UP*0.03
				add_quad(tunnel_surface,a-left+lift,a+left+lift,b+right+lift,b-right+lift,sloped.y)
				has_tunnel_surface=true
				var covered: bool=tunnel[5]
				var wall_height:=5.7 if covered else 6.4
				for side in [-1.0,1.0]:
					var wall_offset:=basis.x*float(side)*(width*0.5+0.15)
					var wall_basis:=basis if covered else sloped
					var wall:=Transform3D(wall_basis*Basis.from_scale(Vector3(0.30,wall_height,span+0.30)),
						midpoint+wall_offset+Vector3.UP*(wall_height*0.5-0.25))
					if not covered:
						# Level coping caps the exposed retaining face at grade.
						var wall_center_y:=-0.13+minf(a.y,b.y)*0.5
						var open_height:=maxf(0.35,-minf(a.y,b.y)+0.55)
						wall=Transform3D(basis*Basis.from_scale(Vector3(0.30,open_height,length+0.30)),
							Vector3(midpoint.x,wall_center_y+0.15,midpoint.z)+wall_offset)
					trims.append(wall)
					tunnel_walls.append(wall)
					var count:=maxi(1,int(length/8.0))
					for index in range(count):
						var marker:=a.lerp(b,(float(index)+0.50)/float(count))
						marker+=basis.x*float(side)*(width*0.5-0.026)+Vector3.UP*0.66
						if covered or marker.y<0.16:
							tunnel_markers.append(Transform3D(basis*Basis.from_scale(Vector3(0.05,0.17,0.80)),marker))
				if covered:
					var ceiling:=Transform3D(basis*Basis.from_scale(Vector3(width+0.6,0.22,length+0.50)),
						Vector3(midpoint.x,-0.25,midpoint.z))
					trims.append(ceiling)
					tunnel_walls.append(ceiling)
					for lamp in range(maxi(1,roundi(length/14.0))):
						var light_pos:=a.lerp(b,(float(lamp)+0.5)/maxi(1,roundi(length/14.0)))
						tunnel_lamps.append(Transform3D(basis*Basis.from_scale(Vector3(0.65,0.08,2.4)),
							Vector3(light_pos.x,-0.41,light_pos.z)))
			if midpoint.y>2.0 and span>22.0 and atlas.clear_street_point(Vector2(midpoint.x,midpoint.z),1.6,road_name):
				var size:=Vector3(1.2,midpoint.y-0.22,1.2)
				var pier:=Transform3D(Basis.from_scale(size),Vector3(midpoint.x,size.y*0.5,midpoint.z))
				flyover_piers.append(pier)
				trims.append(pier)

			if tunnel.is_empty():
				roads.append(Transform3D(sloped*Basis.from_scale(Vector3(width,0.30,span+0.08)),midpoint-Vector3.UP*0.12))
			for side in ([] if not tunnel.is_empty() else [-1.0,1.0]):
				var shoulder: Vector3=sloped.x*float(side)*(width*0.5-0.12)
				trims.append(Transform3D(sloped*Basis.from_scale(Vector3(0.24,0.7,span+0.08)),midpoint+shoulder+Vector3.UP*0.35))
			for lane in range(1,lanes):
				var lane_offset:=width*float(lane)/float(lanes)-width*0.5
				var marks:=maxi(1,int(span/8.0))
				for n in range(marks):
					var p:=a.lerp(b,(float(n)+0.5)/float(marks))
					lines.append(Transform3D(sloped*Basis.from_scale(Vector3(0.12,0.008,3.0)),p+sloped.x*lane_offset+Vector3.UP*0.04))
			continue

		if road_tag!="":source_surface_count+=1
		var trim_a:=float(junction_trims.get(road_endpoint_key(Vector2(a.x,a.z),layer),0.0))
		var trim_b:=float(junction_trims.get(road_endpoint_key(Vector2(b.x,b.z),layer),0.0))
		var minus:=float(r[16]) if r.size()>17 else 0.0
		var plus:=float(r[17]) if r.size()>17 else 0.0
		var side_dir:=Vector3(-direction.z,0,direction.x)
		var paved_width:=width-minus-plus
		var paved_offset:=(minus-plus)*0.5
		var road_center:=center+direction*((trim_a-trim_b)*0.5)+side_dir*paved_offset
		var road_transform:=Transform3D(basis*Basis.from_scale(Vector3(paved_width,0.06,length-trim_a-trim_b)),road_center)
		match surface_class:
			1:concrete_roads.append(road_transform)
			2:earth_roads.append(road_transform)
			_:roads.append(road_transform)
		var sidewalk:=int(r[10]) if r.size()>10 else -1
		var reviewed_fork:=road_name=="Nelson Mandela Marg" and layer==0 and int(r[5])!=0 and Vector2(center.x,center.z).distance_squared_to(Vector2(4070,-5650))<175.0*175.0
		if sidewalk>=0:source_sidewalk_count+=1
		if width>=5.0 and not road_type.contains("motorway") and not road_type.contains("link"):
			for side in [-1.0,1.0]:
				var sign_side:=float(side)
				var bit:=1 if sign_side<0.0 else 2
				var inward:=minus if sign_side<0.0 else plus
				if sidewalk>=0 and (sidewalk & bit)==0:continue
				if sidewalk<0 and inward>0.0:continue
				var curb_offset:=width*0.5-inward
				var cut_a:=minf(width*0.6,length*0.22) if int(road_endpoints[road_endpoint_key(Vector2(a.x,a.z),layer)][0])>=3 else 0.0
				var cut_b:=minf(width*0.6,length*0.22) if int(road_endpoints[road_endpoint_key(Vector2(b.x,b.z),layer)][0])>=3 else 0.0
				var walk_length:=maxf(0.2,length-cut_a-cut_b)
				var p:=center+direction*(cut_a-cut_b)*0.5+side_dir*sign_side*(curb_offset+0.8)+Vector3(0,0.07,0)
				var kerb:=p-side_dir*sign_side*0.74+Vector3(0,0.065,0)
				var spans: Array[Vector2]=[Vector2(0,1)]
				if reviewed_fork and sidewalk<0:
					spans=fork_strip_spans(kerb,direction,walk_length,r,nelson_branches,0.85)
				for span in spans:
					var exposed:=(span.y-span.x)*walk_length
					if exposed<0.25 and reviewed_fork and sidewalk<0:continue
					var shift:=direction*((span.x+span.y-1.0)*walk_length*0.5)
					walks.append(Transform3D(basis*Basis.from_scale(Vector3(1.6,0.14,exposed)),p+shift))
					trims.append(Transform3D(basis*Basis.from_scale(Vector3(0.16,0.12,exposed)),kerb+shift))
				if spans.is_empty():continue
				if length>8.0 and center.distance_to(origin)<350.0:
					var tree_pos:=center+side_dir*sign_side*(curb_offset+2.7)
					var point:=Vector2(tree_pos.x,tree_pos.z)
					var bin:=Vector2i(floori(point.x/11.0),floori(point.y/11.0))
					var clear:=not vegetation_bins.has(bin) and atlas.clear_street_point(point,0.8)
					if clear:
						vegetation_bins[bin]=true
						verges.append(Transform3D(basis*Basis.from_scale(Vector3(1.2,0.08,3.0)),tree_pos+Vector3(0,0.01,0)))
						for n in range(3):
							var shrub:=tree_pos+direction*(float(n)-1.0)*0.9+Vector3(0,0.36,0)
							if atlas.clear_street_point(Vector2(shrub.x,shrub.z),0.45):
								shrubs.append(Transform3D(Basis.from_scale(Vector3(0.9,0.72,0.9)),shrub))
						vegetation_count+=1
						if tree_pos.distance_to(origin)<180.0:
							for blade in range(9):
								var off:=Vector3(sin(float(blade)*2.4)*0.55,0,cos(float(blade)*2.4)*1.3)
								var q:=tree_pos+off
								var factor:=0.65+float(posmod(int(q.x+q.z)+blade,6))*0.09
								tufts.append(Transform3D(Basis(Vector3.UP,float(blade)*1.7)*Basis.from_scale(Vector3.ONE*factor),q+Vector3(0,0.06,0)))
					var s:=0.8+float(posmod(int(tree_pos.x+tree_pos.z),5))*0.1
					if clear and not tree_parts.is_empty() and scanned_trees.size()<tree_budget(false) and tree_pos.distance_to(origin)<[100.0,190.0,350.0][quality_level]:
						scanned_trees.append(Transform3D(Basis(Vector3.UP,float(posmod(int(center.x),17)))*Basis.from_scale(Vector3.ONE*s),tree_pos))
					elif clear and tree_parts.is_empty():
						trunks.append(Transform3D(Basis.from_scale(Vector3(0.24,3.0,0.24)*s),tree_pos+Vector3(0,1.5*s,0)))
						for j in range(7):
							var angle:=TAU*float(j)/7.0
							var off:=Vector3(cos(angle)*1.15,2.9+float(j%3)*0.36,sin(angle)*1.15)*s
							trees.append(Transform3D(Basis.from_scale(Vector3(2.4,2.1,2.4)*s),tree_pos+off))
				if length>16.0 and center.distance_to(origin)<170.0 and posmod(int(center.x*3+center.z),19)==0:
					var fp:=center+side_dir*sign_side*(curb_offset+2.2)
					if atlas.clear_street_point(Vector2(fp.x,fp.z),0.7):
						utility_boxes.append(Transform3D(basis*Basis.from_scale(Vector3(0.75,1.10,0.46)),fp+Vector3(0,0.55,0)))
						furniture.append(Transform3D(basis*Basis.from_scale(Vector3(0.95,0.12,0.66)),fp+Vector3(0,0.06,0)))
						street_furniture_count+=1
				if length>18.0 and width>=8.0 and center.distance_to(origin)<140.0 and carts.size()<4 and posmod(int(center.x+center.z),23)==0:
					var cp:=center+side_dir*sign_side*(curb_offset+2.1)
					if atlas.clear_street_point(Vector2(cp.x,cp.z),0.75):carts.append(Transform3D(Basis(Vector3.UP,yaw),cp))
				if width>=8.0 and length>18.0 and posmod(int(center.x+center.z),11)==0:
					var lp:=center+side_dir*sign_side*(width*0.5+1.35)
					streetlight_positions.append(lp+Vector3(0,5.8,0))
					if not lamp_parts.is_empty() and lamps.size()<10 and lp.distance_to(origin)<200.0:
						lamps.append(Transform3D(Basis(Vector3.UP,yaw),lp))
					else:
						frames.append(Transform3D(Basis.from_scale(Vector3(0.12,6.2,0.12)),lp+Vector3(0,3.1,0)))
						frames.append(Transform3D(basis*Basis.from_scale(Vector3(1.5,0.13,0.22)),lp+Vector3(0,6.1,0)))
		if width>=8.0 and surface_class!=2:
			# Keep lane paint outside the intersection throat. The same endpoint
			# records drive pavement cutbacks and exclude other road levels.
			var a_join: Array=road_endpoints[road_endpoint_key(Vector2(a.x,a.z),layer)]
			var b_join: Array=road_endpoints[road_endpoint_key(Vector2(b.x,b.z),layer)]
			var paint_start:=minf(float(a_join[1])*0.55,length) if int(a_join[0])>=3 else 0.0
			var paint_end:=length-minf(float(b_join[1])*0.55,length) if int(b_join[0])>=3 else length
			var paint_length:=paint_end-paint_start
			if paint_length>=2.0:
				var count:=maxi(1,int(paint_length/8.0))
				for i in range(count):
					var distance:=lerpf(paint_start,paint_end,(float(i)+0.5)/float(count))
					var p:=a+direction*distance
					for lane in range(1,lanes):
						var lane_offset:=paved_offset+paved_width*float(lane)/float(lanes)-paved_width*0.5
						lines.append(Transform3D(basis*Basis.from_scale(Vector3(0.12,0.008,minf(3.0,paint_length*0.5))),p+side_dir*lane_offset+Vector3(0,0.036,0)))
				var paint_center:=a+direction*((paint_start+paint_end)*0.5)
				for side in [-1.0,1.0]:
					var edge:=paint_center+side_dir*(paved_offset+float(side)*(paved_width*0.5-0.35))
					var spans: Array[Vector2]=[Vector2(0,1)]
					if reviewed_fork:
						spans=fork_strip_spans(edge,direction,paint_length,r,nelson_branches,0.12)
					for span in spans:
						var exposed:=(span.y-span.x)*paint_length
						if exposed<0.25:continue
						var shift:=direction*((span.x+span.y-1.0)*paint_length*0.5)
						lines.append(Transform3D(basis*Basis.from_scale(Vector3(0.10,0.008,exposed)),edge+shift+Vector3(0,0.037,0)))
		if road_name!="" and not named_roads.has(road_name) and named_roads.size()<8 and length>12.0 and center.distance_to(origin)<200.0:
			named_roads[road_name]=true
			var sign_pos:=center+side_dir*(width*0.5+1.5)
			make_road_sign(root,road_name,sign_pos,yaw)
	if has_tunnel_surface:commit_surface(root,tunnel_surface,road_mesh.material)
	batch(root,tunnel_lamp_mesh,tunnel_lamps,false)
	batch(root,tunnel_lamp_mesh,tunnel_markers,false)
	var obstacles:=StaticBody3D.new()
	obstacles.collision_layer=1
	obstacles.collision_mask=0
	root.add_child(obstacles)
	for pier in flyover_piers+tunnel_walls:
		var body_shape:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=pier.basis.get_scale()
		body_shape.shape=box
		body_shape.position=pier.origin
		body_shape.basis=pier.basis.orthonormalized()
		obstacles.add_child(body_shape)

	var frontage_roads:=index_frontage_roads(data["r"]) if not data["b"].is_empty() else {}
	for b in data["b"]:
		var size:=Vector3(float(b[2]),float(b[4]),float(b[3]))
		var district_point:=Vector2(float(b[0]),float(b[1]))
		var building_kind:=String(b[7]) if b.size()>7 else "yes"
		var material_tag:=String(b[8]) if b.size()>8 else ""
		var seed_value:=posmod(floori(district_point.x*7.0)+floori(district_point.y*13.0),101)
		var district:=district_profile(district_point)
		var featured:=Featured.area(district_point)
		var office:=building_kind in ["office","commercial","hotel"]
		var measured: bool=b.size()>9 and bool(b[9])
		var inferred_office:=district==2 and building_kind=="yes" and minf(size.x,size.z)>22.0 and float(size.x*size.z)>660.0 and seed_value%4!=0
		if not measured and district==2 and (office or inferred_office) and minf(size.x,size.z)>12.0:
			size.y=maxf(size.y,24.0+float(seed_value%15)*3.0)
		elif not measured and district>0 and building_kind=="apartments" and minf(size.x,size.z)>11.0:
			size.y=maxf(size.y,15.0+float(seed_value%9)*3.0)
		var p:=Vector3(district_point.x,size.y*0.5,district_point.y)
		var angle:=float(b[5]) if b.size()>5 else 0.0
		var basis:=Basis(Vector3.UP,angle)
		var group: int=seed_value%4 if district>0 else [0,1,2,2,3][seed_value%5]
		if material_tag.contains("brick"):group=2
		elif material_tag.contains("glass") or ((office or inferred_office) and size.y>=15.0):group=4
		elif building_kind in ["retail","supermarket","commercial"]:group=5
		elif building_kind in ["warehouse","industrial","garage","shed","roof","kiosk"]:group=6
		if material_tag.is_empty() and building_kind in ["yes","house","residential"]:
			if featured==1:group=[0,1,3][seed_value%3]
			elif featured==2:group=5 if seed_value%6==0 and minf(size.x,size.z)>7.0 else [1,2,3][seed_value%3]
			elif featured==3:group=5 if seed_value%5==0 and minf(size.x,size.z)>6.0 else [2,2,0][seed_value%3]
		if featured==0 and building_kind=="train_station" and district_point.distance_squared_to(Vector2(-2518.7,-898.39))<45.0*45.0:
			group=6
		var cyber_tower:=featured==0 and group==4 and size.y>=23.0
		var terrace:=quality_level>0 and not measured and group<=4 and size.y>=6.0 and minf(size.x,size.z)>=7.0 and (group==4 or seed_value%2==0) and terrace_count-terraces_before<28
		var valid_footprint:=footprint(wall_groups[group],roofs,b,p,size.y,collision,terrace,cyber_tower)
		if valid_footprint:
			if quality_level>0 and group==4 and p.distance_to(origin)<190.0 and office_entry_count<8:
				var entry:=streetfront_transform(b,p,frontage_roads)
				if not entry.is_empty():
					var placement: Transform3D=entry["transform"]
					office_entry_count+=1
					if district>0:
						office_entries.append(placement)
					else:
						var front:=placement.basis.orthonormalized()
						var base:=placement.origin
						frames.append(Transform3D(front*Basis.from_scale(Vector3(4.7,0.21,1.6)),
							base+front.z*0.55+Vector3.UP*3.05))
						windows.append(Transform3D(front*Basis.from_scale(Vector3(3.8,2.35,0.09)),
							base+Vector3.UP*1.31))
						entrance_steps.append(Transform3D(front*Basis.from_scale(Vector3(4.7,0.14,1.05)),
							base+front.z*0.52+Vector3.UP*0.07))
			if quality_level>0 and district==0 and group<4 and size.y>=3.0 and seed_value%5==0 and colony_entries.size()<[0,10,18][quality_level] and p.distance_to(origin)<[0.0,110.0,165.0][quality_level] and building_kind in ["yes","house","residential","apartments"]:
				var entry:=streetfront_transform(b,p,frontage_roads)
				if not entry.is_empty():colony_entries.append(entry["transform"])
			if district==2 and group==4 and not measured and not terrace and quality_level>0 and business_crowns<8 and p.distance_to(origin)<300.0 and not has_pitched_roof(b,p):
				var crown_size:=Vector2(size.x*0.39,size.z*0.39)
				var ring:=PackedVector2Array()
				for vertex in b[6]:ring.append(Vector2(float(vertex[0]),float(vertex[1])))
				var inside:=true
				for corner in [Vector3(-1,0,-1),Vector3(-1,0,1),Vector3(1,0,1),Vector3(1,0,-1)]:
					var q: Vector3=basis*Vector3(corner.x*crown_size.x*0.5,0,corner.z*crown_size.y*0.5)
					if not Geometry2D.is_point_in_polygon(Vector2(q.x,q.z),ring):inside=false
				if inside:
					var crown_height:=2.5+float(seed_value%4)
					windows.append(Transform3D(basis*Basis.from_scale(Vector3(crown_size.x,crown_height,crown_size.y)),Vector3(p.x,size.y+crown_height*0.5,p.z)))
					business_crowns+=1
			if not terrace and not has_pitched_roof(b,p) and p.distance_to(origin)<[120.0,240.0,340.0][quality_level] and size.y>=3.0 and size.x>4.5 and size.z>4.5 and group<4:
				roof_details(b,p,size,tanks,tank_lids,roof_units)
			has_geometry=true
			wall_counts[group]+=1
			facade_style_counts[group]+=1
		else:
			masses.append(Transform3D(basis*Basis.from_scale(size),p))
		var has_featured_front:=false
		if featured>0 and quality_level>0 and valid_footprint and seed_value%3!=1 and p.distance_to(origin)<[0.0,140.0,205.0][quality_level]:
			var frontages: Array[Transform3D]=featured_fronts[featured-1]
			var residential:=building_kind in ["yes","house","residential","apartments"]
			if frontages.size()<[0,10,18][quality_level] and ((featured==1 and residential) or (featured>1 and (group==5 or residential and seed_value%4==0))):
				var placement:=streetfront_transform(b,p,frontage_roads)
				if not placement.is_empty():
					var front: Transform3D=placement["transform"]
					frontages.append(front)
					has_featured_front=true
					if featured==3 and size.y>=5.2 and colony_lattices.size()<8:
						var outward:=front.basis.z.normalized()
						colony_lattices.append(Transform3D(front.basis,front.origin+outward*0.30+Vector3.UP*3.05))
		if has_featured_front and featured>=2 and not cart_parts.is_empty() and courtyard_props.size()<4:
			var frontage: Transform3D=featured_fronts[featured-1][-1]
			var frontage_basis:=frontage.basis.orthonormalized()
			var cart_origin:=frontage.origin+frontage_basis*Vector3(2.4,0,1.75)
			var cart_point:=Vector2(cart_origin.x,cart_origin.z)
			if atlas.clear_street_point(cart_point,2.65):
				carts.append(Transform3D(frontage_basis,cart_origin))
				courtyard_props.append(cart_point)
		# Detail follows the actual footprint edges, not its bounding box.
		var added_modules:=0
		if quality_level>0 and valid_footprint and not terrace and not has_pitched_roof(b,p) and group<4 and size.y>=5.6 and p.distance_to(origin)<[0.0,85.0,145.0][quality_level] and balcony_modules.size()+cage_modules.size()+service_modules.size()<[0,20,42][quality_level]:
			added_modules=attach_facade_modules(b,p,size,frontage_roads,balcony_modules,cage_modules,service_modules)
			module_count+=added_modules
		if group<4 and not terrace and not has_pitched_roof(b,p) and p.distance_to(origin)<[42.0,75.0,165.0][quality_level] and facade_count<[1000,3500,18000][quality_level] and added_modules==0:
			facade_count+=facade_detail(b,p,size,windows,warm_windows,window_frames,doors,balcony_rails,parapets,trims,conditioners,awnings)
		if not has_featured_front and quality_level>0 and valid_footprint and p.distance_to(origin)<[0.0,95.0,165.0][quality_level] and posmod(int(p.x*3+p.z),2)==0 and shutter_bays.size()<[0,16,32][quality_level] and (group==5 or building_kind=="yes" and posmod(int(p.x*3+p.z),11)==0):
			var front:=streetfront_transform(b,p,frontage_roads)
			if not front.is_empty():
				var placement: Transform3D=front["transform"]
				if append_shop_bay(placement,shutter_bays,shutter_slats,shop_boards,entrance_steps):
					frontage_count+=1
		if not has_featured_front and p.distance_to(origin)<180.0 and not shop_parts.is_empty() and shops.size()<18 and (group==5 or building_kind=="yes" and posmod(int(p.x*3+p.z),9)==0) and not (quality_level>0 and posmod(int(p.x*3+p.z),2)==0):
			var frontage:=streetfront_transform(b,p,frontage_roads)
			if not frontage.is_empty():
				shops.append(frontage["transform"])
				commercial_fronts+=1
		# Preserve collision for nearby structures; oriented bounding boxes approximate irregular footprints.
		if b.size()>10 and String(b[10])!="" and local_named_buildings<3 and p.distance_to(origin)<115.0:
			var front:=streetfront_transform(b,p,frontage_roads)
			if not front.is_empty():
				var placement: Transform3D=front["transform"]
				make_building_sign(root,String(b[10]),placement)
				local_named_buildings+=1
				named_building_count+=1
		if not valid_footprint:
			var shape:=BoxShape3D.new()
			shape.size=size
			var collider:=CollisionShape3D.new()
			collider.shape=shape
			collider.position=p
			collider.rotation.y=angle
			obstacles.add_child(collider)
	if collision.size()>=3:
		var shape:=ConcavePolygonShape3D.new()
		shape.backface_collision=true
		shape.set_faces(collision)
		var collider:=CollisionShape3D.new()
		collider.shape=shape
		obstacles.add_child(collider)
		collision_face_count+=int(collision.size()/3.0)
	root.set_meta("facades",windows.size()+warm_windows.size())
	if has_geometry:
		for i in range(facade_colors.size()):
			if wall_counts[i]>0:commit_surface(root,wall_groups[i],facade_colors[i])
		commit_surface(root,roofs,roof_mesh.material)
		rendered_buildings+=data["b"].size()
	roads.append_array(joins)
	concrete_roads.append_array(concrete_joins)
	earth_roads.append_array(earth_joins)
	batch(root,road_mesh,roads,false)
	batch(root,concrete_road_mesh,concrete_roads,false)
	batch(root,earth_road_mesh,earth_roads,false)
	batch(root,line_mesh,lines,false)
	batch(root,wall_mesh,masses,true)
	batch(root,sidewalk_mesh,walks,false)
	batch(root,glass_mesh,windows,false)
	batch(root,ledge_mesh,window_frames,true)
	batch(root,door_mesh,doors,false)
	batch(root,railing_mesh,balcony_rails,true)
	batch(root,ledge_mesh,parapets,true)
	batch(root,warm_window_mesh,warm_windows,false)
	batch(root,awning_mesh,awnings,true)
	batch(root,ac_mesh,conditioners,true)
	batch(root,trim_mesh,trims,true)
	batch(root,metal_mesh,frames,true)
	for t in data.get("trees",[]):
		var tp:=Vector3(float(t[0]),0,float(t[1]))
		if not tree_parts.is_empty() and scanned_trees.size()<tree_budget(true):
			scanned_trees.append(Transform3D(Basis(Vector3.UP,float(posmod(int(tp.x),19))),tp))
	for entry in office_entries:
		if courtyard_props.size()>=6:break
		var origin_2d:=Vector2(entry.origin.x,entry.origin.z)
		if Featured.area(origin_2d)!=0:continue
		var axes:=entry.basis.orthonormalized()
		for side in [-1.0,1.0]:
			var planter:=entry.origin+axes*Vector3(float(side)*2.85,0,1.8)
			var point:=Vector2(planter.x,planter.z)
			if not atlas.clear_street_point(point,2.30):continue
			verges.append(Transform3D(axes*Basis.from_scale(Vector3(1.05,0.18,1.9)),planter+Vector3.UP*0.09))
			shrubs.append(Transform3D(Basis.from_scale(Vector3(0.76,0.68,1.34)),planter+Vector3.UP*0.42))
			courtyard_props.append(point)
	root.set_meta("featured_courtyard_props",courtyard_props.size())
	plant_mapped_parks(data,origin,scanned_trees,trees,trunks)
	instance_tree_lod(root,scanned_trees,origin)
	camera_vegetation(root,scanned_trees)
	batch(root,foliage_mesh,trees,false)
	batch(root,shrub_mesh,shrubs,false)
	batch(root,verge_mesh,verges,false)
	batch(root,grass_tuft_mesh,tufts,false)
	batch(root,tank_mesh,tanks,true)
	batch(root,tank_lid_mesh,tank_lids,true)
	batch(root,utility_mesh,roof_units,true)
	batch(root,utility_mesh,utility_boxes,true)
	batch(root,trim_mesh,furniture,true)
	batch(root,shutter_mesh,shutter_bays,false)
	batch(root,metal_mesh,shutter_slats,false)
	batch(root,shop_sign_mesh,shop_boards,false)
	batch(root,entrance_step_mesh,entrance_steps,false)
	batch(root,bark_mesh,trunks,false)
	instance_parts(root,lamp_parts,lamps)
	instance_parts(root,shop_parts,shops)
	instance_parts(root,cart_parts,carts)
	instance_parts(root,balcony_parts,balcony_modules)
	instance_parts(root,cage_parts,cage_modules)
	instance_parts(root,service_parts,service_modules)
	instance_parts(root,delhi_entry_parts,colony_entries)
	instance_parts(root,gurugram_entry_parts,office_entries)
	for i in range(featured_fronts.size()):
		instance_parts(root,featured_front_parts[i],featured_fronts[i])
	if not colony_lattices.is_empty() and not colony_lattice_parts.is_empty():
		var lattice_root:=Node3D.new()
		lattice_root.name="ColonyLattice"
		root.add_child(lattice_root)
		lattice_root.set_meta("placements",colony_lattices)
		for part in colony_lattice_parts:
			var entries: Array[Transform3D]=[]
			for placement in colony_lattices:entries.append(placement*part[1])
			batch(lattice_root,part[0],entries,false,part[2])
	root.set_meta("gurugram_fronts",Vector3i(sector_four.size(),sector_seven.size(),new_colony.size()))
	root.set_meta("district_entries",Vector2i(colony_entries.size(),office_entries.size()))
	build_transit(root,data,origin)
	build_street_details(root,data,origin)
	root.set_meta("streetlights",streetlight_positions)
	if not tunnel_lamps.is_empty():
		var positions:=PackedVector3Array()
		for fixture in tunnel_lamps:positions.append(fixture.origin)
		root.set_meta("tunnel_lights",positions)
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
	if not shadow or quality_level==0:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

func commit_surface(root: Node3D,st: SurfaceTool,material: Material) -> void:
	st.set_material(material)
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	root.add_child(node)

func land_surfaces(root: Node3D,data: Dictionary) -> void:
	# At most three terrain draw groups per tile, instead of a mesh for each park.
	var groups: Array[SurfaceTool]=[]
	var counts: Array[int]=[0,0,0]
	for i in range(3):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		groups.append(st)
	for area in data.get("land",[]):
		var ring:=PackedVector2Array()
		for p in area[1]:ring.append(Vector2(float(p[0]),float(p[1])))
		if ring.size()<3:continue
		if Geometry2D.is_polygon_clockwise(ring):ring.reverse()
		var idx:=Geometry2D.triangulate_polygon(ring)
		if idx.is_empty():continue
		var kind:=clampi(int(area[0]),0,2)
		for i in idx:
			groups[kind].set_normal(Vector3.UP)
			groups[kind].add_vertex(Vector3(ring[i].x,-0.035,ring[i].y))
		counts[kind]+=1
		rendered_land+=1
	var materials: Array[Material]=[grass_mesh.material,road_mesh.material,water_mesh.material]
	for i in range(3):
		if counts[i]==0:continue
		commit_surface(root,groups[i],materials[i])
		land_batches+=1

func build_parking_outline(root: Node3D,areas: Array) -> void:
	var basis:=Basis(Vector3.UP,Parking.YAW)
	var half:=Parking.SIZE*0.5
	var stripes: Array[Transform3D]=[]
	for area in areas:
		if int(area[0])!=1:continue
		var polygon:=PackedVector2Array()
		for vertex in area[1]:polygon.append(Vector2(vertex[0],vertex[1]))
		if not Geometry2D.is_point_in_polygon(Parking.BAY,polygon):continue
		for side in [-1.0,1.0]:
			var lateral: Vector3=basis*Vector3(side*half.x,0,0)
			var endpoint: Vector3=basis*Vector3(0,0,side*half.y)
			var center:=Vector3(Parking.BAY.x,0.029,Parking.BAY.y)
			stripes.append(Transform3D(basis*Basis.from_scale(Vector3(0.11,0.012,Parking.SIZE.y)),center+lateral))
			stripes.append(Transform3D(basis*Basis.from_scale(Vector3(Parking.SIZE.x,0.012,0.11)),center+endpoint))
		batch(root,line_mesh,stripes,false)
		root.set_meta("parking_practice",Parking.BAY)
		return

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
	for facade in facade_shaders:facade.set_shader_parameter("night_amount",1.0 if index==2 else (0.12 if index==1 else 0.0))
	if is_instance_valid(ground):refresh_night_lights(stream_player_pos)
	for mat in night_materials:mat.emission_energy_multiplier=1.25 if index==2 else (0.15 if index==1 else 0.0)

func set_quality(level: int,pos: Vector3) -> void:
	if quality_level==level:return
	quality_level=level
	for chunk in chunks.values():chunk.queue_free()
	chunks.clear()
	facade_count=0
	last_tile=Vector2i(99999,99999)
	update_around(pos,true)

func facade_detail(b: Array,p: Vector3,size: Vector3,windows: Array[Transform3D],warm: Array[Transform3D],frames: Array[Transform3D],doors: Array[Transform3D],rails: Array[Transform3D],parapets: Array[Transform3D],trims: Array[Transform3D],ac: Array[Transform3D],awnings: Array[Transform3D]) -> int:
	if b.size()<7 or b[6].size()<3:return 0
	var ring:=PackedVector2Array()
	for raw in b[6]:
		var v:=Vector2(float(raw[0])+p.x,float(raw[1])+p.z)
		if ring.is_empty() or v.distance_to(ring[ring.size()-1])>0.10:ring.append(v)
	if ring.size()>2 and ring[0].distance_to(ring[ring.size()-1])<0.1:ring.remove_at(ring.size()-1)
	if ring.size()<3:return 0
	if Geometry2D.is_polygon_clockwise(ring):ring.reverse()
	var count:=0
	var floors:=clampi(int(size.y/3.0),1,12)
	var storey:=size.y/float(floors)
	var variant:=posmod(int(p.x*3+p.z),6)
	for i in range(ring.size()):
		var a:=ring[i]
		var c:=ring[(i+1)%ring.size()]
		var length:=a.distance_to(c)
		if length<2.4:continue
		var tangent:=(c-a).normalized()
		var normal:=Vector3(tangent.y,0,-tangent.x)
		var axis:=Vector3(tangent.x,0,tangent.y)
		var basis:=Basis(axis,Vector3.UP,-normal)
		# A real-edge roof parapet and horizontal cornice.
		var mid:=(a+c)*0.5
		parapets.append(Transform3D(basis*Basis.from_scale(Vector3(length,0.42,0.20)),Vector3(mid.x,size.y+0.21,mid.y)))
		var cols:=clampi(int(length/2.75),1,14)
		var bay:=length/float(cols)
		for floor in range(floors):
			var y:=float(floor)*storey
			if floor>0:
				trims.append(Transform3D(basis*Basis.from_scale(Vector3(length,0.13,0.16)),Vector3(mid.x,y+0.07,mid.y)+normal*0.07))
			for col in range(cols):
				if count>=150:return count
				var point:=a+tangent*(float(col)+0.5)*bay
				var ww:=clampf(bay*0.56,0.75,1.8)
				var hh:=minf(1.48,storey*0.48)
				var is_door:=floor==0 and variant%2==0 and col==0 and i==0
				if is_door:
					var h:=minf(2.35,storey*0.86)
					doors.append(Transform3D(basis*Basis.from_scale(Vector3(minf(bay*0.73,1.65),h,0.10)),Vector3(point.x,h*0.5,point.y)+normal*0.065))
					awnings.append(Transform3D(basis*Basis.from_scale(Vector3(minf(bay,2.1),0.16,1.0)),Vector3(point.x,h+0.17,point.y)+normal*0.45))
					continue
				var center:=Vector3(point.x,y+storey*0.57,point.y)+normal*0.055
				var transform:=Transform3D(basis*Basis.from_scale(Vector3(ww,hh,0.055)),center)
				if posmod(col+floor+variant+i,5)==0:warm.append(transform)
				else:windows.append(transform)
				count+=1
				# Recess illusion: dark glass, separate sill, lintel, jambs and mullion.
				for side in [-1.0,1.0]:
					frames.append(Transform3D(basis*Basis.from_scale(Vector3(0.09,hh+0.18,0.11)),center+axis*float(side)*(ww*0.5+0.045)+normal*0.035))
					frames.append(Transform3D(basis*Basis.from_scale(Vector3(ww+0.17,0.095,0.12)),center+Vector3.UP*float(side)*(hh*0.5+0.045)+normal*0.035))
				frames.append(Transform3D(basis*Basis.from_scale(Vector3(0.055,hh,0.07)),center+normal*0.04))
				trims.append(Transform3D(basis*Basis.from_scale(Vector3(ww+0.22,0.11,0.30)),center-Vector3.UP*(hh*0.5+0.1)+normal*0.12))
				if floor>0 and variant in [1,4] and col%2==0:
					var balcony:=Vector3(point.x,y+0.11,point.y)+normal*0.53
					trims.append(Transform3D(basis*Basis.from_scale(Vector3(ww+0.6,0.18,1.05)),balcony))
					rails.append(Transform3D(basis*Basis.from_scale(Vector3(ww+0.6,0.075,0.065)),balcony+normal*0.49+Vector3.UP*0.93))
					for bar in range(6):
						rails.append(Transform3D(basis*Basis.from_scale(Vector3(0.045,0.85,0.045)),balcony+normal*0.49+Vector3.UP*0.48+axis*((float(bar)/5.0-0.5)*(ww+0.55))))
				elif floor>0 and posmod(col+floor+variant,5)==0:
					ac.append(Transform3D(basis*Basis.from_scale(Vector3(0.62,0.39,0.34)),center-Vector3.UP*(hh*0.6)+axis*(ww*0.40)+normal*0.20))
	return count

func refresh_night_lights(pos: Vector3) -> void:
	previous_light_pos=pos
	var tunnel:=pos.y<-2.0
	var budget: int=([0,2,3][quality_level] if tunnel else (8 if quality_level==2 else 4))
	var candidates: Array[Vector3]=[]
	if budget>0 and (tunnel or active_weather==2):
		var key:="tunnel_lights" if tunnel else "streetlights"
		for chunk in chunks.values():
			for point in chunk.get_meta(key,[]):
				if pos.distance_squared_to(point)<(32.0*32.0 if tunnel else 90.0*90.0):candidates.append(point)
		candidates.sort_custom(func(a: Vector3,b: Vector3):return a.distance_squared_to(pos)<b.distance_squared_to(pos))
	var count:=mini(candidates.size(),budget)
	while night_lights.size()<count:
		var lamp:=OmniLight3D.new()
		lamp.shadow_enabled=false
		add_child(lamp)
		night_lights.append(lamp)
	for index in range(night_lights.size()):
		var lamp:=night_lights[index]
		lamp.visible=index<count
		if not lamp.visible:continue
		lamp.position=candidates[index]
		lamp.light_color=Color("ffe8c6" if tunnel else "ffd5a1")
		lamp.light_energy=1.35 if tunnel else 1.8
		lamp.omni_range=12.0 if tunnel else 16.0

func build_transit(root: Node3D,data: Dictionary,origin: Vector3) -> void:
	var decks: Array[Transform3D]=[]
	var pillars: Array[Transform3D]=[]
	var rails: Array[Transform3D]=[]
	var support_keys: Dictionary={}
	for r in data.get("rail",[]):
		var a:=Vector3(float(r[0]),0,float(r[1]))
		var b:=Vector3(float(r[2]),0,float(r[3]))
		var length:=a.distance_to(b)
		if length<0.3:continue
		var direction:=(b-a).normalized()
		var basis:=Basis(Vector3.UP,atan2(direction.x,direction.z))
		var mid:=(a+b)*0.5
		decks.append(Transform3D(basis*Basis.from_scale(Vector3(4.6,1.0,length+0.25)),mid+Vector3(0,8.0,0)))
		for side in [-1.0,1.0]:
			var lateral:=basis*Vector3(float(side)*0.75,0,0)
			rails.append(Transform3D(basis*Basis.from_scale(Vector3(0.10,0.15,length+0.05)),mid+lateral+Vector3(0,8.59,0)))
			decks.append(Transform3D(basis*Basis.from_scale(Vector3(0.18,0.85,length+0.15)),mid+basis*Vector3(float(side)*2.15,8.85,0)))
		if length>=12.0:
			var key:=Vector2i(roundi(mid.x/22.0),roundi(mid.z/22.0))
			if not support_keys.has(key):
				support_keys[key]=true
				pillars.append(Transform3D(Basis.from_scale(Vector3(1.45,7.6,1.45)),mid+Vector3(0,3.8,0)))
				pillars.append(Transform3D(basis*Basis.from_scale(Vector3(3.9,0.55,1.4)),mid+Vector3(0,7.48,0)))
		rail_segment_count+=1
	batch(root,rail_mesh,decks,true)
	batch(root,rail_pillar_mesh,pillars,true)
	batch(root,metal_mesh,rails,false)
	if quality_level>0 and not cyber_station_parts.is_empty():
		var station:=cyber_station_pose(data,origin)
		if not station.is_empty():
			var placement: Transform3D=station["transform"]
			var platforms: Array[Transform3D]=[placement]
			instance_parts(root,cyber_station_parts,platforms)
			var extensions: Array[Transform3D]=[]
			for side in [-1.0,1.0]:
				extensions.append(Transform3D(placement.basis*Basis.from_scale(Vector3(2.9,1.0,34.0)),
					placement.origin+placement.basis*Vector3(float(side)*3.38,-0.5,0.0)))
			batch(root,rail_mesh,extensions,true)
			var sign:=Label3D.new()
			sign.text="CYBER CITY"
			sign.font_size=50
			sign.pixel_size=0.011
			sign.modulate=Color("e4edf4")
			sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			sign.position=placement.origin+Vector3.UP*2.15+placement.basis.x*4.8
			root.add_child(sign)
			root.set_meta("cyber_station",placement.origin)
	build_subway_entries(root,data,origin)

func build_subway_entries(root: Node3D,data: Dictionary,origin: Vector3) -> void:
	var covers: Array[Transform3D]=[]
	var posts: Array[Transform3D]=[]
	for poi in data.get("pois",[]):
		if String(poi[3])!="subway_entrance":continue
		var pos:=Vector3(float(poi[1]),0,float(poi[2]))
		if pos.distance_to(origin)>300.0:continue
		var name:=String(poi[0])
		if quality_level>0 and name=="Malviya Nagar Metro Station Gate Number 1" and not malviya_gate_parts.is_empty():
			var selected:=metro_gate_pose(pos,data["r"])
			if not selected.is_empty():
				var placement: Transform3D=selected["placement"]
				var gate:=Node3D.new()
				gate.name="MalviyaGate"
				root.add_child(gate)
				for part in malviya_gate_parts:
					var alignment: Array[Transform3D]=[placement*part[1]]
					batch(gate,part[0],alignment,false,part[2])
				add_subway_label(gate,"MALVIYA NAGAR · GATE 1",placement*Vector3(0,2.78,2.22),placement.basis.get_euler().y,false)
				add_metro_approach(root,placement,float(selected["curb_distance"]))
				root.set_meta("malviya_gate",placement)
				continue
		covers.append(Transform3D(Basis.from_scale(Vector3(3.2,0.23,2.4)),pos+Vector3(0,2.65,0)))
		for x in [-1.4,1.4]:
			for z in [-1.0,1.0]:
				posts.append(Transform3D(Basis.from_scale(Vector3(0.13,2.65,0.13)),pos+Vector3(x,1.325,z)))
		add_subway_label(root,name.left(48),pos+Vector3(0,3.05,0),0.0,true)
	batch(root,entrance_mesh,covers,false)
	batch(root,metal_mesh,posts,false)

func add_subway_label(root: Node3D,title: String,where: Vector3,yaw: float,billboarded: bool) -> void:
	var sign:=Label3D.new()
	sign.text=title
	sign.font_size=44
	sign.pixel_size=0.0045 if billboarded else 0.008
	sign.outline_size=4 if billboarded else 2
	sign.modulate=Color("f4efe5")
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED if billboarded else BaseMaterial3D.BILLBOARD_DISABLED
	sign.position=where
	sign.rotation.y=yaw
	root.add_child(sign)

func add_metro_approach(root: Node3D,placement: Transform3D,curb_distance: float) -> void:
	# Finish at the mapped pavement edge, leaving the carriageway free.
	var end:=2.5
	for step in range(5,floori((curb_distance-0.8)*2.0)+1):
		var length:=step*0.5
		var clear:=true
		for lateral in [-1.55,0.0,1.55]:
			var sample:=placement*Vector3(lateral,0,length)
			if not atlas.clear_street_point(Vector2(sample.x,sample.z),0.35):
				clear=false
				break
		if not clear:break
		end=length
	if end<=3.5:return
	var pavement:=placement*Transform3D(Basis.from_scale(Vector3(3.10,0.05,end-1.85)),Vector3(0,0.017,(end+1.85)*0.5))
	var strips: Array[Transform3D]=[pavement]
	batch(root,sidewalk_mesh,strips,false)

func metro_gate_pose(anchor: Vector3,roads: Array) -> Dictionary:
	var point:=Vector2(anchor.x,anchor.z)
	var curb:=point
	var best:=100.0*100.0
	var half_width:=0.0
	for strip in roads:
		if int(strip[14])!=0:continue
		var a:=Vector2(strip[0],strip[1])
		var b:=Vector2(strip[2],strip[3])
		var edge:=Geometry2D.get_closest_point_to_segment(point,a,b)
		var distance:=point.distance_squared_to(edge)
		if distance<best:
			best=distance
			curb=edge
			half_width=float(strip[4])*0.5
	if curb.is_equal_approx(point):return {}
	var outward:=(curb-point).normalized()
	var along:=Vector2(outward.y,-outward.x)
	for setback in [2.7,3.6,4.5,5.4]:
		var center:=point+outward*float(setback)
		var clear:=true
		for x in [-2.8,0.0,2.8]:
			for z in [-2.2,0.0,2.2]:
				if not atlas.clear_street_point(center+along*x+outward*z,0.25):
					clear=false
					break
			if not clear:break
		if clear:
			var heading:=Basis(Vector3.UP,atan2(outward.x,outward.y))
			return {"placement":Transform3D(heading,Vector3(center.x,0.0,center.y)),"curb_distance":sqrt(best)-float(setback)-half_width}
	return {}

# Use the mapped Cyber City stop and the closest mapped rail tangent.
# The roof and widened platforms are approximate, with no new road-level supports.
func cyber_station_pose(data: Dictionary,origin: Vector3) -> Dictionary:
	for poi in data.get("pois",[]):
		if poi[0]!="Cyber City" or poi[3]!="station":continue
		var marker:=Vector2(float(poi[1]),float(poi[2]))
		if marker.distance_squared_to(Vector2(origin.x,origin.z))>360.0*360.0:continue
		var best:=25.0*25.0
		var tangent:=Vector2.ZERO
		var station:=marker
		for rail in data.get("rail",[]):
			var a:=Vector2(float(rail[0]),float(rail[1]))
			var b:=Vector2(float(rail[2]),float(rail[3]))
			if a.distance_squared_to(b)<4.0:continue
			var point:=Geometry2D.get_closest_point_to_segment(marker,a,b)
			var distance:=marker.distance_squared_to(point)
			if distance>=best:continue
			best=distance
			tangent=a.direction_to(b)
			station=point
		if tangent==Vector2.ZERO:return {}
		var basis:=Basis(Vector3.UP,atan2(tangent.x,tangent.y))
		var podium_height:=8.50
		for building in data["b"]:
			if building[7]!="train_station" or not bool(building[9]):continue
			var center:=Vector2(float(building[0]),float(building[1]))
			if center.distance_squared_to(marker)<24.0*24.0:
				podium_height=clampf(float(building[4]),8.50,10.0)
				break
		return {"transform":Transform3D(basis,Vector3(station.x,podium_height,station.y))}
	return {}

# Populate mapped green polygons only. Exact positions are artistic estimates.
func plant_mapped_parks(data: Dictionary,origin: Vector3,scanned: Array[Transform3D],foliage: Array[Transform3D],trunks: Array[Transform3D]) -> void:
	var count:=0
	for area in data.get("land",[]):
		if int(area[0])!=0:continue
		var ring:=PackedVector2Array()
		for raw in area[1]:ring.append(Vector2(float(raw[0]),float(raw[1])))
		if ring.size()<3:continue
		var low:=ring[0]
		var high:=ring[0]
		for p in ring:
			low=low.min(p)
			high=high.max(p)
		var mid:=(low+high)*0.5
		if mid.distance_to(Vector2(origin.x,origin.z))>480.0:continue
		var spacing:=16.0 if quality_level==2 else 21.0
		var nx:=clampi(int((high.x-low.x)/spacing),1,22)
		var nz:=clampi(int((high.y-low.y)/spacing),1,22)
		for i in range(nx):
			for j in range(nz):
				if count>=90:return
				var q:=low+Vector2((float(i)+0.5)/float(nx)*(high.x-low.x),(float(j)+0.5)/float(nz)*(high.y-low.y))
				if not Geometry2D.is_point_in_polygon(q,ring) or not atlas.clear_street_point(q,0.7):continue
				var p:=Vector3(q.x,0,q.y)
				var scale:=0.72+float(posmod(int(q.x+q.y),5))*0.10
				if not tree_parts.is_empty() and scanned.size()<tree_budget(false) and p.distance_to(origin)<[100.0,190.0,350.0][quality_level]:
					scanned.append(Transform3D(Basis(Vector3.UP,float(posmod(int(q.x),17)))*Basis.from_scale(Vector3.ONE*scale),p))
				elif tree_parts.is_empty():
					trunks.append(Transform3D(Basis.from_scale(Vector3(0.25,2.9,0.25)*scale),p+Vector3(0,1.45*scale,0)))
					for k in range(4):
						var angle:=TAU*float(k)/4.0
						foliage.append(Transform3D(Basis.from_scale(Vector3(2.9,2.7,2.9)*scale),p+Vector3(cos(angle)*0.90,3.1,sin(angle)*0.90)*scale))
				count+=1
				landscaped_trees+=1

# Street furniture only at source-tagged crossings/signals. Shape and pole placement are illustrative.
func update_signals(seconds: float) -> void:
	var first:=Signals.lamp(0,seconds)
	var second:=Signals.lamp(1,seconds)
	var state:=int(first)*3+int(second)
	if state==displayed_signal_phase:return
	displayed_signal_phase=state
	for axis in range(2):
		var active:=first if axis==0 else second
		for lamp in range(3):
			var material: StandardMaterial3D=signal_materials[axis][lamp]
			material.emission_energy_multiplier=1.0 if lamp==active else 0.0

func build_street_details(root: Node3D,data: Dictionary,origin: Vector3) -> void:
	var stripes: Array[Transform3D]=[]
	var poles: Array[Transform3D]=[]
	var housings: Array[Transform3D]=[]
	var lights: Array[Array]=[]
	for i in range(6):
		var transforms: Array[Transform3D]=[]
		lights.append(transforms)
	for record in data.get("street_nodes",[]):
		var q:=Vector2(float(record[0]),float(record[1]))
		if q.distance_to(Vector2(origin.x,origin.z))>420.0:continue
		var nearest_road: Array=[]
		var best:=INF
		for r in data["r"]:
			var a:=Vector2(float(r[0]),float(r[1]))
			var b:=Vector2(float(r[2]),float(r[3]))
			if a.distance_to(b)<0.5:continue
			var foot:=Geometry2D.get_closest_point_to_segment(q,a,b)
			var dist:=q.distance_squared_to(foot)
			if dist<best:
				best=dist
				nearest_road=r
		if nearest_road.is_empty() or best>16.0:continue
		var a:=Vector2(float(nearest_road[0]),float(nearest_road[1]))
		var b:=Vector2(float(nearest_road[2]),float(nearest_road[3]))
		var dir:=(b-a).normalized()
		var point:=Geometry2D.get_closest_point_to_segment(q,a,b)
		var width:=float(nearest_road[4])
		var basis:=Basis(Vector3.UP,atan2(dir.x,dir.y))
		var center:=Vector3(point.x,0,point.y)
		var lateral:=Vector3(-dir.y,0,dir.x)
		var kind:=String(record[2])
		var crossing:=String(record[3])
		var marking:=String(record[4])
		if kind=="crossing" and crossing!="unmarked" and marking!="no" and width>=4.0:
			var count:=clampi(int(width/0.68),4,30)
			for i in range(count):
				var off:=(float(i)+0.5)/float(count)*width-width*0.5
				stripes.append(Transform3D(basis*Basis.from_scale(Vector3(width/float(count)*0.53,0.009,2.7)),center+lateral*off+Vector3(0,0.042,0)))
			street_detail_count+=1
		if kind=="traffic_signals" or crossing=="traffic_signals":
			var signal_axis:=Signals.approach_axis(dir)
			for side in [-1.0,1.0]:
				var at:=center+lateral*float(side)*(width*0.5+0.8)
				poles.append(Transform3D(Basis.from_scale(Vector3(0.12,3.8,0.12)),at+Vector3(0,1.9,0)))
				var facing:=Basis(Vector3.UP,atan2(dir.x,dir.y)+(PI if side<0 else 0.0))
				housings.append(Transform3D(facing*Basis.from_scale(Vector3(0.29,0.88,0.21)),at+Vector3(0,3.6,0)))
				var forward:=facing*Vector3(0,0,-0.12)
				lights[signal_axis*3].append(Transform3D(facing*Basis.from_scale(Vector3(0.19,0.19,0.055)),at+Vector3(0,3.86,0)+forward))
				lights[signal_axis*3+1].append(Transform3D(facing*Basis.from_scale(Vector3(0.19,0.19,0.055)),at+Vector3(0,3.6,0)+forward))
				lights[signal_axis*3+2].append(Transform3D(facing*Basis.from_scale(Vector3(0.19,0.19,0.055)),at+Vector3(0,3.34,0)+forward))
			street_detail_count+=1
	batch(root,crossing_material,stripes,false)
	batch(root,metal_mesh,poles,true)
	batch(root,signal_housing,housings,true)
	var lamps := [signal_red,signal_amber,signal_green]
	for axis in range(2):
		for lamp in range(3):
			batch(root,lamps[lamp],lights[axis*3+lamp],false,signal_materials[axis][lamp])

# Include the widest possible facade search margin and keep original road order
# in each bucket, including the existing tie-breaking for shared carriageways.
func index_frontage_roads(roads: Array) -> Dictionary:
	var bins: Dictionary={}
	for road in roads:
		var a:=Vector2(road[0],road[1])
		var b:=Vector2(road[2],road[3])
		var padding:=Vector2.ONE*(20.0+float(road[4])*0.5)
		var low:=frontage_cell(a.min(b)-padding)
		var high:=frontage_cell(a.max(b)+padding)
		for x in range(low.x,high.x+1):
			for y in range(low.y,high.y+1):
				var key:=Vector2i(x,y)
				if not bins.has(key):bins[key]=[]
				bins[key].append(road)
	return bins

func frontage_cell(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x/FRONTAGE_CELL),floori(point.y/FRONTAGE_CELL))

# Align generic retail props to a footprint edge facing a nearby real road.
# No claim that an untagged building is an actual shop.
func streetfront_transform(b: Array,p: Vector3,roads: Dictionary) -> Dictionary:
	if b.size()<7 or b[6].size()<3:return {}
	var ring:=PackedVector2Array()
	for raw in b[6]:ring.append(Vector2(float(raw[0])+p.x,float(raw[1])+p.z))
	if ring.size()>2 and ring[0].distance_to(ring[ring.size()-1])<0.1:ring.remove_at(ring.size()-1)
	if ring.size()<3:return {}
	if Geometry2D.is_polygon_clockwise(ring):ring.reverse()
	var best: Dictionary={}
	var score:=-INF
	for i in range(ring.size()):
		var a:=ring[i]
		var c:=ring[(i+1)%ring.size()]
		var length:=a.distance_to(c)
		if length<3.8:continue
		var tangent:=(c-a).normalized()
		var outward:=Vector2(tangent.y,-tangent.x)
		var mid:=(a+c)*0.5
		for r in roads.get(frontage_cell(mid),[]):
			if r.size()>14 and int(r[14])!=0:continue
			var ra:=Vector2(float(r[0]),float(r[1]))
			var rb:=Vector2(float(r[2]),float(r[3]))
			if ra.distance_to(rb)<0.2:continue
			var foot:=Geometry2D.get_closest_point_to_segment(mid,ra,rb)
			var offset:=foot-mid
			var distance:=offset.length()
			var clearance:=distance-float(r[4])*0.5
			if distance<0.2 or clearance<2.0 or clearance>15.0:continue
			if outward.dot(offset.normalized())<0.72:continue
			var value:=-clearance+minf(length,15.0)*0.20
			if value<=score:continue
			var scale:=clampf(length/5.8,0.65,1.0)
			var point:=mid+outward*0.20
			var yaw:=atan2(outward.x,outward.y)
			best={"transform":Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(Vector3.ONE*scale),Vector3(point.x,0,point.y))}
			score=value
	return best

# Layer 8 is queried by the cinematic camera, not the player or traffic collision masks.
func camera_vegetation(root: Node3D,transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():return
	var body:=StaticBody3D.new()
	body.collision_layer=8
	body.collision_mask=0
	root.add_child(body)
	for t in transforms:
		var scale:=t.basis.get_scale().y
		var shape:=BoxShape3D.new()
		shape.size=Vector3(0.85,3.8,0.85)*scale
		var col:=CollisionShape3D.new()
		col.shape=shape
		col.position=t.origin+Vector3(0,1.9*scale,0)
		body.add_child(col)

func roof_details(b: Array,p: Vector3,size: Vector3,tanks: Array[Transform3D],lids: Array[Transform3D],units: Array[Transform3D]) -> void:
	if b.size()<7:return
	var ring:=PackedVector2Array()
	for raw in b[6]:ring.append(Vector2(float(raw[0])+p.x,float(raw[1])+p.z))
	var variant:=posmod(int(p.x*3.0+p.z*7.0),7)
	if variant>4:return
	var center:=Vector2(p.x,p.z)
	for i in range(1 if variant<3 else 2):
		var q:=center+Vector2(sin(float(variant+i)*2.3),cos(float(variant+i)*2.3))*minf(size.x,size.z)*0.19
		var safe:=true
		for offset in [Vector2(-0.7,-0.7),Vector2(0.7,-0.7),Vector2(-0.7,0.7),Vector2(0.7,0.7)]:
			if not Geometry2D.is_point_in_polygon(q+offset,ring):safe=false
		if not safe:continue
		var at:=Vector3(q.x,size.y,q.y)
		tanks.append(Transform3D(Basis.IDENTITY,at+Vector3(0,0.47,0)))
		lids.append(Transform3D(Basis.IDENTITY,at+Vector3(0,0.98,0)))
		roof_detail_count+=1
	if variant==3 and size.x>9.0 and size.z>9.0 and Geometry2D.is_point_in_polygon(center,ring):
		units.append(Transform3D(Basis.from_scale(Vector3(1.8,0.6,1.25)),Vector3(p.x,size.y+0.3,p.z)))

func make_grass_tuft() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(7):
		var angle:=float(i)*2.39996
		var dir:=Vector3(cos(angle),0,sin(angle))
		var cross:=Vector3(-dir.z,0,dir.x)*0.035
		var base:=dir*0.075
		var middle:=base+dir*0.07+Vector3(0,0.17+float(i%3)*0.025,0)
		var top:=base+dir*0.15+Vector3(0,0.29+float(i%4)*0.04,0)
		var tint:=Color("668348").lerp(Color("8c9e58"),float(i%4)/3.0)
		for v in [base-cross,base+cross,middle,middle,base-cross,top]:
			st.set_color(tint)
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=0.97
	st.set_material(mat)
	return st.commit()

# Place authored facade modules along road-facing actual footprint edges.
# Visual interpretation only; not a survey of architectural appearance.
func attach_facade_modules(b: Array,p: Vector3,size: Vector3,roads: Dictionary,balconies: Array[Transform3D],cages: Array[Transform3D],services: Array[Transform3D]) -> int:
	if b.size()<7 or b[6].size()<3:return 0
	if balcony_parts.is_empty() or cage_parts.is_empty() or service_parts.is_empty():return 0
	var ring:=PackedVector2Array()
	for raw in b[6]:ring.append(Vector2(float(raw[0])+p.x,float(raw[1])+p.z))
	if ring.size()>2 and ring[0].distance_to(ring[ring.size()-1])<0.1:ring.remove_at(ring.size()-1)
	if ring.size()<3:return 0
	if Geometry2D.is_polygon_clockwise(ring):ring.reverse()
	var best: Dictionary={}
	var score:=-INF
	for i in range(ring.size()):
		var a:=ring[i]
		var c:=ring[(i+1)%ring.size()]
		var length:=a.distance_to(c)
		if length<5.0:continue
		var tangent:=(c-a).normalized()
		var outward:=Vector2(tangent.y,-tangent.x)
		var mid:=(a+c)*0.5
		for r in roads.get(frontage_cell(mid),[]):
			var ra:=Vector2(float(r[0]),float(r[1]))
			var rb:=Vector2(float(r[2]),float(r[3]))
			if ra.distance_to(rb)<0.2:continue
			var offset:=Geometry2D.get_closest_point_to_segment(mid,ra,rb)-mid
			var distance:=offset.length()
			var clearance:=distance-float(r[4])*0.5
			if clearance<2.2 or clearance>20.0 or outward.dot(offset.normalized())<0.70:continue
			var value:=minf(length,18.0)*0.20-clearance
			if value>score:
				score=value
				best={"a":a,"tangent":tangent,"outward":outward,"length":length}
	if best.is_empty():return 0
	var length:=float(best["length"])
	var start: Vector2=best["a"]
	var tangent: Vector2=best["tangent"]
	var outward: Vector2=best["outward"]
	var floors:=clampi(int(size.y/3.0),2,5)
	var storey:=size.y/float(floors)
	var columns:=clampi(int(length/5.7),1,3)
	var bay:=length/float(columns)
	var count:=0
	var yaw:=atan2(outward.x,outward.y)
	for floor in range(1,mini(floors,4)):
		for column in range(columns):
			if count>=6:return count
			var mode:=posmod(int(p.x+p.z)+column+floor*2,3)
			var point:=start+tangent*(float(column)+0.5)*bay+outward*0.30
			var scale:=Vector3(clampf(bay/6.5,0.65,1.05),clampf(storey/3.0,0.80,1.10),0.72)
			var t:=Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(scale),Vector3(point.x,float(floor)*storey,point.y))
			if mode==0:balconies.append(t)
			elif mode==1:cages.append(t)
			else:services.append(t)
			count+=1
	return count

func road_surface_class(value: String) -> int:
	var name:=value.to_lower()
	if name.begins_with("concrete") or name in ["paving_stones","sett","cobblestone","paved"]:return 1 if name!="paved" else 0
	if name in ["unpaved","ground","dirt","earth","sand","gravel","fine_gravel","compacted","mud","grass"]:return 2
	return 0

func building_tint(b: Array,p: Vector3) -> Color:
	if b.size()>12 and String(b[12])!="":
		var tint:=Color.from_string(String(b[12]),Color(0,0,0,0))
		if tint.a>0.0:
			return Color.WHITE.lerp(tint,0.48)
	var variation:=0.87+float(posmod(int(p.x*5+p.z*7),18))*0.012
	return Color(variation,variation,variation)

func make_building_sign(root: Node3D,name: String,t: Transform3D) -> void:
	# Text is sourced from the building's actual OSM name. Physical sign is illustrative.
	var node:=Node3D.new()
	root.add_child(node)
	node.position=t.origin+Vector3(0,2.5,0)
	node.basis=t.basis.orthonormalized()
	var sign:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=Vector3(clampf(float(name.length())*0.085,1.2,3.8),0.35,0.06)
	sign.mesh=box
	sign.material_override=sign_mesh.material
	node.add_child(sign)
	var label:=Label3D.new()
	label.text=name.left(40)
	label.font_size=42
	label.pixel_size=0.0031
	label.outline_size=1
	label.position.z=0.038
	node.add_child(label)

# Spatially grouped tree models: high detail near the car, simpler original meshes farther away.
func tree_budget(mapped: bool) -> int:
	if tree_low_parts.is_empty():return [22,48,100][quality_level] if mapped else [18,42,90][quality_level]
	return [38,78,125][quality_level] if mapped else [32,68,110][quality_level]

func instance_tree_lod(root: Node3D,transforms: Array[Transform3D],origin: Vector3) -> void:
	if tree_low_parts.is_empty():
		instance_parts(root,tree_parts,transforms)
		return
	var cells: Dictionary={}
	for t in transforms:
		var key:=Vector2i(floori(t.origin.x/80.0),floori(t.origin.z/80.0))
		if not cells.has(key):cells[key]=[]
		cells[key].append(t)
	for key in cells:
		var cell:=Node3D.new()
		root.add_child(cell)
		cell.position=Vector3(float(key.x)*80.0+40.0,0,float(key.y)*80.0+40.0)
		var local: Array[Transform3D]=[]
		for t in cells[key]:
			var copy: Transform3D=t
			copy.origin-=cell.position
			local.append(copy)
		var high:=Node3D.new()
		var low:=Node3D.new()
		cell.add_child(high)
		cell.add_child(low)
		if quality_level>0:instance_parts(high,tree_parts,local)
		for part in tree_low_parts:
			var combined: Array[Transform3D]=[]
			for t in local:combined.append(t*part[1])
			batch(low,part[0],combined,false,part[2])
		tree_lod_groups.append(cell)
		set_tree_lod(cell,origin)

func set_tree_lod(cell: Node3D,pos: Vector3) -> void:
	var high:=cell.get_child(0) as Node3D
	var low:=cell.get_child(1) as Node3D
	var distance:=cell.global_position.distance_to(pos)
	var cutoff: float=[0.0,85.0,145.0][quality_level]
	var use_high:=quality_level>0 and distance<cutoff+(12.0 if high.visible else -12.0)
	high.visible=use_high
	low.visible=not use_high

func refresh_tree_lod(pos: Vector3) -> void:
	for i in range(tree_lod_groups.size()-1,-1,-1):
		var cell:=tree_lod_groups[i]
		if not is_instance_valid(cell) or cell.is_queued_for_deletion():
			tree_lod_groups.remove_at(i)
		else:set_tree_lod(cell,pos)

# Preserve surveyed roof types. Illustrative slopes are limited to inferred
# detached houses and warehouses with compatible footprints.
func candidate_roof_style(b: Array,p: Vector2) -> int:
	var tag:=String(b[11]) if b.size()>11 else ""
	match tag:
		"gabled":return 1
		"hipped":return 2
		"pyramidal":return 3
	if tag!="" or quality_level==0 or (b.size()>9 and bool(b[9])):return 0
	var kind:=String(b[7]) if b.size()>7 else ""
	var seed:=posmod(floori(p.x*3.0)+floori(p.y*7.0),11)
	if kind in ["warehouse","industrial"] and seed<7:return 1
	if kind in ["house","detached","semidetached_house","residential"] and float(b[4])<11.0 and seed<4:
		return 2 if seed%2==0 else 1
	return 0

func roof_style(b: Array,ring: PackedVector2Array,p := Vector2.ZERO) -> int:
	if ring.size()!=4:return 0
	var style:=candidate_roof_style(b,p)
	if style==0:return 0
	for i in range(4):
		var a:=(ring[(i+1)%4]-ring[i]).normalized()
		var c:=(ring[(i+3)%4]-ring[i]).normalized()
		if absf(a.dot(c))>0.16:return 0
	return style

func has_pitched_roof(b: Array,p: Vector3) -> bool:
	var point:=Vector2(p.x,p.z)
	if candidate_roof_style(b,point)==0 or b.size()<7:return false
	var ring:=PackedVector2Array()
	for raw in b[6]:
		var v:=Vector2(float(raw[0])+p.x,float(raw[1])+p.z)
		if ring.is_empty() or v.distance_to(ring[-1])>0.08:ring.append(v)
	if ring.size()>2 and ring[0].distance_to(ring[-1])<0.08:ring.remove_at(ring.size()-1)
	return roof_style(b,ring,point)!=0

func roof_triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	var normal:=(c-a).cross(b-a).normalized()
	if normal.y<0.0:normal=-normal
	for v in [a,b,c]:
		st.set_normal(normal)
		st.add_vertex(v)

func build_tagged_roof(st: SurfaceTool,ring: PackedVector2Array,eave: float,peak: float,style: int) -> void:
	var q: Array[Vector3]=[]
	var first:=0 if ring[0].distance_to(ring[1])>=ring[1].distance_to(ring[2]) else 1
	for i in range(4):
		var p:=ring[(i+first)%4]
		q.append(Vector3(p.x,eave,p.y))
	var ridge_a:=(q[0]+q[3])*0.5
	var ridge_b:=(q[1]+q[2])*0.5
	if style==2:
		var inset:=minf(0.47,q[0].distance_to(q[3])*0.5/maxf(0.1,ridge_a.distance_to(ridge_b)))
		var old_a:=ridge_a
		ridge_a=old_a.lerp(ridge_b,inset)
		ridge_b=ridge_b.lerp(old_a,inset)
	elif style==3:
		ridge_a=(ridge_a+ridge_b)*0.5
		ridge_b=ridge_a
	ridge_a.y=peak
	ridge_b.y=peak
	roof_triangle(st,q[0],q[1],ridge_b)
	if ridge_a.distance_to(ridge_b)>0.01:roof_triangle(st,q[0],ridge_b,ridge_a)
	roof_triangle(st,q[2],q[3],ridge_a)
	if ridge_a.distance_to(ridge_b)>0.01:roof_triangle(st,q[2],ridge_a,ridge_b)
	roof_triangle(st,q[3],q[0],ridge_a)
	roof_triangle(st,q[1],q[2],ridge_b)

# Original inexpensive Indian-market-inspired shutter fronts. The locations
# are illustrative for generic buildings, not verified businesses.
func append_shop_bay(front: Transform3D,bays: Array[Transform3D],slats: Array[Transform3D],boards: Array[Transform3D],steps: Array[Transform3D]) -> bool:
	var origin:=front.origin
	var basis:=front.basis.orthonormalized()
	var width:=2.9*clampf(front.basis.get_scale().x,0.65,1.0)
	var outward:=basis.z
	var q:=origin+outward*0.48
	# Reject decorations extending into the roadway or other buildings.
	if not atlas.clear_street_point(Vector2(q.x,q.z),0.18):return false
	bays.append(Transform3D(basis*Basis.from_scale(Vector3(width,2.1,0.055)),origin+Vector3.UP*1.12+outward*0.06))
	for n in range(9):
		slats.append(Transform3D(basis*Basis.from_scale(Vector3(width,0.026,0.022)),origin+Vector3.UP*(0.18+float(n)*0.225)+outward*0.10))
	boards.append(Transform3D(basis*Basis.from_scale(Vector3(width+0.14,0.32,0.09)),origin+Vector3.UP*2.38+outward*0.09))
	steps.append(Transform3D(basis*Basis.from_scale(Vector3(width+0.12,0.12,0.48)),origin+outward*0.24+Vector3.UP*0.06))
	return true
