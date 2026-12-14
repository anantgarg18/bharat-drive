extends RefCounted
const Catalog = preload("res://scripts/catalog.gd")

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

static func box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = material
	inst.position = pos
	parent.add_child(inst)
	return inst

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
	var body := mat(paint,0.24,0.58)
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

static func fleet(parent: Node3D, index: int, paint: Color, high_detail: bool=true) -> Array[Node3D]:
	var licensed_path:=daily_car_path(index)
	if high_detail and licensed_path!="" and ResourceLoader.exists(licensed_path):
		var detailed:=daily_car(parent,index,paint,licensed_path)
		if not detailed.is_empty():return detailed
	var source_path:=external_car_path(index)
	if high_detail and source_path!="" and ResourceLoader.exists(source_path):
		var imported_model:=collect_car(parent,index,paint,source_path)
		if not imported_model.is_empty():return imported_model
	if index == 0:
		return build(parent,paint)
	if index==9:
		return motorcycle(parent,paint)
	if index==6:return rickshaw(parent,high_detail)
	if high_detail and index==19 and ResourceLoader.exists("res://assets/realism/CarConcept.glb"):
		var imported:=concept_car(parent,paint)
		if not imported.is_empty():return imported
	if index>=10:
		return sculpted_car(parent,index,paint)
	var body := mat(paint,0.30,0.35)
	var glass := mat(Color("284653"),0.20,0.22)
	var trim := mat(Color("222930"),0.72)
	var rim := mat(Color("b3b9be"),0.28,0.6)
	var tire := mat(Color("17191b"),0.93)
	var tail := mat(Color("ea2938"),0.32,0.0,0.9)
	var lamp := mat(Color("e8f0f1"),0.22,0.0,0.8)
	var length: float = [4.5,3.6,4.8,4.8,9.0,7.8,2.8,5.25,5.0][index]
	var width: float = [2.0,1.75,1.92,2.1,2.5,2.5,1.45,2.05,1.95][index]
	var height: float = [1.55,1.55,1.6,1.95,3.25,3.3,1.85,1.9,2.35][index]
	var l := length*0.5
	var w := width*0.5
	var r := 0.48 if index in [4,5] else (0.25 if index==6 else 0.35)
	if index in [1,2,3]:
		var belt := height*0.65
		loft(parent,[[-l,w*0.78,r,belt*0.70],[-l+0.22,w,r*0.7,belt],[-l*0.48,w,r*0.7,belt],[l*0.53,w,r*0.7,belt],[l-0.14,w*0.93,r*0.7,belt*0.94],[l,w*0.79,r,belt*0.80]],body)
		loft(parent,[[-l*0.58,w*0.80,belt,belt+0.05],[-l*0.24,w*0.77,belt,height-0.12],[l*0.40,w*0.76,belt,height-0.12],[l*0.69,w*0.82,belt,belt+0.05]],glass)
		loft(parent,[[-l*0.25,w*0.77,height-0.14,height-0.09],[-l*0.12,w*0.79,height-0.13,height],[l*0.36,w*0.78,height-0.13,height],[l*0.45,w*0.75,height-0.14,height-0.06]],body)
		for side in [-1.0,1.0]:
			box(parent,Vector3(side*w*0.8,height*0.77,l*0.08),Vector3(0.05,height*0.23,0.085),trim)
			box(parent,Vector3(side*w,height*0.68,-l*0.30),Vector3(0.22,0.13,0.21),body)
			box(parent,Vector3(side*w*0.96,belt-0.11,l*0.21),Vector3(0.04,0.05,0.24),trim)
	elif index==4:
		loft(parent,[[-l,w*0.84,0.55,height-0.2],[-l+0.35,w,0.45,height],[l-0.25,w,0.45,height],[l,w*0.86,0.55,height-0.2]],body)
		box(parent,Vector3(0,2.23,-l-0.012),Vector3(width*0.78,1.34,0.04),glass)
		for side in [-1.0,1.0]:
			for n in range(6):
				box(parent,Vector3(side*(w+0.018),2.20,-l+1.0+float(n)*1.20),Vector3(0.04,1.18,0.99),glass)
			box(parent,Vector3(side*(w+0.03),1.13,0),Vector3(0.045,0.14,length*0.91),trim)
		box(parent,Vector3(0,height+0.12,0.4),Vector3(1.6,0.25,2.0),rim)
	elif index==5:
		box(parent,Vector3(0,0.75,0),Vector3(width,0.5,length),trim)
		loft(parent,[[-l,w*0.85,0.8,height-0.15],[-l+0.20,w,0.75,height],[-l+2.10,w,0.75,height],[-l+2.25,w*0.9,0.8,height-0.1]],body)
		box(parent,Vector3(0,2.4,-l-0.02),Vector3(width*0.76,0.94,0.05),glass)
		for side in [-1.0,1.0]:
			box(parent,Vector3(side*(w+0.01),2.38,-l+0.85),Vector3(0.04,0.85,1.05),glass)
		box(parent,Vector3(0,2.02,1.15),Vector3(width*0.98,2.3,length-2.65),body)
		for n in range(7):
			box(parent,Vector3(0,1.20+float(n)*0.28,1.15),Vector3(width+0.04,0.05,length-2.60),trim)
	elif index==7:
		# Open cargo bed, distinct double cab and side rails.
		loft(parent,[[-l,w*0.82,0.38,0.84],[-l+0.25,w,0.30,1.12],[-0.75,w,0.30,1.13],[l-0.12,w,0.30,1.03],[l,w*0.92,0.38,1.03]],body)
		loft(parent,[[-1.65,w*0.82,1.09,1.18],[-0.90,w*0.79,1.09,1.82],[0.50,w*0.79,1.09,1.82],[0.72,w*0.81,1.09,1.18]],glass)
		box(parent,Vector3(0,1.86,-0.15),Vector3(width*0.81,0.12,1.55),body)
		box(parent,Vector3(0,1.10,1.55),Vector3(width*0.80,0.08,1.8),trim)
		for side in [-1.0,1.0]:
			box(parent,Vector3(side*w*0.92,1.31,1.54),Vector3(0.15,0.42,1.95),body)
			box(parent,Vector3(side*w,1.51,-1.04),Vector3(0.28,0.15,0.24),body)
		box(parent,Vector3(0,1.29,l-0.15),Vector3(width*0.94,0.42,0.13),body)
	elif index==8:
		loft(parent,[[-l,w*0.75,0.42,1.22],[-l+0.48,w,0.36,1.55],[-l+1.12,w,0.36,height-0.08],[l-0.20,w,0.36,height],[l,w*0.86,0.45,height-0.12]],body)
		var windshield := box(parent,Vector3(0,1.79,-l+0.80),Vector3(width*0.81,0.75,0.065),glass)
		windshield.rotation.x = -0.56
		for side in [-1.0,1.0]:
			for z in [-0.75,0.44,1.52]:
				box(parent,Vector3(side*(w+0.02),1.72,z),Vector3(0.04,0.70,0.97),glass)
			box(parent,Vector3(side*(w+0.02),1.15,0.55),Vector3(0.04,0.055,0.28),trim)
		box(parent,Vector3(0,1.73,l+0.01),Vector3(width*0.73,0.70,0.05),glass)
	else:
		loft(parent,[[-l,w*0.35,0.24,0.76],[-l+0.34,w*0.65,0.23,1.08],[-0.14,w,0.22,1.1],[l,w,0.24,1.10]],mat(Color("347b4b"),0.42))
		loft(parent,[[-l+0.28,w*0.57,1.05,1.70],[-0.28,w*0.93,1.08,1.85],[l-0.10,w*0.94,1.08,1.85]],mat(Color("e8b947"),0.76))
		box(parent,Vector3(0,1.39,-l+0.22),Vector3(width*0.56,0.40,0.055),glass)
		box(parent,Vector3(0,1.38,l+0.012),Vector3(width*0.71,0.32,0.04),glass)
	var wheels: Array[Node3D] = []
	for side in [-1.0,1.0]:
		box(parent,Vector3(side*w*0.62,0.81,-l-0.025),Vector3(width*0.19,0.14,0.08),lamp)
		box(parent,Vector3(side*w*0.68,0.73,l+0.02),Vector3(width*0.19,0.13,0.08),tail)
		var zs: Array[float] = [-l*0.64,l*0.64]
		if index==5: zs.append(l*0.27)
		if index==6: zs = [l*0.60]
		for z in zs:
			var p := Node3D.new()
			p.position = Vector3(side*(w-0.035),r,z)
			parent.add_child(p)
			disk(p,r,r*0.72,tire)
			disk(p,r*0.64,0.035,rim,side*r*0.39)
			wheels.append(p)
	if index==6:
		var p := Node3D.new()
		p.position = Vector3(0,r,-l*0.69)
		parent.add_child(p)
		disk(p,r,r*0.65,tire)
		wheels.append(p)
	return wheels

