extends Node3D

const Art = preload("res://scripts/vehicle_art.gd")

var eye := Vector3.ZERO
var steering: Node3D
var speed_readout: Label3D
var displayed_speed := -1

func build(dimensions: Vector3, utility: bool) -> void:
	var w:=dimensions.x
	var h:=dimensions.y
	var dash_z:=-dimensions.z*0.18
	var dash_y:=h*(0.57 if utility else 0.54)
	eye=Vector3(w*0.21,h*0.79,dimensions.z*0.055)
	var vinyl:=Art.mat(Color("272b32"),0.88)
	var insert:=Art.mat(Color("585f64") if utility else Color("6c5847"),0.65)
	var leather:=Art.mat(Color("34312f"),0.95)
	var trim:=Art.mat(Color("11171d"),0.85)
	var metal:=Art.mat(Color("adb8c2"),0.39,0.22)
	var staging:=Node3D.new()
	var depth:=dimensions.z*0.18
	Art.loft(staging,[[dash_z-depth,w*0.40,dash_y-0.20,dash_y-0.01],
		[dash_z-depth*0.49,w*0.44,dash_y-0.22,dash_y+0.08],
		[dash_z-depth*0.16,w*0.44,dash_y-0.26,dash_y+0.065],
		[dash_z,w*0.43,dash_y-0.27,dash_y+0.013]],vinyl)
	Art.box(staging,Vector3(0,dash_y-0.07,dash_z+0.014),Vector3(w*0.78,0.049,0.045),insert)
	Art.box(staging,Vector3(eye.x,dash_y+0.05,dash_z-0.10),Vector3(0.31,0.14,0.22),trim)
	for i in range(5):
		Art.box(staging,Vector3((i-2)*0.024,dash_y+0.022,dash_z+0.023),Vector3(0.013,0.038,0.018),trim)
	for side in [-1.0,1.0]:
		var x:=float(side)*w*0.21
		Art.box(staging,Vector3(x,h*0.25,eye.z+0.06),Vector3(w*0.27,0.16,0.53),leather)
		var back:=Art.box(staging,Vector3(x,h*0.46,eye.z+0.36),Vector3(w*0.27,0.53,0.13),leather)
		back.rotation.x=0.12
		Art.box(staging,Vector3(x,h*0.67,eye.z+0.43),Vector3(w*0.15,0.16,0.13),leather)
	var dash:=MeshInstance3D.new()
	dash.mesh=Art.batch_meshes(staging,[vinyl,insert,leather,trim])
	add_child(dash)
	staging.free()

	steering=Node3D.new()
	steering.position=Vector3(eye.x,dash_y-0.055,dash_z+0.19)
	add_child(steering)
	var wheel:=TorusMesh.new()
	wheel.inner_radius=0.144
	wheel.outer_radius=0.179
	wheel.rings=24
	wheel.ring_segments=8
	wheel.material=vinyl
	var wheel_mesh:=MeshInstance3D.new()
	wheel_mesh.mesh=wheel
	wheel_mesh.rotation.x=PI*0.5
	steering.add_child(wheel_mesh)
	var spokes:=Node3D.new()
	for degrees in [0.0,120.0,240.0]:
		var angle:=deg_to_rad(degrees)
		var bar:=Art.box(spokes,Vector3(sin(angle)*0.087,-cos(angle)*0.087,0),Vector3(0.044,0.135,0.025),metal)
		bar.rotation.z=angle
	Art.box(spokes,Vector3.ZERO,Vector3(0.13,0.085,0.04),vinyl)
	var spoke_mesh:=MeshInstance3D.new()
	spoke_mesh.mesh=Art.batch_meshes(spokes,[metal,vinyl])
	steering.add_child(spoke_mesh)
	spokes.free()

	speed_readout=Label3D.new()
	speed_readout.position=Vector3(eye.x,dash_y+0.067,dash_z+0.018)
	speed_readout.text="0 km/h"
	speed_readout.font_size=42
	speed_readout.pixel_size=0.001
	speed_readout.outline_size=0
	speed_readout.modulate=Color("92efdb")
	add_child(speed_readout)
	hide()

func update_instruments(speed: float, steer: float) -> void:
	steering.rotation.z=steer*1.8
	var kmh:=roundi(absf(speed)*3.6)
	if kmh==displayed_speed:return
	displayed_speed=kmh
	speed_readout.text="%d km/h"%kmh
