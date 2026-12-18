extends SceneTree

const Atlas = preload("res://scripts/atlas_data.gd")
const Traffic = preload("res://scripts/atlas_traffic.gd")
const Signals = preload("res://scripts/atlas_signals.gd")

class TestPlayer extends Node3D:
	var model := 0

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	for second in range(40):
		if Signals.lamp(0,second)!=Signals.Lamp.RED and Signals.lamp(1,second)!=Signals.Lamp.RED:
			push_error("Conflicting signal approaches were released")
			quit(1)
			return
	if Signals.stop_remaining(100.0,93.0,9.0)!=0.0 or Signals.stop_remaining(100.0,95.0,4.8)!=0.0:
		push_error("Stop-line clearance ignored vehicle length")
		quit(1)
		return
	var atlas=Atlas.new()
	atlas.graph.add_point(1,Vector2(0,100))
	atlas.graph.add_point(2,Vector2.ZERO)
	atlas.graph.add_point(3,Vector2(0,-100))
	atlas.graph.connect_points(1,2,false)
	atlas.graph.connect_points(2,3,false)
	atlas.signal_nodes[2]=true
	var player:=TestPlayer.new()
	root.add_child(player)
	player.position=Vector3(50,0,-60)
	var traffic=Traffic.new()
	traffic.atlas=atlas
	traffic.player=player
	root.add_child(traffic)
	traffic.active_budget=1
	traffic.detail_budget=0
	traffic.signal_time=23.0
	var record: Dictionary=traffic.records[0]
	record["a"]=1
	record["b"]=2
	record["progress"]=82.0
	record["speed"]=12.0
	record["target_speed"]=12.0
	traffic.cars[0].visible=true
	traffic.place(0)
	for frame in range(240):traffic.tick(1.0/30.0)
	if int(record["b"])!=2 or float(record["progress"])>95.01 or float(record["progress"])<93.5 or float(record["speed"])>0.6:
		push_error("Traffic did not stop at the red approach")
		quit(1)
		return
	for frame in range(390):traffic.tick(1.0/30.0)
	if int(record["b"])!=3 or not traffic.cars[0].visible:
		push_error("Traffic did not resume when the signal became green")
		quit(1)
		return
	traffic.queue_free()
	player.queue_free()
	await process_frame
	print("PASS: non-conflicting phases and traffic stopping/releasing at a mapped approach")
	quit()