static func motorcycle(parent: Node3D,paint: Color) -> Array[Node3D]:
	var black := mat(Color("171d22"),0.76)
	var metal := mat(Color("aab3ba"),0.27,0.70)
	var body := mat(paint,0.23,0.42)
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
static func sculpted_car(parent: Node3D,index: int,paint: Color) -> Array[Node3D]:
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
	var body := mat(paint,0.24 if sport or luxury else 0.33,0.52 if sport else 0.30)
	var glass := mat(Color("263e4c"),0.15,0.24)
	var black := mat(Color("151a20"),0.70)
	var metal := mat(Color("aab4bb"),0.22,0.73)
	var tire := mat(Color("15171a"),0.94)
	var red := mat(Color("eb354a"),0.26,0.0,0.9)
	var white := mat(Color("e5f1ff"),0.21,0.0,1.0)
	var bottom := radius*0.71
	loft(parent,[[-l,w*(0.68 if sport else 0.79),bottom,belt*0.70],[-l+0.18,w*0.96,bottom,belt*0.90],[-l*0.57,w,bottom,belt],[-l*0.13,w*0.96,bottom,belt*1.01],[l*0.35,w*0.96,bottom,belt],[l*0.65,w,bottom,belt*0.98],[l-0.12,w*0.94,bottom,belt*0.88],[l,w*0.80,bottom+0.04,belt*0.80]],body)
	var cf := -l*rfront
	var cr := l*rrear
	var roof_front := cf+(cr-cf)*(0.28 if sport else 0.19)
	var roof_rear := cr-(cr-cf)*(0.39 if sport else 0.16)
	var cw := w*(0.68 if sport else 0.79)
	loft(parent,[[cf,w*0.84,belt,belt+0.045],[roof_front,cw,belt,h-0.11],[roof_rear,cw,belt,h-0.11],[cr,w*0.81,belt,belt+0.04]],glass)
	loft(parent,[[roof_front-0.07,cw,h-0.14,h-0.08],[roof_front+0.06,cw*1.02,h-0.14,h],[roof_rear-0.06,cw*1.02,h-0.14,h],[roof_rear+0.08,cw,h-0.14,h-0.06]],body)
	var grille_w := w*(1.30 if luxury else 1.08)
	if electric:
		box(parent,Vector3(0,belt*0.72,-l-0.018),Vector3(grille_w,0.075,0.06),white)
	else:
		box(parent,Vector3(0,belt*0.65,-l-0.017),Vector3(grille_w,belt*0.25,0.06),metal if luxury else black)
		for i in range(7 if luxury else 4):
			var y := belt*0.56+float(i)*(belt*0.17)/6.0
			box(parent,Vector3(0,y,-l-0.05),Vector3(grille_w*0.93,0.015,0.03),black if luxury else metal)
	box(parent,Vector3(0,bottom+0.045,-l+0.09),Vector3(w*1.81,0.09,0.28),black)
	box(parent,Vector3(0,bottom+0.045,l-0.09),Vector3(w*1.80,0.09,0.27),black)
	var wheels: Array[Node3D] = []
	for side in [-1.0,1.0]:
		var x := float(side)
		box(parent,Vector3(x*w*0.61,belt*0.82,-l-0.025),Vector3(w*0.43,0.08 if sport else 0.13,0.07),white)
		box(parent,Vector3(x*w*0.65,belt*0.82,l+0.025),Vector3(w*0.45,0.09,0.07),red)
		box(parent,Vector3(x*w*0.98,bottom+0.12,0),Vector3(0.075,0.13,l*0.97),black)
		box(parent,Vector3(x*w*1.01,belt+0.16,cf+0.16),Vector3(0.22,0.12,0.23),body)
		for z in [0.0,l*0.32] if not sport else [0.05]:
			box(parent,Vector3(x*w*0.98,belt-0.08,z),Vector3(0.03,0.044,0.18),metal)
		box(parent,Vector3(x*cw*1.01,belt+(h-belt)*0.44,(roof_front+roof_rear)*0.5),Vector3(0.03,(h-belt)*0.70,0.10),black)
		if utility:
			box(parent,Vector3(x*cw*0.85,h+0.065,(roof_front+roof_rear)*0.5),Vector3(0.075,0.09,maxf(0.5,roof_rear-roof_front)),metal)
		if sport:
			box(parent,Vector3(x*w*0.99,belt*0.66,l*0.38),Vector3(0.04,0.16,0.42),black)
		for z in [-l*0.65,l*0.64]:
			var hub := Node3D.new()
			hub.position = Vector3(x*(w-0.035),radius,z)
			parent.add_child(hub)
			disk(hub,radius,radius*0.73,tire)
			disk(hub,radius*0.74,radius*0.74,black)
			disk(hub,radius*0.68,0.035,metal,x*radius*0.38)
			disk(hub,radius*0.49,0.045,black,x*radius*0.41)
			for spoke in range(7 if luxury else 5):
				var sp := box(hub,Vector3(x*radius*0.43,0,0),Vector3(0.025,radius*1.20,0.045),metal)
				sp.rotation.x = TAU*float(spoke)/float(7 if luxury else 5)
			wheels.append(hub)
	if kind in [9,10,11]:
		box(parent,Vector3(0,belt+0.18,l*0.77),Vector3(w*1.72,0.07,0.31),black)
		for side in [-1.0,1.0]:
			box(parent,Vector3(float(side)*w*0.43,belt+0.06,l*0.77),Vector3(0.07,0.25,0.10),black)
	if luxury:
		box(parent,Vector3(0,belt*0.83,l+0.037),Vector3(w*1.05,0.037,0.04),metal)
	box(parent,Vector3(0,belt*0.61,l+0.045),Vector3(0.46,0.12,0.035),mat(Color("e9e9dc"),0.6))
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
				var finish:=mat(paint,0.32,0.22)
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
				m.metallic=0.30
				m.roughness=0.28
				m.clearcoat_enabled=true
				m.clearcoat=0.48
				m.clearcoat_roughness=0.23
				node.set_surface_override_material(i,m)
	for child in node.get_children():
		if child is Node3D:repaint_daily(child,paint)

