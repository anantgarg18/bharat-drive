extends SceneTree

const Traffic=preload("res://scripts/atlas_traffic.gd")
const Atlas=preload("res://scripts/atlas_data.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var traffic:=Traffic.new()
	traffic.atlas=Atlas.new()
	root.add_child(traffic)
	traffic.cars[9].position=Vector3(0,0.05,0)
	traffic.cars[9].visible=true
	var candidate:=Vector3(0,0.05,8.51)
	var cargo_size: Vector3=traffic.records[10]["size"]
	var bus_size: Vector3=traffic.records[9]["size"]
	# The bus and truck have an actual conservative body overlap outside
	# the legacy fixed 8.5-metre proximity gate.
	var physical_overlap:=traffic.rectangles_overlap(candidate,0.0,cargo_size,traffic.cars[9].position,0.0,bus_size)
	var overlap_rejected:=not traffic.spawn_clear(10,candidate,0.0)
	var bridge_clear:=traffic.spawn_clear(10,candidate+Vector3.UP*6.0,0.0)
	var roomy:=traffic.spawn_clear(10,Vector3(0,0.05,9.2),0.0)
	traffic.queue_free()
	await process_frame
	if not (physical_overlap and overlap_rejected and bridge_clear and roomy):
		push_error("Spawn checks missed an overlapping bus and truck or rejected a different road level")
		quit(1)
	else:
		print("PASS: long vehicle spawn clearance, valid road-level separation and open-space departure")
		quit(0)
