extends RefCounted
const Catalog = preload("res://scripts/catalog.gd")
const CITY_SHELLS := {
	0: preload("res://assets/garage/apex.glb"),
	1: preload("res://assets/garage/compact.glb"),
	2: preload("res://assets/garage/sedan.glb"),
	6: preload("res://assets/garage/city_auto.glb"),
	7: preload("res://assets/garage/ridge_pickup.glb"),
	8: preload("res://assets/garage/van.glb"),
	3: preload("res://assets/garage/terrain.glb"),
	10: preload("res://assets/garage/metro.glb"),
	11: preload("res://assets/garage/swiftback.glb"),
	21: preload("res://assets/garage/aero_coupe.glb"),
}

static func mat(color: Color, roughness: float, metal: float = 0.0, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metal
	if metal>0.28 and roughness<0.40:
		m.clearcoat_enabled=true
		m.clearcoat=0.75
		m.clearcoat_roughness=0.12
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

static func paint_mat(color: Color,roughness: float,metal: float) -> StandardMaterial3D:
	var material:=mat(color,roughness,metal)
	material.set_meta("garage_paint",true)
	return material

static func apply_cosmetics(vehicle: Node3D,index: int,style: Vector2i) -> void:
	if style.x>0:refinish(vehicle,style.x,{})
	if style.y>0:mount_plates(vehicle,index,style.y)

static func refinish(node: Node3D,finish: int,materials: Dictionary) -> void:
	if node is MeshInstance3D and node.mesh!=null:
		if node.material_override!=null and node.material_override.has_meta("garage_paint"):
			node.material_override=finish_override(node.material_override,finish,materials)
		elif node.material_override==null:
			for i in range(node.mesh.get_surface_count()):
				var source:=node.get_active_material(i) as StandardMaterial3D
				if source!=null and source.has_meta("garage_paint"):
					node.set_surface_override_material(i,finish_override(source,finish,materials))
	for child in node.get_children():
		if child is Node3D:refinish(child,finish,materials)

static func finish_override(source: StandardMaterial3D,finish: int,materials: Dictionary) -> StandardMaterial3D:
	if materials.has(source):return materials[source]
	var replacement:=source.duplicate() as StandardMaterial3D
	replacement.roughness=0.76 if finish==1 else 0.17
	replacement.metallic=0.08 if finish==1 else 0.46
	replacement.clearcoat_enabled=false
	if finish==3:
		replacement.roughness=0.31
		replacement.albedo_color=source.albedo_color.lerp(Color("e4edf0"),0.26)
	materials[source]=replacement
	return replacement

static func mount_plates(vehicle: Node3D,index: int,style: int) -> void:
	var dimensions:=Catalog.SIZES[index]
	var plates:=Node3D.new()
	plates.name="CustomPlates"
	vehicle.add_child(plates)
	var ivory:=style==1
	var paint:=mat(Color("efe6c9") if ivory else (Color("13444a") if style==3 else Color("242a31")),0.70)
	var ink:=Color("293139") if ivory else Color("f1e9d8")
	var width:=clampf(dimensions.x*0.26,0.25,0.55)
	for direction in [1.0,-1.0]:
		if index==9 and direction<0.0:continue
		var face:=Node3D.new()
		face.position=Vector3(0,clampf(dimensions.y*0.27,0.30,0.67),direction*(dimensions.z*0.5+0.055))
		face.rotation.y=PI if direction<0.0 else 0.0
		plates.add_child(face)
		box(face,Vector3.ZERO,Vector3(width,0.128,0.023),paint)
		var registration:=Label3D.new()
		registration.text="BD %03d"%(index+1)
		registration.font_size=40
		registration.pixel_size=width/180.0
		registration.outline_size=0
		registration.modulate=ink
		registration.position.z=0.013
		face.add_child(registration)

static func box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = material
	inst.position = pos
	parent.add_child(inst)
	return inst

static func batch_meshes(staging: Node3D, materials: Array[Material]) -> ArrayMesh:
	var combined:=ArrayMesh.new()
	for material in materials:
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var used:=false
		for raw in staging.get_children():
			var node:=raw as MeshInstance3D
			if node==null or node.material_override!=material:continue
			surface.append_from(node.mesh,0,node.transform)
			used=true
		if used:
			surface.set_material(material)
			surface.commit(combined)
	return combined

# A bevelled cross-section loft with varying width, sill and shoulder heights.
# Each row is [longitudinal z, half width, bottom y, top y].
static func loft(parent: Node3D, sections: Array, material: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rings: Array = []
	for row in sections:
		var z := float(row[0])
		var w := float(row[1])
		var lo := float(row[2])
		var hi := float(row[3])
		var bevel := minf(0.19, (hi-lo)*0.38)
		rings.append(PackedVector3Array([
			Vector3(-w+bevel,lo,z),Vector3(-w,lo+bevel,z),
			Vector3(-w,hi-bevel,z),Vector3(-w+bevel,hi,z),
			Vector3(w-bevel,hi,z),Vector3(w,hi-bevel,z),
			Vector3(w,lo+bevel,z),Vector3(w-bevel,lo,z)]))
	for i in range(rings.size()-1):
		var a: PackedVector3Array = rings[i]
		var b: PackedVector3Array = rings[i+1]
		for j in range(8):
			var k := (j+1)%8
			for v in [a[j],a[k],b[k],a[j],b[k],b[j]]:
				st.add_vertex(v)
	var front: PackedVector3Array = rings[0]
	var rear: PackedVector3Array = rings[rings.size()-1]
	for j in range(1,7):
		for v in [front[0],front[j+1],front[j],rear[0],rear[j],rear[j+1]]:
			st.add_vertex(v)
	st.index()
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = material
	parent.add_child(node)
	return node

static func disk(parent: Node3D, r: float, width: float, material: Material, x: float = 0.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = width
	mesh.radial_segments = 48
	mesh.rings = 2
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.rotation.z = PI/2.0
	node.position.x = x
	parent.add_child(node)

static func build(parent: Node3D, paint: Color) -> Array[Node3D]:
	var body := paint_mat(paint,0.24,0.58)
	var glass := mat(Color("263b4b"),0.13,0.38)
	var trim := mat(Color("171b20"),0.65)
	var rim := mat(Color("adb5be"),0.25,0.78)
	var tire := mat(Color("161719"),0.92)
	var red := mat(Color("ef233e"),0.26,0.1,1.1)
	var white := mat(Color("dcefff"),0.24,0.1,1.1)
	loft(parent,[[-2.30,0.76,0.35,0.68],[-2.10,0.94,0.28,0.87],[-1.65,0.99,0.30,1.00],[-0.70,0.97,0.32,1.07],[0.55,0.96,0.32,1.04],[1.45,1.00,0.30,0.99],[2.13,0.95,0.30,0.82],[2.25,0.80,0.38,0.70]],body)
	loft(parent,[[-0.93,0.78,0.97,1.07],[-0.35,0.71,1.02,1.48],[0.45,0.70,1.01,1.51],[1.16,0.76,0.98,1.11]],glass)
	loft(parent,[[-0.39,0.71,1.45,1.49],[-0.17,0.72,1.46,1.55],[0.43,0.71,1.46,1.55],[0.62,0.70,1.42,1.46]],body)
	box(parent,Vector3(0,0.47,-2.25),Vector3(1.38,0.17,0.14),trim)
	box(parent,Vector3(0,0.44,2.20),Vector3(1.45,0.20,0.16),trim)
	box(parent,Vector3(0,0.29,-2.16),Vector3(1.78,0.08,0.35),trim)
	box(parent,Vector3(0,0.32,2.13),Vector3(1.72,0.07,0.35),trim)
	box(parent,Vector3(0,1.03,1.83),Vector3(1.65,0.065,0.28),trim)
	var wheels: Array[Node3D] = []
	for side in [-1.0,1.0]:
		box(parent,Vector3(side*0.58,0.76,-2.19),Vector3(0.48,0.105,0.12),white)
		box(parent,Vector3(side*0.62,0.76,2.18),Vector3(0.43,0.095,0.12),red)
		box(parent,Vector3(side*0.96,0.45,0.0),Vector3(0.09,0.18,2.05),trim)
		box(parent,Vector3(side*0.91,1.16,-0.40),Vector3(0.27,0.14,0.23),body)
		box(parent,Vector3(side*0.73,1.25,0.24),Vector3(0.035,0.39,0.08),trim)
		box(parent,Vector3(side*0.97,0.90,0.35),Vector3(0.035,0.055,0.24),trim)
		box(parent,Vector3(side*0.59,0.46,2.28),Vector3(0.22,0.10,0.10),rim)
		for z in [-1.42,1.42]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side*0.98,0.39,z)
			parent.add_child(pivot)
			disk(pivot,0.39,0.28,tire)
			disk(pivot,0.285,0.30,trim)
			disk(pivot,0.255,0.035,rim,side*0.157)
			disk(pivot,0.18,0.04,trim,side*0.18)
			for s in range(5):
				var spoke := box(pivot,Vector3(side*0.19,0,0),Vector3(0.03,0.43,0.065),rim)
				spoke.rotation.x = TAU*float(s)/5.0
			disk(pivot,0.07,0.055,rim,side*0.19)
			wheels.append(pivot)
	box(parent,Vector3(0,0.63,2.25),Vector3(0.52,0.12,0.025),mat(Color("ecede2"),0.65))
	var plate := Label3D.new()
	plate.text = "DL 01 BD 0002"
	plate.font_size = 40
	plate.pixel_size = 0.002
	plate.modulate = Color("202427")
	plate.outline_size = 0
	plate.position = Vector3(0,0.63,2.27)
	parent.add_child(plate)
	return wheels

static func has_smooth_variant(index: int) -> bool:
	return index in [6,7,19] or not daily_car_path(index).is_empty() or not external_car_path(index).is_empty()

static func fleet(parent: Node3D, index: int, paint: Color, high_detail: bool=true) -> Array[Node3D]:
	var licensed_path:=daily_car_path(index)
	if high_detail and licensed_path!="" and ResourceLoader.exists(licensed_path):
		var detailed:=daily_car(parent,index,paint,licensed_path)
		if not detailed.is_empty():return detailed
	var source_path:=external_car_path(index)
	if high_detail and source_path!="" and ResourceLoader.exists(source_path):
		var imported_model:=collect_car(parent,index,paint,source_path)
		if not imported_model.is_empty():return imported_model
	if index == 0 and high_detail:
		return build(parent,paint)
	if index==6:
		return city_auto(parent,paint,high_detail)
	if index==9:
		return motorcycle(parent,paint)
	if high_detail and index==19 and ResourceLoader.exists("res://assets/realism/CarConcept.glb"):
		var imported:=concept_car(parent,paint)
		if not imported.is_empty():return imported
	if index==21:
		return aero_coupe(parent,paint,high_detail)
	if index>=10 and not CITY_SHELLS.has(index):
		return sculpted_car(parent,index,paint,high_detail)
	var body := paint_mat(paint,0.30,0.35)
	var glass := mat(Color("284653"),0.20,0.22)
	var trim := mat(Color("222930"),0.72)
	var rim := mat(Color("b3b9be"),0.28,0.6)
	var tire := mat(Color("17191b"),0.93)
	var tail := mat(Color("ea2938"),0.32,0.0,0.9)
	var lamp := mat(Color("e8f0f1"),0.22,0.0,0.8)
	var dimensions:=Catalog.SIZES[index]
	var length:=dimensions.z
	var width:=dimensions.x
	var height:=dimensions.y
	var l:=length*0.5
	var w:=width*0.5
	var r:=0.48 if index in [4,5] else (0.32 if index==10 else 0.35)
	var compact:=index in [1,2,3,10,11]
	if index==0:
		apex_exterior(parent,body,glass,trim,rim,lamp,tail)
	elif compact:
		compact_fleet_shell(parent,index,Vector3(w,height,l),body,glass,trim,rim,lamp,tail)
	elif index==4:
		city_bus(parent,body,glass,trim,rim,paint)
	elif index==5:
		cargo_truck(parent,body,glass,trim,rim,paint)
	elif index==7:
		ridge_pickup(parent,body,glass,trim,rim,lamp,tail,high_detail)
	elif index==8:
		delivery_van(parent,body,glass,trim,rim,lamp,tail)
	var wheels: Array[Node3D] = []
	for side in [-1.0,1.0]:
		if not compact and index not in [0,7,8]:
			box(parent,Vector3(side*w*0.62,0.81,-l-0.025),Vector3(width*0.19,0.14,0.08),lamp)
			box(parent,Vector3(side*w*0.68,0.73,l+0.02),Vector3(width*0.19,0.13,0.08),tail)
		var zs: Array[float] = [-l*0.64,l*0.64]
		if index==5: zs.append(l*0.27)
		for z in zs:
			var p := Node3D.new()
			p.position = Vector3(side*(w-0.035),r,z)
			parent.add_child(p)
			if CITY_SHELLS.has(index):
				var spin:=Node3D.new()
				p.add_child(spin)
				spin.set_meta("front",z<0.0)
				spin.set_meta("radius",r)
				styled_wheel(spin,r,float(side),tire,rim,trim,high_detail or index!=7)
				wheels.append(spin)
			else:
				disk(p,r,r*0.72,tire)
				disk(p,r*0.64,0.035,rim,side*r*0.39)
				wheels.append(p)
	return wheels

# Match the catalog wheelbase while giving the hatchback, sedan and utility
# vehicle different bonnet, roof and deck proportions. One surface per material.
static func compact_fleet_shell(parent: Node3D,index: int,size: Vector3,body: Material,glass: Material,trim: Material,metal: Material,lamp: Material,tail: Material) -> void:
	var staging:=Node3D.new()
	var w:=size.x
	var h:=size.y
	var l:=size.z
	var utility:=index==3
	var hatch:=index in [1,10,11]
	var sill:=0.32 if utility else 0.26
	var belt:=h*float({1:0.60,2:0.59,3:0.66,10:0.57,11:0.61}.get(index,0.62))
	var front_roof:=-l*(0.28 if utility else 0.16)
	var rear_roof:=l*(0.66 if utility else (0.53 if hatch else 0.30))
	var rear_glass:=l*(0.76 if index==11 else (0.87 if utility or hatch else 0.60))
	if CITY_SHELLS.has(index):
		add_imported_shell(staging,index,body,glass)
	else:
		loft(staging,[[-l,w*0.77,sill+0.10,belt*0.80],[-l+0.16,w*0.92,sill,belt*0.95],
			[-l*0.58,w,sill,belt],[-l*0.10,w*0.96,sill,belt],
			[l*0.56,w,sill,belt],[l-0.12,w*0.93,sill,belt*(1.0 if hatch else 0.94)],
			[l,w*0.83,sill+0.07,belt*0.88]],body)
		loft(staging,[[-l*0.63,w*0.81,belt,belt+0.036],[front_roof,w*0.76,belt,h-0.11],
			[rear_roof,w*0.75,belt,h-0.13],[rear_glass,w*0.81,belt,belt+0.045]],glass)
		loft(staging,[[front_roof-0.07,w*0.73,h-0.17,h-0.10],
			[front_roof+0.16,w*0.79,h-0.12,h],[rear_roof-0.06,w*0.78,h-0.125,h-0.035],
			[rear_roof+0.12,w*0.74,h-0.15,h-0.08]],body)
	box(staging,Vector3(0,belt*0.49,-l-0.015),Vector3(w*1.24,0.19 if utility else 0.13,0.06),trim)
	box(staging,Vector3(0,sill+0.04,l+0.01),Vector3(w*1.42,0.13,0.06),trim)
	if CITY_SHELLS.has(index):
		for slat in range(3 if utility else 2):
			box(staging,Vector3(0,belt*(0.46+slat*0.065),-l-0.049),Vector3(w*1.06,0.024,0.020),metal)
		box(staging,Vector3(0,belt*0.29,-l+0.008),Vector3(w*1.25,0.075,0.05),trim)
	for side in [-1.0,1.0]:
		box(staging,Vector3(side*w*0.773,belt+(h-belt)*0.47,l*0.15),
			Vector3(0.04,(h-belt)*0.91,0.092),trim)
		box(staging,Vector3(side*w*0.96,belt+0.12,-l*0.38),Vector3(0.24,0.10,0.18),body)
		box(staging,Vector3(side*w*0.65,belt*0.77,-l-0.024),Vector3(w*0.31,0.08,0.055),lamp)
		box(staging,Vector3(side*w*0.68,belt*0.78,l+0.015),Vector3(w*0.27,0.09,0.055),tail)
		if CITY_SHELLS.has(index):
			for door in [-0.06,0.46]:
				box(staging,Vector3(side*w*0.988,belt*0.83,l*door),Vector3(0.042,0.032,0.15),metal)
			box(staging,Vector3(side*w*1.02,belt+0.12,-l*0.29),Vector3(0.14,0.10,0.06),trim)
		if hatch:
			box(staging,Vector3(side*w*0.71,belt+0.15,rear_glass+0.1),Vector3(0.095,0.26,0.06),tail)
		if utility:
			box(staging,Vector3(side*w*0.94,sill+0.05,0),Vector3(0.19,0.15,l*1.24),trim)
			box(staging,Vector3(side*w*0.49,h-0.024,rear_roof*0.32),Vector3(0.09,0.12,l*0.86),metal)
	if index==11:
		box(staging,Vector3(0,h*0.90,l*0.56),Vector3(w*1.51,0.053,l*0.18),trim)
		box(staging,Vector3(0,belt*0.34,-l-0.042),Vector3(w*1.56,0.048,0.079),metal)
		for side in [-1.0,1.0]:
			var scoop:=box(staging,Vector3(side*w*0.56,belt*0.51,-l-0.044),Vector3(w*0.25,0.13,0.06),trim)
			scoop.rotation.y=side*0.17
	var exterior:=MeshInstance3D.new()
	exterior.name="CompactFleetExterior"
	exterior.mesh=batch_meshes(staging,[body,glass,trim,metal,lamp,tail])
	staging.free()
	parent.add_child(exterior)

static func add_imported_shell(staging: Node3D,index: int,body: Material,glass: Material,roof: Material=null) -> void:
	var source: Node3D=CITY_SHELLS[index].instantiate()
	for part in source.get_children():
		if part is MeshInstance3D:
			var piece:=MeshInstance3D.new()
			piece.mesh=part.mesh
			piece.transform=part.transform
			piece.material_override=glass if part.name=="Glazing" else body
			if roof!=null and part.name=="RoofSkin":piece.material_override=roof
			staging.add_child(piece)
	source.free()

static func aero_coupe(parent: Node3D,paint: Color,high_detail: bool) -> Array[Node3D]:
	var body:=paint_mat(paint,0.24,0.48)
	var glass:=mat(Color("263b49"),0.22,0.24)
	var trim:=mat(Color("1b2328"),0.62)
	var metal:=mat(Color("aab5bc"),0.30,0.55)
	var lamp:=mat(Color("e2f2ff"),0.30,0.0,0.75)
	var tail:=mat(Color("ed2c46"),0.32,0.0,0.85)
	var tire:=mat(Color("16191b"),0.93)
	var staging:=Node3D.new()
	add_imported_shell(staging,21,body,glass,trim)
	box(staging,Vector3(0,0.32,-2.13),Vector3(1.38,0.075,0.20),trim)
	box(staging,Vector3(0,0.40,-2.20),Vector3(0.78,0.12,0.07),trim)
	box(staging,Vector3(0,0.39,2.135),Vector3(1.54,0.16,0.18),trim)
	box(staging,Vector3(0,0.60,2.17),Vector3(1.39,0.045,0.085),tail)
	var wheels: Array[Node3D]=[]
	for side in [-1.0,1.0]:
		var headlight:=box(staging,Vector3(side*0.67,0.57,-2.02),Vector3(0.33,0.044,0.11),lamp)
		headlight.rotation.y=side*0.34
		var scoop:=box(staging,Vector3(side*0.881,0.52,0.46),Vector3(0.07,0.14,0.45),trim)
		scoop.rotation.y=side*0.125
		var mirror:=box(staging,Vector3(side*0.946,0.88,-0.76),Vector3(0.23,0.076,0.15),body)
		mirror.rotation.y=-side*0.19
		box(staging,Vector3(side*0.842,0.66,0.16),Vector3(0.031,0.022,0.135),trim)
		box(staging,Vector3(side*0.60,0.40,2.23),Vector3(0.19,0.063,0.055),metal)
		for axle in [-1.44,1.44]:
			var radius:=0.37
			var pivot:=Node3D.new()
			pivot.position=Vector3(side*0.86,radius,axle)
			parent.add_child(pivot)
			var spin:=Node3D.new()
			spin.set_meta("radius",radius)
			spin.set_meta("front",axle<0.0)
			pivot.add_child(spin)
			styled_wheel(spin,radius,side,tire,metal,trim,high_detail)
			wheels.append(spin)
	var exterior:=MeshInstance3D.new()
	exterior.name="AeroCoupeExterior"
	exterior.mesh=batch_meshes(staging,[body,glass,trim,metal,lamp,tail])
	staging.free()
	parent.add_child(exterior)
	return wheels

static func apex_exterior(parent: Node3D,body: Material,glass: Material,trim: Material,metal: Material,lamp: Material,tail: Material) -> void:
	var staging:=Node3D.new()
	add_imported_shell(staging,0,body,glass)
	box(staging,Vector3(0,0.39,-2.33),Vector3(1.59,0.12,0.11),trim)
	box(staging,Vector3(0,0.42,2.32),Vector3(1.52,0.16,0.12),trim)
	box(staging,Vector3(0,0.74,2.17),Vector3(1.58,0.08,0.25),metal)
	for side in [-1.0,1.0]:
		var mirror:=box(staging,Vector3(side*1.03,0.91,-0.83),Vector3(0.22,0.092,0.15),body)
		mirror.rotation.y=-side*0.18
		var intake:=box(staging,Vector3(side*0.93,0.48,0.59),Vector3(0.07,0.20,0.61),trim)
		intake.rotation.y=side*0.12
		var front_lamp:=box(staging,Vector3(side*0.72,0.59,-2.28),Vector3(0.38,0.057,0.13),lamp)
		front_lamp.rotation.y=side*0.21
		box(staging,Vector3(side*0.68,0.59,2.33),Vector3(0.44,0.055,0.045),tail)
		box(staging,Vector3(side*0.89,0.69,0.12),Vector3(0.045,0.032,0.14),metal)
	var exterior:=MeshInstance3D.new()
	exterior.name="ApexExterior"
	exterior.mesh=batch_meshes(staging,[body,glass,trim,metal,lamp,tail])
	staging.free()
	parent.add_child(exterior)

static func delivery_van(parent: Node3D,body: Material,glass: Material,trim: Material,metal: Material,lamp: Material,tail: Material) -> void:
	var staging:=Node3D.new()
	add_imported_shell(staging,8,body,glass)
	box(staging,Vector3(0,0.65,-2.45),Vector3(1.60,0.24,0.18),trim)
	box(staging,Vector3(0,1.04,-2.46),Vector3(0.96,0.15,0.14),trim)
	box(staging,Vector3(0,0.62,2.49),Vector3(1.64,0.25,0.15),trim)
	box(staging,Vector3(0,1.30,2.49),Vector3(0.032,1.20,0.016),trim)
	for side in [-1.0,1.0]:
		var mirror:=box(staging,Vector3(side*1.02,1.58,-1.41),Vector3(0.24,0.20,0.15),trim)
		mirror.rotation.y=side*0.18
		box(staging,Vector3(side*0.77,1.14,-2.42),Vector3(0.30,0.11,0.13),lamp)
		box(staging,Vector3(side*0.80,1.08,2.45),Vector3(0.105,0.42,0.09),tail)
		box(staging,Vector3(side*0.962,1.74,-0.92),Vector3(0.022,0.32,0.50),glass)
		box(staging,Vector3(side*0.963,0.89,0.89),Vector3(0.042,0.11,2.55),trim)
		box(staging,Vector3(side*0.975,1.37,-0.65),Vector3(0.039,0.044,0.15),trim)
		box(staging,Vector3(side*0.975,1.37,0.41),Vector3(0.039,0.044,0.15),trim)
		box(staging,Vector3(side*0.19,1.20,2.49),Vector3(0.15,0.048,0.032),metal)
	var exterior:=MeshInstance3D.new()
	exterior.name="DeliveryVanExterior"
	exterior.mesh=batch_meshes(staging,[body,glass,trim,metal,lamp,tail])
	staging.free()
	parent.add_child(exterior)

static func styled_wheel(parent: Node3D,r: float,side: float,tire: Material,rim: Material,trim: Material,high_detail: bool=true) -> void:
	var tread:=CylinderMesh.new()
	tread.radial_segments=20 if high_detail else 12
	tread.rings=0
	tread.top_radius=r
	tread.bottom_radius=r
	tread.height=r*0.69
	var sidewall:=MeshInstance3D.new()
	sidewall.mesh=tread
	sidewall.rotation.z=PI*0.5
	sidewall.material_override=tire
	parent.add_child(sidewall)
	var staging:=Node3D.new()
	for i in range(5):
		var angle:=float(i)*TAU/5.0
		var bar:=box(staging,Vector3(side*r*0.36,sin(angle)*r*0.36,cos(angle)*r*0.36),
			Vector3(0.041,r*0.16,r*0.57),rim)
		bar.rotation.x=-angle
	box(staging,Vector3(side*r*0.40,0,0),Vector3(0.052,r*0.35,r*0.35),trim)
	var face:=MeshInstance3D.new()
	face.mesh=batch_meshes(staging,[rim,trim])
	staging.free()
	parent.add_child(face)

# Original low-floor city bus with left-side boarding and a separate roof cap.
static func city_bus(parent: Node3D, body: Material, glass: Material, trim: Material, metal: Material, paint: Color) -> void:
	var staging:=Node3D.new()
	loft(staging,[[-4.50,1.02,0.50,2.96],[-4.25,1.23,0.47,3.12],
		[4.20,1.23,0.47,3.12],[4.50,1.03,0.52,2.99]],body)
	loft(staging,[[-4.25,1.02,2.95,3.10],[-3.83,1.13,2.95,3.24],
		[3.80,1.13,2.95,3.24],[4.16,1.02,2.95,3.13]],metal)
	var panel := mat(paint.darkened(0.32),0.56)
	box(staging,Vector3(0,0.59,-4.48),Vector3(2.05,0.23,0.08),trim)
	box(staging,Vector3(0,2.16,-4.51),Vector3(1.97,1.12,0.05),glass)
	box(staging,Vector3(0,2.17,-4.54),Vector3(0.055,1.10,0.025),trim)
	box(staging,Vector3(0,2.84,-4.50),Vector3(1.77,0.21,0.08),trim)
	box(staging,Vector3(0,2.24,4.52),Vector3(1.86,0.91,0.05),glass)
	box(staging,Vector3(0,0.59,4.48),Vector3(2.06,0.23,0.08),trim)
	for side in [-1.0,1.0]:
		box(staging,Vector3(side*1.239,1.42,0.02),Vector3(0.025,0.12,8.40),metal)
		for z in [-3.37,-2.05,-0.73,0.59,1.91,3.23]:
			var boarding: bool = side<0.0 and (z==-3.37 or z==0.59)
			if boarding:
				box(staging,Vector3(-1.244,1.66,z),Vector3(0.040,2.05,1.12),trim)
				for leaf in [-1.0,1.0]:
					box(staging,Vector3(-1.268,1.94,z+leaf*0.27),Vector3(0.025,1.32,0.49),glass)
				box(staging,Vector3(-1.25,0.68,z),Vector3(0.08,0.08,1.05),metal)
			else:
				box(staging,Vector3(side*1.242,2.20,z),Vector3(0.032,0.98,1.17),glass)
	box(staging,Vector3(0,3.21,0.45),Vector3(1.48,0.14,1.48),panel)
	var exterior:=MeshInstance3D.new()
	exterior.name="BusExterior"
	exterior.mesh=batch_meshes(staging,[body,glass,trim,metal,panel])
	staging.free()
	parent.add_child(exterior)

# Separate the cab, open stake bed and underframe for a recognisable light
# goods vehicle. The exterior is baked into five shared material surfaces.
static func cargo_truck(parent: Node3D,body: Material,glass: Material,trim: Material,metal: Material,paint: Color) -> void:
	var staging:=Node3D.new()
	var bed:=mat(paint.darkened(0.30),0.75)
	box(staging,Vector3(0,0.72,0.12),Vector3(1.77,0.36,7.52),trim)
	loft(staging,[[-3.90,1.03,0.72,2.62],[-3.64,1.22,0.70,3.16],
		[-1.91,1.19,0.75,3.28],[-1.62,1.08,0.78,3.17]],body)
	var screen:=box(staging,Vector3(0,2.43,-3.82),Vector3(1.93,0.81,0.055),glass)
	screen.rotation.x=-0.29
	box(staging,Vector3(0,1.26,-3.91),Vector3(1.96,0.43,0.09),trim)
	for slat in range(3):
		box(staging,Vector3(0,1.13+float(slat)*0.12,-3.965),Vector3(1.68,0.035,0.035),metal)
	box(staging,Vector3(0,1.07,1.12),Vector3(2.38,0.24,5.35),bed)
	for side in [-1.0,1.0]:
		box(staging,Vector3(side*1.23,2.40,-2.80),Vector3(0.05,0.68,1.48),glass)
		box(staging,Vector3(side*1.20,1.65,-2.32),Vector3(0.06,0.07,0.28),metal)
		box(staging,Vector3(side*1.22,1.45,1.10),Vector3(0.09,0.55,5.43),body)
		for n in range(5):
			var z:=-1.47+float(n)*1.30
			box(staging,Vector3(side*1.21,2.13,z),Vector3(0.085,0.85,0.10),metal)
		for height in [1.97,2.44]:
			box(staging,Vector3(side*1.21,height,1.10),Vector3(0.085,0.09,5.43),bed)
		box(staging,Vector3(side*1.11,1.80,3.81),Vector3(0.20,1.43,0.15),body)
	box(staging,Vector3(0,1.47,3.82),Vector3(2.30,0.59,0.14),body)
	box(staging,Vector3(0,2.35,-1.54),Vector3(2.37,1.94,0.13),bed)
	var exterior:=MeshInstance3D.new()
	exterior.name="CargoTruckExterior"
	exterior.mesh=batch_meshes(staging,[body,glass,trim,metal,bed])
	staging.free()
	parent.add_child(exterior)


# Original open-sided three-wheeler. Keep the existing catalog dimensions,
# traffic proxy and vehicle ID so saved vehicles retain their selection.
static func ridge_pickup(parent: Node3D,body: Material,glass: Material,trim: Material,metal: Material,lamp: Material,tail: Material,high_detail: bool) -> void:
	var details:=Node3D.new()
	add_imported_shell(details,7,body,glass)
	box(details,Vector3(0,0.52,-2.59),Vector3(1.78,0.24,0.15),trim)
	box(details,Vector3(0,0.85,-2.55),Vector3(0.96,0.25,0.13),trim)
	box(details,Vector3(0,0.54,2.60),Vector3(1.74,0.22,0.13),trim)
	box(details,Vector3(0,1.04,1.62),Vector3(1.70,0.045,1.91),trim)
	box(details,Vector3(0,1.25,2.48),Vector3(1.76,0.43,0.16),body)
	box(details,Vector3(0,1.35,2.57),Vector3(0.20,0.045,0.025),metal)
	for side in [-1.0,1.0]:
		box(details,Vector3(side*0.96,1.23,1.55),Vector3(0.13,0.43,1.99),body)
		box(details,Vector3(side*0.96,1.46,1.55),Vector3(0.14,0.044,1.99),trim)
		box(details,Vector3(side*1.04,1.35,-1.16),Vector3(0.18,0.13,0.16),trim)
		box(details,Vector3(side*1.020,1.01,0.28),Vector3(0.034,0.038,0.14),metal)
		box(details,Vector3(side*0.72,0.98,-2.52),Vector3(0.37,0.10,0.13),lamp)
		box(details,Vector3(side*0.86,1.21,2.58),Vector3(0.10,0.29,0.065),tail)
		if high_detail:
			box(details,Vector3(side*0.99,0.44,-0.19),Vector3(0.15,0.09,1.32),trim)
			box(details,Vector3(side*1.008,0.83,-0.28),Vector3(0.023,0.43,0.023),trim)
	for y in [0.90,0.82] if high_detail else [0.87]:
		box(details,Vector3(0,y,-2.621),Vector3(0.87,0.028,0.022),metal)
	finish_utility_body(parent,details,"RidgePickupBody",[body,glass,trim,metal,lamp,tail])

static func city_auto(parent: Node3D,paint: Color,high_detail: bool) -> Array[Node3D]:
	var lower:=paint_mat(paint.lerp(Color("247149"),0.65),0.48,0.10)
	var roof:=mat(Color("e0ad32"),0.88)
	var rubber:=mat(Color("202423"),0.88)
	var glass:=mat(Color("41626d"),0.22,0.24)
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	var lamp:=mat(Color("f5e9c5"),0.27)
	var tail:=mat(Color("ac2921"),0.31)
	var details:=Node3D.new()
	add_imported_shell(details,6,lower,glass,roof)
	box(details,Vector3(0,1.47,1.31),Vector3(1.06,0.42,0.08),roof)
	box(details,Vector3(0,1.48,1.36),Vector3(0.59,0.19,0.03),glass)
	box(details,Vector3(0,1.03,0.79),Vector3(1.10,0.11,0.49),rubber)
	box(details,Vector3(0,1.19,0.99),Vector3(1.11,0.33,0.085),rubber)
	box(details,Vector3(0,1.00,-0.31),Vector3(0.49,0.11,0.35),rubber)
	box(details,Vector3(0,0.77,-1.39),Vector3(0.25,0.16,0.06),lamp)
	box(details,Vector3(0,0.46,1.37),Vector3(0.96,0.10,0.09),rubber)
	for side in [-1.0,1.0]:
		var post:=box(details,Vector3(side*0.438,1.34,-0.97),Vector3(0.044,0.67,0.067),roof)
		post.rotation.x=-0.31
		box(details,Vector3(side*0.65,1.35,1.26),Vector3(0.064,0.64,0.078),roof)
		box(details,Vector3(side*0.54,1.38,-0.91),Vector3(0.14,0.065,0.078),rubber)
		box(details,Vector3(side*0.63,0.48,0.13),Vector3(0.15,0.074,0.85),rubber)
		box(details,Vector3(side*0.48,0.86,1.38),Vector3(0.16,0.11,0.06),tail)
		if high_detail:
			box(details,Vector3(side*0.63,1.62,0.29),Vector3(0.042,0.041,1.53),rubber)
	finish_utility_body(parent,details,"CityAutoBody",[lower,roof,rubber,glass,lamp,tail])
	var rim:=mat(Color("aeb5ad"),0.40,0.46)
	var wheels: Array[Node3D]=[]
	for point in [Vector3(0,0.25,-1.03),Vector3(-0.60,0.25,0.86),Vector3(0.60,0.25,0.86)]:
		var pivot:=Node3D.new()
		pivot.position=point
		parent.add_child(pivot)
		var spin:=Node3D.new()
		spin.set_meta("radius",0.25)
		spin.set_meta("front",is_zero_approx(point.x))
		pivot.add_child(spin)
		styled_wheel(spin,0.25,-1.0 if point.x<0.0 else 1.0,rubber,rim,rubber,high_detail)
		wheels.append(spin)
	return wheels

static func finish_utility_body(parent: Node3D,details: Node3D,label: String,materials: Array[Material]) -> void:
	var exterior:=MeshInstance3D.new()
	exterior.name=label
	exterior.mesh=batch_meshes(details,materials)
	details.free()
	parent.add_child(exterior)

static func motorcycle(parent: Node3D,paint: Color) -> Array[Node3D]:
	var black := mat(Color("171d22"),0.76)
	var metal := mat(Color("aab3ba"),0.27,0.70)
	var body := paint_mat(paint,0.23,0.42)
	var lamp := mat(Color("e0f0ff"),0.25,0.0,1.0)
	var red := mat(Color("df3148"),0.26,0.0,1.0)
	var wheels: Array[Node3D] = []
	for z in [-0.74,0.72]:
		var hub := Node3D.new()
		hub.position = Vector3(0,0.33,z)
		parent.add_child(hub)
		disk(hub,0.33,0.17,black)
		disk(hub,0.245,0.18,metal)
		disk(hub,0.18,0.20,black)
		disk(hub,0.07,0.22,metal)
		wheels.append(hub)
	loft(parent,[[-0.42,0.17,0.64,0.85],[-0.15,0.25,0.61,1.05],[0.20,0.21,0.59,0.96],[0.37,0.12,0.60,0.83]],body)
	box(parent,Vector3(0,0.48,0.02),Vector3(0.43,0.39,0.44),metal)
	box(parent,Vector3(0,0.89,0.48),Vector3(0.30,0.13,0.66),black)
	box(parent,Vector3(0,0.74,0.78),Vector3(0.28,0.12,0.35),body)
	for side in [-1.0,1.0]:
		var fork := box(parent,Vector3(side*0.12,0.64,-0.61),Vector3(0.065,0.69,0.065),metal)
		fork.rotation.x = 0.31
		box(parent,Vector3(side*0.21,0.31,0.35),Vector3(0.10,0.10,0.73),metal)
		box(parent,Vector3(side*0.29,1.05,-0.49),Vector3(0.20,0.05,0.08),black)
	box(parent,Vector3(0,1.06,-0.49),Vector3(0.54,0.05,0.06),metal)
	box(parent,Vector3(0,0.91,-0.78),Vector3(0.27,0.20,0.10),lamp)
	box(parent,Vector3(0,0.78,0.98),Vector3(0.22,0.10,0.07),red)
	# Stylized helmeted rider, intentionally simple to keep mobile geometry low.
	var jacket := mat(Color("303940"),0.86)
	var helmet := mat(Color("d6dce1"),0.32)
	var torso := box(parent,Vector3(0,1.22,0.22),Vector3(0.37,0.49,0.27),jacket)
	torso.rotation.x = -0.27
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	sphere.radial_segments = 16
	sphere.rings = 8
	head.mesh = sphere
	head.material_override = helmet
	head.position = Vector3(0,1.58,0.10)
	parent.add_child(head)
	box(parent,Vector3(0,1.59,-0.035),Vector3(0.24,0.12,0.05),black)
	for side in [-1.0,1.0]:
		var arm := box(parent,Vector3(side*0.20,1.13,-0.16),Vector3(0.10,0.14,0.49),jacket)
		arm.rotation.y = -side*0.33
		box(parent,Vector3(side*0.23,0.70,0.22),Vector3(0.12,0.36,0.43),jacket)
	return wheels

# Original designs with independent silhouette, cabin geometry, proportions and trim.
# No logos, exact manufacturer meshes or endorsement claims.
static func sculpted_car(parent: Node3D,index: int,paint: Color,high_detail: bool) -> Array[Node3D]:
	var dimensions := Catalog.SIZES[index]
	var l := dimensions.z*0.5
	var w := dimensions.x*0.5
	var h := dimensions.y
	var kind := index-10
	var sport := kind in [6,9,10,11]
	var utility := kind in [2,4,5,12]
	var luxury := kind in [7,8,12,13]
	var electric := kind in [3,13]
	var radius := 0.43 if utility else (0.37 if sport or luxury else 0.32)
	var belt := h*(0.56 if sport else (0.59 if utility else 0.64))
	var rfront: float = [0.48,0.46,0.56,0.51,0.76,0.62,0.38,0.43,0.37,0.30,0.32,0.40,0.43,0.49][kind]
	var rrear: float = [0.82,0.76,0.73,0.65,0.89,0.85,0.57,0.62,0.65,0.47,0.53,0.56,0.82,0.62][kind]
	var body := paint_mat(paint,0.24 if sport or luxury else 0.33,0.52 if sport else 0.30)
	var glass := mat(Color("263e4c"),0.15,0.24)
	var black := mat(Color("151a20"),0.70)
	var metal := mat(Color("aab4bb"),0.22,0.73)
	var tire := mat(Color("15171a"),0.94)
	var red := mat(Color("eb354a"),0.26,0.0,0.9)
	var white := mat(Color("e5f1ff"),0.21,0.0,1.0)
	var plate:=mat(Color("e9e9dc"),0.6)
	var body_parts:=parent if high_detail else Node3D.new()
	var bottom := radius*0.71
	loft(body_parts,[[-l,w*(0.68 if sport else 0.79),bottom,belt*0.70],[-l+0.18,w*0.96,bottom,belt*0.90],[-l*0.57,w,bottom,belt],[-l*0.13,w*0.96,bottom,belt*1.01],[l*0.35,w*0.96,bottom,belt],[l*0.65,w,bottom,belt*0.98],[l-0.12,w*0.94,bottom,belt*0.88],[l,w*0.80,bottom+0.04,belt*0.80]],body)
	var cf := -l*rfront
	var cr := l*rrear
	var roof_front := cf+(cr-cf)*(0.28 if sport else 0.19)
	var roof_rear := cr-(cr-cf)*(0.39 if sport else 0.16)
	var cw := w*(0.68 if sport else 0.79)
	loft(body_parts,[[cf,w*0.84,belt,belt+0.045],[roof_front,cw,belt,h-0.11],[roof_rear,cw,belt,h-0.11],[cr,w*0.81,belt,belt+0.04]],glass)
	loft(body_parts,[[roof_front-0.07,cw,h-0.14,h-0.08],[roof_front+0.06,cw*1.02,h-0.14,h],[roof_rear-0.06,cw*1.02,h-0.14,h],[roof_rear+0.08,cw,h-0.14,h-0.06]],body)
	var grille_w := w*(1.30 if luxury else 1.08)
	if electric:
		box(body_parts,Vector3(0,belt*0.72,-l-0.018),Vector3(grille_w,0.075,0.06),white)
	else:
		box(body_parts,Vector3(0,belt*0.65,-l-0.017),Vector3(grille_w,belt*0.25,0.06),metal if luxury else black)
		for i in range(7 if luxury else 4):
			var y := belt*0.56+float(i)*(belt*0.17)/6.0
			box(body_parts,Vector3(0,y,-l-0.05),Vector3(grille_w*0.93,0.015,0.03),black if luxury else metal)
	box(body_parts,Vector3(0,bottom+0.045,-l+0.09),Vector3(w*1.81,0.09,0.28),black)
	box(body_parts,Vector3(0,bottom+0.045,l-0.09),Vector3(w*1.80,0.09,0.27),black)
	var wheels: Array[Node3D] = []
	for side in [-1.0,1.0]:
		var x := float(side)
		box(body_parts,Vector3(x*w*0.61,belt*0.82,-l-0.025),Vector3(w*0.43,0.08 if sport else 0.13,0.07),white)
		box(body_parts,Vector3(x*w*0.65,belt*0.82,l+0.025),Vector3(w*0.45,0.09,0.07),red)
		box(body_parts,Vector3(x*w*0.98,bottom+0.12,0),Vector3(0.075,0.13,l*0.97),black)
		box(body_parts,Vector3(x*w*1.01,belt+0.16,cf+0.16),Vector3(0.22,0.12,0.23),body)
		for z in [0.0,l*0.32] if not sport else [0.05]:
			box(body_parts,Vector3(x*w*0.98,belt-0.08,z),Vector3(0.03,0.044,0.18),metal)
		box(body_parts,Vector3(x*cw*1.01,belt+(h-belt)*0.44,(roof_front+roof_rear)*0.5),Vector3(0.03,(h-belt)*0.70,0.10),black)
		if utility:
			box(body_parts,Vector3(x*cw*0.85,h+0.065,(roof_front+roof_rear)*0.5),Vector3(0.075,0.09,maxf(0.5,roof_rear-roof_front)),metal)
		if sport:
			box(body_parts,Vector3(x*w*0.99,belt*0.66,l*0.38),Vector3(0.04,0.16,0.42),black)
		for z in [-l*0.65,l*0.64]:
			var pivot:=Node3D.new()
			pivot.position=Vector3(x*(w-0.035),radius,z)
			parent.add_child(pivot)
			var hub:=Node3D.new()
			hub.set_meta("radius",radius)
			hub.set_meta("front",z<0.0)
			pivot.add_child(hub)
			if high_detail:
				disk(hub,radius,radius*0.73,tire)
				disk(hub,radius*0.74,radius*0.74,black)
				disk(hub,radius*0.68,0.035,metal,x*radius*0.38)
				disk(hub,radius*0.49,0.045,black,x*radius*0.41)
				for spoke in range(7 if luxury else 5):
					var sp := box(hub,Vector3(x*radius*0.43,0,0),Vector3(0.025,radius*1.20,0.045),metal)
					sp.rotation.x = TAU*float(spoke)/float(7 if luxury else 5)
			else:
				styled_wheel(hub,radius,x,tire,metal,black,false)
			wheels.append(hub)
	if kind in [9,10,11]:
		box(body_parts,Vector3(0,belt+0.18,l*0.77),Vector3(w*1.72,0.07,0.31),black)
		for side in [-1.0,1.0]:
			box(body_parts,Vector3(float(side)*w*0.43,belt+0.06,l*0.77),Vector3(0.07,0.25,0.10),black)
	if luxury:
		box(body_parts,Vector3(0,belt*0.83,l+0.037),Vector3(w*1.05,0.037,0.04),metal)
	box(body_parts,Vector3(0,belt*0.61,l+0.045),Vector3(0.46,0.12,0.035),plate)
	if not high_detail:
		var exterior:=MeshInstance3D.new()
		exterior.mesh=batch_meshes(body_parts,[body,glass,black,metal,red,white,plate])
		body_parts.free()
		parent.add_child(exterior)
	return wheels

# CarConcept: Eric Chadwick / Darmstadt Graphics Group GmbH, CC BY 4.0.
# Adapted scale, orientation and paint; no manufacturer affiliation.
static func model_bounds(node: Node3D,parent_transform: Transform3D,boxes: Array[AABB]) -> void:
	var t: Transform3D=parent_transform*node.transform
	if node is MeshInstance3D and node.mesh!=null:
		boxes.append(t*node.mesh.get_aabb())
	for child in node.get_children():
		if child is Node3D:model_bounds(child,t,boxes)

static func adapt_meshes(node: Node3D,paint: Color) -> void:
	if node is MeshInstance3D and node.mesh!=null:
		var name_lower:=String(node.name).to_lower()
		for i in range(node.mesh.get_surface_count()):
			var source: Material=node.mesh.surface_get_material(i)
			if not source is StandardMaterial3D:continue
			var material_name:=source.resource_name.to_lower()
			var is_paint:=material_name.contains("paint") or name_lower.contains("color1") or name_lower.contains("bodyhood") or name_lower.contains("bodyroofpanel") or name_lower.contains("bodypanels") or name_lower.contains("bodyrearpanels") or name_lower.contains("bodypillars")
			var is_window:=(name_lower.contains("window") or name_lower.contains("windshield")) and not name_lower.contains("gasket") and not name_lower.contains("wiper")
			if is_window:
				var glass:=mat(Color(0.12,0.18,0.22,0.36),0.26,0.08)
				glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				glass.cull_mode=BaseMaterial3D.CULL_DISABLED
				node.set_surface_override_material(i,glass)
			elif is_paint and not name_lower.contains("interior"):
				# Replace noisy baked normal/metal maps on painted panels, retain original geometry.
				var finish:=paint_mat(paint,0.32,0.22)
				finish.clearcoat_enabled=false
				finish.metallic_specular=0.37
				node.set_surface_override_material(i,finish)
			elif name_lower.contains("rim"):
				node.set_surface_override_material(i,mat(Color("9ca5a9"),0.33,0.55))
			elif name_lower.contains("tire") or name_lower.contains("tyre"):
				node.set_surface_override_material(i,mat(Color("1c1e20"),0.92))
	for child in node.get_children():
		if child is Node3D:adapt_meshes(child,paint)

static func named_wheels(node: Node3D,out: Array[Node3D]) -> void:
	var n:=String(node.name).to_lower().replace("_","").replace("-","")
	if (n.contains("wheel") or n.contains("tire")) and (n.contains("front") or n.contains("rear") or n.ends_with("lf") or n.ends_with("rf") or n.ends_with("lr") or n.ends_with("rr") or n.ends_with("fl") or n.ends_with("fr") or n.ends_with("rl")) and node.get_child_count()>0:
		out.append(node)
		return
	for child in node.get_children():
		if child is Node3D:named_wheels(child,out)

static func concept_car(parent: Node3D,paint: Color) -> Array[Node3D]:
	var packed:=load("res://assets/realism/CarConcept.glb") as PackedScene
	if packed==null:return []
	var root:=packed.instantiate() as Node3D
	if root==null:return []
	var boxes: Array[AABB]=[]
	model_bounds(root,Transform3D.IDENTITY,boxes)
	if boxes.is_empty():
		root.free()
		return []
	var bounds:=boxes[0]
	for b in boxes:bounds=bounds.merge(b)
	if bounds.size.z<0.1 or bounds.size.y<0.1:
		root.free()
		return []
	var fit:=Catalog.SIZES[19]
	var scale:=fit.z/bounds.size.z
	var pivot:=Node3D.new()
	parent.add_child(pivot)
	pivot.rotation.y=PI
	pivot.add_child(root)
	root.scale=Vector3.ONE*scale
	root.position=Vector3(-bounds.get_center().x*scale,-bounds.position.y*scale,-bounds.get_center().z*scale)
	adapt_meshes(root,paint)
	var wheels: Array[Node3D]=[]
	named_wheels(root,wheels)
	# Imported wheel hierarchy can differ. Leave its wheel mesh static rather than rotate the entire body.
	if wheels.is_empty():
		var placeholder:=Node3D.new()
		pivot.add_child(placeholder)
		wheels.append(placeholder)
	print("REALISM IMPORTED CONCEPT CAR; wheel pivots ",wheels.size())
	return wheels

# Collect Cars by drcollect, CC BY 4.0, original +Z nose, adapted to Godot -Z.
static func external_car_path(index: int) -> String:
	match index:
		0:return "res://assets/realism/collect_hypercar.glb"
		15:return "res://assets/realism/collect_rally.glb"
		21:return "res://assets/realism/collect_wedge.glb"
	return ""

static func collect_car(parent: Node3D,index: int,paint: Color,path: String) -> Array[Node3D]:
	var packed:=load(path) as PackedScene
	if packed==null:return []
	var model_root:=packed.instantiate() as Node3D
	if model_root==null:return []
	var boxes: Array[AABB]=[]
	model_bounds(model_root,Transform3D.IDENTITY,boxes)
	if boxes.is_empty():
		model_root.free()
		return []
	var bounds:=boxes[0]
	for b in boxes:bounds=bounds.merge(b)
	if bounds.size.z<0.1 or bounds.size.y<0.1:
		model_root.free()
		return []
	var fit:=Catalog.SIZES[index]
	var scale:=fit.z/bounds.size.z
	var pivot:=Node3D.new()
	pivot.name="ImportedCollectVehicle"
	parent.add_child(pivot)
	pivot.rotation.y=PI
	pivot.add_child(model_root)
	model_root.scale=Vector3.ONE*scale
	model_root.position=Vector3(-bounds.get_center().x*scale,-bounds.position.y*scale,-bounds.get_center().z*scale)
	repaint_collect(model_root,paint)
	var wheels:=rig_collect_wheels(model_root,scale)
	if wheels.size()!=4:
		# Invalid asset hierarchy: cleanly fall back to the original model.
		parent.remove_child(pivot)
		pivot.free()
		return []
	print("IMPORTED COLLECT VEHICLE ",index," ",path," wheel pivots ",wheels.size())
	return wheels

static func repaint_collect(node: Node3D,paint: Color) -> void:
	if node is MeshInstance3D and node.mesh!=null:
		for i in range(node.mesh.get_surface_count()):
			var source: Material=node.mesh.surface_get_material(i)
			if not source is StandardMaterial3D:continue
			var n:=source.resource_name.to_lower()
			if n.contains("paint") or n.contains("body") or n.contains("coachwork"):
				var m:=source.duplicate() as StandardMaterial3D
				m.albedo_color=paint
				m.set_meta("garage_paint",true)
				m.metallic=0.35
				m.roughness=0.26
				m.clearcoat_enabled=true
				m.clearcoat=0.55
				m.clearcoat_roughness=0.22
				node.set_surface_override_material(i,m)
	for child in node.get_children():
		if child is Node3D:repaint_collect(child,paint)

# The source GLBs have Wheel_FL/FR/RL/RR parts with actual tyre-centre transforms.
# Group wheel meshes around each axle, keeping their original model-space transforms.
static func relative_transform(node: Node3D,ancestor: Node3D) -> Transform3D:
	var t:=node.transform
	var p:=node.get_parent()
	while p!=ancestor and p is Node3D:
		t=p.transform*t
		p=p.get_parent()
	return t

static func rig_collect_wheels(model_root: Node3D,model_scale: float) -> Array[Node3D]:
	var wheels: Array[Node3D]=[]
	var nodes:=model_root.find_children("*","MeshInstance3D",true,false)
	var groups: Dictionary={}
	for key in ["FL","FR","RL","RR"]:
		var parts: Array[Node3D]=[]
		var tyre: Node3D
		var token: String="wheel_"+String(key).to_lower()+"_"
		for child in nodes:
			var node:=child as Node3D
			var n:=String(node.name).to_lower()
			if token not in n:continue
			parts.append(node)
			if n.ends_with("_tyre") or n.ends_with("_tire"):tyre=node
		if tyre==null or parts.size()<2:return []
		groups[key]=[parts,relative_transform(tyre,model_root).origin]
	# Verify all four groups before changing any parent.
	for key in ["FL","FR","RL","RR"]:
		var parts: Array=groups[key][0]
		var center: Vector3=groups[key][1]
		var steer:=Node3D.new()
		steer.name="Steer_"+String(key)
		steer.position=center
		model_root.add_child(steer)
		var spin:=Node3D.new()
		spin.name="Spin_"+String(key)
		steer.add_child(spin)
		spin.set_meta("radius",clampf(center.y*model_scale,0.23,0.70))
		spin.set_meta("roll_sign",-1.0)
		spin.set_meta("front",String(key).begins_with("F"))
		for part in parts:
			var node: Node3D=part
			var original:=relative_transform(node,model_root)
			var target:=steer if String(node.name).to_lower().ends_with("_brake") else spin
			node.reparent(target,false)
			node.transform=Transform3D(Basis.IDENTITY,-center)*original
		wheels.append(spin)
	return wheels

static func animate_wheel(wheel: Node3D,speed: float,delta: float,steering_angle: float) -> void:
	var radius:=float(wheel.get_meta("radius",0.36))
	var sign_value:=float(wheel.get_meta("roll_sign",1.0))
	if bool(wheel.get_meta("front",false)):
		var steer:=wheel.get_parent() as Node3D
		steer.rotation.y=steering_angle
	wheel.rotate_x(-speed*delta/radius*sign_value)

# Daily-use vehicles: vinish.dev, CC BY 4.0, original unbranded designs.
# Derive orientation and wheel pivots from named axle nodes, never spin an entire car.
static func daily_car_path(index: int) -> String:
	match index:
		2:return "res://assets/realism/vinish_executive-sedan.glb"
		11:return "res://assets/realism/vinish_hot-hatchback.glb"
		22:return "res://assets/realism/vinish_luxury-suv.glb"
		13:return "res://assets/realism/vinish_electric-fastback.glb"
		16:return "res://assets/realism/vinish_grand-tourer.glb"
		18:return "res://assets/realism/vinish_luxury-limousine.glb"
	return ""

static func daily_wheel_key(value: String) -> String:
	var n:=value.to_lower().replace("_","").replace("-","").replace(" ","")
	if not n.contains("wheel") or n.contains("steering") or n.contains("spare"):return ""
	for pair in [["fl","frontleft","leftfront","lf"],["fr","frontright","rightfront","rf"],["rl","rearleft","leftrear","lr","backleft"],["rr","rearright","rightrear","backright"]]:
		for alias in pair:
			if n=="wheel"+String(alias) or n==String(alias)+"wheel":return String(pair[0])
	return ""

static func daily_bounds(node: Node3D,ancestor: Node3D) -> AABB:
	var boxes: Array[AABB]=[]
	var t:=relative_transform(node,ancestor)*node.transform.affine_inverse()
	model_bounds(node,t,boxes)
	if boxes.is_empty():return AABB()
	var result:=boxes[0]
	for b in boxes:result=result.merge(b)
	return result

static func daily_car(parent: Node3D,index: int,paint: Color,path: String) -> Array[Node3D]:
	var packed:=load(path) as PackedScene
	if packed==null:return []
	var model:=packed.instantiate() as Node3D
	if model==null:return []
	var groups: Dictionary={}
	for item in model.find_children("*","Node3D",true,false):
		var node:=item as Node3D
		var key:=daily_wheel_key(String(node.name))
		if key!="" and not groups.has(key):
			var bounds:=daily_bounds(node,model)
			if bounds.size.length()>0.1:groups[key]=[node,bounds]
	if groups.size()!=4:
		print("DAILY CAR RIG NOT RECOGNIZED ",path," named axles ",groups.keys())
		model.free()
		return []
	var f1: AABB=groups["fl"][1]
	var f2: AABB=groups["fr"][1]
	var r1: AABB=groups["rl"][1]
	var r2: AABB=groups["rr"][1]
	var front: Vector3=(f1.get_center()+f2.get_center())*0.5
	var rear: Vector3=(r1.get_center()+r2.get_center())*0.5
	var direction:=front-rear
	direction.y=0.0
	if direction.length()<0.5:
		model.free()
		return []
	var yaw:=atan2(direction.x,direction.z)+PI
	var rotation:=Basis(Vector3.UP,-yaw)
	# Map source front to Godot -Z. Keep source geometry and uniform scale.
	var boxes: Array[AABB]=[]
	model_bounds(model,Transform3D.IDENTITY,boxes)
	if boxes.is_empty():
		model.free()
		return []
	var all:=boxes[0]
	for b in boxes:all=all.merge(b)
	var oriented:=Transform3D(rotation,Vector3.ZERO)*all
	if oriented.size.z<1.0 or oriented.size.y<0.2:
		model.free()
		return []
	var scale:=Catalog.SIZES[index].z/oriented.size.z
	var root:=Node3D.new()
	root.name="ImportedDailyVehicle"
	parent.add_child(root)
	root.add_child(model)
	model.transform=Transform3D(rotation.scaled(Vector3.ONE*scale),Vector3(-oriented.get_center().x*scale,-oriented.position.y*scale,-oriented.get_center().z*scale))
	repaint_daily(model,paint)
	var wheels: Array[Node3D]=[]
	for key in ["fl","fr","rl","rr"]:
		var node: Node3D=groups[key][0]
		var b: AABB=groups[key][1]
		var center:=model.transform*b.get_center()
		var original:=relative_transform(node,root)
		var steer:=Node3D.new()
		steer.name="DailySteer_"+key
		steer.position=center
		root.add_child(steer)
		var spin:=Node3D.new()
		spin.name="DailySpin_"+key
		steer.add_child(spin)
		spin.set_meta("radius",clampf(b.size.y*scale*0.5,0.23,0.65))
		spin.set_meta("front",key.begins_with("f"))
		node.reparent(spin,false)
		node.transform=Transform3D(Basis.IDENTITY,-center)*original
		wheels.append(spin)
	print("IMPORTED DAILY VEHICLE ",index," ",path," wheel pivots ",wheels.size())
	return wheels

# Daily cars use separate body and trim materials; preserve original textured detail.
static func repaint_daily(node: Node3D,paint: Color) -> void:
	if node is MeshInstance3D and node.mesh!=null:
		for i in range(node.mesh.get_surface_count()):
			var source: Material=node.mesh.surface_get_material(i)
			if not source is StandardMaterial3D:continue
			var tag:=source.resource_name.to_lower()+" "+String(node.name).to_lower()
			if tag.contains("glass") or tag.contains("window") or tag.contains("wheel") or tag.contains("tire") or tag.contains("tyre") or tag.contains("light") or tag.contains("interior") or tag.contains("trim") or tag.contains("grille") or tag.contains("chrome"):continue
			if tag.contains("paint") or tag.contains("body") or tag.contains("hood") or tag.contains("bonnet") or tag.contains("fender") or tag.contains("door") or tag.contains("bumper") or tag.contains("roof") or tag.contains("trunk"):
				var m:=source.duplicate() as StandardMaterial3D
				m.albedo_color=paint
				m.set_meta("garage_paint",true)
				m.metallic=0.30
				m.roughness=0.28
				m.clearcoat_enabled=true
				m.clearcoat=0.48
				m.clearcoat_roughness=0.23
				node.set_surface_override_material(i,m)
	for child in node.get_children():
		if child is Node3D:repaint_daily(child,paint)