# Original Indian auto-rickshaw: open side cabin, separate canopy and passenger bench.
static func rickshaw(parent: Node3D,detail: bool) -> Array[Node3D]:
	var green:=mat(Color("286744"),0.33,0.16)
	var yellow:=mat(Color("d8a52d"),0.43,0.08)
	var black:=mat(Color("25292a"),0.78)
	var chrome:=mat(Color("aeb6b4"),0.30,0.60)
	var seat:=mat(Color("42372e"),0.86)
	var glass:=mat(Color(0.40,0.58,0.65,0.26),0.23,0.02)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	var headlamp:=mat(Color("f3f0da"),0.24,0.0,0.7)
	var red:=mat(Color("d33635"),0.28,0.0,0.5)
	loft(parent,[[-1.40,0.19,0.22,0.55],[-1.23,0.39,0.21,0.73],[-0.88,0.52,0.24,0.85],[-0.48,0.63,0.24,0.75],[0.36,0.70,0.26,0.78],[1.19,0.72,0.26,0.86],[1.39,0.65,0.30,0.79]],green)
	box(parent,Vector3(0,0.45,0.32),Vector3(1.25,0.11,1.78),black)
	# Yellow curved canopy, with actual open sides instead of a solid box.
	loft(parent,[[-0.88,0.45,1.60,1.68],[-0.54,0.65,1.69,1.82],[0.70,0.71,1.72,1.85],[1.31,0.66,1.64,1.76]],yellow)
	loft(parent,[[1.14,0.68,0.77,1.65],[1.34,0.65,0.80,1.70],[1.39,0.60,0.80,1.61]],yellow)
	for side in [-1.0,1.0]:
		var x:=float(side)
		var pillar:=box(parent,Vector3(x*0.46,1.27,-0.76),Vector3(0.085,0.94,0.09),yellow)
		pillar.rotation.x=-0.24
		box(parent,Vector3(x*0.66,1.24,1.04),Vector3(0.08,0.92,0.10),yellow)
		box(parent,Vector3(x*0.66,0.78,0.36),Vector3(0.055,0.09,1.12),chrome)
		box(parent,Vector3(x*0.69,0.39,0.31),Vector3(0.17,0.08,1.26),black)
		box(parent,Vector3(x*0.69,1.28,-0.60),Vector3(0.20,0.095,0.09),chrome)
		box(parent,Vector3(x*0.53,0.75,1.405),Vector3(0.12,0.13,0.04),red)
	var wind:=box(parent,Vector3(0,1.29,-0.79),Vector3(0.87,0.63,0.025),glass)
	wind.rotation.x=-0.24
	box(parent,Vector3(0,1.03,-0.86),Vector3(0.88,0.07,0.07),black)
	box(parent,Vector3(0,0.64,-1.34),Vector3(0.29,0.20,0.07),headlamp)
	box(parent,Vector3(0,0.63,0.78),Vector3(1.12,0.16,0.48),seat)
	box(parent,Vector3(0,0.94,1.06),Vector3(1.12,0.50,0.13),seat)
	box(parent,Vector3(0,0.70,-0.21),Vector3(0.43,0.14,0.39),seat)
	box(parent,Vector3(0,0.92,-0.02),Vector3(0.40,0.38,0.12),seat)
	box(parent,Vector3(0,0.91,-0.91),Vector3(0.64,0.12,0.22),black)
	box(parent,Vector3(0,1.01,-0.70),Vector3(0.55,0.045,0.065),chrome)
	box(parent,Vector3(0,0.46,1.40),Vector3(0.45,0.11,0.045),mat(Color("e5d9a1"),0.62))
	var wheels: Array[Node3D]=[]
	for pos in [Vector3(0,0.25,-1.02),Vector3(-0.59,0.25,0.91),Vector3(0.59,0.25,0.91)]:
		var steering:=Node3D.new()
		steering.position=pos
		parent.add_child(steering)
		var spin:=Node3D.new()
		steering.add_child(spin)
		spin.set_meta("front",pos.z<0)
		spin.set_meta("radius",0.25)
		disk(spin,0.25,0.16,black)
		disk(spin,0.17,0.17,chrome)
		disk(spin,0.095,0.18,black)
		wheels.append(spin)
	if detail:
		for side in [-1.0,1.0]:
			box(parent,Vector3(float(side)*0.095,0.48,-1.02),Vector3(0.045,0.42,0.055),chrome)
		box(parent,Vector3(0,0.51,-1.03),Vector3(0.28,0.07,0.38),green)
	return wheels
