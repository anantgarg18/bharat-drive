extends RefCounted
const Art=preload("res://scripts/vehicle_art.gd")
const Catalog=preload("res://scripts/catalog.gd")
# Six material surfaces per distant vehicle, independent of detailed imported rigs.
static func make(index: int,paint: Color) -> MeshInstance3D:
	var size:=Catalog.SIZES[index]
	var w:=size.x*0.5
	var l:=size.z*0.5
	var h:=size.y
	var utility:=index in [4,5,6,7,8,14,15,22]
	var radius:=clampf(size.z*0.085,0.24,0.46)
	var belt:=h*(0.59 if utility else 0.57)
	var body:=Art.mat(paint,0.47,0.15)
	var glass:=Art.mat(Color("293b44"),0.42,0.12)
	var black:=Art.mat(Color("202326"),0.9)
	var metal:=Art.mat(Color("8c9498"),0.56,0.30)
	var red:=Art.mat(Color("c93b3a"),0.55)
	var white:=Art.mat(Color("d9e0df"),0.52)
	var staging:=Node3D.new()
	Art.loft(staging,[[-l,w*0.76,radius*0.67,belt*0.82],[-l*0.83,w*0.98,radius*0.65,belt],[-l*0.20,w,radius*0.65,belt],[l*0.68,w*0.98,radius*0.65,belt],[l,w*0.83,radius*0.70,belt*0.84]],body)
	var front:=-l*(0.78 if index==4 else 0.50)
	var back:=l*(0.89 if utility else 0.71)
	var roof_a:=lerpf(front,back,0.23)
	var roof_b:=lerpf(front,back,0.79)
	Art.loft(staging,[[front,w*0.80,belt,belt+0.03],[roof_a,w*0.70,belt,h-0.07],[roof_b,w*0.70,belt,h-0.07],[back,w*0.81,belt,belt+0.03]],glass)
	Art.loft(staging,[[roof_a,w*0.70,h-0.12,h-0.04],[roof_a+0.08,w*0.73,h-0.12,h],[roof_b-0.06,w*0.73,h-0.12,h],[roof_b,w*0.70,h-0.12,h-0.05]],body)
	Art.box(staging,Vector3(0,belt*0.69,-l-0.01),Vector3(w*1.25,0.12,0.04),black)
	for side in [-1.0,1.0]:
		var x:=float(side)
		Art.box(staging,Vector3(x*w*0.60,belt*0.88,-l-0.014),Vector3(w*0.46,0.095,0.045),white)
		Art.box(staging,Vector3(x*w*0.65,belt*0.88,l+0.014),Vector3(w*0.43,0.095,0.045),red)
		for z in [-l*0.65,l*0.65]:
			for j in range(2):
				var wheel:=CylinderMesh.new()
				wheel.top_radius=radius*(1.0 if j==0 else 0.66)
				wheel.bottom_radius=wheel.top_radius
				wheel.height=radius*0.68 if j==0 else 0.03
				wheel.radial_segments=12
				wheel.rings=1
				var inst:=MeshInstance3D.new()
				inst.mesh=wheel
				inst.rotation.z=PI*0.5
				inst.position=Vector3(x*(w-0.025+float(j)*radius*0.35),radius,z)
				inst.material_override=black if j==0 else metal
				staging.add_child(inst)
	var combined:=ArrayMesh.new()
	for material in [body,glass,black,metal,red,white]:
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
	staging.free()
	var result:=MeshInstance3D.new()
	result.name="TrafficLOD"
	result.mesh=combined
	result.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return result
