extends Node3D

const Art = preload("res://scripts/vehicle_art.gd")

var eye := Vector3.ZERO
var steering: Node3D
var speed_readout: Label3D
var displayed_speed := -1
var engine_readout: Label3D
var speed_needle: Node3D
var displayed_engine:=""
var handlebar:=false

func build(dimensions: Vector3, model: int) -> void:
	var utility:=model in [3,7,8,22]
	handlebar=model==6
	var aero:=model==21
	var sport:=model in [0,21]
	var van:=model==8
	var w:=dimensions.x
	var h:=dimensions.y
	var dash_z:=-dimensions.z*0.18
	var dash_y:=h*(0.65 if van else (0.57 if utility else 0.54))
	eye=Vector3(w*0.21,h*(0.86 if van else 0.79),dimensions.z*(0.014 if van else 0.055))
	if aero:
		dash_z=-dimensions.z*0.205
		dash_y=h*0.50
		eye=Vector3(w*0.21,h*0.82,dimensions.z*0.018)
	if handlebar:
		dash_z=-0.79
		dash_y=1.12
		eye=Vector3(0,1.46,-0.12)
	var vinyl:=Art.mat(Color("272b32"),0.88)
	var trim_palette: Dictionary={0:Color("813d26"),1:Color("536367"),2:Color("77624d"),3:Color("6e6a62"),
		6:Color("d7a93c"),7:Color("9e8261"),8:Color("3d4c56"),10:Color("87a5a1"),11:Color("49394f"),21:Color("39545b"),22:Color("354754")}
	var insert:=Art.mat(trim_palette.get(model,Color("6c5847")),0.65)
	var leather:=Art.mat(Color("454c4e") if van or model in [1,10] else Color("34312f"),0.95)
	var trim:=Art.mat(Color("11171d"),0.85)
	var metal:=Art.mat(Color("adb8c2"),0.39,0.22)
	var staging:=Node3D.new()
	var depth:=dimensions.z*0.18
	Art.loft(staging,[[dash_z-depth,w*0.40,dash_y-0.20,dash_y-0.01],
		[dash_z-depth*0.49,w*0.44,dash_y-0.22,dash_y+0.08],
		[dash_z-depth*0.16,w*0.44,dash_y-0.26,dash_y+0.065],
		[dash_z,w*0.43,dash_y-0.27,dash_y+0.013]],vinyl)
	Art.box(staging,Vector3(0,dash_y-0.07,dash_z+0.014),Vector3(w*0.78,0.049,0.045),insert)
	Art.box(staging,Vector3(eye.x,dash_y+0.103,dash_z-0.10),Vector3(0.34,0.20,0.22),trim)
	if not van and not handlebar:
		var console:=Art.box(staging,Vector3(-w*0.04,dash_y-0.11,dash_z+0.05),Vector3(0.26,0.22,0.11),trim)
		console.rotation.x=-0.18
		Art.box(staging,Vector3(-w*0.04,dash_y-0.065,dash_z+0.11),Vector3(0.18,0.068,0.012),insert)
	for side in [-1.0,1.0]:
		Art.box(staging,Vector3(side*w*0.445,dash_y-0.14,eye.z-0.17),Vector3(0.055,0.23,0.96),vinyl)
		Art.box(staging,Vector3(side*w*0.426,dash_y-0.10,eye.z-0.09),Vector3(0.062,0.047,0.41),insert)
	for i in range(5):
		Art.box(staging,Vector3((i-2)*0.024,dash_y+0.022,dash_z+0.023),Vector3(0.013,0.038,0.018),trim)
	if handlebar:
		Art.box(staging,Vector3(0,0.82,-0.23),Vector3(0.50,0.12,0.36),leather)
		Art.box(staging,Vector3(0,0.97,0.77),Vector3(1.11,0.14,0.49),leather)
		Art.box(staging,Vector3(0,1.19,1.00),Vector3(1.12,0.30,0.09),leather)
		for side in [-1.0,1.0]:
			var pillar:=Art.box(staging,Vector3(side*0.45,1.38,-0.87),Vector3(0.040,0.61,0.047),insert)
			pillar.rotation.x=-0.30
		Art.box(staging,Vector3(0,1.68,-0.76),Vector3(0.94,0.034,0.045),insert)
	elif model==7:
		for side in [-1.0,1.0]:
			var pillar:=Art.box(staging,Vector3(side*w*0.42,h*0.83,-0.84),Vector3(0.064,h*0.40,0.076),trim)
			pillar.rotation.x=-0.54
		Art.box(staging,Vector3(0,h*0.99,-0.65),Vector3(w*0.83,0.085,0.32),vinyl)
	elif aero:
		var pillar_height:=h*0.43
		var pillar_run:=0.56
		for side in [-1.0,1.0]:
			var pillar:=Art.box(staging,Vector3(side*w*0.32,h*0.745,-0.90),Vector3(0.045,Vector2(pillar_height,pillar_run).length(),0.045),trim)
			pillar.rotation.x=atan2(pillar_run,pillar_height)
		Art.box(staging,Vector3(0,h*0.96,-0.62),Vector3(w*0.66,0.029,0.10),vinyl)
	if not handlebar:
		for side in [-1.0,1.0]:
			var x:=float(side)*w*0.21
			Art.box(staging,Vector3(x,h*0.25,eye.z+0.06),Vector3(w*0.27,0.16,0.53),leather)
			var back:=Art.box(staging,Vector3(x,h*0.46,eye.z+0.36),Vector3(w*0.27,0.53,0.13),leather)
			back.rotation.x=0.12
			Art.box(staging,Vector3(x,h*0.67,eye.z+0.43),Vector3(w*0.15,0.16,0.13),leather)
	var dial:=Vector3(eye.x-0.25,dash_y+0.109,dash_z+0.026)
	Art.box(staging,dial-Vector3(0,0,0.012),Vector3(0.19,0.19,0.016),trim)
	for mark in range(7):
		var angle:=lerpf(deg_to_rad(135.0),deg_to_rad(-135.0),float(mark)/6.0)
		var offset:=Vector3(-sin(angle),cos(angle),0)*0.073
		var tick:=Art.box(staging,dial+offset,Vector3(0.006,0.016,0.006),metal)
		tick.rotation.z=angle
	var dash:=MeshInstance3D.new()
	dash.mesh=Art.batch_meshes(staging,[vinyl,insert,leather,trim,metal])
	add_child(dash)
	staging.free()

	steering=Node3D.new()
	steering.position=Vector3(eye.x,dash_y-0.055,dash_z+0.19)
	add_child(steering)
	if handlebar:
		steering.name="Handlebar"
		steering.position=Vector3(0,1.22,-0.66)
		var bars:=Node3D.new()
		Art.box(bars,Vector3(0,-0.025,0),Vector3(0.57,0.035,0.034),metal)
		Art.box(bars,Vector3(0,-0.11,-0.02),Vector3(0.066,0.18,0.067),vinyl)
		for side in [-1.0,1.0]:
			Art.box(bars,Vector3(side*0.25,0.01,0.031),Vector3(0.15,0.051,0.055),vinyl)
			Art.box(bars,Vector3(side*0.27,0.026,-0.04),Vector3(0.096,0.013,0.037),metal)
		var bar_mesh:=MeshInstance3D.new()
		bar_mesh.mesh=Art.batch_meshes(bars,[metal,vinyl])
		steering.add_child(bar_mesh)
		bars.free()
	else:
		var wheel:=TorusMesh.new()
		wheel.inner_radius=0.157 if van else 0.144
		wheel.outer_radius=0.194 if van else 0.179
		wheel.rings=24
		wheel.ring_segments=8
		wheel.material=vinyl
		var wheel_mesh:=MeshInstance3D.new()
		wheel_mesh.mesh=wheel
		wheel_mesh.rotation.x=PI*0.5
		steering.add_child(wheel_mesh)
		var spokes:=Node3D.new()
		for degrees in ([40.0,145.0,215.0,320.0] if van else ([0.0,76.0,284.0] if sport else [0.0,120.0,240.0])):
			var angle:=deg_to_rad(degrees)
			var bar:=Art.box(spokes,Vector3(sin(angle)*0.087,-cos(angle)*0.087,0),Vector3(0.044,0.135,0.025),metal)
			bar.rotation.z=angle
		Art.box(spokes,Vector3.ZERO,Vector3(0.13,0.085,0.04),vinyl)
		var spoke_mesh:=MeshInstance3D.new()
		spoke_mesh.mesh=Art.batch_meshes(spokes,[metal,vinyl])
		steering.add_child(spoke_mesh)
		spokes.free()

	speed_needle=Node3D.new()
	speed_needle.position=dial+Vector3(0,0,0.009)
	add_child(speed_needle)
	Art.box(speed_needle,Vector3(0,0.030,0),Vector3(0.007,0.065,0.006),Art.mat(Color("f29d45"),0.5,0.0,0.70))

	speed_readout=Label3D.new()
	speed_readout.position=Vector3(eye.x,dash_y+0.155,dash_z+0.018)
	speed_readout.text="0 km/h"
	speed_readout.font_size=42
	speed_readout.pixel_size=0.001
	speed_readout.outline_size=0
	speed_readout.modulate=Color("92efdb")
	add_child(speed_readout)
	engine_readout=Label3D.new()
	engine_readout.position=Vector3(eye.x,dash_y+0.115,dash_z+0.025)
	engine_readout.font_size=28
	engine_readout.pixel_size=0.0008
	engine_readout.outline_size=0
	engine_readout.modulate=Color("ffc88b") if sport else Color("bddad5")
	add_child(engine_readout)
	hide()

func update_instruments(speed: float, steer: float, rpm: float=900.0, gear: int=1, automatic: bool=true, limit: float=300.0) -> void:
	if handlebar:steering.rotation.y=-steer*0.55
	else:steering.rotation.z=steer*1.8
	var speed_kmh:=absf(speed)*3.6
	speed_needle.rotation.z=lerpf(deg_to_rad(135.0),deg_to_rad(-135.0),clampf(speed_kmh/maxf(1.0,limit),0.0,1.0))
	var kmh:=roundi(speed_kmh)
	if kmh!=displayed_speed:
		displayed_speed=kmh
		speed_readout.text="%d km/h"%kmh
	var label:="R" if gear<0 else ("N" if gear==0 else ("D%d"%gear if automatic else str(gear)))
	var next:="%s   %d RPM"%[label,roundi(rpm/100.0)*100]
	if next!=displayed_engine:
		displayed_engine=next
		engine_readout.text=next
