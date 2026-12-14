extends RefCounted

static func mat(color: Color, roughness: float, metal: float = 0.0, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metal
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
	var rings: Array = []
	for row in sections:
		var z := float(row[0])
		var w := float(row[1])
		var lo := float(row[2])
		var hi := float(row[3])
		var bevel := minf(0.12, (hi-lo)*0.32)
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
	mesh.radial_segments = 32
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
