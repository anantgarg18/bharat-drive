extends RefCounted
static func make(parent: Node3D,dimensions: Vector3) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.name="ContactShadow"
	var plane:=PlaneMesh.new()
	plane.size=Vector2(dimensions.x*1.45,dimensions.z*1.19)
	n.mesh=plane
	var material:=ShaderMaterial.new()
	material.shader=preload("res://scripts/contact_shadow.gdshader")
	material.render_priority=-1
	n.material_override=material
	n.position.y=0.012
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n
